/*
 * SPDX-License-Identifier: GPL-3.0-or-later
 */
package io.mesalabs.unica;

import android.app.ActivityThread;
import android.os.SemSystemProperties;
import java.io.ByteArrayInputStream;
import java.io.ByteArrayOutputStream;
import java.math.BigInteger;
import java.nio.charset.StandardCharsets;
import java.security.MessageDigest;
import java.security.cert.Certificate;
import java.security.cert.CertificateFactory;
import java.security.cert.X509Certificate;
import java.time.LocalDate;
import java.util.ArrayList;
import java.util.Arrays;
import java.util.Collection;
import java.util.List;
import java.util.Map;
import java.util.SortedMap;
import java.util.SortedSet;
import java.util.TreeMap;
import java.util.TreeSet;
import java.util.regex.Matcher;
import java.util.regex.Pattern;

/** Evo/ColorOS-compatible software attestation layout with spoofed profile identity. */
public final class PifAttestation {
    static final String ATTESTATION_OID = "1.3.6.1.4.1.11129.2.1.17";
    private static final int MAX_CHALLENGE_SIZE = 128;
    private static final int MODULE_HASH_ASN1_TAG = 724;
    // KeyMint Tag.MODULE_HASH = TagType.BYTES (0x90000000) | 724.
    // KeyStore2.getSupplementaryAttestationInfo() matches the full KeyMint Tag value,
    // while the ASN.1 AuthorizationList context tag stays bare 724.
    static final int MODULE_HASH_TAG = resolveModuleHashTag();
    private static final String SENTINEL = "null";
    private static final String DEFAULT_PROFILE_FINGERPRINT =
            "google/shiba/shiba:17/CP4A.261205.008.B2/16937301:user/release-keys";
    private static final byte[] EMPTY_SHA256 = new byte[]{
            (byte) 0xe3, (byte) 0xb0, (byte) 0xc4, 0x42, (byte) 0x98, (byte) 0xfc, 0x1c, 0x14,
            (byte) 0x9a, (byte) 0xfb, (byte) 0xf4, (byte) 0xc8, (byte) 0x99, 0x6f, (byte) 0xb9, 0x24,
            0x27, (byte) 0xae, 0x41, (byte) 0xe4, 0x64, (byte) 0x9b, (byte) 0x93, 0x4c,
            (byte) 0xa4, (byte) 0x95, (byte) 0x99, 0x1b, 0x78, 0x52, (byte) 0xb8, 0x55
    };
    private static final Pattern FINGERPRINT_PATTERN = Pattern.compile(
            "^([^/:\\s]+)/([^/:\\s]+)/([^/:\\s]+):([^/:\\s]+)/([^/:\\s]+)/([^/:\\s]+):([^/:\\s]+)/([^/:\\s]+)$");

    /** Cached MODULE_HASH: null = unqueried or previously unavailable (retryable). */
    private static volatile byte[] moduleHashCache;

    private PifAttestation() {}

    static byte[] join(Collection<byte[]> rows) {
        ByteArrayOutputStream out = new ByteArrayOutputStream();
        for (byte[] row : rows) out.write(row, 0, row.length);
        return out.toByteArray();
    }

    static byte[] der(byte[] tag, byte[] bytes) {
        ByteArrayOutputStream out = new ByteArrayOutputStream();
        out.write(tag, 0, tag.length);
        int n = bytes.length;
        if (n < 128) {
            out.write(n);
        } else {
            int count = 0;
            for (int v = n; v > 0; v >>>= 8) count++;
            out.write(0x80 | count);
            for (int i = count - 1; i >= 0; i--) out.write((n >>> (8 * i)) & 255);
        }
        out.write(bytes, 0, n);
        return out.toByteArray();
    }

    static byte[] der(int tag, byte[] bytes) {
        return der(new byte[]{(byte) tag}, bytes);
    }

    static byte[] integer(long value) {
        return der(2, BigInteger.valueOf(value).toByteArray());
    }

    static byte[] integer(BigInteger value) {
        return der(2, value.toByteArray());
    }

    static byte[] context(int tag, byte[] value) {
        ByteArrayOutputStream out = new ByteArrayOutputStream();
        if (tag < 31) {
            out.write(0xa0 | tag);
        } else {
            out.write(0xbf);
            int shift = 0;
            for (int n = tag; n > 127; n >>>= 7) shift += 7;
            for (int s = shift; s >= 0; s -= 7) {
                out.write(((tag >>> s) & 127) | (s == 0 ? 0 : 128));
            }
        }
        return der(out.toByteArray(), value);
    }

