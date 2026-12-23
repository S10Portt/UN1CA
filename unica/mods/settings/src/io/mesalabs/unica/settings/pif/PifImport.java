/*
 * SPDX-License-Identifier: Apache-2.0
 */
package io.mesalabs.unica.settings.pif;

import java.io.StringReader;
import java.nio.charset.StandardCharsets;
import java.time.LocalDate;
import java.util.HashMap;
import java.util.HashSet;
import java.util.Iterator;
import java.util.Map;
import java.util.Properties;
import java.util.Set;
import java.util.regex.Matcher;
import java.util.regex.Pattern;
import org.json.JSONObject;

/** Strict PIF JSON/prop normalizer and validator with Canary numeric-release support. */
public final class PifImport {
    public static final int MAX_API_LEVEL = 37;
    private static final String[] REQUIRED_FIELDS = {
            "MANUFACTURER", "MODEL", "FINGERPRINT", "BRAND", "PRODUCT", "DEVICE", "FIRST_API_LEVEL"
    };
    private static final Pattern FINGERPRINT_PATTERN = Pattern.compile(
            "^([^/:\\s]+)/([^/:\\s]+)/([^/:\\s]+):([^/:\\s]+)/([^/:\\s]+)/([^/:\\s]+):([^/:\\s]+)/([^/:\\s]+)$");
    private static final Pattern NUMERIC_RELEASE = Pattern.compile("[0-9]+(?:\\.[0-9]+)*");

    private PifImport() {}

    static String canonical(String name) {
        if (name.startsWith("VERSION.")) name = name.substring(8);
        return "DEVICE_INITIAL_SDK_INT".equals(name) ? "FIRST_API_LEVEL" : name;
    }

    public static JSONObject normalizeJson(byte[] bytes, String ownRelease) throws Exception {
        String input = new String(bytes, StandardCharsets.UTF_8);
        if (input.startsWith("\ufeff")) input = input.substring(1);
        input = input.trim();
        if (input.isEmpty()) throw new IllegalArgumentException("Empty PIF input");

        Map<String, String> fields = new HashMap<>();
        JSONObject raw = new JSONObject(input);
        checkNoDuplicateKeys(input);
        Iterator<String> keys = raw.keys();
        while (keys.hasNext()) {
            String rawKey = keys.next();
            Object rawVal = raw.get(rawKey);
            if (!(rawVal instanceof String) && !(rawVal instanceof Number)) {
                if (isKnownField(canonical(rawKey))) {
                    throw new IllegalArgumentException("PIF field value must be string or number: " + rawKey);
                }
                continue;
            }
            String value = String.valueOf(rawVal).trim();
            if ("null".equals(value) || value.isEmpty()) continue;
            putCanonicalField(fields, rawKey, value);
        }
        return buildNormalized(fields, ownRelease);
    }

    public static JSONObject normalizeProperties(byte[] bytes, String ownRelease) throws Exception {
        String input = new String(bytes, StandardCharsets.UTF_8);
        if (input.startsWith("\ufeff")) input = input.substring(1);
        Properties props = new Properties();
        props.load(new StringReader(input));
        Map<String, String> fields = new HashMap<>();
        for (String name : props.stringPropertyNames()) {
            String value = props.getProperty(name);
            if (value == null) continue;
            value = value.trim();
            if (value.isEmpty() || "null".equals(value)) continue;
            putCanonicalField(fields, name, value);
        }
        return buildNormalized(fields, ownRelease);
    }

    private static void checkNoDuplicateKeys(String jsonText) {
        // Lightweight top-level duplicate key guard without android.util.JsonReader so
        // this parser runs identically on both Android and standard host JVM tests.
        int depth = 0;
        boolean inString = false;
        boolean escape = false;
        Set<String> topKeys = new HashSet<>();
        int n = jsonText.length();
        for (int i = 0; i < n; i++) {
            char c = jsonText.charAt(i);
            if (inString) {
                if (escape) {
                    escape = false;
                } else if (c == '\\') {
                    escape = true;
                } else if (c == '"') {
                    inString = false;
                }
                continue;
            }
            if (c == '{') {
                depth++;
            } else if (c == '}') {
                depth--;
            } else if (c == '"') {
                if (depth == 1) {
                    int end = findStringEnd(jsonText, i + 1);
                    String key = jsonText.substring(i + 1, end);
                    int next = skipSpaces(jsonText, end + 1);
                    if (next < n && jsonText.charAt(next) == ':') {
                        if (!topKeys.add(key)) {
                            throw new IllegalArgumentException("Duplicate JSON key: " + key);
                        }
                    }
                    i = end;
                } else {
                    inString = true;
                }
            }
        }
    }

