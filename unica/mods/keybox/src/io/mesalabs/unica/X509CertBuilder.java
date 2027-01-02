/*
 * SPDX-License-Identifier: GPL-3.0-or-later
 */
package io.mesalabs.unica;

import java.io.ByteArrayInputStream;
import java.io.ByteArrayOutputStream;
import java.math.BigInteger;
import java.nio.charset.StandardCharsets;
import java.security.GeneralSecurityException;
import java.security.KeyFactory;
import java.security.MessageDigest;
import java.security.PrivateKey;
import java.security.PublicKey;
import java.security.Signature;
import java.security.cert.CertificateFactory;
import java.security.cert.X509Certificate;
import java.security.interfaces.ECPublicKey;
import java.security.spec.ECPrivateKeySpec;
import java.security.spec.InvalidKeySpecException;
import java.security.spec.PKCS8EncodedKeySpec;
import java.security.spec.RSAPrivateCrtKeySpec;
import java.text.SimpleDateFormat;
import java.util.ArrayList;
import java.util.Arrays;
import java.util.Base64;
import java.util.Calendar;
import java.util.Date;
import java.util.List;
import java.util.Locale;
import java.util.TimeZone;
import java.util.regex.Pattern;
import javax.security.auth.x500.X500Principal;

/**
 * Pure-Java RFC 5280 X.509 v3 certificate builder and keybox PEM parser.
 * Uses standard JCA APIs only (no internal BouncyCastle dependencies).
 * Emits extensions in KeyMint/PixelOS order: KeyUsage, Attestation, AuthorityKeyIdentifier.
 */
public final class X509CertBuilder {
    private static final Pattern EC_PARAMS_PEM = Pattern.compile(
            "-----BEGIN EC PARAMETERS-----[\\s\\S]*?-----END EC PARAMETERS-----");
    private static final String OID_SKI_STR = "2.5.29.14";
    // OID 2.5.29.15 (keyUsage)
    private static final byte[] OID_KEY_USAGE = new byte[]{0x06, 0x03, 0x55, 0x1d, 0x0f};
    // OID 2.5.29.35 (authorityKeyIdentifier)
    private static final byte[] OID_AKI = new byte[]{0x06, 0x03, 0x55, 0x1d, 0x23};
    // OID 1.3.6.1.4.1.11129.2.1.17 (Android Key Attestation)
    private static final byte[] OID_ATTESTATION = new byte[]{
            0x06, 0x0a, 0x2b, 0x06, 0x01, 0x04, 0x01, (byte) 0xd6, 0x79, 0x02, 0x01, 0x11};
    // OID 1.2.840.10045.4.3.{2,3,4} (ecdsa-with-SHA{256,384,512}) - RFC 5758: no NULL params
    private static final byte[] ALG_ID_ECDSA_SHA256 = PifAttestation.der(0x30, new byte[]{
            0x06, 0x08, 0x2a, (byte) 0x86, 0x48, (byte) 0xce, 0x3d, 0x04, 0x03, 0x02});
    private static final byte[] ALG_ID_ECDSA_SHA384 = PifAttestation.der(0x30, new byte[]{
            0x06, 0x08, 0x2a, (byte) 0x86, 0x48, (byte) 0xce, 0x3d, 0x04, 0x03, 0x03});
    private static final byte[] ALG_ID_ECDSA_SHA512 = PifAttestation.der(0x30, new byte[]{
            0x06, 0x08, 0x2a, (byte) 0x86, 0x48, (byte) 0xce, 0x3d, 0x04, 0x03, 0x04});
    // OID 1.2.840.113549.1.1.11 (sha256WithRSAEncryption) + NULL
    private static final byte[] ALG_ID_RSA_SHA256 = PifAttestation.der(0x30, new byte[]{
            0x06, 0x09, 0x2a, (byte) 0x86, 0x48, (byte) 0x86, (byte) 0xf7, 0x0d, 0x01, 0x01, 0x0b,
            0x05, 0x00});

    private X509CertBuilder() {}

    public static X509Certificate parseCertificate(String pem) throws Exception {
        byte[] der = decodePemOrBase64(pem);
        return (X509Certificate) CertificateFactory.getInstance("X.509")
                .generateCertificate(new ByteArrayInputStream(der));
    }