    private static Object field(Object p, String getter) throws Exception {
        Object value = p.getClass().getField("value").get(p);
        return value.getClass().getMethod(getter).invoke(value);
    }

    private static byte[] set(SortedSet<Integer> values) {
        List<byte[]> rows = new ArrayList<>();
        for (int value : values) rows.add(integer(value));
        return der(0x31, join(rows));
    }

    private static byte[] authorization(SortedMap<Integer, byte[]> values) {
        List<byte[]> rows = new ArrayList<>();
        for (Map.Entry<Integer, byte[]> row : values.entrySet()) {
            rows.add(context(row.getKey(), row.getValue()));
        }
        return der(0x30, join(rows));
    }

    public static byte[] build(
            Collection<?> parameters,
            int sdk,
            String patch,
            long now,
            byte[] bootKey,
            byte[] bootHash,
            byte[] challenge,
            byte[] applicationId,
            byte[][] identity,
            int firstApi) throws Exception {
        return build(parameters, sdk, patch, now, bootKey, bootHash, challenge,
                applicationId, identity, firstApi, 0);
    }

    public static byte[] build(
            Collection<?> parameters,
            int sdk,
            String patch,
            long now,
            byte[] bootKey,
            byte[] bootHash,
            byte[] challenge,
            byte[] applicationId,
            byte[][] identity,
            int firstApi,
            int halVersion) throws Exception {
        if (bootKey == null || bootKey.length != 32
                || bootHash == null || bootHash.length != 32
                || challenge == null) {
            throw new IllegalArgumentException("Invalid attestation inputs");
        }
        if (challenge.length > MAX_CHALLENGE_SIZE) {
            throw new IllegalArgumentException("Attestation challenge too large");
        }
        LocalDate date = LocalDate.parse(patch);
        int day = date.getYear() * 10000 + date.getMonthValue() * 100 + date.getDayOfMonth();
        TreeMap<Integer, byte[]> tee = new TreeMap<>();
        TreeMap<Integer, byte[]> sw = new TreeMap<>();
        TreeSet<Integer> purposes = new TreeSet<>();
        TreeSet<Integer> digests = new TreeSet<>();
        TreeSet<Integer> padding = new TreeSet<>();
        TreeSet<Integer> mgfDigests = new TreeSet<>();
        int algorithm = -1;
        int keySize = -1;
        int ecCurve = -1;
        boolean hasDeviceIdRequest = false;
        boolean hasNoAuthRequired = false;
        boolean hasUserAuth = false;

        for (Object p : parameters) {
            int tag = p.getClass().getField("tag").getInt(p);
            switch (tag) {
                case 0x20000001:
                    purposes.add((Integer) field(p, "getKeyPurpose"));
                    break;
                case 0x10000002:
                    algorithm = (Integer) field(p, "getAlgorithm");
                    tee.put(2, integer(algorithm));
                    break;
                case 0x30000003:
                    keySize = (Integer) field(p, "getInteger");
                    tee.put(3, integer(keySize));
                    break;
                case 0x20000005:
                    digests.add((Integer) field(p, "getDigest"));
                    break;
                case 0x20000006:
                    padding.add((Integer) field(p, "getPaddingMode"));
                    break;
                case 0x200000cb:
                    mgfDigests.add((Integer) field(p, "getDigest"));
                    break;
                case 0x1000000a:
                    ecCurve = (Integer) field(p, "getEcCurve");
                    tee.put(10, integer(ecCurve));
                    break;
                case 0x500000c8:
                    tee.put(200, integer((Long) field(p, "getLongInteger")));
                    break;
                case 0x700001f7:
                    if (Boolean.TRUE.equals(field(p, "getBoolValue"))) {
                        hasNoAuthRequired = true;
                    }
                    break;
                case 0x100001f8:
                    hasUserAuth = true;
                    tee.put(504, integer((Integer) field(p, "getHardwareAuthenticatorType")));
                    break;
                case 0x300001f9:
                    hasUserAuth = true;
                    tee.put(505, integer((Integer) field(p, "getInteger")));
                    break;
                case 0x900002c6:
                case 0x900002c7:
                case 0x900002c8:
                case 0x900002cc:
                case 0x900002cd:
                    // Ignore caller's ODM device ID values; attest the spoofed PIF profile instead.
                    hasDeviceIdRequest = true;
                    break;
                case 0x900002c9:
                case 0x900002ca:
                case 0x900002cb:
                case 0x900002d3:
                    // Never attest real handset serial/IMEI/MEID/second IMEI.
                    break;
                default:
                    break;
            }
        }

        if (algorithm != 1 && algorithm != 3) {
            throw new IllegalArgumentException("Unsupported attestation algorithm");
        }
        if (!purposes.isEmpty()) tee.put(1, set(purposes));
        if (!digests.isEmpty()) tee.put(5, set(digests));
        if (!padding.isEmpty()) tee.put(6, set(padding));
        if (!mgfDigests.isEmpty()) tee.put(203, set(mgfDigests));
        if (algorithm == 3) {
            boolean p384 = (ecCurve == 2 || keySize == 384);
            tee.putIfAbsent(3, integer(p384 ? 384 : 256));
            tee.putIfAbsent(10, integer(p384 ? 2 : 1));
            tee.remove(200);
            tee.remove(203);
        } else {
            tee.remove(10);
            tee.putIfAbsent(200, integer(65537));
        }
        if (hasNoAuthRequired || !hasUserAuth) {
            tee.put(503, new byte[]{5, 0}); // NO_AUTH_REQUIRED
        }
        tee.put(702, integer(0)); // ORIGIN = GENERATED
        tee.put(704, der(0x30, join(Arrays.asList(
                der(4, bootKey),
                new byte[]{1, 1, (byte) 255}, // deviceLocked = TRUE
                new byte[]{10, 1, 0},         // verifiedBootState = VERIFIED
                der(4, bootHash)))));

        int os = sdk == 32 ? 120100 : sdk <= 31 ? (sdk - 19) * 10000 : (sdk - 20) * 10000;
        // Use the profile's launch API for the KeyMint attestation version.
        // First API <=35 profiles (e.g. Pixel 8 shiba, API 34 -> KM 300) do not
        // depend on MODULE_HASH(724), which older KeyStore2 providers may not
        // expose; first API 36/37 profiles claim KM 400/500 and require it.
        int version = attestVersion(firstApi, sdk);
        tee.put(705, integer(os));
        tee.put(706, integer(day / 100));
        tee.put(718, integer(day));
        tee.put(719, integer(day));

        // Emit spoofed device identity tags only when the caller explicitly requested
        // device-property attestation (matching stock KeyMint and PixelOS CertificateGenerator).
        if (hasDeviceIdRequest && identity != null) {
            tee.put(0x2c6, der(4, identityFor(0x900002c6, identity)));
            tee.put(0x2c7, der(4, identityFor(0x900002c7, identity)));
            tee.put(0x2c8, der(4, identityFor(0x900002c8, identity)));
            tee.put(0x2cc, der(4, identityFor(0x900002cc, identity)));
            tee.put(0x2cd, der(4, identityFor(0x900002cd, identity)));
        }

        sw.put(701, integer(now));
        if (applicationId != null) sw.put(709, der(4, applicationId));
        if (version >= 400) {
            byte[] moduleHash = moduleHash();
            if (moduleHash != null) sw.put(MODULE_HASH_ASN1_TAG, der(4, moduleHash));
        }

        return der(0x30, join(Arrays.asList(
                integer(version),
                new byte[]{10, 1, 1}, // attestationSecurityLevel = TEE
                integer(version == 4 ? 41 : version),
                new byte[]{10, 1, 1}, // keymasterSecurityLevel = TEE
                der(4, challenge),
                der(4, new byte[0]),
                authorization(sw),
                authorization(tee))));
    }