    private static int findStringEnd(String text, int start) {
        boolean esc = false;
        for (int i = start; i < text.length(); i++) {
            char c = text.charAt(i);
            if (esc) {
                esc = false;
            } else if (c == '\\') {
                esc = true;
            } else if (c == '"') {
                return i;
            }
        }
        throw new IllegalArgumentException("Unterminated JSON string");
    }

    private static int skipSpaces(String text, int index) {
        while (index < text.length() && Character.isWhitespace(text.charAt(index))) index++;
        return index;
    }

    private static boolean isKnownField(String name) {
        switch (name) {
            case "MANUFACTURER":
            case "MODEL":
            case "FINGERPRINT":
            case "BRAND":
            case "PRODUCT":
            case "DEVICE":
            case "SECURITY_PATCH":
            case "FIRST_API_LEVEL":
            case "HARDWARE":
            case "SDK_INT":
            case "RELEASE":
            case "ID":
            case "INCREMENTAL":
            case "TYPE":
            case "TAGS":
            case "VERSION":
                return true;
            default:
                return false;
        }
    }

    private static void putCanonicalField(Map<String, String> fields, String rawName, String value) {
        String name = canonical(rawName);
        if (!isKnownField(name)) return;
        if (fields.containsKey(name) && !fields.get(name).equals(value)) {
            throw new IllegalArgumentException("Conflicting values for field: " + name);
        }
        fields.put(name, value);
    }

    /**
     * Security patch encoded in a Pixel build ID (CP3A.260905.009 -> 2026-09-05).
     * Used when a profile omits SECURITY_PATCH so the spoofed fingerprint does not
     * stay paired with the device's own patch date.
     */
    public static String securityPatchFromBuildId(String buildId) {
        if (buildId == null) return null;
        int firstDot = buildId.indexOf('.');
        int secondDot = firstDot < 0 ? -1 : buildId.indexOf('.', firstDot + 1);
        if (firstDot < 0 || secondDot != firstDot + 7) return null;
        String yymmdd = buildId.substring(firstDot + 1, secondDot);
        for (int i = 0; i < yymmdd.length(); i++) {
            char c = yymmdd.charAt(i);
            if (c < '0' || c > '9') return null;
        }
        int month = Integer.parseInt(yymmdd.substring(2, 4));
        int day = Integer.parseInt(yymmdd.substring(4, 6));
        if (month < 1 || month > 12 || day < 1 || day > 31) return null;
        return "20" + yymmdd.substring(0, 2) + "-" + yymmdd.substring(2, 4)
                + "-" + yymmdd.substring(4, 6);
    }

