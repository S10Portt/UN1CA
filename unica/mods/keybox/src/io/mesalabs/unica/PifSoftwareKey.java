/*
 * SPDX-License-Identifier: GPL-3.0-or-later
 */
package io.mesalabs.unica;

import java.io.ByteArrayOutputStream;
import java.lang.reflect.Array;
import java.math.BigInteger;
import java.security.KeyPair;
import java.security.KeyPairGenerator;
import java.security.ProviderException;
import java.security.SecureRandom;
import java.security.cert.Certificate;
import java.security.spec.ECGenParameterSpec;
import java.security.spec.RSAKeyGenParameterSpec;
import java.util.ArrayList;
import java.util.Arrays;
import java.util.Collection;
import java.util.Date;
import java.util.List;

/** Software key generation and real Keystore2 import/certificate persistence. */
public final class PifSoftwareKey {
    private static final String KM = "android.hardware.security.keymint.";
    private static final String KS = "android.system.keystore2.";
    private static final SecureRandom SERIAL_RANDOM = new SecureRandom();

    private PifSoftwareKey() {}

    public static Object value(Collection<?> parameters, int tag, String getter)
            throws ReflectiveOperationException {
        if (parameters == null) return null;
        for (Object p : parameters) {
            if (p.getClass().getField("tag").getInt(p) == tag) {
                Object v = p.getClass().getField("value").get(p);
                return v.getClass().getMethod(getter).invoke(v);
            }
        }
        return null;
    }

    public static BigInteger optionalSerial(Collection<?> parameters) throws ReflectiveOperationException {
        byte[] bytes = (byte[]) value(parameters, 0x800003ee, "getBlob");
        if (bytes != null && bytes.length > 0) return new BigInteger(1, bytes);
        return null;
    }

    public static BigInteger serial(Collection<?> parameters) throws ReflectiveOperationException {
        BigInteger explicit = optionalSerial(parameters);
        if (explicit != null) return explicit;
        // Random 63-bit odd serial per leaf certificate (matches Evo 37d0a4d59921).
        return new BigInteger(63, SERIAL_RANDOM).setBit(0);
    }

    public static Date optionalNotBefore(Collection<?> parameters) throws ReflectiveOperationException {
        Long t = (Long) value(parameters, 0x600003f0, "getDateTime");
        return t == null ? null : new Date(t);
    }

    public static Date notBefore(Collection<?> parameters) throws ReflectiveOperationException {
        Date explicit = optionalNotBefore(parameters);
        return explicit != null ? explicit : new Date(0L);
    }

    public static Date optionalNotAfter(Collection<?> parameters) throws ReflectiveOperationException {
        Long t = (Long) value(parameters, 0x600003f1, "getDateTime");
        return t == null ? null : new Date(t);
    }

    public static Date notAfter(Collection<?> parameters) throws ReflectiveOperationException {
        Date explicit = optionalNotAfter(parameters);
        return explicit != null ? explicit : new Date(2461449600000L);
    }

    /** Purpose -> X.509 KeyUsage bitmask matching KeyMint / PixelOS CertificateGenerator. */
    public static int keyUsageMask(Collection<?> parameters) {
        int bits = 0;
        if (parameters != null) {
            try {
                for (Object p : parameters) {
                    if (p.getClass().getField("tag").getInt(p) == 0x20000001) {
                        Object v = p.getClass().getField("value").get(p);
                        int purpose = (Integer) v.getClass().getMethod("getKeyPurpose").invoke(v);
                        switch (purpose) {
                            case 2: bits |= 0x80; break; // SIGN -> digitalSignature
                            case 1: bits |= 0x10; break; // DECRYPT -> dataEncipherment
                            case 5: bits |= 0x20; break; // WRAP_KEY -> keyEncipherment
                            case 6: bits |= 0x08; break; // AGREE_KEY -> keyAgreement
                            case 7: bits |= 0x04; break; // ATTEST_KEY -> keyCertSign
                            default: break;
                        }
                    }
                }
            } catch (ReflectiveOperationException | RuntimeException ignored) { }
        }
        return bits != 0 ? bits : 0x80;
    }