    private static int resolveModuleHashTag() {
        try {
            return Class.forName("android.hardware.security.keymint.Tag")
                    .getField("MODULE_HASH").getInt(null);
        } catch (ReflectiveOperationException | RuntimeException | LinkageError unavailable) {
            return 0x900002d4;
        }
    }

    static byte[] moduleHash() {
        byte[] cached = moduleHashCache;
        if (cached != null) return cached;
        synchronized (PifAttestation.class) {
            cached = moduleHashCache;
            if (cached != null) return cached;
            byte[] computed = queryModuleHash();
            if (computed != null) {
                moduleHashCache = computed;
            }
            return computed;
        }
    }

    private static byte[] queryModuleHash() {
        try {
            Class<?> keyStore2 = Class.forName("android.security.KeyStore2");
            Object store = keyStore2.getMethod("getInstance").invoke(null);
            Object info = keyStore2
                    .getMethod("getSupplementaryAttestationInfo", int.class)
                    .invoke(store, MODULE_HASH_TAG);
            if (!(info instanceof byte[]) || ((byte[]) info).length == 0) return null;
            return MessageDigest.getInstance("SHA-256").digest((byte[]) info);
        } catch (ReflectiveOperationException | RuntimeException | java.security.NoSuchAlgorithmException e) {
            return null;
        }
    }

