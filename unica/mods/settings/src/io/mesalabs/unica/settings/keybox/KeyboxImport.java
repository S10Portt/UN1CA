/*
 * SPDX-License-Identifier: Apache-2.0
 */
package io.mesalabs.unica.settings.keybox;

import java.io.ByteArrayInputStream;
import java.io.StringReader;
import java.nio.charset.StandardCharsets;
import java.security.cert.Certificate;
import java.security.cert.CertificateFactory;
import java.security.cert.X509Certificate;
import java.util.ArrayDeque;
import java.util.ArrayList;
import java.util.Base64;
import java.util.Deque;
import java.util.HashSet;
import java.util.List;
import java.util.Locale;
import java.util.Set;
import java.util.regex.Pattern;
import org.xmlpull.v1.XmlPullParser;
import org.xmlpull.v1.XmlPullParserFactory;

/**
 * Offline, canonical keybox XML normalizer and validator.
 * Supports both dual-algorithm (EC+RSA) and single-algorithm (RKP EC-only / RSA-only) keyboxes.
 */
public final class KeyboxImport {
    public static final int LIMIT = 128 * 1024;
    private static final Pattern XML_COMMENT = Pattern.compile("<!--.*?-->", Pattern.DOTALL);
    private static final Pattern EC_PARAMS_PEM = Pattern.compile(
            "-----BEGIN EC PARAMETERS-----[\\s\\S]*?-----END EC PARAMETERS-----");

    public static final class Invalid extends Exception {
        public final String code;

        Invalid(String code, String message) {
            super(message);
            this.code = code;
        }
    }

    private KeyboxImport() {}

    public static String decode(byte[] b) {
        String s;
        if (b.length >= 2 && b[0] == (byte) 0xff && b[1] == (byte) 0xfe) {
            s = new String(b, 2, b.length - 2, StandardCharsets.UTF_16LE);
        } else if (b.length >= 2 && b[0] == (byte) 0xfe && b[1] == (byte) 0xff) {
            s = new String(b, 2, b.length - 2, StandardCharsets.UTF_16BE);
        } else {
            s = new String(b, StandardCharsets.UTF_8);
            if (s.startsWith("\ufeff")) s = s.substring(1);
        }
        String trimmed = s.trim();
        // Match PixelOS TrickyStoreService.decodeKeybox(): accept Base64-encoded XML.
        if (!trimmed.isEmpty()
                && !trimmed.contains("<AndroidAttestation")
                && !trimmed.toUpperCase(Locale.ROOT).contains("<!DOCTYPE")
                && !trimmed.toUpperCase(Locale.ROOT).contains("<!ENTITY")) {
            try {
                byte[] decoded = Base64.getDecoder().decode(trimmed.replaceAll("\\s", ""));
                if (decoded.length <= LIMIT) {
                    String asXml = new String(decoded, StandardCharsets.UTF_8);
                    if (asXml.startsWith("\ufeff")) asXml = asXml.substring(1);
                    if (asXml.contains("<AndroidAttestation")) return asXml;
                }
            } catch (IllegalArgumentException ignored) {
            }
        }
        return s;
    }

