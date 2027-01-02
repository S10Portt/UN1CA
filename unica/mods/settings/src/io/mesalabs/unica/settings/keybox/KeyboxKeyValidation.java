/*
 * SPDX-License-Identifier: Apache-2.0
 */
package io.mesalabs.unica.settings.keybox;

import java.math.BigInteger;
import java.security.GeneralSecurityException;
import java.security.KeyFactory;
import java.security.PrivateKey;
import java.security.PublicKey;
import java.security.SecureRandom;
import java.security.Signature;
import java.security.cert.X509Certificate;
import java.security.interfaces.ECPublicKey;
import java.security.spec.ECPrivateKeySpec;
import java.security.spec.InvalidKeySpecException;
import java.security.spec.PKCS8EncodedKeySpec;
import java.security.spec.RSAPrivateCrtKeySpec;
import java.util.Arrays;
import java.util.List;

/** Local keybox cryptographic validation. Never logs key material. */
final class KeyboxKeyValidation {
    private KeyboxKeyValidation() {}

    static byte[] validate(String algorithm, byte[] der, List<X509Certificate> chain) throws Exception {
        String name = "rsa".equals(algorithm) ? "RSA" : "EC";
        PublicKey publicKey = chain.get(0).getPublicKey();
        if (!name.equals(publicKey.getAlgorithm())) throw new GeneralSecurityException();

        Reader envelope = new Reader(der);
        envelope.read(0x30);
        envelope.end();

        KeyFactory factory = KeyFactory.getInstance(name);
        PrivateKey key;
        try {
            key = factory.generatePrivate(new PKCS8EncodedKeySpec(der));
        } catch (InvalidKeySpecException pkcs8) {
            factory = KeyFactory.getInstance(name);
            Reader outer = new Reader(der);
            Reader seq = new Reader(outer.read(0x30));
            outer.end();
            BigInteger version = seq.integer();
            if ("RSA".equals(name)) {
                if (!BigInteger.ZERO.equals(version)) throw new GeneralSecurityException();
                key = factory.generatePrivate(new RSAPrivateCrtKeySpec(
                        seq.integer(), seq.integer(), seq.integer(), seq.integer(),
                        seq.integer(), seq.integer(), seq.integer(), seq.integer()));
                seq.end();
            } else {
                if (!BigInteger.ONE.equals(version) || !(publicKey instanceof ECPublicKey)) {
                    throw new GeneralSecurityException();
                }
                byte[] scalar = seq.read(4);
                ECPublicKey ec = (ECPublicKey) publicKey;
                BigInteger value = new BigInteger(1, scalar);
                int width = (ec.getParams().getOrder().bitLength() + 7) / 8;
                if (scalar.length == 0
                        || scalar.length > width + 1
                        || (scalar.length == width + 1 && scalar[0] != 0)
                        || value.signum() == 0
                        || value.compareTo(ec.getParams().getOrder()) >= 0) {
                    throw new GeneralSecurityException();
                }
                if (seq.has(0xa0)) {
                    Reader explicit = new Reader(seq.read(0xa0));
                    byte[] curve = explicit.read(6);
                    explicit.end();
                    Reader spkiOuter = new Reader(publicKey.getEncoded());
                    Reader spki = new Reader(spkiOuter.read(0x30));
                    spkiOuter.end();
                    Reader algorithmId = new Reader(spki.read(0x30));
                    algorithmId.read(6);
                    byte[] expected = algorithmId.read(6);
                    algorithmId.end();
                    if (!Arrays.equals(curve, expected)) throw new GeneralSecurityException();
                }
                if (seq.has(0xa1)) {
                    Reader explicit = new Reader(seq.read(0xa1));
                    byte[] point = explicit.read(3);
                    explicit.end();
                    verifyPoint(point, ec);
                }
                seq.end();
                key = factory.generatePrivate(new ECPrivateKeySpec(value, ec.getParams()));
            }
        }

        byte[] challenge = new byte[32];
        new SecureRandom().nextBytes(challenge);
        String sigAlg = "SHA256withRSA";
        if (!"RSA".equals(name)) {
            int bits = publicKey instanceof ECPublicKey
                    ? ((ECPublicKey) publicKey).getParams().getCurve().getField().getFieldSize()
                    : 256;
            sigAlg = bits > 384 ? "SHA512withECDSA"
                    : bits > 256 ? "SHA384withECDSA" : "SHA256withECDSA";
        }
        Signature signer = Signature.getInstance(sigAlg);
        signer.initSign(key);
        signer.update(challenge);
        byte[] proof = signer.sign();
        signer.initVerify(publicKey);
        signer.update(challenge);
        if (!signer.verify(proof)) throw new GeneralSecurityException();

        for (X509Certificate cert : chain) {
            cert.checkValidity();
        }
        for (int i = 0; i + 1 < chain.size(); i++) {
            if (!chain.get(i).getIssuerX500Principal().equals(chain.get(i + 1).getSubjectX500Principal())) {
                throw new GeneralSecurityException();
            }
            chain.get(i).verify(chain.get(i + 1).getPublicKey());
        }
        return key.getEncoded();
    }