    public static int attestVersion(int firstApi, int sdk) {
        int level = firstApi > 0 ? firstApi : sdk;
        if (level <= 30) return 4;
        if (level <= 32) return 100;
        if (level == 33) return 200;
        if (level <= 35) return 300;
        if (level == 36) return 400;
        return 500;
    }

    public static int attestVersion(int firstApi, int sdk, int halVersion) {
        int sdkVersion = attestVersion(0, sdk);
        if (halVersion > 0 && halVersion < 100 && sdkVersion >= 100) {
            return Math.min(sdkVersion, halVersion * 100);
        }
        return attestVersion(firstApi, sdk);
    }

    static int runtimeHalVersion() {
        if (parsePositiveInt(readProp("persist.sys.pif.first_api_level")) > 0) {
            return 0;
        }
        return PifKeyMintVersion.get();
    }

    private static int identityIndex(int tag) {
        switch (tag) {
            case 0x900002c6: return 0; // BRAND
            case 0x900002c7: return 1; // DEVICE
            case 0x900002c8: return 2; // PRODUCT
            case 0x900002cc: return 3; // MANUFACTURER
            case 0x900002cd: return 4; // MODEL
            default: throw new IllegalArgumentException("Unsupported attestation identity tag");
        }
    }

    private static byte[] identityFor(int tag, byte[][] identity) {
        if (identity == null) throw new IllegalArgumentException("Attestation identity unavailable");
        byte[] value = identity[identityIndex(tag)];
        if (value == null || value.length == 0) {
            throw new IllegalArgumentException("Attestation identity unavailable");
        }
        return value;
    }

    /**
     * Identity to attest, in BRAND/DEVICE/PRODUCT/MANUFACTURER/MODEL order.
     * Configured PIF profile properties take priority so Play Store attests the
     * spoofed Pixel identity without modifying Play Store's Build fields.
     */
    private static boolean isPifSpoofPackage() {
        try {
            String packageName = ActivityThread.currentPackageName();
            return "com.google.android.gms".equals(packageName)
                    || "com.android.vending".equals(packageName);
        } catch (Throwable ignored) {
            return false;
        }
    }

    static byte[][] spoofedIdentity() {
        if (!isPifSpoofPackage()) return buildIdentity();
        String brand = readProp("persist.sys.pif.brand");
        String device = readProp("persist.sys.pif.device");
        String product = readProp("persist.sys.pif.product");
        String manufacturer = readProp("persist.sys.pif.manufacturer");
        String model = readProp("persist.sys.pif.model");
        String fp = readProp("persist.sys.pif.fingerprint");
        if (fp == null && brand == null && device == null && product == null
                && manufacturer == null && model == null) {
            fp = DEFAULT_PROFILE_FINGERPRINT;
            brand = "google";
            product = "shiba";
            device = "shiba";
            manufacturer = "Google";
            model = "Pixel 8";
        }
        if (fp != null) {
            Matcher m = FINGERPRINT_PATTERN.matcher(fp);
            if (m.matches()) {
                if (brand == null) brand = m.group(1);
                if (product == null) product = m.group(2);
                if (device == null) device = m.group(3);
            }
        }
        String[] profile = {brand, device, product, manufacturer, model};
        boolean complete = true;
        for (String v : profile) {
            if (v == null || v.isEmpty()) {
                complete = false;
                break;
            }
        }
        if (complete) {
            byte[][] result = new byte[5][];
            for (int i = 0; i < 5; i++) result[i] = profile[i].getBytes(StandardCharsets.UTF_8);
            return result;
        }
        return buildIdentity();
    }

