/*
 * SPDX-License-Identifier: GPL-3.0-or-later
 */
package io.mesalabs.unica;

import java.io.ByteArrayInputStream;
import java.security.PrivateKey;
import java.security.cert.CertificateFactory;
import java.security.cert.X509Certificate;
import java.time.LocalDate;
import java.util.ArrayList;
import java.util.Arrays;
import java.util.List;
import java.util.Map;
import java.util.TreeMap;

/**
 * Rewrites an existing hardware-attested KeyDescription with keybox material,
 * preserving the hardware authorization fields while updating RootOfTrust,
 * OS/patch levels, module hash and (when a PIF profile is active) device IDs.
 */
final class KeyboxCertificateHacker {
    static final String ATTESTATION_OID = "1.3.6.1.4.1.11129.2.1.17";
    private static final int TAG_ROOT_OF_TRUST = 704;
    private static final int TAG_OS_VERSION = 705;
    private static final int TAG_OS_PATCH_LEVEL = 706;
    private static final int TAG_ATTESTATION_ID_BRAND = 710;
    private static final int TAG_ATTESTATION_ID_DEVICE = 711;
    private static final int TAG_ATTESTATION_ID_PRODUCT = 712;
    private static final int TAG_ATTESTATION_ID_SERIAL = 713;
    private static final int TAG_ATTESTATION_ID_IMEI = 714;
    private static final int TAG_ATTESTATION_ID_MEID = 715;
    private static final int TAG_ATTESTATION_ID_MANUFACTURER = 716;
    private static final int TAG_ATTESTATION_ID_MODEL = 717;
    private static final int TAG_VENDOR_PATCH_LEVEL = 718;
    private static final int TAG_BOOT_PATCH_LEVEL = 719;
    private static final int TAG_ATTESTATION_ID_SECOND_IMEI = 723;
    private static final int TAG_MODULE_HASH = 724;

    private KeyboxCertificateHacker() {}

    static byte[] extractKeyDescription(X509Certificate leaf) throws Exception {
        byte[] extValue = leaf.getExtensionValue(ATTESTATION_OID);
        if (extValue == null || extValue.length == 0) return null;
        return unwrapOctetString(extValue);
    }

    static boolean isUpToDate(X509Certificate leaf, X509Certificate bootRootIssuer) {
        try {
            byte[] current = extractKeyDescription(leaf);
            if (current == null) return false;
            byte[] expected = buildKeyDescription(leaf, bootRootIssuer);
            return expected != null && Arrays.equals(current, expected);
        } catch (Throwable ignored) {
            return false;
        }
    }

    static byte[] hackLeaf(
            X509Certificate leaf,
            X509Certificate issuerCert,
            PrivateKey issuerKey) throws Exception {
        return hackLeaf(leaf, issuerCert, issuerKey, issuerCert);
    }

    static byte[] hackLeaf(
            X509Certificate leaf,
            X509Certificate issuerCert,
            PrivateKey issuerKey,
            X509Certificate bootRootIssuer) throws Exception {
        byte[] hackedKeyDescription = buildKeyDescription(
                leaf, bootRootIssuer != null ? bootRootIssuer : issuerCert);
        if (hackedKeyDescription == null) return null;
        int keyUsage = keyUsageMask(leaf);
        byte[] leafDer = X509CertBuilder.buildAttestedLeaf(
                leaf.getPublicKey(),
                leaf.getSerialNumber(),
                leaf.getSubjectX500Principal().getEncoded(),
                leaf.getNotBefore(),
                leaf.getNotAfter(),
                issuerCert,
                issuerKey,
                keyUsage,
                hackedKeyDescription);
        X509Certificate rebuilt = (X509Certificate) CertificateFactory.getInstance("X.509")
                .generateCertificate(new ByteArrayInputStream(leafDer));
        rebuilt.verify(issuerCert.getPublicKey());
        return leafDer;
    }