    private static void verifyPoint(byte[] bits, ECPublicKey key) throws GeneralSecurityException {
        int width = (key.getParams().getCurve().getField().getFieldSize() + 7) / 8;
        if (bits.length < 2 || bits[0] != 0) throw new GeneralSecurityException();
        int type = bits[1] & 255;
        if (type == 4 && bits.length == 2 + 2 * width) {
            if (!new BigInteger(1, Arrays.copyOfRange(bits, 2, 2 + width)).equals(key.getW().getAffineX())
                    || !new BigInteger(1, Arrays.copyOfRange(bits, 2 + width, bits.length))
                            .equals(key.getW().getAffineY())) {
                throw new GeneralSecurityException();
            }
        } else if ((type == 2 || type == 3) && bits.length == 2 + width) {
            if (!new BigInteger(1, Arrays.copyOfRange(bits, 2, bits.length)).equals(key.getW().getAffineX())
                    || (type & 1) != (key.getW().getAffineY().testBit(0) ? 1 : 0)) {
                throw new GeneralSecurityException();
            }
        } else {
            throw new GeneralSecurityException();
        }
    }

    private static final class Reader {
        final byte[] data;
        int pos;

        Reader(byte[] value) {
            data = value;
        }

        boolean has(int tag) {
            return pos < data.length && (data[pos] & 255) == tag;
        }

        void end() throws GeneralSecurityException {
            if (pos != data.length) throw new GeneralSecurityException();
        }

        byte[] read(int tag) throws GeneralSecurityException {
            if (!has(tag)) throw new GeneralSecurityException();
            pos++;
            if (pos == data.length) throw new GeneralSecurityException();
            int n = data[pos++] & 255;
            if (n >= 128) {
                int count = n & 127;
                if (count == 0 || count > 3 || count > data.length - pos || data[pos] == 0) {
                    throw new GeneralSecurityException();
                }
                n = 0;
                for (int i = 0; i < count; i++) n = (n << 8) | (data[pos++] & 255);
                if (n < 128) throw new GeneralSecurityException();
            }
            if (n > data.length - pos) throw new GeneralSecurityException();
            byte[] out = Arrays.copyOfRange(data, pos, pos + n);
            pos += n;
            return out;
        }

        BigInteger integer() throws GeneralSecurityException {
            byte[] b = read(2);
            if (b.length == 0 || (b.length > 1 && b[0] == 0 && (b[1] & 128) == 0)) {
                throw new GeneralSecurityException();
            }
            BigInteger v = new BigInteger(b);
            if (v.signum() < 0) throw new GeneralSecurityException();
            return v;
        }
    }
}