    private static byte[][] buildIdentity() {
        String[] names = {"BRAND", "DEVICE", "PRODUCT", "MANUFACTURER", "MODEL"};
        byte[][] fallback = new byte[5][];
        try {
            Class<?> build = Class.forName("android.os.Build");
            for (int i = 0; i < 5; i++) {
                Object val = build.getField(names[i]).get(null);
                if (!(val instanceof String) || ((String) val).isEmpty()) {
                    throw new IllegalStateException("Build field unavailable");
                }
                fallback[i] = ((String) val).getBytes(StandardCharsets.UTF_8);
            }
            return fallback;
        } catch (ReflectiveOperationException e) {
            throw new IllegalStateException("Build field unavailable");
        }
    }

    static int firstApiLevel() {
        if (isPifSpoofPackage()) {
            int level = parsePositiveInt(readProp("persist.sys.pif.first_api_level"));
            if (level > 0) return level;
        }
        try {
            Object value = Class.forName("android.os.Build$VERSION")
                    .getField("DEVICE_INITIAL_SDK_INT").get(null);
            if (value instanceof Integer && (Integer) value > 0) return (Integer) value;
        } catch (ReflectiveOperationException | RuntimeException ignored) { }
        return parsePositiveInt(readProp("ro.product.first_api_level"));
    }

    static String securityPatch() {
        if (isPifSpoofPackage()) {
            String configured = readProp("persist.sys.pif.security_patch");
            if (configured != null) {
                try {
                    LocalDate.parse(configured);
                    return configured;
                } catch (RuntimeException ignored) { }
            }
        }
        try {
            Object val = Class.forName("android.os.Build$VERSION").getField("SECURITY_PATCH").get(null);
            if (val instanceof String) {
                LocalDate.parse((String) val);
                return (String) val;
            }
        } catch (ReflectiveOperationException | RuntimeException ignored) { }
        return "2026-01-05";
    }

    static byte[][] resolveBootRoot(byte[] hwCertDer, Certificate issuerCert) throws Exception {
        // Prefer ro.boot.vbmeta.* first (matching prophide.sh and PixelOS AttestationUtils) so
        // RootOfTrust always agrees with the system properties read by DroidGuard, falling back
        // to the hardware leaf's measured RootOfTrust and then the issuer-derived digest.
        byte[] bootKey = hexProperty("ro.boot.vbmeta.public_key_digest");
        byte[] bootHash = hexProperty("ro.boot.vbmeta.digest");
        if ((bootKey == null || bootHash == null) && hwCertDer != null && hwCertDer.length > 0) {
            byte[][] measured = extractRootOfTrust(hwCertDer);
            if (bootKey == null && !isInvalidBootBytes(measured[0])) bootKey = measured[0];
            if (bootHash == null && !isInvalidBootBytes(measured[1])) bootHash = measured[1];
        }
        byte[] issuer = issuerCert.getEncoded();
        if (bootKey == null) {
            MessageDigest md = MessageDigest.getInstance("SHA-256");
            md.update("bootkey".getBytes(StandardCharsets.UTF_8));
            bootKey = md.digest(issuer);
        }
        if (bootHash == null) {
            MessageDigest md = MessageDigest.getInstance("SHA-256");
            md.update("boothash".getBytes(StandardCharsets.UTF_8));
            bootHash = md.digest(issuer);
        }
        return new byte[][]{bootKey, bootHash};
    }

    /**
     * Extracts non-zero 32-byte verifiedBootKey and verifiedBootHash from a hardware
     * certificate's KeyDescription extension (tag 704 inside teeEnforced).
     */
    public static byte[][] extractRootOfTrust(byte[] certDer) {
        byte[][] empty = new byte[][]{null, null};
        if (certDer == null || certDer.length == 0) return empty;
        try {
            X509Certificate cert = (X509Certificate) CertificateFactory.getInstance("X.509")
                    .generateCertificate(new ByteArrayInputStream(certDer));
            byte[] extValue = cert.getExtensionValue(ATTESTATION_OID);
            if (extValue == null) return empty;
            // extValue is a DER OCTET STRING wrapping the KeyDescription SEQUENCE.
            DerCursor outer = new DerCursor(extValue);
            byte[] inner = outer.readExactTag(0x04);
            DerCursor kd = new DerCursor(inner);
            byte[] seqBytes = kd.readExactTag(0x30);
            DerCursor seq = new DerCursor(seqBytes);
            // KeyDescription has 8 elements; index 7 is teeEnforced SEQUENCE.
            byte[] teeBytes = null;
            for (int i = 0; i < 8; i++) {
                byte[] elem = seq.readAnyContent();
                if (i == 7) teeBytes = elem;
            }
            if (teeBytes == null) return empty;
            DerCursor tee = new DerCursor(teeBytes);
            while (tee.hasRemaining()) {
                int tagNum = tee.readContextTagNumber();
                byte[] content = tee.readLengthPrefixedBytes();
                if (tagNum == 704) {
                    DerCursor rotOuter = new DerCursor(content);
                    byte[] rotSeq = rotOuter.readExactTag(0x30);
                    DerCursor rot = new DerCursor(rotSeq);
                    byte[] key = rot.readExactTag(0x04);
                    rot.readAnyContent(); // deviceLocked
                    rot.readAnyContent(); // verifiedBootState
                    byte[] hash = rot.hasRemaining() ? rot.readExactTag(0x04) : null;
                    if (key != null && key.length == 32 && !isInvalidBootBytes(key)) empty[0] = key;
                    if (hash != null && hash.length == 32 && !isInvalidBootBytes(hash)) empty[1] = hash;
                    return empty;
                }
            }
        } catch (Exception ignored) { }
        return empty;
    }