    public static String normalize(String raw, boolean allowSingleAlgorithm) throws Exception {
        if (raw == null || raw.getBytes(StandardCharsets.UTF_8).length > LIMIT) {
            throw new Invalid("K01", "Keybox exceeds 128 KiB limit");
        }
        String upper = raw.toUpperCase(Locale.ROOT);
        if (upper.contains("<!DOCTYPE") || upper.contains("<!ENTITY")) {
            throw new Invalid("K02", "External XML declarations are disallowed");
        }
        // Strip XML comments (matching PixelOS KeyBoxManager.sanitizeXml) and isolate
        // the <AndroidAttestation>...</AndroidAttestation> envelope so outer watermark
        // text or whitespace does not cause KXmlParser depth-0 failures.
        String cleaned = XML_COMMENT.matcher(raw).replaceAll("");
        int rootStart = findRootStart(cleaned, 0);
        int rootEnd = cleaned.lastIndexOf("</AndroidAttestation>");
        if (rootStart < 0 || rootEnd < rootStart) {
            throw new Invalid("K04", "Not an AndroidAttestation XML");
        }
        if (findRootStart(cleaned, rootStart + 1) >= 0) {
            throw new Invalid("K04", "Duplicate AndroidAttestation root");
        }
        String envelope = cleaned.substring(rootStart, rootEnd + "</AndroidAttestation>".length());
        try {
            XmlPullParserFactory factory = XmlPullParserFactory.newInstance();
            factory.setNamespaceAware(true);
            XmlPullParser p = factory.newPullParser();
            p.setInput(new StringReader(envelope));

            int boxes = 0;
            int declared = -1;
            boolean sawKeyboxTag = false;
            String algorithm = null;
            String privateKey = null;
            List<String> certs = new ArrayList<>();
            Set<String> seen = new HashSet<>();
            Deque<String> parents = new ArrayDeque<>();
            boolean rootSeen = false;
            boolean chainSeen = false;
            int declaredCerts = -1;
            StringBuilder out = new StringBuilder(
                    "<AndroidAttestation><NumberOfKeyboxes>1</NumberOfKeyboxes><Keybox DeviceID=\"local\">");

            for (int e = p.getEventType(); e != XmlPullParser.END_DOCUMENT; e = p.next()) {
                if (p.getDepth() > 12) throw new Invalid("K03", "XML nesting too deep");
                if (e == XmlPullParser.TEXT) {
                    // Ignore stray watermark/comment text outside leaf elements
                    // (matching PixelOS KeyBoxManager / TrickyStore).
                    continue;
                }
                if (e == XmlPullParser.START_TAG) {
                    String name = p.getName();
                    String parent = parents.peek();
                    if (p.getNamespace() != null && !p.getNamespace().isEmpty()) {
                        throw new Invalid("K17", "XML namespaces are unsupported");
                    }
                    if (parent == null) {
                        if (rootSeen || !"AndroidAttestation".equals(name)) {
                            throw new Invalid("K04", "Not an AndroidAttestation XML");
                        }
                        rootSeen = true;
                    } else if (!validParent(name, parent)) {
                        throw new Invalid("K17", "Invalid XML element nesting");
                    }
                    parents.push(name);
                    if ("NumberOfKeyboxes".equals(name)) {
                        if (declared != -1 || boxes != 0) {
                            throw new Invalid("K17", "Duplicate or misplaced NumberOfKeyboxes");
                        }
                        // Advisory like PixelOS KeyBoxManager: generators disagree on whether
                        // this counts <Keybox> or <Key> elements. Reject only <=0 or multiple <Keybox> tags.
                        declared = Integer.parseInt(p.nextText().trim());
                        if (declared < 1) throw new Invalid("K13", "Single keybox required");
                        parents.pop();
                    }
                    if ("Keybox".equals(name)) {
                        if (!sawKeyboxTag && boxes > 0) {
                            throw new Invalid("K06", "Mixed implicit and explicit Keybox");
                        }
                        sawKeyboxTag = true;
                        if (++boxes > 1) throw new Invalid("K05", "Multiple keyboxes are unsupported");
                    }
                    if ("Key".equals(name)) {
                        if ("AndroidAttestation".equals(parent)) {
                            if (sawKeyboxTag) throw new Invalid("K06", "Invalid Key position");
                            if (boxes == 0) boxes = 1;
                        }
                        if (boxes != 1 || algorithm != null) throw new Invalid("K06", "Invalid Key position");
                        String a = p.getAttributeValue(null, "algorithm");
                        a = a == null ? "" : a.trim().toLowerCase(Locale.ROOT);
                        algorithm = "ec".equals(a) ? "ecdsa" : a;
                        if (!"rsa".equals(algorithm) && !"ecdsa".equals(algorithm)) {
                            throw new Invalid("K07", "Only RSA and ECDSA are supported");
                        }
                        if (!seen.add(algorithm)) throw new Invalid("K08", "Duplicate algorithm");
                        privateKey = null;
                        certs.clear();
                        chainSeen = false;
                        declaredCerts = -1;
                    }
                    if ("PrivateKey".equals(name)) {
                        if (algorithm == null || privateKey != null || chainSeen) {
                            throw new Invalid("K09", "Invalid PrivateKey position or count");
                        }
                        String value = p.nextText().trim();
                        if (value.contains("ENCRYPTED")) {
                            throw new Invalid("K10", "Encrypted private keys are unsupported");
                        }
                        String label = value.contains("BEGIN RSA PRIVATE KEY")
                                ? "RSA PRIVATE KEY"
                                : value.contains("BEGIN EC PRIVATE KEY")
                                        ? "EC PRIVATE KEY"
                                        : "PRIVATE KEY";
                        privateKey = pem(label, der(value, label));
                        parents.pop();
                    }
                    if ("CertificateChain".equals(name)) {
                        if (chainSeen || privateKey == null) {
                            throw new Invalid("K17", "Invalid CertificateChain position");
                        }
                        chainSeen = true;
                    }
                    if ("NumberOfCertificates".equals(name)) {
                        if (declaredCerts != -1 || !certs.isEmpty()) {
                            throw new Invalid("K17", "Duplicate or misplaced NumberOfCertificates");
                        }
                        declaredCerts = Integer.parseInt(p.nextText().trim());
                        parents.pop();
                        if (declaredCerts < 1 || declaredCerts > 9) {
                            throw new Invalid("K12", "1 to 9 certificates required");
                        }
                    }
                    if ("Certificate".equals(name)) {
                        if (algorithm == null) throw new Invalid("K11", "Certificate outside Key");
                        byte[] bytes = der(p.nextText(), "CERTIFICATE");
                        parents.pop();
                        ByteArrayInputStream input = new ByteArrayInputStream(bytes);
                        Certificate cert = CertificateFactory.getInstance("X.509").generateCertificate(input);
                        if (input.available() != 0) throw new Invalid("K15", "Trailing bytes after certificate");
                        certs.add(pem("CERTIFICATE", cert.getEncoded()));
                        if (certs.size() > 9) throw new Invalid("K12", "1 to 9 certificates required");
                    }
                }
                if (e == XmlPullParser.END_TAG && "Key".equals(p.getName())) {
                    if (privateKey == null || certs.isEmpty() || certs.size() > 9) {
                        throw new Invalid("K12", "Each key needs a private key and 1-9 certificates");
                    }
                    try {
                        List<X509Certificate> chain = new ArrayList<>();
                        CertificateFactory cf = CertificateFactory.getInstance("X.509");
                        for (String c : certs) {
                            chain.add((X509Certificate) cf.generateCertificate(
                                    new ByteArrayInputStream(der(c, "CERTIFICATE"))));
                        }
                        String label = privateKey.contains("BEGIN RSA PRIVATE KEY")
                                ? "RSA PRIVATE KEY"
                                : privateKey.contains("BEGIN EC PRIVATE KEY")
                                        ? "EC PRIVATE KEY"
                                        : "PRIVATE KEY";
                        byte[] pkcs8 = KeyboxKeyValidation.validate(algorithm, der(privateKey, label), chain);
                        privateKey = pem("PRIVATE KEY", pkcs8);
                    } catch (Exception invalid) {
                        Invalid failure = new Invalid("K16", "Key/certificate cryptographic validation failed");
                        failure.initCause(invalid);
                        throw failure;
                    }
                    out.append("<Key algorithm=\"").append(algorithm)
                            .append("\"><PrivateKey format=\"pem\">").append(privateKey)
                            .append("</PrivateKey><CertificateChain><NumberOfCertificates>")
                            .append(certs.size()).append("</NumberOfCertificates>");
                    for (String c : certs) {
                        out.append("<Certificate format=\"pem\">").append(c).append("</Certificate>");
                    }
                    out.append("</CertificateChain></Key>");
                    algorithm = null;
                }
                if (e == XmlPullParser.END_TAG) parents.pop();
            }

            if (boxes != 1
                    || (allowSingleAlgorithm ? seen.isEmpty() : seen.size() != 2)
                    || algorithm != null) {
                throw new Invalid("K13", "Valid single keybox required");
            }
            out.append("</Keybox></AndroidAttestation>");
            String result = out.toString();
            if (result.getBytes(StandardCharsets.UTF_8).length > LIMIT) {
                throw new Invalid("K01", "Normalized keybox exceeds 128 KiB limit");
            }
            return result;
        } catch (Invalid e) {
            throw e;
        } catch (Exception e) {
            throw new Invalid("K14", "Malformed keybox XML or PEM encoding");
        }
    }