    public static byte[] subject(Collection<?> parameters) throws ReflectiveOperationException {
        return (byte[]) value(parameters, 0x900003ef, "getBlob");
    }

    public static byte[] challenge(Collection<?> parameters) throws ReflectiveOperationException {
        return (byte[]) value(parameters, 0x900002c4, "getBlob");
    }

    public static int algorithm(Collection<?> parameters) throws ReflectiveOperationException {
        Integer alg = (Integer) value(parameters, 0x10000002, "getAlgorithm");
        return alg == null ? -1 : alg;
    }

    public static int keySize(Collection<?> parameters) throws ReflectiveOperationException {
        Integer size = (Integer) value(parameters, 0x30000003, "getInteger");
        return size == null ? -1 : size;
    }

    public static int ecCurve(Collection<?> parameters) throws ReflectiveOperationException {
        Integer curve = (Integer) value(parameters, 0x1000000a, "getEcCurve");
        return curve == null ? -1 : curve;
    }

    public static long rsaPublicExponent(Collection<?> parameters) throws ReflectiveOperationException {
        Long exp = (Long) value(parameters, 0x500000c8, "getLongInteger");
        return exp == null ? 65537L : exp;
    }

    public static KeyPair generateKeyPair(int algorithm, int keySize) throws Exception {
        return generateKeyPair(algorithm, keySize, -1);
    }

    public static KeyPair generateKeyPair(int algorithm, int keySize, int ecCurve) throws Exception {
        if (algorithm == 3) {
            String curve = (ecCurve == 2 || keySize == 384) ? "secp384r1" : "secp256r1";
            KeyPairGenerator kpg = KeyPairGenerator.getInstance("EC");
            kpg.initialize(new ECGenParameterSpec(curve));
            return kpg.generateKeyPair();
        }
        if (algorithm == 1) {
            int bits = (keySize == 2048 || keySize == 3072 || keySize == 4096) ? keySize : 2048;
            KeyPairGenerator kpg = KeyPairGenerator.getInstance("RSA");
            kpg.initialize(new RSAKeyGenParameterSpec(bits, RSAKeyGenParameterSpec.F4));
            return kpg.generateKeyPair();
        }
        throw new IllegalArgumentException("Unsupported software key algorithm: " + algorithm);
    }

    public static boolean generationOnly(int tag) {
        return tag == 0x700000ca // INCLUDE_UNIQUE_ID
                || tag == 0x900002c4 // ATTESTATION_CHALLENGE
                || tag == 0x900002c5 // ATTESTATION_APPLICATION_ID
                || tag == 0x30000003 // KEY_SIZE
                || tag == 0x1000000a // EC_CURVE
                || tag == 0x500000c8 // RSA_PUBLIC_EXPONENT
                || tag == 0x10000130 // SECURITY_LEVEL
                || tag == 0x800003ee // CERTIFICATE_SERIAL
                || tag == 0x900003ef // CERTIFICATE_SUBJECT
                || tag == 0x600003f0 // CERTIFICATE_NOT_BEFORE
                || tag == 0x600003f1 // CERTIFICATE_NOT_AFTER
                || tag == 0x900002c6 // ATTESTATION_ID_BRAND
                || tag == 0x900002c7 // ATTESTATION_ID_DEVICE
                || tag == 0x900002c8 // ATTESTATION_ID_PRODUCT
                || tag == 0x900002cc // ATTESTATION_ID_MANUFACTURER
                || tag == 0x900002cd // ATTESTATION_ID_MODEL
                || tag == 0x900002c9 // ATTESTATION_ID_SERIAL
                || tag == 0x900002ca // ATTESTATION_ID_IMEI
                || tag == 0x900002cb // ATTESTATION_ID_MEID
                || tag == 0x900002d3 // ATTESTATION_ID_SECOND_IMEI
                || tag == 0x700002d0 // DEVICE_UNIQUE_ATTESTATION
                || tag == 0x700003ec; // RESET_SINCE_ID_ROTATION
    }