    static byte[] hexProperty(String name) {
        String value = readProp(name);
        if (value == null || !value.matches("[0-9a-fA-F]{64}")) return null;
        byte[] result = new byte[32];
        for (int i = 0; i < 32; i++) {
            result[i] = (byte) Integer.parseInt(value.substring(i * 2, i * 2 + 2), 16);
        }
        return isInvalidBootBytes(result) ? null : result;
    }

    public static boolean isInvalidBootBytes(byte[] value) {
        return isNullOrZero(value) || Arrays.equals(value, EMPTY_SHA256);
    }

    public static boolean isNullOrZero(byte[] value) {
        if (value == null) return true;
        for (byte b : value) if (b != 0) return false;
        return true;
    }

    private static String readProp(String name) {
        try {
            String v = SemSystemProperties.get(name, "");
            if (v == null) return null;
            v = v.trim();
            return (v.isEmpty() || SENTINEL.equals(v)) ? null : v;
        } catch (Throwable ignored) {
            return null;
        }
    }

    private static int parsePositiveInt(String value) {
        if (value == null || value.isEmpty()) return 0;
        try {
            int n = Integer.parseInt(value.trim());
            return n > 0 ? n : 0;
        } catch (NumberFormatException ignored) {
            return 0;
        }
    }

    private static final class DerCursor {
        private final byte[] data;
        private int pos;

        DerCursor(byte[] data) {
            this.data = data;
        }

        boolean hasRemaining() {
            return pos < data.length;
        }

        byte[] readExactTag(int expectedTag) {
            if (pos >= data.length || (data[pos] & 0xff) != expectedTag) {
                throw new IllegalArgumentException("Unexpected DER tag");
            }
            pos++;
            return readLengthPrefixedBytes();
        }

        byte[] readAnyContent() {
            if (pos >= data.length) throw new IllegalArgumentException("Truncated DER");
            int first = data[pos++] & 0xff;
            if ((first & 0x1f) == 0x1f) {
                while (pos < data.length && (data[pos++] & 0x80) != 0) { /* multi-byte tag */ }
            }
            return readLengthPrefixedBytes();
        }

        int readContextTagNumber() {
            if (pos >= data.length) throw new IllegalArgumentException("Truncated DER");
            int first = data[pos++] & 0xff;
            if ((first & 0xc0) != 0x80) throw new IllegalArgumentException("Not context tag");
            int low = first & 0x1f;
            if (low < 31) return low;
            int value = 0;
            while (pos < data.length) {
                int b = data[pos++] & 0xff;
                value = (value << 7) | (b & 0x7f);
                if ((b & 0x80) == 0) return value;
            }
            throw new IllegalArgumentException("Truncated high-tag number");
        }

        byte[] readLengthPrefixedBytes() {
            if (pos >= data.length) throw new IllegalArgumentException("Truncated DER length");
            int len = data[pos++] & 0xff;
            if (len >= 0x80) {
                int count = len & 0x7f;
                if (count == 0 || count > 3 || count > data.length - pos) {
                    throw new IllegalArgumentException("Invalid DER length");
                }
                len = 0;
                for (int i = 0; i < count; i++) len = (len << 8) | (data[pos++] & 0xff);
            }
            if (len < 0 || len > data.length - pos) {
                throw new IllegalArgumentException("Truncated DER value");
            }
            byte[] out = Arrays.copyOfRange(data, pos, pos + len);
            pos += len;
            return out;
        }
    }
}