    private static JSONObject buildNormalized(Map<String, String> fields, String ownRelease) throws Exception {
        String fingerprint = fields.get("FINGERPRINT");
        if (fingerprint == null || fingerprint.isEmpty()) {
            throw new IllegalArgumentException("Missing FINGERPRINT");
        }
        validateValue("FINGERPRINT", fingerprint);
        Matcher fp = FINGERPRINT_PATTERN.matcher(fingerprint);
        if (!fp.matches()) {
            throw new IllegalArgumentException("Invalid FINGERPRINT structure");
        }

        // Fill BRAND/PRODUCT/DEVICE from FINGERPRINT when omitted in minimal custom files.
        fields.putIfAbsent("BRAND", fp.group(1));
        fields.putIfAbsent("PRODUCT", fp.group(2));
        fields.putIfAbsent("DEVICE", fp.group(3));

        // Explicit RELEASE/ID/INCREMENTAL/TYPE/TAGS must agree with FINGERPRINT.
        String[] fpDerivedNames = {"RELEASE", "ID", "INCREMENTAL", "TYPE", "TAGS"};
        String[] fpDerivedValues = {fp.group(4), fp.group(5), fp.group(6), fp.group(7), fp.group(8)};
        for (int i = 0; i < fpDerivedNames.length; i++) {
            String explicit = fields.get(fpDerivedNames[i]);
            if (explicit != null && !explicit.equals(fpDerivedValues[i])) {
                // Allow numeric release explicitly matching ROM when fingerprint says CANARY.
                if (!("RELEASE".equals(fpDerivedNames[i])
                        && "CANARY".equalsIgnoreCase(fpDerivedValues[i])
                        && NUMERIC_RELEASE.matcher(explicit).matches())) {
                    throw new IllegalArgumentException("Fingerprint conflicts with " + fpDerivedNames[i]);
                }
            }
        }

        String device = fields.get("DEVICE");
        String firstApi = fields.get("FIRST_API_LEVEL");
        firstApi = PixelProfiles.initialSdk(device, firstApi);
        if (firstApi != null) fields.put("FIRST_API_LEVEL", firstApi);

        for (String required : REQUIRED_FIELDS) {
            String val = fields.get(required);
            if (val == null || val.isEmpty()) {
                throw new IllegalArgumentException("Missing required field: " + required);
            }
            validateValue(required, val);
        }

        int parsedFirstApi = Integer.parseInt(fields.get("FIRST_API_LEVEL"));
        if (parsedFirstApi < 1 || parsedFirstApi > MAX_API_LEVEL) {
            throw new IllegalArgumentException("Unsupported FIRST_API_LEVEL");
        }

        String securityPatch = fields.get("SECURITY_PATCH");
        if (securityPatch == null || securityPatch.isEmpty()) {
            securityPatch = securityPatchFromBuildId(fpDerivedValues[1]);
        }
        if (securityPatch != null && !securityPatch.isEmpty()) {
            validateValue("SECURITY_PATCH", securityPatch);
            LocalDate.parse(securityPatch);
        }

        String sdkRaw = fields.get("SDK_INT");
        if (sdkRaw != null && !sdkRaw.isEmpty()) {
            int sdk = Integer.parseInt(sdkRaw);
            if (sdk < 1 || sdk > MAX_API_LEVEL) {
                throw new IllegalArgumentException("Unsupported SDK_INT");
            }
        }

        String hardware = fields.get("HARDWARE");
        if (hardware != null && !hardware.isEmpty()) validateValue("HARDWARE", hardware);

        String release = fpDerivedValues[0];
        if ("CANARY".equalsIgnoreCase(release)) {
            if (ownRelease != null && NUMERIC_RELEASE.matcher(ownRelease).matches()) {
                release = ownRelease;
            } else if (fields.containsKey("RELEASE") && NUMERIC_RELEASE.matcher(fields.get("RELEASE")).matches()) {
                release = fields.get("RELEASE");
            }
        }

        JSONObject result = new JSONObject();
        result.put("MANUFACTURER", fields.get("MANUFACTURER"));
        result.put("MODEL", fields.get("MODEL"));
        result.put("FINGERPRINT", fingerprint);
        result.put("BRAND", fields.get("BRAND"));
        result.put("PRODUCT", fields.get("PRODUCT"));
        result.put("DEVICE", device);
        result.put("FIRST_API_LEVEL", Integer.toString(parsedFirstApi));
        result.put("RELEASE", release);
        result.put("ID", fpDerivedValues[1]);
        result.put("INCREMENTAL", fpDerivedValues[2]);
        result.put("TYPE", fpDerivedValues[3]);
        result.put("TAGS", fpDerivedValues[4]);
        if (securityPatch != null && !securityPatch.isEmpty()) {
            result.put("SECURITY_PATCH", securityPatch);
        }
        if (hardware != null && !hardware.isEmpty()) {
            result.put("HARDWARE", hardware);
        }
        if (sdkRaw != null && !sdkRaw.isEmpty()) {
            result.put("SDK_INT", sdkRaw);
        }
        String version = fields.get("VERSION");
        if (version == null || version.isEmpty()) {
            version = fields.get("MODEL") + " (" + fpDerivedValues[1] + ")";
        }
        result.put("VERSION", version);
        return result;
    }

    private static void validateValue(String name, String value) {
        if (value.trim().isEmpty() || value.length() > 512) {
            throw new IllegalArgumentException("Invalid length for " + name);
        }
        for (int i = 0; i < value.length(); i++) {
            char c = value.charAt(i);
            if (Character.isISOControl(c) || c == '\ufffd') {
                throw new IllegalArgumentException("Invalid control character in " + name);
            }
        }
    }
}
