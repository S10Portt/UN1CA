/*
 * SPDX-FileCopyrightText: PixelOS
 * SPDX-License-Identifier: Apache-2.0
 *
 * Pixel fingerprint catalog fetch, modelled on PixelOS PixelDeviceRepository.
 */
package io.mesalabs.unica.settings.pif;

import java.io.ByteArrayOutputStream;
import java.io.IOException;
import java.io.InputStream;
import java.net.HttpURLConnection;
import java.net.URL;
import java.nio.charset.StandardCharsets;
import java.time.LocalDate;
import java.util.ArrayList;
import java.util.Collections;
import java.util.HashMap;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Locale;
import java.util.Map;
import java.util.regex.Pattern;
import org.json.JSONArray;
import org.json.JSONObject;

public final class PixelBetaFetcher {
    static final String CATALOG_URL =
            "https://raw.githubusercontent.com/PixelOS-External/pixel_catalog/main/catalog.json";
    static final String ALLOWED_HOST = "raw.githubusercontent.com";
    /**
     * Recommended profile: Pixel 8 (shiba), first API 34 -> KeyMint 300.
     * Avoids MODULE_HASH(724), which older KeyStore2 providers may not expose.
     */
    public static final String RECOMMENDED_CODENAME = "shiba";
    private static final Profile RECOMMENDED_PROFILE = new Profile(
            "shiba", "Pixel 8", "google", "shiba", "shiba",
            "google/shiba/shiba:17/CP4A.261205.008.B2/16937301:user/release-keys",
            "CP4A.261205.008.B2", "2026-12-05", "2026-11-21", false, "34");
    private static final int CATALOG_MAX_BYTES = 1024 * 1024;
    private static final int CATALOG_MAX_PROFILES = 256;
    private static final int CATALOG_MAX_NAMES = 64;
    private static final Pattern FINGERPRINT_PATTERN = Pattern.compile(
            "^[^/]+/[^/]+/[^:]+:[^/]+/[^/]+/[^:]+:[^/]+/[^:]+$");

    public interface Source {
        String get(String url) throws Exception;
    }

    public static final class Profile {
        public final String codename;
        public final String model;
        public final String brand;
        public final String device;
        public final String product;
        public final String fingerprint;
        public final String buildId;
        public final String securityPatch;
        public final String releaseDate;
        public final boolean isCanary;
        public final String initialSdk;

        Profile(String codename, String model, String brand, String device, String product,
                String fingerprint, String buildId, String securityPatch, String releaseDate,
                boolean isCanary, String initialSdk) {
            this.codename = codename;
            this.model = model;
            this.brand = brand;
            this.device = device;
            this.product = product;
            this.fingerprint = fingerprint;
            this.buildId = buildId;
            this.securityPatch = securityPatch;
            this.releaseDate = releaseDate;
            this.isCanary = isCanary;
            this.initialSdk = initialSdk;
        }
    }

    public static final class Catalog {
        public final List<Profile> profiles;
        public final String defaultCodename;
        public final String defaultInitialSdk;
        public final List<String> generationOrder;
        public final List<String> pickerOrder;
        public final Map<String, String> models;
        public final Map<String, String> initialSdk;

        Catalog(List<Profile> profiles, String defaultCodename, String defaultInitialSdk,
                List<String> generationOrder, List<String> pickerOrder,
                Map<String, String> models, Map<String, String> initialSdk) {
            this.profiles = Collections.unmodifiableList(profiles);
            this.defaultCodename = defaultCodename;
            this.defaultInitialSdk = defaultInitialSdk;
            this.generationOrder = Collections.unmodifiableList(generationOrder);
            this.pickerOrder = Collections.unmodifiableList(pickerOrder);
            this.models = Collections.unmodifiableMap(models);
            this.initialSdk = Collections.unmodifiableMap(initialSdk);
        }

        public Catalog withRecommended() {
            List<Profile> ordered = new ArrayList<>(profiles.size() + 1);
            ordered.add(RECOMMENDED_PROFILE);
            for (Profile profile : profiles) {
                if (!RECOMMENDED_CODENAME.equals(profile.codename)) ordered.add(profile);
            }
            return new Catalog(ordered, RECOMMENDED_CODENAME, defaultInitialSdk,
                    generationOrder, pickerOrder, models, initialSdk);
        }
    }

    public static Profile recommendedProfile() {
        return RECOMMENDED_PROFILE;
    }

    private final Source source;

    public PixelBetaFetcher() {
        this(PixelBetaFetcher::request);
    }

    public PixelBetaFetcher(Source source) {
        this.source = source;
    }

    public Catalog discover() throws Exception {
        String body = source.get(CATALOG_URL);
        if (body == null) throw new IOException("Empty Pixel catalog");
        return parseCatalog(body);
    }

