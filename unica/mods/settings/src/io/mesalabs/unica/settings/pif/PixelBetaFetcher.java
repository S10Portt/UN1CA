/*
 * SPDX-FileCopyrightText: crDroid Android Project
 * SPDX-License-Identifier: Apache-2.0
 * Adapted from crDroid PlayIntegrityFix.kt and ColorOS KR PixelBetaFetcher.java:
 * bounded HTTPS transport, explicit Beta/Canary channels, partial OTA header read.
 */
package io.mesalabs.unica.settings.pif;

import java.io.ByteArrayOutputStream;
import java.io.IOException;
import java.io.InputStream;
import java.net.HttpURLConnection;
import java.net.URL;
import java.nio.charset.StandardCharsets;
import java.util.ArrayList;
import java.util.Arrays;
import java.util.Collections;
import java.util.Comparator;
import java.util.HashMap;
import java.util.HashSet;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;
import java.util.Set;
import java.util.TreeMap;
import java.util.TreeSet;
import java.util.concurrent.TimeUnit;
import java.util.regex.Matcher;
import java.util.regex.Pattern;
import org.json.JSONArray;
import org.json.JSONObject;

public final class PixelBetaFetcher {
    static final String GOOGLE = "https://developer.android.com";

    public interface Source {
        String get(String url, boolean partial, String key) throws Exception;
    }

    public static final class Device {
        public final String name;
        public final String code;
        public final String ota;

        public Device(String name, String code, String ota) {
            this.name = name;
            this.code = code;
            this.ota = ota;
        }
    }

    public static final class Catalog {
        public final boolean canary;
        public final List<Device> devices;
        public final String key;

        public Catalog(boolean canary, List<Device> devices, String key) {
            this.canary = canary;
            this.devices = devices;
            this.key = key;
        }
    }

    private final Source source;

    public PixelBetaFetcher() {
        this(PixelBetaFetcher::request);
    }

    public PixelBetaFetcher(Source source) {
        this.source = source;
    }

    private static Matcher match(String regex, String text) {
        return Pattern.compile(regex, Pattern.DOTALL).matcher(text);
    }

    public Catalog discover(boolean canary) throws Exception {
        String versions = source.get(GOOGLE + "/about/versions", false, null);
        TreeSet<Integer> known = new TreeSet<>(Collections.reverseOrder());
        Matcher version = match("(?:https://developer\\.android\\.com)?/about/versions/(\\d+)(?:[\"/])", versions);
        while (version.find()) known.add(Integer.parseInt(version.group(1)));
        if (known.isEmpty()) throw new IOException("Could not fetch Android version list");
        known.add(known.first() + 1);

        Map<String, Device> merged = new LinkedHashMap<>();
        int attempts = 0;
        int matchedVersions = 0;
        for (int v : known) {
            if (++attempts > 4) break;
            if (Thread.currentThread().isInterrupted()) throw new IOException("Cancelled");
            try {
                List<String> pages;
                if (canary) {
                    String landing = source.get(GOOGLE + "/about/versions/" + v, false, null);
                    pages = canaryPages(landing, v);
                } else {
                    String landing = null;
                    try {
                        landing = source.get(GOOGLE + "/about/versions/" + v, false, null);
                    } catch (IOException ignored) { }
                    pages = landing != null
                            ? betaOtaPages(landing, v)
                            : Collections.singletonList("/about/versions/" + v + "/download-ota");
                }
                boolean foundInVersion = false;
                for (String path : pages) {
                    try {
                        List<Device> parsed = parseDevices(source.get(GOOGLE + path, false, null), canary);
                        for (Device d : parsed) {
                            merged.putIfAbsent(d.code, d);
                            foundInVersion = true;
                        }
                    } catch (IOException unavailablePage) {
                        // Try paired/fallback preview or QPR page.
                    }
                }
                if (foundInVersion) {
                    matchedVersions++;
                    // Stop once we have the newest version and, if needed, the preceding active
                    // QPR branch that still publishes bluejay (Pixel 6a), matching PixelOS.
                    if (merged.containsKey("bluejay") || matchedVersions >= 2) break;
                }
            } catch (IOException unavailable) {
                // Preview page may not exist for this version yet.
            }
        }
        if (merged.isEmpty()) {
            throw new IOException("No Pixel devices found for selected channel");
        }
        List<Device> devices = new ArrayList<>(merged.values());
        devices.sort(Comparator.comparing((Device d) -> !"bluejay".equals(d.code))
                .thenComparing(d -> d.name));
        String key = canary ? flashApiKey(source.get("https://flash.android.com", false, null)) : null;
        return new Catalog(canary, devices, key);
    }