    public static PrivateKey parsePrivateKey(String pem, X509Certificate leafCert) throws Exception {
        String alg = leafCert.getPublicKey().getAlgorithm();
        byte[] der = decodePemOrBase64(pem);
        KeyFactory factory = KeyFactory.getInstance(alg);
        try {
            return factory.generatePrivate(new PKCS8EncodedKeySpec(der));
        } catch (InvalidKeySpecException pkcs8Failed) {
            factory = KeyFactory.getInstance(alg);
            DerReader outer = new DerReader(der);
            DerReader seq = new DerReader(outer.read(0x30));
            outer.end();
            BigInteger version = seq.integer();
            if ("RSA".equalsIgnoreCase(alg)) {
                if (!BigInteger.ZERO.equals(version)) throw new GeneralSecurityException("Unsupported RSA key version");
                RSAPrivateCrtKeySpec spec = new RSAPrivateCrtKeySpec(
                        seq.integer(), seq.integer(), seq.integer(), seq.integer(),
                        seq.integer(), seq.integer(), seq.integer(), seq.integer());
                seq.end();
                return factory.generatePrivate(spec);
            } else if ("EC".equalsIgnoreCase(alg) && leafCert.getPublicKey() instanceof ECPublicKey) {
                if (!BigInteger.ONE.equals(version)) throw new GeneralSecurityException("Unsupported EC key version");
                byte[] scalar = seq.read(0x04);
                ECPublicKey ecPub = (ECPublicKey) leafCert.getPublicKey();
                return factory.generatePrivate(new ECPrivateKeySpec(new BigInteger(1, scalar), ecPub.getParams()));
            }
            throw pkcs8Failed;
        }
    }

    public static byte[] decodePemOrBase64(String text) {
        String cleaned = text.contains("BEGIN EC PARAMETERS")
                ? EC_PARAMS_PEM.matcher(text).replaceAll("")
                : text;
        String body = cleaned
                .replaceAll("-----BEGIN [^-]+-----", "")
                .replaceAll("-----END [^-]+-----", "")
                .replaceAll("\\s+", "");
        return Base64.getDecoder().decode(body);
    }

    /**
     * Extracts the issuer's SubjectKeyIdentifier (2.5.29.14), or computes SHA-1 over the
     * issuer's SubjectPublicKeyInfo BIT STRING per RFC 5280 / PixelOS CertificateHacker.
     */
    static byte[] extractIssuerKeyIdentifier(X509Certificate issuerCert) {
        try {
            byte[] extValue = issuerCert.getExtensionValue(OID_SKI_STR);
            if (extValue != null && extValue.length > 0) {
                DerReader outer = new DerReader(extValue);
                byte[] inner = outer.read(0x04);
                outer.end();
                DerReader ski = new DerReader(inner);
                byte[] keyId = ski.read(0x04);
                ski.end();
                if (keyId.length > 0) return keyId;
            }
        } catch (Exception ignored) { }
        try {
            byte[] spki = issuerCert.getPublicKey().getEncoded();
            DerReader outer = new DerReader(spki);
            DerReader seq = new DerReader(outer.read(0x30));
            seq.read(0x30); // AlgorithmIdentifier
            byte[] bitString = seq.read(0x03);
            if (bitString.length > 1) {
                byte[] keyBits = Arrays.copyOfRange(bitString, 1, bitString.length);
                return MessageDigest.getInstance("SHA-1").digest(keyBits);
            }
        } catch (Exception ignored) { }
        return null;
    }