    public static Object buildImportArguments(Collection<?> parameters, int algorithm) throws Exception {
        List<Object> args = new ArrayList<>();
        Class<?> parameterClass = Class.forName(KM + "KeyParameter");
        for (Object p : parameters) {
            if (!generationOnly(parameterClass.getField("tag").getInt(p))) {
                args.add(p);
            }
        }
        Object extra = parameterClass.getConstructor().newInstance();
        extra.getClass().getField("tag").setInt(extra, algorithm == 3 ? 0x1000000a : 0x500000c8);
        Class<?> union = Class.forName(KM + "KeyParameterValue");
        if (algorithm == 3) {
            int curve = ecCurve(parameters);
            if (curve < 0) curve = keySize(parameters) == 384 ? 2 : 1;
            extra.getClass().getField("value").set(extra,
                    union.getMethod("ecCurve", int.class).invoke(null, curve));
        } else {
            long exp = rsaPublicExponent(parameters);
            extra.getClass().getField("value").set(extra,
                    union.getMethod("longInteger", long.class).invoke(null, exp));
        }
        args.add(extra);
        Object array = Array.newInstance(parameterClass, args.size());
        for (int i = 0; i < args.size(); i++) Array.set(array, i, args.get(i));
        return array;
    }

    public static byte[] encodeChain(List<? extends Certificate> certificates) throws Exception {
        ByteArrayOutputStream rest = new ByteArrayOutputStream();
        for (Certificate cert : certificates) {
            rest.write(cert.getEncoded());
        }
        return rest.toByteArray();
    }

    public static Object importGenerated(
            Object security,
            Object descriptor,
            Collection<?> parameters,
            KeyPair pair,
            byte[] leafDer,
            byte[] chainDer) throws Exception {
        byte[] encoded = null;
        try {
            if (pair == null || leafDer == null || leafDer.length == 0) {
                throw new ProviderException("Generated key material missing");
            }
            int algorithm = "EC".equalsIgnoreCase(pair.getPrivate().getAlgorithm()) ? 3 : 1;
            Object importArgs = buildImportArguments(parameters, algorithm);
            Class<?> kd = Class.forName(KS + "KeyDescriptor");
            encoded = pair.getPrivate().getEncoded();
            if (encoded == null) throw new ProviderException("Key cannot be imported");
            Object metadata = Class.forName(KS + "IKeystoreSecurityLevel")
                    .getMethod("importKey", kd, kd, importArgs.getClass(), int.class, byte[].class)
                    .invoke(security, descriptor, null, importArgs, 0, encoded);
            if (metadata == null) throw new ProviderException("Keystore import returned no metadata");
            persistCertificates(metadata, descriptor, leafDer, chainDer);
            return metadata;
        } finally {
            if (encoded != null) Arrays.fill(encoded, (byte) 0);
        }
    }

    public static void persistCertificates(
            Object metadata,
            Object fallbackDescriptor,
            byte[] leafDer,
            byte[] chainDer) throws Exception {
        Class<?> kd = Class.forName(KS + "KeyDescriptor");
        Object key = metadata.getClass().getField("key").get(metadata);
        Class<?> ks2 = Class.forName("android.security.KeyStore2");
        Object store = ks2.getMethod("getInstance").invoke(null);
        ks2.getMethod("updateSubcomponents", kd, byte[].class, byte[].class)
                .invoke(store, key == null ? fallbackDescriptor : key, leafDer, chainDer);
        metadata.getClass().getField("certificate").set(metadata, leafDer);
        metadata.getClass().getField("certificateChain").set(metadata, chainDer);
    }
}
