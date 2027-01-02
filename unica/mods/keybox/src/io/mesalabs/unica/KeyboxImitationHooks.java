/*
 * SPDX-License-Identifier: GPL-3.0-or-later
 */
package io.mesalabs.unica;

import android.app.ActivityThread;
import android.app.Application;
import android.hardware.security.keymint.KeyParameter;
import android.os.Build;
import android.os.Process;
import android.os.RemoteException;
import android.system.keystore2.IKeystoreSecurityLevel;
import android.system.keystore2.KeyDescriptor;
import android.system.keystore2.KeyMetadata;
import android.util.Log;
import java.io.ByteArrayInputStream;
import java.math.BigInteger;
import java.security.KeyPair;
import java.security.PrivateKey;
import java.security.PublicKey;
import java.security.cert.Certificate;
import java.security.cert.CertificateFactory;
import java.security.cert.X509Certificate;
import java.util.ArrayList;
import java.util.Arrays;
import java.util.Date;
import java.util.List;

/**
 * Scoped Keystore2 attestation hook matching the ColorOS/Evo keybox architecture:
 * - Restricted to GMS DroidGuard (com.google.android.gms.unstable) and Play Store (com.android.vending[:*]).
 * - Supports both dual-algorithm and single-algorithm (RKP EC-only / RSA-only) keyboxes.
 * - Hardware-first attempt: re-signs hardware key with active keybox if TEE succeeds,
 *   or imports a software-attested key directly into real Android Keystore2 on TEE failure.
 */
public final class KeyboxImitationHooks {
    private static final String TAG = "KeyboxImitationHooks";
    private static final ThreadLocal<Boolean> IN_HOOK = new ThreadLocal<>();
    private static final ThreadLocal<Boolean> IN_CHAIN_HACK = new ThreadLocal<>();

    private KeyboxImitationHooks() {}

    public static void setSecurityLevel(IKeystoreSecurityLevel securityLevel, int type) {
        PifRequestPolicy.recordSecurityLevel(securityLevel, type);
    }

    static boolean isScopedProcess(String packageName, String processName) {
        if (packageName == null || packageName.isEmpty()) return false;
        switch (packageName) {
            case "com.google.android.gms":
            case "com.android.vending":
            case "com.google.android.gsf":
            case "com.google.android.contactkeys":
            case "com.google.android.ims":
            case "com.google.android.safetycore":
            case "com.google.android.apps.walletnfcrel":
            case "com.google.android.apps.nbu.paisa.user":
            case "io.github.vvb2060.keyattestation":
            case "io.github.qwq233.keyattestation":
                return processName != null && !processName.isEmpty();
            default:
                return false;
        }
    }

    private static boolean isCurrentProcessScoped() {
        try {
            String processName = Application.getProcessName();
            String packageName = ActivityThread.currentPackageName();
            return isScopedProcess(packageName, processName);
        } catch (Throwable ignored) {
            return false;
        }
    }

    /**
     * Tags that ask KeyMint to produce an attestation certificate or device IDs.
     * Keystore2 requests an RKP attestation key when ATTESTATION_CHALLENGE is
     * present and some devices also refuse ATTESTATION_ID_* (CANNOT_ATTEST_IDS).
     * The hardware key is still generated without them; PifAttestation builds
     * the keybox-signed certificate with the original challenge and IDs after.
     */
    static boolean isAttestationOnlyTag(int tag) {
        switch (tag) {
            case 0x900002c4: // ATTESTATION_CHALLENGE
            case 0x900002c5: // ATTESTATION_APPLICATION_ID
            case 0x900002c6: // ATTESTATION_ID_BRAND
            case 0x900002c7: // ATTESTATION_ID_DEVICE
            case 0x900002c8: // ATTESTATION_ID_PRODUCT
            case 0x900002c9: // ATTESTATION_ID_SERIAL
            case 0x900002ca: // ATTESTATION_ID_IMEI
            case 0x900002cb: // ATTESTATION_ID_MEID
            case 0x900002cc: // ATTESTATION_ID_MANUFACTURER
            case 0x900002cd: // ATTESTATION_ID_MODEL
            case 0x700002d0: // DEVICE_UNIQUE_ATTESTATION
            case 0x900002d3: // ATTESTATION_ID_SECOND_IMEI
            case 0x700000ca: // INCLUDE_UNIQUE_ID
            case 0x700003ec: // RESET_SINCE_ID_ROTATION
            case 0x800003ee: // CERTIFICATE_SERIAL
            case 0x900003ef: // CERTIFICATE_SUBJECT
            case 0x600003f0: // CERTIFICATE_NOT_BEFORE
            case 0x600003f1: // CERTIFICATE_NOT_AFTER
                return true;
            default:
                return false;
        }
    }