    public JSONObject download(Catalog catalog, Profile profile, String ownRelease) throws Exception {
        if (catalog == null || profile == null || !catalog.profiles.contains(profile)) {
            throw new IllegalArgumentException("Invalid device selection");
        }
        String brand = profile.brand == null ? "" : profile.brand;
        String manufacturer = brand.isEmpty()
                ? ""
                : brand.substring(0, 1).toUpperCase(Locale.US) + brand.substring(1);
        JSONObject json = new JSONObject();
        json.put("MANUFACTURER", manufacturer);
        json.put("BRAND", brand);
        json.put("MODEL", profile.model);
        json.put("PRODUCT", profile.product);
        json.put("DEVICE", profile.device);
        json.put("FINGERPRINT", profile.fingerprint);
        if (profile.securityPatch != null && !profile.securityPatch.isEmpty()) {
            json.put("SECURITY_PATCH", profile.securityPatch);
        }
        String initialSdk = profile.initialSdk;
        if (initialSdk == null || !initialSdk.matches("\\d{1,3}")) {
            initialSdk = catalog.initialSdk.get(profile.device);
        }
        if (initialSdk == null) initialSdk = catalog.defaultInitialSdk;
        if (initialSdk != null && initialSdk.matches("\\d{1,3}")) {
            json.put("FIRST_API_LEVEL", initialSdk);
        }
        if (profile.buildId != null && !profile.buildId.isEmpty()) {
            json.put("VERSION", profile.model + " (" + profile.buildId + ")");
        }
        return PifImport.normalizeJson(json.toString().getBytes(StandardCharsets.UTF_8), ownRelease);
    }

    static Catalog parseCatalog(String body) throws Exception {
        String input = body.startsWith("\ufeff") ? body.substring(1) : body;
        JSONObject root = new JSONObject(input.trim());
        JSONArray canary = root.optJSONArray("profiles");
        JSONArray stable = root.optJSONArray("stable");
        if (canary == null && stable == null) {
            throw new IllegalArgumentException("catalog has no profiles");
        }
        String defaultInitialSdk = validSdk(root.optString("default_initial_sdk", ""));
        List<String> generationOrder = readCodenameList(root, "generation_order");
        List<String> pickerOrder = readCodenameList(root, "picker_order");
        Map<String, String> models = readStringMap(root, "models", false);
        Map<String, String> initialSdk = readStringMap(root, "initial_sdk", true);
        String defaultCodename = codenameOrNull(root.optString("default_codename", ""));

        Map<String, Profile> chosen = new LinkedHashMap<>();
        List<Profile> all = new ArrayList<>();
        addCatalogEntries(all, canary, models, initialSdk, defaultInitialSdk);
        addCatalogEntries(all, stable, models, initialSdk, defaultInitialSdk);
        for (Profile profile : all) {
            Profile existing = chosen.get(profile.codename);
            if (existing == null || (profile.isCanary && !existing.isCanary)) {
                chosen.put(profile.codename, profile);
            }
        }
        List<Profile> profiles = new ArrayList<>(chosen.values());
        if (profiles.isEmpty()) throw new IllegalArgumentException("catalog has no profiles");
        return new Catalog(profiles, defaultCodename, defaultInitialSdk, generationOrder,
                pickerOrder, models, initialSdk);
    }

    private static void addCatalogEntries(List<Profile> out, JSONArray arr,
            Map<String, String> models, Map<String, String> initialSdk, String defaultSdk) {
        if (arr == null) return;
        for (int i = 0; i < arr.length() && out.size() < CATALOG_MAX_PROFILES; i++) {
            JSONObject entry = arr.optJSONObject(i);
            if (entry == null) continue;
            Profile profile = profileFromEntry(entry, models, initialSdk, defaultSdk);
            if (profile != null) out.add(profile);
        }
    }

    private static Profile profileFromEntry(JSONObject entry, Map<String, String> models,
            Map<String, String> initialSdk, String defaultSdk) {
        String codename = codenameOrNull(entry.optString("codename", ""));
        String fingerprint = entry.optString("fingerprint", "").trim();
        if (codename == null || !isValidFingerprint(fingerprint)) return null;
        String model = entry.optString("model", "").trim();
        if (model.isEmpty()) {
            String named = models.get(codename);
            model = named == null ? codename : named;
        }
        if (model.length() > 100) model = model.substring(0, 100);
        String brand = entry.optString("brand", "").trim();
        if (brand.isEmpty()) brand = "google";
        String device = entry.optString("device", "").trim();
        if (device.isEmpty()) device = codename;
        String product = entry.optString("product", "").trim();
        if (product.isEmpty()) product = device;
        String buildId = entry.optString("buildId", "").trim();
        String securityPatch = entry.optString("securityPatch", "").trim();
        if (!isValidPatch(securityPatch)) {
            securityPatch = PifImport.securityPatchFromBuildId(buildId);
        }
        if (securityPatch == null) securityPatch = "";
        String releaseDate = entry.optString("releaseDate", "").trim();
        if (releaseDate.isEmpty()) releaseDate = null;
        String sdk = validSdk(entry.optString("initialSdk", ""));
        if (sdk == null) sdk = initialSdk.get(device);
        if (sdk == null) sdk = defaultSdk;
        if (!isSafeDeviceValue(brand, 64) || !isSafeDeviceValue(device, 64)
                || !isSafeDeviceValue(product, 100) || !isSafeDeviceValue(buildId, 100)) {
            return null;
        }
        return new Profile(codename, model, brand, device, product, fingerprint, buildId,
                securityPatch, releaseDate, entry.optBoolean("isCanary", false), sdk);
    }