    private static byte[] buildKeyDescription(
            X509Certificate leaf,
            X509Certificate bootRootIssuer) throws Exception {
        byte[] keyDescription = extractKeyDescription(leaf);
        if (keyDescription == null) return null;

        Cursor outer = new Cursor(keyDescription);
        Element sequence = outer.readElement();
        if (sequence.firstTagByte != 0x30) return null;
        List<Element> fields = parseElements(sequence.content);
        if (fields.size() != 8) return null;

        int sdk = android.os.Build.VERSION.SDK_INT;
        int attestationVersion = PifAttestation.attestVersion(PifAttestation.firstApiLevel(), sdk);
        int keymasterVersion = attestationVersion == 4 ? 41 : attestationVersion;
        Element swElement = fields.get(6);
        Element teeElement = fields.get(7);
        if (swElement.firstTagByte != 0x30 || teeElement.firstTagByte != 0x30) return null;

        Map<Integer, byte[]> software = parseAuthorizationList(swElement);
        Map<Integer, byte[]> tee = parseAuthorizationList(teeElement);

        byte[] originalRootContent = tee.remove(TAG_ROOT_OF_TRUST);
        RootOfTrust originalRoot = parseRootOfTrust(originalRootContent);
        tee.remove(TAG_OS_VERSION);
        tee.remove(TAG_OS_PATCH_LEVEL);
        tee.remove(TAG_VENDOR_PATCH_LEVEL);
        tee.remove(TAG_BOOT_PATCH_LEVEL);
        // Never retain real handset serial/IMEI/MEID/second IMEI from an existing cert.
        tee.remove(TAG_ATTESTATION_ID_SERIAL);
        tee.remove(TAG_ATTESTATION_ID_IMEI);
        tee.remove(TAG_ATTESTATION_ID_MEID);
        tee.remove(TAG_ATTESTATION_ID_SECOND_IMEI);

        // Preserve unsolicited-ID omission: only rewrite device identity tags when
        // the original certificate actually attested them, matching PifAttestation.build().
        boolean hasDeviceIdTags = tee.containsKey(TAG_ATTESTATION_ID_BRAND)
                || tee.containsKey(TAG_ATTESTATION_ID_DEVICE)
                || tee.containsKey(TAG_ATTESTATION_ID_PRODUCT)
                || tee.containsKey(TAG_ATTESTATION_ID_MANUFACTURER)
                || tee.containsKey(TAG_ATTESTATION_ID_MODEL);
        byte[][] identity = null;
        if (hasDeviceIdTags) {
            try {
                identity = PifAttestation.spoofedIdentity();
            } catch (Throwable ignored) {
            }
            if (identity != null && identity.length == 5) {
                tee.remove(TAG_ATTESTATION_ID_BRAND);
                tee.remove(TAG_ATTESTATION_ID_DEVICE);
                tee.remove(TAG_ATTESTATION_ID_PRODUCT);
                tee.remove(TAG_ATTESTATION_ID_MANUFACTURER);
                tee.remove(TAG_ATTESTATION_ID_MODEL);
            }
        }

        // Match PifAttestation.resolveBootRoot(): prefer ro.boot.vbmeta.* so
        // RootOfTrust agrees with system properties read by DroidGuard, then fall
        // back to the existing leaf's valid RootOfTrust and finally the primary issuer.
        byte[] bootKey = PifAttestation.hexProperty("ro.boot.vbmeta.public_key_digest");
        byte[] bootHash = PifAttestation.hexProperty("ro.boot.vbmeta.digest");
        if (bootKey == null && originalRoot != null && !PifAttestation.isInvalidBootBytes(originalRoot.bootKey)) {
            bootKey = originalRoot.bootKey;
        }
        if (bootHash == null && originalRoot != null && !PifAttestation.isInvalidBootBytes(originalRoot.bootHash)) {
            bootHash = originalRoot.bootHash;
        }
        if (PifAttestation.isInvalidBootBytes(bootKey) || PifAttestation.isInvalidBootBytes(bootHash)) {
            byte[][] fallback = PifAttestation.resolveBootRoot(null, bootRootIssuer);
            if (PifAttestation.isInvalidBootBytes(bootKey)) bootKey = fallback[0];
            if (PifAttestation.isInvalidBootBytes(bootHash)) bootHash = fallback[1];
        }
        boolean includeBootHash = originalRoot == null || originalRoot.hasBootHash;
        tee.put(TAG_ROOT_OF_TRUST, rootOfTrustDer(bootKey, bootHash, includeBootHash));

        tee.put(TAG_OS_VERSION, PifAttestation.integer(osVersion(sdk)));
        int patchDay = patchDay();
        tee.put(TAG_OS_PATCH_LEVEL, PifAttestation.integer(patchDay / 100));
        tee.put(TAG_VENDOR_PATCH_LEVEL, PifAttestation.integer(patchDay));
        tee.put(TAG_BOOT_PATCH_LEVEL, PifAttestation.integer(patchDay));

        if (hasDeviceIdTags && identity != null && identity.length == 5) {
            putIdentity(tee, TAG_ATTESTATION_ID_BRAND, identity[0]);
            putIdentity(tee, TAG_ATTESTATION_ID_DEVICE, identity[1]);
            putIdentity(tee, TAG_ATTESTATION_ID_PRODUCT, identity[2]);
            putIdentity(tee, TAG_ATTESTATION_ID_MANUFACTURER, identity[3]);
            putIdentity(tee, TAG_ATTESTATION_ID_MODEL, identity[4]);
        }

        if (attestationVersion >= 400 && keymasterVersion >= 400) {
            if (!software.containsKey(TAG_MODULE_HASH)) {
                byte[] moduleHash = PifAttestation.moduleHash();
                if (moduleHash != null) {
                    software.put(TAG_MODULE_HASH, PifAttestation.der(4, moduleHash));
                }
            }
        } else {
            software.remove(TAG_MODULE_HASH);
        }

        return PifAttestation.der(0x30, PifAttestation.join(Arrays.asList(
                PifAttestation.integer(attestationVersion),
                fields.get(1).raw,
                PifAttestation.integer(keymasterVersion),
                fields.get(3).raw,
                fields.get(4).raw,
                fields.get(5).raw,
                authorizationListDer(software),
                authorizationListDer(tee))));
    }

