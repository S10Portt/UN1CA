/*
 * SPDX-License-Identifier: GPL-3.0-or-later
 */
package io.mesalabs.unica;

import android.os.Build;
import android.os.SemSystemProperties;
import java.time.LocalDate;
import java.util.regex.Matcher;
import java.util.regex.Pattern;

/** Validated PIF profile backed by persist.sys.pif.* properties. */
final class PifProfile {
    static final int MAX_API_LEVEL = 37;
    private static final String SENTINEL = "null";
    // Clean-install fallback used until pif_prop_sync seeds the default profile.
    private static final String DEFAULT_FINGERPRINT =
            "google/shiba/shiba:17/CP4A.261205.008.B2/16937301:user/release-keys";
    private static final String DEFAULT_SECURITY_PATCH = "2026-12-05";
    private static final Pattern FINGERPRINT_PATTERN = Pattern.compile(
            "^([^/:\\s]+)/([^/:\\s]+)/([^/:\\s]+):([^/:\\s]+)/([^/:\\s]+)/([^/:\\s]+):([^/:\\s]+)/([^/:\\s]+)$");
    private static final Pattern NUMERIC_RELEASE = Pattern.compile("[0-9]+(?:\\.[0-9]+)*");

    final String fingerprint;
    final String product;
    final String device;
    final String manufacturer;
    final String brand;
    final String model;
    final String release;
    final String incremental;
    final String buildId;
    final String buildType;
    final String buildTags;
    final String securityPatch;
    final Integer firstApiLevel;
    final String hardware;
    final Integer sdkInt;

    private PifProfile(
            String fingerprint,
            String product,
            String device,
            String manufacturer,
            String brand,
            String model,
            String release,
            String incremental,
            String buildId,
            String buildType,
            String buildTags,
            String securityPatch,
            Integer firstApiLevel,
            String hardware,
            Integer sdkInt) {
        this.fingerprint = fingerprint;
        this.product = product;
        this.device = device;
        this.manufacturer = manufacturer;
        this.brand = brand;
        this.model = model;
        this.release = release;
        this.incremental = incremental;
        this.buildId = buildId;
        this.buildType = buildType;
        this.buildTags = buildTags;
        this.securityPatch = securityPatch;
        this.firstApiLevel = firstApiLevel;
        this.hardware = hardware;
        this.sdkInt = sdkInt;
    }

    static PifProfile load(String ownRelease) {
        String fingerprint = readProp("persist.sys.pif.fingerprint");
        String product = readProp("persist.sys.pif.product");
        String device = readProp("persist.sys.pif.device");
        String manufacturer = readProp("persist.sys.pif.manufacturer");
        String brand = readProp("persist.sys.pif.brand");
        String model = readProp("persist.sys.pif.model");
        String release = readProp("persist.sys.pif.release");
        String incremental = readProp("persist.sys.pif.incremental");
        String buildId = readProp("persist.sys.pif.id");
        String buildType = readProp("persist.sys.pif.type");
        String buildTags = readProp("persist.sys.pif.tags");
        String securityPatch = readProp("persist.sys.pif.security_patch");
        String firstApiRaw = readProp("persist.sys.pif.first_api_level");
        String hardware = readProp("persist.sys.pif.hardware");
        String sdkRaw = readProp("persist.sys.pif.sdk_int");
        if (fingerprint == null && product == null && device == null
                && manufacturer == null && brand == null && model == null
                && release == null && incremental == null && buildId == null
                && buildType == null && buildTags == null && securityPatch == null
                && firstApiRaw == null && hardware == null && sdkRaw == null) {
            return defaultProfile(ownRelease);
        }
        return fromValues(
                fingerprint, product, device, manufacturer, brand, model,
                release, incremental, buildId, buildType, buildTags,
                securityPatch, firstApiRaw, hardware, sdkRaw, ownRelease);
    }

    static PifProfile defaultProfile(String ownRelease) {
        // Pixel 8 (shiba) first API 34 -> KeyMint 300: does not require
        // MODULE_HASH(724), which older KeyStore2 providers cannot emit.
        return fromValues(
                DEFAULT_FINGERPRINT, "shiba", "shiba", "Google", "google",
                "Pixel 8", "17", "16937301", "CP4A.261205.008.B2", "user",
                "release-keys", DEFAULT_SECURITY_PATCH, "34", null, null,
                ownRelease);
    }

    static PifProfile fromValues(
            String fingerprint,
            String product,
            String device,
            String manufacturer,
            String brand,
            String model,
            String release,
            String incremental,
            String buildId,
            String buildType,
            String buildTags,
            String securityPatch,
            String firstApiRaw,
            String hardware,
            String sdkRaw,
            String ownRelease) {
        fingerprint = clean(fingerprint);
        product = clean(product);
        device = clean(device);
        manufacturer = clean(manufacturer);
        brand = clean(brand);
        model = clean(model);
        release = clean(release);
        incremental = clean(incremental);
        buildId = clean(buildId);
        buildType = clean(buildType);
        buildTags = clean(buildTags);
        securityPatch = clean(securityPatch);
        hardware = clean(hardware);

        if (fingerprint != null) {
            Matcher m = FINGERPRINT_PATTERN.matcher(fingerprint);
            if (m.matches()) {
                if (brand == null) brand = m.group(1);
                if (product == null) product = m.group(2);
                if (device == null) device = m.group(3);
                if (release == null) release = m.group(4);
                if (buildId == null) buildId = m.group(5);
                if (incremental == null) incremental = m.group(6);
                if (buildType == null) buildType = m.group(7);
                if (buildTags == null) buildTags = m.group(8);
            }
        }

        if ("CANARY".equalsIgnoreCase(release)) {
            if (ownRelease != null && NUMERIC_RELEASE.matcher(ownRelease).matches()) {
                release = ownRelease;
            } else {
                release = null;
            }
        }

        if (securityPatch != null) {
            try {
                LocalDate.parse(securityPatch);
            } catch (RuntimeException ignored) {
                securityPatch = null;
            }
        }

        Integer firstApiLevel = parseApiLevel(firstApiRaw);
        Integer sdkInt = parseApiLevel(sdkRaw);

        return new PifProfile(
                fingerprint, product, device, manufacturer, brand, model,
                release, incremental, buildId, buildType, buildTags,
                securityPatch, firstApiLevel, hardware, sdkInt);
    }

    boolean isEmpty() {
        return fingerprint == null
                && product == null
                && device == null
                && manufacturer == null
                && brand == null
                && model == null
                && release == null
                && incremental == null
                && buildId == null
                && buildType == null
                && buildTags == null
                && securityPatch == null
                && firstApiLevel == null
                && hardware == null
                && sdkInt == null;
    }

    private static String readProp(String key) {
        return clean(SemSystemProperties.get(key, SENTINEL));
    }

    private static String clean(String value) {
        if (value == null) return null;
        String trimmed = value.trim();
        if (trimmed.isEmpty() || SENTINEL.equals(trimmed)) return null;
        return trimmed;
    }

    private static Integer parseApiLevel(String raw) {
        String value = clean(raw);
        if (value == null) return null;
        try {
            int level = Integer.parseInt(value);
            return (level >= 1 && level <= MAX_API_LEVEL) ? level : null;
        } catch (NumberFormatException ignored) {
            return null;
        }
    }

    static String currentRomRelease() {
        return Build.VERSION.RELEASE;
    }
}