    static KeyParameter[] stripAttestationParams(List<KeyParameter> params)
            throws ReflectiveOperationException {
        List<KeyParameter> filtered = new ArrayList<>(params.size());
        for (KeyParameter param : params) {
            int tag = param.getClass().getField("tag").getInt(param);
            if (!isAttestationOnlyTag(tag)) filtered.add(param);
        }
        return filtered.toArray(new KeyParameter[0]);
    }

    static String describe(Throwable failure) {
        if (failure instanceof java.lang.reflect.InvocationTargetException
                && ((java.lang.reflect.InvocationTargetException) failure).getCause() != null) {
            failure = ((java.lang.reflect.InvocationTargetException) failure).getCause();
        }
        if (failure == null) return "unknown";
        String name = failure.getClass().getSimpleName();
        try {
            if ("ServiceSpecificException".equals(name)) {
                int code = failure.getClass().getField("errorCode").getInt(failure);
                return name + "(" + code + ")";
            }
            if ("KeyStoreException".equals(name)) {
                Object code = failure.getClass().getMethod("getErrorCode").invoke(failure);
                return name + "(" + code + ")";
            }
        } catch (ReflectiveOperationException | RuntimeException ignored) {
        }
        String message = failure.getMessage();
        return message == null || message.isEmpty() ? name : name + ": " + message;
    }

    /**
     * Re-signs an existing hardware attestation leaf (for keys created before
     * keybox activation or with a previous keybox) while preserving the hardware
     * authorization fields. Also covers engineGetCertificate() single leaves.
     */
    public static Certificate[] hackCertificateChain(Certificate[] chain) {
        if (chain == null || chain.length == 0 || !(chain[0] instanceof X509Certificate)) {
            return chain;
        }
        if (Boolean.TRUE.equals(IN_CHAIN_HACK.get())) return chain;
        if (!isCurrentProcessScoped()) return chain;
        if (!KeyProviderManager.isKeyboxAvailable()) return chain;

        IN_CHAIN_HACK.set(Boolean.TRUE);
        try {
            X509Certificate leaf = (X509Certificate) chain[0];
            if (leaf.getExtensionValue(KeyboxCertificateHacker.ATTESTATION_OID) == null) {
                return chain;
            }
            String publicKeyAlgorithm = leaf.getPublicKey().getAlgorithm();
            int leafAlgorithm;
            if ("EC".equalsIgnoreCase(publicKeyAlgorithm)) {
                leafAlgorithm = 3;
            } else if ("RSA".equalsIgnoreCase(publicKeyAlgorithm)) {
                leafAlgorithm = 1;
            } else {
                return chain;
            }

            IssuerMaterial issuer = loadIssuer(leafAlgorithm);
            X509Certificate keyboxIssuer = issuer.chain.get(0);
            X509Certificate primaryIssuer = loadPrimaryIssuerCert(leafAlgorithm, issuer);
            try {
                if (leaf.getIssuerX500Principal().equals(keyboxIssuer.getSubjectX500Principal())) {
                    leaf.verify(keyboxIssuer.getPublicKey());
                    if (KeyboxCertificateHacker.isUpToDate(leaf, primaryIssuer)) {
                        return chain;
                    }
                }
            } catch (Exception ignored) {
                // Not signed by the active keybox; re-sign below.
            }

            byte[] leafDer = KeyboxCertificateHacker.hackLeaf(
                    leaf, keyboxIssuer, issuer.privateKey, primaryIssuer);
            if (leafDer == null) return chain;
            X509Certificate hacked = (X509Certificate) CertificateFactory.getInstance("X.509")
                    .generateCertificate(new ByteArrayInputStream(leafDer));
            List<Certificate> result = new ArrayList<>(issuer.chain.size() + 1);
            result.add(hacked);
            result.addAll(issuer.chain);
            Log.i(TAG, "Hacked existing attestation chain with keybox certificate");
            return result.toArray(new Certificate[0]);
        } catch (Exception e) {
            Log.w(TAG, "Hardware certificate chain hack failed: " + describe(e));
            return chain;
        } finally {
            IN_CHAIN_HACK.remove();
        }
    }