    static boolean isValidFingerprint(String fp) {
        return fp != null && fp.length() <= 512 && FINGERPRINT_PATTERN.matcher(fp).matches();
    }

    private static boolean isValidPatch(String value) {
        if (value == null || !value.matches("\\d{4}-\\d{2}-\\d{2}")) return false;
        try {
            LocalDate.parse(value);
            return true;
        } catch (RuntimeException ignored) {
            return false;
        }
    }

    private static boolean isSafeDeviceValue(String value, int max) {
        if (value == null || value.length() > max) return false;
        for (int i = 0; i < value.length(); i++) {
            char c = value.charAt(i);
            if (Character.isISOControl(c)) return false;
        }
        return true;
    }

    private static String validSdk(String raw) {
        if (raw == null) return null;
        String value = raw.trim();
        return value.matches("\\d{1,3}") ? value : null;
    }

    private static String codenameOrNull(String raw) {
        String name = raw == null ? "" : raw.trim();
        if (name.isEmpty() || name.length() > 40) return null;
        for (int i = 0; i < name.length(); i++) {
            char c = name.charAt(i);
            boolean ok = (c >= 'A' && c <= 'Z') || (c >= 'a' && c <= 'z')
                    || (c >= '0' && c <= '9') || c == '_' || c == '-';
            if (!ok) return null;
        }
        return name;
    }

    private static List<String> readCodenameList(JSONObject root, String key) {
        JSONArray arr = root.optJSONArray(key);
        if (arr == null) return new ArrayList<>();
        List<String> out = new ArrayList<>();
        for (int i = 0; i < arr.length() && out.size() < CATALOG_MAX_NAMES; i++) {
            String name = codenameOrNull(arr.optString(i, ""));
            if (name != null && !out.contains(name)) out.add(name);
        }
        return out;
    }

    private static Map<String, String> readStringMap(JSONObject root, String key, boolean sdk) {
        JSONObject obj = root.optJSONObject(key);
        Map<String, String> out = new HashMap<>();
        if (obj == null) return out;
        JSONArray names = obj.names();
        if (names == null) return out;
        for (int i = 0; i < names.length() && out.size() < CATALOG_MAX_NAMES; i++) {
            String rawName = names.optString(i, "");
            String name = codenameOrNull(rawName);
            if (name == null) continue;
            String value = obj.optString(rawName, "").trim();
            if (sdk) {
                String valid = validSdk(value);
                if (valid != null) out.put(name, valid);
            } else if (!value.isEmpty() && isSafeDeviceValue(value, 40)) {
                out.put(name, value);
            }
        }
        return out;
    }

    public static void checkUrl(URL url) throws IOException {
        if (url == null || !"https".equals(url.getProtocol())
                || !ALLOWED_HOST.equals(url.getHost())
                || url.getUserInfo() != null
                || (url.getPort() != -1 && url.getPort() != 443)
                || !CATALOG_URL.equals(url.toString())) {
            throw new IOException("Disallowed catalog URL");
        }
    }

    private static String request(String address) throws Exception {
        URL url = new URL(address);
        checkUrl(url);
        HttpURLConnection conn = (HttpURLConnection) url.openConnection();
        try {
            conn.setInstanceFollowRedirects(false);
            conn.setConnectTimeout(15000);
            conn.setReadTimeout(15000);
            conn.setRequestProperty("User-Agent", "UN1CA-PixelCatalog/1.0");
            conn.setRequestProperty("Accept", "application/json");
            int status = conn.getResponseCode();
            if (status != 200) throw new IOException("HTTP error " + status);
            try (InputStream input = conn.getInputStream();
                 ByteArrayOutputStream bytes = new ByteArrayOutputStream()) {
                byte[] buffer = new byte[4096];
                while (true) {
                    int remaining = CATALOG_MAX_BYTES - bytes.size();
                    int n = input.read(buffer, 0, Math.min(buffer.length, remaining + 1));
                    if (n == -1) break;
                    if (n > remaining) throw new IOException("catalog too large");
                    bytes.write(buffer, 0, n);
                }
                return new String(bytes.toByteArray(), StandardCharsets.UTF_8);
            }
        } finally {
            conn.disconnect();
        }
    }
}
