/*
 * SPDX-License-Identifier: GPL-3.0-or-later
 */
package io.mesalabs.unica;

import java.io.ByteArrayInputStream;
import java.security.PrivateKey;
import java.security.PublicKey;
import java.security.cert.Certificate;
import java.security.cert.CertificateFactory;
import java.security.cert.X509Certificate;
import java.security.interfaces.ECKey;
import java.util.List;

/** Return an already-issued chain only after verifying its active issuer signature. */
public final class PifCertificatePolicy {
    private PifCertificatePolicy() {}

    public static String signatureAlgorithm(PrivateKey key) {
        return signatureAlgorithm(null, key);
    }

    public static String signatureAlgorithm(PublicKey publicKey, PrivateKey privateKey) {
        if (privateKey == null) throw new IllegalArgumentException("Issuer key unavailable");
        if ("EC".equalsIgnoreCase(privateKey.getAlgorithm())) {
            int bits = ecFieldBits(publicKey);
            if (bits <= 0) bits = ecFieldBits(privateKey);
            if (bits > 384) return "SHA512withECDSA";
            if (bits > 256) return "SHA384withECDSA";
            return "SHA256withECDSA";
        }
        if ("RSA".equalsIgnoreCase(privateKey.getAlgorithm())) return "SHA256withRSA";
        throw new IllegalArgumentException("Unsupported issuer key algorithm");
    }

    private static int ecFieldBits(Object key) {
        if (key instanceof ECKey) {
            try {
                return ((ECKey) key).getParams().getCurve().getField().getFieldSize();
            } catch (RuntimeException ignored) {
            }
        }
        return 0;
    }

    public static Certificate[] existingChain(byte[] encoded, List<? extends Certificate> issuers) {
        if (encoded == null || issuers == null || issuers.isEmpty()) return null;
        try {
            X509Certificate leaf = (X509Certificate) CertificateFactory.getInstance("X.509")
                    .generateCertificate(new ByteArrayInputStream(encoded));
            if (leaf.getExtensionValue("1.3.6.1.4.1.11129.2.1.17") == null) return null;
            Object first = issuers.get(0);
            if (!(first instanceof X509Certificate)) return null;
            X509Certificate issuer = (X509Certificate) first;
            if (!leaf.getIssuerX500Principal().equals(issuer.getSubjectX500Principal())) return null;
            leaf.verify(issuer.getPublicKey());
            Certificate[] chain = new Certificate[issuers.size() + 1];
            chain[0] = leaf;
            for (int i = 0; i < issuers.size(); i++) {
                if (!(issuers.get(i) instanceof X509Certificate)) return null;
                chain[i + 1] = issuers.get(i);
            }
            return chain;
        } catch (Exception e) {
            return null;
        }
    }
}