    public static KeyMetadata onGenerateKey(
            IKeystoreSecurityLevel security,
            KeyDescriptor descriptor,
            KeyDescriptor attestationKey,
            KeyParameter[] params,
            int flags,
            byte[] entropy) throws RemoteException {
        if (Boolean.TRUE.equals(IN_HOOK.get())) return null;
        if (security == null || descriptor == null || params == null) return null;
        if (!isCurrentProcessScoped()) return null;
        if (!KeyProviderManager.isKeyboxAvailable()) return null;
        // Keep app-specified attestation keys and non-zero flags on the stock Keystore path.
        if (attestationKey != null || flags != 0) return null;

        List<KeyParameter> paramList = Arrays.asList(params);
        if (!PifRequestPolicy.allows(security, descriptor, paramList)) return null;

        IN_HOOK.set(Boolean.TRUE);
        try {
            int algorithm = PifSoftwareKey.algorithm(paramList);
            IssuerMaterial issuer;
            try {
                issuer = loadIssuer(algorithm);
            } catch (Exception e) {
                Log.w(TAG, "Keybox issuer unavailable before key generation: " + describe(e));
                return null;
            }

            KeyMetadata hwMetadata = null;
            Throwable hwFailure = null;
            try {
                // Strip challenge/ID/certificate request tags so Keystore2 does not
                // require RKPD and KeyMint does not reject unprovisioned IDs. The
                // resulting hardware key is re-signed with the keybox certificate
                // carrying the original challenge and spoofed identity below.
                KeyParameter[] hardwareParams = stripAttestationParams(paramList);
                hwMetadata = security.generateKey(descriptor, attestationKey, hardwareParams, flags, entropy);
            } catch (Throwable t) {
                hwFailure = t;
            }

            if (hwFailure == null && hwMetadata != null) {
                if (!PifRequestPolicy.allowsMetadata(hwMetadata)) {
                    return hwMetadata;
                }
                if (hwMetadata.certificate != null && hwMetadata.certificate.length > 0) {
                    try {
                        KeyMetadata attested = resignHardwareMetadata(hwMetadata, descriptor, paramList, issuer);
                        Log.i(TAG, "Attested hardware TEE key with keybox certificate");
                        return attested;
                    } catch (Exception e) {
                        Log.w(TAG, "Hardware certificate re-signing failed: " + describe(e));
                        hwFailure = e;
                    }
                }
            }

            if (hwFailure != null && !PifRequestPolicy.mayFallbackAfter(hwFailure)) {
                rethrow(hwFailure);
            }

            if (!PifRequestPolicy.allowsFallback(paramList)) {
                if (hwFailure != null) rethrow(hwFailure);
                return null;
            }

            if (hwFailure != null) {
                Log.i(TAG, "TEE key generation unavailable (" + describe(hwFailure)
                        + "); using software attestation fallback");
            }
            return generateAndImportSoftwareKey(security, descriptor, paramList);
        } catch (RemoteException | RuntimeException e) {
            throw e;
        } catch (Exception e) {
            Log.w(TAG, "Software attestation fallback failed: " + describe(e));
            return null;
        } finally {
            IN_HOOK.remove();
        }
    }

    private static KeyMetadata resignHardwareMetadata(
            KeyMetadata hwMetadata,
            KeyDescriptor descriptor,
            List<KeyParameter> paramList,
            IssuerMaterial issuer) throws Exception {
        X509Certificate hwLeaf = (X509Certificate) CertificateFactory.getInstance("X.509")
                .generateCertificate(new ByteArrayInputStream(hwMetadata.certificate));
        X509Certificate primaryIssuer = loadPrimaryIssuerCert(
                PifSoftwareKey.algorithm(paramList), issuer);
        if (PifCertificatePolicy.existingChain(hwMetadata.certificate, issuer.chain) != null
                && KeyboxCertificateHacker.isUpToDate(hwLeaf, primaryIssuer)) {
            return hwMetadata;
        }
        PublicKey publicKey = hwLeaf.getPublicKey();
        BigInteger serial = PifSoftwareKey.optionalSerial(paramList);
        if (serial == null) serial = hwLeaf.getSerialNumber();
        byte[] subject = PifSoftwareKey.subject(paramList);
        if (subject == null) subject = hwLeaf.getSubjectX500Principal().getEncoded();
        Date notBefore = PifSoftwareKey.optionalNotBefore(paramList);
        if (notBefore == null) notBefore = hwLeaf.getNotBefore();
        Date notAfter = PifSoftwareKey.optionalNotAfter(paramList);
        if (notAfter == null) notAfter = hwLeaf.getNotAfter();
        byte[] challenge = PifSoftwareKey.challenge(paramList);
        byte[][] root = PifAttestation.resolveBootRoot(hwMetadata.certificate, primaryIssuer);
        byte[] appId = PifApplicationId.current(Process.myUid());
        byte[] extDer = PifAttestation.build(
                paramList,
                Build.VERSION.SDK_INT,
                PifAttestation.securityPatch(),
                System.currentTimeMillis(),
                root[0],
                root[1],
                challenge,
                appId,
                PifAttestation.spoofedIdentity(),
                PifAttestation.firstApiLevel(),
                0);
        byte[] leafDer = X509CertBuilder.buildAttestedLeaf(
                publicKey,
                serial,
                subject,
                notBefore,
                notAfter,
                issuer.chain.get(0),
                issuer.privateKey,
                PifSoftwareKey.keyUsageMask(paramList),
                extDer);
        byte[] chainDer = PifSoftwareKey.encodeChain(issuer.chain);
        PifSoftwareKey.persistCertificates(hwMetadata, descriptor, leafDer, chainDer);
        return hwMetadata;
    }