    private static void putIdentity(Map<Integer, byte[]> map, int tag, byte[] value) {
        if (value != null && value.length > 0) {
            map.put(tag, PifAttestation.der(4, value));
        }
    }

    private static byte[] authorizationListDer(Map<Integer, byte[]> fields) {
        List<byte[]> rows = new ArrayList<>(fields.size());
        for (Map.Entry<Integer, byte[]> entry : new TreeMap<>(fields).entrySet()) {
            rows.add(PifAttestation.context(entry.getKey(), entry.getValue()));
        }
        return PifAttestation.der(0x30, PifAttestation.join(rows));
    }

    private static Map<Integer, byte[]> parseAuthorizationList(Element sequence) throws Exception {
        Map<Integer, byte[]> map = new TreeMap<>();
        for (Element element : parseElements(sequence.content)) {
            if ((element.firstTagByte & 0xc0) != 0x80) throw new IllegalArgumentException("Not context tag");
            map.put(element.tagNumber, element.content);
        }
        return map;
    }

    private static byte[] rootOfTrustDer(byte[] bootKey, byte[] bootHash, boolean includeHash) {
        List<byte[]> rows = new ArrayList<>(4);
        rows.add(PifAttestation.der(4, bootKey));
        rows.add(new byte[]{0x01, 0x01, (byte) 0xff}); // deviceLocked = TRUE
        rows.add(new byte[]{0x0a, 0x01, 0x00});        // verifiedBootState = VERIFIED
        if (includeHash && bootHash != null) rows.add(PifAttestation.der(4, bootHash));
        return PifAttestation.der(0x30, PifAttestation.join(rows));
    }

    private static RootOfTrust parseRootOfTrust(byte[] content) {
        if (content == null || content.length == 0) return null;
        try {
            Cursor cursor = new Cursor(content);
            Element sequence = cursor.readElement();
            if (sequence.firstTagByte != 0x30) return null;
            List<Element> elements = parseElements(sequence.content);
            if (elements.size() < 3) return null;
            byte[] key = octetStringContent(elements.get(0));
            byte[] hash = elements.size() >= 4 ? octetStringContent(elements.get(3)) : null;
            return new RootOfTrust(key, hash, elements.size() >= 4);
        } catch (Exception ignored) {
            return null;
        }
    }