    static List<String> betaOtaPages(String landing, int version) {
        List<String> pages = new ArrayList<>();
        Matcher qpr = match("href=\"(?:https://developer\\.android\\.com)?(/about/versions/" + version
                + "/qpr(\\d+)/download-ota)\"", landing);
        TreeMap<Integer, String> byQpr = new TreeMap<>(Collections.reverseOrder());
        while (qpr.find()) {
            byQpr.putIfAbsent(Integer.parseInt(qpr.group(2)), qpr.group(1));
        }
        if (!byQpr.isEmpty()) {
            int maxQpr = byQpr.firstKey();
            for (int probe = maxQpr + 2; probe > maxQpr; probe--) {
                pages.add("/about/versions/" + version + "/qpr" + probe + "/download-ota");
            }
        }
        pages.addAll(byQpr.values());
        String base = "/about/versions/" + version + "/download-ota";
        if (!pages.contains(base)) pages.add(base);
        return pages;
    }

    static List<String> canaryPages(String landing, int version) {
        Matcher pages = match("href=\"(?:https://developer\\.android\\.com)?(/about/versions/" + version
                + "(?:/qpr(\\d+))?/download(?:-ota)?)\"", landing);
        int newest = -1;
        List<String> result = new ArrayList<>();
        while (pages.find()) {
            int qpr = pages.group(2) == null ? 0 : Integer.parseInt(pages.group(2));
            if (qpr > newest) {
                newest = qpr;
                result.clear();
            }
            if (qpr == newest && !result.contains(pages.group(1))) {
                result.add(pages.group(1));
            }
        }
        result.sort(Comparator.comparing(p -> !p.endsWith("-ota")));
        return result;
    }

    static String flashApiKey(String html) throws IOException {
        Matcher config = match("data-client-config=\"([^\"]*)\"", html);
        while (config.find()) {
            Matcher key = match("AIza[0-9A-Za-z_-]{35}", config.group(1));
            if (key.find()) return key.group();
        }
        Matcher key = match("AIza[0-9A-Za-z_-]{35}", html);
        if (key.find()) return key.group();
        throw new IOException("Could not extract Android Flash Tool API key");
    }

    static List<Device> parseDevices(String html, boolean canary) {
        Map<String, Device> found = new LinkedHashMap<>();
        Map<String, String> links = new HashMap<>();
        Matcher download = match("href=\"(https://dl\\.google\\.com/[^\"]*ota/([a-z0-9]+)_beta[^\"]*)\"", html);
        while (download.find()) {
            links.putIfAbsent(download.group(2), download.group(1).replace("&amp;", "&"));
        }
        Matcher row = match("<tr\\b[^>]*id=\"([a-z0-9_]+)\"[^>]*>(.*?)</tr>", html);
        while (row.find()) {
            String code = row.group(1);
            Matcher cell = match("<td[^>]*>(.*?)</td>", row.group(2));
            if (!cell.find()) continue;
            String name = cell.group(1)
                    .replaceAll("<[^>]+>", "")
                    .replace("&nbsp;", " ")
                    .replace("&#39;", "'")
                    .replace("&amp;", "&")
                    .trim();
            if (!name.startsWith("Pixel ") || name.length() > 100) continue;
            String ota = "";
            if (!canary) {
                ota = links.get(code);
                if (ota == null) continue;
            }
            found.putIfAbsent(code, new Device(name, code, ota));
        }
        List<Device> devices = new ArrayList<>(found.values());
        devices.sort(Comparator.comparing((Device d) -> !"bluejay".equals(d.code))
                .thenComparing(d -> d.name));
        return devices;
    }

    public JSONObject download(Catalog catalog, Device device, String ownRelease) throws Exception {
        if (catalog == null || device == null || !catalog.devices.contains(device)) {
            throw new IllegalArgumentException("Invalid device selection");
        }
        String rawJson;
        if (catalog.canary) {
            String url = "https://content-flashstation-pa.googleapis.com/v1/builds?product="
                    + device.code + "_beta&key=" + catalog.key;
            rawJson = fromCanary(device, source.get(url, false, catalog.key));
        } else {
            rawJson = fromOta(device, source.get(device.ota, true, null));
        }
        return PifImport.normalizeJson(rawJson.getBytes(StandardCharsets.UTF_8), ownRelease);
    }

    static String fromOta(Device device, String data) throws Exception {
        Matcher fp = match("(?:^|[\\n\\r])post-build=([^\\r\\n]+)", data);
        Matcher patch = match("(?:^|[\\n\\r])(?:post-)?security-patch-level=([^\\r\\n]+)", data);
        if (!fp.find() || !patch.find()) {
            throw new IOException("Could not parse OTA metadata");
        }
        String fingerprint = fp.group(1).trim();
        if (!fingerprint.startsWith("google/" + device.code + "_beta/" + device.code + ":")
                || !fingerprint.endsWith(":user/release-keys")) {
            throw new IOException("OTA fingerprint does not match selected device");
        }
        return json(device, fingerprint, patch.group(1).trim(), "21");
    }