    private static KeyMetadata generateAndImportSoftwareKey(
            IKeystoreSecurityLevel security,
            KeyDescriptor descriptor,
            List<KeyParameter> paramList) throws Exception {
        int algorithm = PifSoftwareKey.algorithm(paramList);
        int keySize = PifSoftwareKey.keySize(paramList);
        int ecCurve = PifSoftwareKey.ecCurve(paramList);
        IssuerMaterial issuer = loadIssuer(algorithm);
        X509Certificate primaryIssuer = loadPrimaryIssuerCert(algorithm, issuer);
        KeyPair pair = PifSoftwareKey.generateKeyPair(algorithm, keySize, ecCurve);
        BigInteger serial = PifSoftwareKey.serial(paramList);
        byte[] subject = PifSoftwareKey.subject(paramList);
        Date notBefore = PifSoftwareKey.optionalNotBefore(paramList);
        if (notBefore == null) notBefore = new Date();
        Date notAfter = PifSoftwareKey.optionalNotAfter(paramList);
        if (notAfter == null || !notAfter.after(notBefore)) {
            notAfter = issuer.chain.get(0).getNotAfter();
        }
        byte[] challenge = PifSoftwareKey.challenge(paramList);
        byte[][] root = PifAttestation.resolveBootRoot(null, primaryIssuer);
        byte[] appId = PifApplicationId.current(Process.myUid());
        byte[] extDer = PifAttestation.build(
                paramList,
                Build.VERSION.SDK_INT,
                PifAttestation.securityPatch(),
                System.currentTimeMillis(),
                root[0],
                root[1],
                challenge,
                appId,
                PifAttestation.spoofedIdentity(),
                PifAttestation.firstApiLevel(),
                0);
        byte[] leafDer = X509CertBuilder.buildAttestedLeaf(
                pair.getPublic(),
                serial,
                subject,
                notBefore,
                notAfter,
                issuer.chain.get(0),
                issuer.privateKey,
                PifSoftwareKey.keyUsageMask(paramList),
                extDer);
        byte[] chainDer = PifSoftwareKey.encodeChain(issuer.chain);
        return (KeyMetadata) PifSoftwareKey.importGenerated(
                security, descriptor, paramList, pair, leafDer, chainDer);
    }

    /**
     * Returns the primary (EC-preferred) issuer certificate so EC and RSA leaves
     * derive one consistent fallback verifiedBootKey / verifiedBootHash when
     * ro.boot.vbmeta.* and hardware RootOfTrust are unavailable.
     */
    private static X509Certificate loadPrimaryIssuerCert(int leafAlgorithm, IssuerMaterial issuer) {
        if (leafAlgorithm == 3) return issuer.chain.get(0);
        try {
            String[] ecChain = KeyProviderManager.getProvider().getEcCertificateChain();
            if (ecChain != null && ecChain.length > 0 && ecChain[0] != null) {
                return X509CertBuilder.parseCertificate(ecChain[0]);
            }
        } catch (Exception ignored) {
        }
        return issuer.chain.get(0);
    }

    private static IssuerMaterial loadIssuer(int leafAlgorithm) throws Exception {
        IKeyboxProvider provider = KeyProviderManager.getProvider();
        String privPem = leafAlgorithm == 3 ? provider.getEcPrivateKey() : provider.getRsaPrivateKey();
        String[] chainPem = leafAlgorithm == 3 ? provider.getEcCertificateChain() : provider.getRsaCertificateChain();
        if (privPem == null || chainPem == null || chainPem.length == 0) {
            throw new IllegalStateException("Keybox issuer material unavailable");
        }
        List<X509Certificate> chain = new ArrayList<>(chainPem.length);
        for (String pem : chainPem) chain.add(X509CertBuilder.parseCertificate(pem));
        PrivateKey key = X509CertBuilder.parsePrivateKey(privPem, chain.get(0));
        return new IssuerMaterial(key, chain);
    }

    private static void rethrow(Throwable failure) throws RemoteException {
        if (failure instanceof RemoteException) throw (RemoteException) failure;
        if (failure instanceof RuntimeException) throw (RuntimeException) failure;
        if (failure instanceof Error) throw (Error) failure;
        throw new RuntimeException(failure);
    }

    private static final class IssuerMaterial {
        final PrivateKey privateKey;
        final List<X509Certificate> chain;

        IssuerMaterial(PrivateKey privateKey, List<X509Certificate> chain) {
            this.privateKey = privateKey;
            this.chain = chain;
        }
    }
}