    public static byte[] buildAttestedLeaf(
            PublicKey leafPublicKey,
            BigInteger serial,
            byte[] subjectDer,
            Date notBefore,
            Date notAfter,
            X509Certificate issuerCert,
            PrivateKey issuerKey,
            int keyUsageMask,
            byte[] attestationExtensionDer) throws Exception {
        String sigAlgName = PifCertificatePolicy.signatureAlgorithm(issuerCert.getPublicKey(), issuerKey);
        byte[] algId;
        if ("SHA512withECDSA".equals(sigAlgName)) {
            algId = ALG_ID_ECDSA_SHA512;
        } else if ("SHA384withECDSA".equals(sigAlgName)) {
            algId = ALG_ID_ECDSA_SHA384;
        } else if ("SHA256withECDSA".equals(sigAlgName)) {
            algId = ALG_ID_ECDSA_SHA256;
        } else {
            algId = ALG_ID_RSA_SHA256;
        }

        byte[] version = PifAttestation.context(0, PifAttestation.integer(2)); // v3
        byte[] serialDer = PifAttestation.integer(serial.signum() > 0 ? serial : BigInteger.ONE);
        byte[] issuerDer = issuerCert.getSubjectX500Principal().getEncoded();
        byte[] validity = PifAttestation.der(0x30, PifAttestation.join(Arrays.asList(
                encodeTime(notBefore), encodeTime(notAfter))));
        byte[] subject = (subjectDer != null && subjectDer.length > 0)
                ? subjectDer
                : new X500Principal("CN=Android Keystore Key").getEncoded();
        byte[] spki = leafPublicKey.getEncoded();

        // Keep standard KeyMint/PixelOS extension order: KeyUsage, Attestation, AKI.
        List<byte[]> extensions = new ArrayList<>();
        if ((keyUsageMask & 0xff) != 0) {
            extensions.add(PifAttestation.der(0x30, PifAttestation.join(Arrays.asList(
                    OID_KEY_USAGE,
                    new byte[]{0x01, 0x01, (byte) 0xff}, // critical = TRUE
                    PifAttestation.der(0x04, encodeKeyUsageBitString(keyUsageMask))))));
        }
        if (attestationExtensionDer != null && attestationExtensionDer.length > 0) {
            extensions.add(PifAttestation.der(0x30, PifAttestation.join(Arrays.asList(
                    OID_ATTESTATION,
                    PifAttestation.der(0x04, attestationExtensionDer)))));
        }
        byte[] issuerKeyId = extractIssuerKeyIdentifier(issuerCert);
        if (issuerKeyId != null && issuerKeyId.length > 0) {
            // AuthorityKeyIdentifier ::= SEQUENCE { keyIdentifier [0] IMPLICIT OCTET STRING }
            byte[] akiSeq = PifAttestation.der(0x30, PifAttestation.der(0x80, issuerKeyId));
            extensions.add(PifAttestation.der(0x30, PifAttestation.join(Arrays.asList(
                    OID_AKI,
                    PifAttestation.der(0x04, akiSeq)))));
        }
        byte[] extensionsField = PifAttestation.context(3, PifAttestation.der(0x30, PifAttestation.join(extensions)));

        byte[] tbsCertificate = PifAttestation.der(0x30, PifAttestation.join(Arrays.asList(
                version, serialDer, algId, issuerDer, validity, subject, spki, extensionsField)));

        Signature signer = Signature.getInstance(sigAlgName);
        signer.initSign(issuerKey);
        signer.update(tbsCertificate);
        byte[] sigBytes = signer.sign();

        ByteArrayOutputStream bitStringContent = new ByteArrayOutputStream(sigBytes.length + 1);
        bitStringContent.write(0); // 0 unused bits
        bitStringContent.write(sigBytes);
        byte[] sigBitString = PifAttestation.der(0x03, bitStringContent.toByteArray());

        byte[] leafDer = PifAttestation.der(0x30, PifAttestation.join(Arrays.asList(
                tbsCertificate, algId, sigBitString)));

        // Self-verify signature with issuer public key (mirrors PixelOS CertificateHacker).
        X509Certificate parsed = (X509Certificate) CertificateFactory.getInstance("X.509")
                .generateCertificate(new ByteArrayInputStream(leafDer));
        parsed.verify(issuerCert.getPublicKey());
        return leafDer;
    }

    private static byte[] encodeTime(Date date) {
        Calendar cal = Calendar.getInstance(TimeZone.getTimeZone("UTC"), Locale.US);
        cal.setTime(date);
        int year = cal.get(Calendar.YEAR);
        if (year >= 1950 && year <= 2049) {
            SimpleDateFormat fmt = new SimpleDateFormat("yyMMddHHmmss'Z'", Locale.US);
            fmt.setTimeZone(TimeZone.getTimeZone("UTC"));
            return PifAttestation.der(0x17, fmt.format(date).getBytes(StandardCharsets.US_ASCII));
        }
        SimpleDateFormat fmt = new SimpleDateFormat("yyyyMMddHHmmss'Z'", Locale.US);
        fmt.setTimeZone(TimeZone.getTimeZone("UTC"));
        return PifAttestation.der(0x18, fmt.format(date).getBytes(StandardCharsets.US_ASCII));
    }

    private static byte[] encodeKeyUsageBitString(int mask) {
        int value = mask & 0xff;
        if (value == 0) value = 0x80; // digitalSignature
        int unused = Integer.numberOfTrailingZeros(value);
        return PifAttestation.der(0x03, new byte[]{(byte) unused, (byte) value});
    }

    private static final class DerReader {
        private final byte[] data;
        private int pos;

        DerReader(byte[] data) {
            this.data = data;
        }

        void end() throws GeneralSecurityException {
            if (pos != data.length) throw new GeneralSecurityException("Trailing DER bytes");
        }

        byte[] read(int tag) throws GeneralSecurityException {
            if (pos >= data.length || (data[pos] & 0xff) != tag) {
                throw new GeneralSecurityException("Unexpected DER tag");
            }
            pos++;
            if (pos >= data.length) throw new GeneralSecurityException("Truncated DER length");
            int len = data[pos++] & 0xff;
            if (len >= 0x80) {
                int count = len & 0x7f;
                if (count == 0 || count > 3 || count > data.length - pos || data[pos] == 0) {
                    throw new GeneralSecurityException("Invalid DER length");
                }
                len = 0;
                for (int i = 0; i < count; i++) len = (len << 8) | (data[pos++] & 0xff);
                if (len < 128) throw new GeneralSecurityException("Non-minimal DER length");
            }
            if (len > data.length - pos) throw new GeneralSecurityException("Truncated DER body");
            byte[] out = Arrays.copyOfRange(data, pos, pos + len);
            pos += len;
            return out;
        }

        BigInteger integer() throws GeneralSecurityException {
            byte[] bytes = read(0x02);
            if (bytes.length == 0) throw new GeneralSecurityException("Empty DER integer");
            return new BigInteger(bytes);
        }
    }
}