    private static byte[] octetStringContent(Element element) {
        return element.firstTagByte == 0x04 ? element.content : null;
    }

    private static byte[] unwrapOctetString(byte[] der) throws Exception {
        Cursor cursor = new Cursor(der);
        Element element = cursor.readElement();
        return element.firstTagByte == 0x04 ? element.content : null;
    }

    private static int osVersion(int sdk) {
        if (sdk == 32) return 120100;
        if (sdk <= 31) return (sdk - 19) * 10000;
        return (sdk - 20) * 10000;
    }

    private static int patchDay() {
        String patch = PifAttestation.securityPatch();
        try {
            LocalDate date = LocalDate.parse(patch);
            return date.getYear() * 10000 + date.getMonthValue() * 100 + date.getDayOfMonth();
        } catch (Exception ignored) {
            return 20260105;
        }
    }

    private static int keyUsageMask(X509Certificate leaf) {
        boolean[] usage = leaf.getKeyUsage();
        if (usage == null || usage.length == 0) return 0x80;
        int[] bits = {0x80, 0x40, 0x20, 0x10, 0x08, 0x04, 0x02};
        int mask = 0;
        for (int i = 0; i < bits.length && i < usage.length; i++) {
            if (usage[i]) mask |= bits[i];
        }
        return mask != 0 ? mask : 0x80;
    }

    private static List<Element> parseElements(byte[] content) throws Exception {
        Cursor cursor = new Cursor(content);
        List<Element> list = new ArrayList<>();
        while (cursor.hasRemaining()) list.add(cursor.readElement());
        return list;
    }

    private static final class RootOfTrust {
        final byte[] bootKey;
        final byte[] bootHash;
        final boolean hasBootHash;

        RootOfTrust(byte[] bootKey, byte[] bootHash, boolean hasBootHash) {
            this.bootKey = bootKey;
            this.bootHash = bootHash;
            this.hasBootHash = hasBootHash;
        }
    }

    private static final class Element {
        final int firstTagByte;
        final int tagNumber;
        final byte[] content;
        final byte[] raw;

        Element(int firstTagByte, int tagNumber, byte[] content, byte[] raw) {
            this.firstTagByte = firstTagByte;
            this.tagNumber = tagNumber;
            this.content = content;
            this.raw = raw;
        }
    }

    private static final class Cursor {
        private final byte[] data;
        private int pos;

        Cursor(byte[] data) {
            this.data = data;
        }

        boolean hasRemaining() {
            return pos < data.length;
        }

        Element readElement() throws Exception {
            int start = pos;
            if (pos >= data.length) throw new IllegalArgumentException("Truncated DER");
            int first = data[pos++] & 0xff;
            int tagNumber = first & 0x1f;
            if (tagNumber == 0x1f) {
                tagNumber = 0;
                boolean more = true;
                while (more) {
                    if (pos >= data.length) throw new IllegalArgumentException("Truncated high tag");
                    int b = data[pos++] & 0xff;
                    tagNumber = (tagNumber << 7) | (b & 0x7f);
                    more = (b & 0x80) != 0;
                    if (tagNumber > 0x1fffff) throw new IllegalArgumentException("Tag too large");
                }
            }
            if (pos >= data.length) throw new IllegalArgumentException("Truncated DER length");
            int len = data[pos++] & 0xff;
            if (len >= 0x80) {
                int count = len & 0x7f;
                if (count == 0 || count > 4 || count > data.length - pos) {
                    throw new IllegalArgumentException("Invalid DER length");
                }
                len = 0;
                for (int i = 0; i < count; i++) len = (len << 8) | (data[pos++] & 0xff);
            }
            if (len < 0 || len > data.length - pos) throw new IllegalArgumentException("Truncated DER value");
            byte[] content = Arrays.copyOfRange(data, pos, pos + len);
            pos += len;
            byte[] raw = Arrays.copyOfRange(data, start, pos);
            return new Element(first, tagNumber, content, raw);
        }
    }
}