    private static int findRootStart(String text, int from) {
        String token = "<AndroidAttestation";
        for (int pos = text.indexOf(token, from); pos >= 0; pos = text.indexOf(token, pos + 1)) {
            int after = pos + token.length();
            if (after < text.length()) {
                char c = text.charAt(after);
                if (c == '>' || c == '/' || Character.isWhitespace(c)) return pos;
            }
        }
        return -1;
    }

    private static boolean validParent(String name, String parent) {
        if ("AndroidAttestation".equals(parent)) {
            return "NumberOfKeyboxes".equals(name) || "Keybox".equals(name) || "Key".equals(name);
        }
        if ("Keybox".equals(parent)) return "Key".equals(name);
        if ("Key".equals(parent)) return "PrivateKey".equals(name) || "CertificateChain".equals(name);
        if ("CertificateChain".equals(parent)) {
            return "NumberOfCertificates".equals(name) || "Certificate".equals(name);
        }
        return false;
    }

    private static byte[] der(String value, String label) throws Invalid {
        String b = value.trim();
        if ("EC PRIVATE KEY".equals(label) && b.contains("BEGIN EC PARAMETERS")) {
            b = EC_PARAMS_PEM.matcher(b).replaceAll("").trim();
        }
        if (b.contains("-----")) {
            String begin = "-----BEGIN " + label + "-----";
            String end = "-----END " + label + "-----";
            if (!b.startsWith(begin) || !b.endsWith(end) || b.indexOf(begin, begin.length()) >= 0) {
                throw new Invalid("K15", "Mismatched PEM headers");
            }
            b = b.substring(begin.length(), b.length() - end.length());
        }
        b = b.replaceAll("\\s", "");
        try {
            byte[] d = Base64.getDecoder().decode(b);
            if (d.length < 16 || d[0] != 0x30) throw new IllegalArgumentException();
            return d;
        } catch (Exception e) {
            throw new Invalid("K15", "Invalid PEM or Base64 DER encoding");
        }
    }

    private static String pem(String label, byte[] der) {
        return "\n-----BEGIN " + label + "-----\n"
                + Base64.getMimeEncoder(64, new byte[]{10}).encodeToString(der)
                + "\n-----END " + label + "-----\n";
    }
}