    static String fromCanary(Device device, String data) throws Exception {
        JSONArray builds = new JSONObject(data).getJSONArray("flashstationBuild");
        JSONObject best = null;
        long rank = -1;
        for (int i = 0; i < builds.length(); i++) {
            JSONObject build = builds.optJSONObject(i);
            if (build == null) continue;
            JSONObject meta = build.optJSONObject("previewMetadata");
            if (meta == null || !meta.optBoolean("canary")) continue;
            String id = build.optString("releaseCandidateName");
            String bid = build.optString("buildId");
            if (!id.matches("[A-Za-z0-9.]{1,80}") || !bid.matches("[0-9]{1,18}")) continue;
            long n = Long.parseLong(bid);
            if (n > rank) {
                rank = n;
                best = build;
            }
        }
        if (best == null) {
            throw new IOException("No Canary build available for selected device");
        }
        Matcher month = match("canary-(\\d{4})(0[1-9]|1[0-2])(?:$|[^0-9])",
                best.getJSONObject("previewMetadata").optString("id"));
        if (!month.find()) {
            throw new IOException("Could not parse Canary build date");
        }
        String patch = month.group(1) + "-" + month.group(2) + "-05";
        String fp = "google/" + device.code + "_beta/" + device.code + ":CANARY/"
                + best.getString("releaseCandidateName") + "/" + best.getString("buildId")
                + ":user/release-keys";
        return json(device, fp, patch, "32");
    }

    private static String json(Device d, String fp, String patch, String firstApi) throws Exception {
        JSONObject j = new JSONObject();
        j.put("MANUFACTURER", "Google");
        j.put("BRAND", "google");
        j.put("MODEL", d.name);
        j.put("PRODUCT", d.code + "_beta");
        j.put("DEVICE", d.code);
        j.put("FINGERPRINT", fp);
        j.put("SECURITY_PATCH", patch);
        j.put("FIRST_API_LEVEL", PixelProfiles.initialSdk(d.code, firstApi));
        return j.toString();
    }

    public static void checkUrl(URL url, boolean partial) throws IOException {
        Set<String> allowed = new HashSet<>(Arrays.asList(
                "developer.android.com",
                "flash.android.com",
                "content-flashstation-pa.googleapis.com",
                "dl.google.com"));
        if (!"https".equals(url.getProtocol())
                || !allowed.contains(url.getHost())
                || url.getUserInfo() != null
                || (url.getPort() != -1 && url.getPort() != 443)
                || (partial != "dl.google.com".equals(url.getHost()))) {
            throw new IOException("Disallowed download URL");
        }
    }

    private static String request(String address, boolean partial, String key) throws Exception {
        URL url = new URL(address);
        long deadline = System.nanoTime() + TimeUnit.SECONDS.toNanos(25);
        for (int redirects = 0; redirects < 4; redirects++) {
            checkUrl(url, partial);
            HttpURLConnection conn = (HttpURLConnection) url.openConnection();
            conn.setInstanceFollowRedirects(false);
            conn.setConnectTimeout(8000);
            conn.setReadTimeout(10000);
            conn.setRequestProperty("User-Agent", "UN1CA-PixelMetadata/1.0");
            if (partial) conn.setRequestProperty("Range", "bytes=0-16383");
            if (key != null && "content-flashstation-pa.googleapis.com".equals(url.getHost())) {
                conn.setRequestProperty("Referer", "https://flash.android.com");
                conn.setRequestProperty("X-Goog-Api-Key", key);
            }
            try {
                int status = conn.getResponseCode();
                if (status >= 300 && status <= 308 && status != 304) {
                    String location = conn.getHeaderField("Location");
                    if (location == null) throw new IOException("Invalid redirect");
                    url = new URL(url, location);
                    continue;
                }
                if (status != 200 && !(partial && status == 206)) {
                    throw new IOException("HTTP error " + status);
                }
                if (status == 206 && !String.valueOf(conn.getHeaderField("Content-Range")).startsWith("bytes 0-")) {
                    throw new IOException("Invalid OTA Content-Range");
                }
                int limit = partial ? 16384 : 4 * 1024 * 1024;
                try (InputStream input = conn.getInputStream();
                     ByteArrayOutputStream bytes = new ByteArrayOutputStream()) {
                    byte[] buffer = new byte[4096];
                    while (true) {
                        if (Thread.currentThread().isInterrupted() || System.nanoTime() > deadline) {
                            throw new IOException("Download timed out");
                        }
                        int remaining = limit - bytes.size();
                        if (partial && remaining == 0) break;
                        int n = input.read(buffer, 0, Math.min(buffer.length, remaining + (partial ? 0 : 1)));
                        if (n == -1) break;
                        if (n > remaining) throw new IOException("Response size limit exceeded");
                        bytes.write(buffer, 0, n);
                    }
                    return new String(bytes.toByteArray(), partial ? StandardCharsets.ISO_8859_1 : StandardCharsets.UTF_8);
                }
            } finally {
                conn.disconnect();
            }
        }
        throw new IOException("Too many redirects");
    }
}
