# SPDX-License-Identifier: GPL-3.0-or-later
"""Unit and host-JVM tests for UN1CA PIF fetching and ColorOS-style keybox hooks."""
import os
from pathlib import Path
import re
import subprocess
import tempfile
import unittest
import xml.etree.ElementTree as ET

ROOT = Path(__file__).resolve().parents[2]
SDK_CANDIDATES = [
    Path(os.environ["ANDROID_HOME"]) if "ANDROID_HOME" in os.environ else None,
    Path(os.environ["ANDROID_SDK_ROOT"]) if "ANDROID_SDK_ROOT" in os.environ else None,
    Path.home() / "Android/Sdk",
]


def find_kxml2():
    for base in SDK_CANDIDATES:
        if base is None:
            continue
        jar = base / "cmdline-tools/latest/lib/external/net/sf/kxml/kxml2/2.3.0/kxml2-2.3.0.jar"
        if jar.is_file():
            return jar
    return None


JSON_SHIM = r"""package org.json;
import java.util.*;

public class JSONException extends Exception {
    public JSONException(String msg) { super(msg); }
}

public class JSONArray {
    final List<Object> items = new ArrayList<>();
    public JSONArray() {}
    public int length() { return items.size(); }
    public JSONObject optJSONObject(int i) {
        if (i < 0 || i >= items.size()) return null;
        Object v = items.get(i);
        return v instanceof JSONObject ? (JSONObject) v : null;
    }
    public String optString(int i) { return optString(i, ""); }
    public String optString(int i, String def) {
        if (i < 0 || i >= items.size()) return def;
        Object v = items.get(i);
        return v == null ? def : String.valueOf(v);
    }
}

public class JSONObject {
    private final LinkedHashMap<String, Object> map = new LinkedHashMap<>();
    public JSONObject() {}
    public JSONObject(String source) throws JSONException {
        Parser p = new Parser(source);
        Object obj = p.readValue();
        p.skipWs();
        if (!(obj instanceof JSONObject) || p.pos != p.s.length()) {
            throw new JSONException("Invalid JSON object");
        }
        this.map.putAll(((JSONObject) obj).map);
    }
    public JSONObject put(String key, Object val) throws JSONException {
        map.put(key, val);
        return this;
    }
    public Iterator<String> keys() { return map.keySet().iterator(); }
    public Object get(String key) throws JSONException {
        if (!map.containsKey(key)) throw new JSONException("Missing " + key);
        return map.get(key);
    }
    public String getString(String key) throws JSONException {
        Object v = get(key);
        return String.valueOf(v);
    }
    public String optString(String key) { return optString(key, ""); }
    public String optString(String key, String def) {
        Object v = map.get(key);
        return v == null ? def : String.valueOf(v);
    }
    public boolean optBoolean(String key) { return optBoolean(key, false); }
    public boolean optBoolean(String key, boolean def) {
        Object v = map.get(key);
        return v instanceof Boolean ? (Boolean) v : def;
    }
    public JSONObject optJSONObject(String key) {
        Object v = map.get(key);
        return v instanceof JSONObject ? (JSONObject) v : null;
    }
    public JSONArray optJSONArray(String key) {
        Object v = map.get(key);
        return v instanceof JSONArray ? (JSONArray) v : null;
    }
    public JSONArray names() {
        JSONArray arr = new JSONArray();
        for (String key : map.keySet()) arr.items.add(key);
        return arr;
    }
    public JSONArray getJSONArray(String key) throws JSONException {
        Object v = get(key);
        if (!(v instanceof JSONArray)) throw new JSONException("Not array: " + key);
        return (JSONArray) v;
    }
    public JSONObject getJSONObject(String key) throws JSONException {
        Object v = get(key);
        if (!(v instanceof JSONObject)) throw new JSONException("Not object: " + key);
        return (JSONObject) v;
    }
    public boolean has(String key) { return map.containsKey(key); }
    @Override public String toString() {
        StringBuilder sb = new StringBuilder("{");
        boolean first = true;
        for (Map.Entry<String, Object> e : map.entrySet()) {
            if (!first) sb.append(',');
            first = false;
            sb.append('"').append(escape(e.getKey())).append("\":");
            Object v = e.getValue();
            if (v instanceof String) sb.append('"').append(escape((String) v)).append('"');
            else sb.append(String.valueOf(v));
        }
        return sb.append('}').toString();
    }
    private static String escape(String s) {
        return s.replace("\\", "\\\\").replace("\"", "\\\"").replace("\n", "\\n").replace("\r", "\\r");
    }
    private static final class Parser {
        final String s;
        int pos;
        Parser(String s) { this.s = s; }
        void skipWs() { while (pos < s.length() && Character.isWhitespace(s.charAt(pos))) pos++; }
        Object readValue() throws JSONException {
            skipWs();
            if (pos >= s.length()) throw new JSONException("EOF");
            char c = s.charAt(pos);
            if (c == '{') return readObject();
            if (c == '[') return readArray();
            if (c == '"') return readString();
            if (s.startsWith("true", pos)) { pos += 4; return Boolean.TRUE; }
            if (s.startsWith("false", pos)) { pos += 5; return Boolean.FALSE; }
            if (s.startsWith("null", pos)) { pos += 4; return null; }
            return readNumber();
        }
        JSONObject readObject() throws JSONException {
            JSONObject obj = new JSONObject();
            pos++;
            skipWs();
            if (pos < s.length() && s.charAt(pos) == '}') { pos++; return obj; }
            while (true) {
                skipWs();
                String k = readString();
                skipWs();
                if (pos >= s.length() || s.charAt(pos++) != ':') throw new JSONException("Expected :");
                Object v = readValue();
                obj.map.put(k, v);
                skipWs();
                if (pos >= s.length()) throw new JSONException("Unterminated object");
                char next = s.charAt(pos++);
                if (next == '}') return obj;
                if (next != ',') throw new JSONException("Expected , or }");
            }
        }
        JSONArray readArray() throws JSONException {
            JSONArray arr = new JSONArray();
            pos++;
            skipWs();
            if (pos < s.length() && s.charAt(pos) == ']') { pos++; return arr; }
            while (true) {
                arr.items.add(readValue());
                skipWs();
                if (pos >= s.length()) throw new JSONException("Unterminated array");
                char next = s.charAt(pos++);
                if (next == ']') return arr;
                if (next != ',') throw new JSONException("Expected , or ]");
            }
        }
        String readString() throws JSONException {
            if (pos >= s.length() || s.charAt(pos++) != '"') throw new JSONException("Expected \"");
            StringBuilder sb = new StringBuilder();
            while (pos < s.length()) {
                char c = s.charAt(pos++);
                if (c == '"') return sb.toString();
                if (c == '\\') {
                    if (pos >= s.length()) throw new JSONException("Bad escape");
                    char e = s.charAt(pos++);
                    if (e == '"' || e == '\\' || e == '/') sb.append(e);
                    else if (e == 'n') sb.append('\n');
                    else if (e == 'r') sb.append('\r');
                    else if (e == 't') sb.append('\t');
                    else if (e == 'u') {
                        sb.append((char) Integer.parseInt(s.substring(pos, pos + 4), 16));
                        pos += 4;
                    } else throw new JSONException("Bad escape");
                } else {
                    sb.append(c);
                }
            }
            throw new JSONException("Unterminated string");
        }
        Number readNumber() throws JSONException {
            int start = pos;
            while (pos < s.length() && "0123456789+-eE.".indexOf(s.charAt(pos)) >= 0) pos++;
            String tok = s.substring(start, pos);
            try {
                if (tok.contains(".") || tok.contains("e") || tok.contains("E")) return Double.valueOf(tok);
                return Long.valueOf(tok);
            } catch (NumberFormatException e) {
                throw new JSONException("Bad number: " + tok);
            }
        }
    }
}
"""

HOST_TEST_DRIVER = r"""package io.mesalabs.unica;

import io.mesalabs.unica.settings.keybox.KeyboxImport;
import io.mesalabs.unica.settings.pif.PifImport;
import io.mesalabs.unica.settings.pif.PixelBetaFetcher;
import io.mesalabs.unica.settings.pif.PixelProfiles;
import java.io.ByteArrayInputStream;
import java.io.File;
import java.math.BigInteger;
import java.net.URL;
import java.nio.charset.StandardCharsets;
import java.nio.file.Files;
import java.security.KeyPair;
import java.security.KeyPairGenerator;
import java.security.PrivateKey;
import java.security.cert.Certificate;
import java.security.cert.CertificateFactory;
import java.security.cert.X509Certificate;
import java.security.spec.ECGenParameterSpec;
import java.security.spec.RSAKeyGenParameterSpec;
import java.util.ArrayList;
import java.util.Arrays;
import java.util.Base64;
import java.util.Collections;
import java.util.Date;
import java.util.HashMap;
import java.util.List;
import java.util.Map;
import javax.security.auth.x500.X500Principal;
import org.json.JSONObject;

public final class HostTestDriver {
    public static final class FakeVal {
        Integer algorithm, integer, purpose, digest, padding, ecCurve, secLevel, hwAuthType;
        Long longInt, dateTime;
        Boolean boolVal;
        byte[] blob;
        public int getAlgorithm() { return algorithm; }
        public int getInteger() { return integer; }
        public int getKeyPurpose() { return purpose; }
        public int getDigest() { return digest; }
        public int getPaddingMode() { return padding; }
        public int getEcCurve() { return ecCurve; }
        public int getSecurityLevel() { return secLevel; }
        public int getHardwareAuthenticatorType() { return hwAuthType; }
        public long getLongInteger() { return longInt; }
        public long getDateTime() { return dateTime; }
        public boolean getBoolValue() { return boolVal; }
        public byte[] getBlob() { return blob; }
    }

    public static final class FakeParam {
        public final int tag;
        public final FakeVal value;
        FakeParam(int tag, FakeVal value) { this.tag = tag; this.value = value; }
    }

    public static final class FakeDescriptor {
        public int domain;
        public String alias;
        FakeDescriptor(int domain, String alias) { this.domain = domain; this.alias = alias; }
    }

    private static FakeParam pAlg(int v) { FakeVal f = new FakeVal(); f.algorithm = v; return new FakeParam(0x10000002, f); }
    private static FakeParam pSize(int v) { FakeVal f = new FakeVal(); f.integer = v; return new FakeParam(0x30000003, f); }
    private static FakeParam pPurpose(int v) { FakeVal f = new FakeVal(); f.purpose = v; return new FakeParam(0x20000001, f); }
    private static FakeParam pDigest(int v) { FakeVal f = new FakeVal(); f.digest = v; return new FakeParam(0x20000005, f); }
    private static FakeParam pTaggedDigest(int tag, int v) { FakeVal f = new FakeVal(); f.digest = v; return new FakeParam(tag, f); }
    private static FakeParam pPadding(int v) { FakeVal f = new FakeVal(); f.padding = v; return new FakeParam(0x20000006, f); }
    private static FakeParam pCurve(int v) { FakeVal f = new FakeVal(); f.ecCurve = v; return new FakeParam(0x1000000a, f); }
    private static FakeParam pExp(long v) { FakeVal f = new FakeVal(); f.longInt = v; return new FakeParam(0x500000c8, f); }
    private static FakeParam pNoAuth() { FakeVal f = new FakeVal(); f.boolVal = Boolean.TRUE; return new FakeParam(0x700001f7, f); }
    private static FakeParam pBlob(int tag, byte[] b) { FakeVal f = new FakeVal(); f.blob = b; return new FakeParam(tag, f); }
    private static FakeParam pBool(int tag, boolean b) { FakeVal f = new FakeVal(); f.boolVal = b; return new FakeParam(tag, f); }

    private static void check(boolean cond, String msg) {
        if (!cond) throw new AssertionError("FAILED: " + msg);
    }

    private static String bytesToHex(byte[] bytes) {
        StringBuilder sb = new StringBuilder(bytes.length * 2);
        for (byte b : bytes) sb.append(String.format("%02x", b & 0xff));
        return sb.toString();
    }

    private static String pem(String label, byte[] der) {
        return "-----BEGIN " + label + "-----\n"
                + Base64.getMimeEncoder(64, new byte[]{10}).encodeToString(der)
                + "\n-----END " + label + "-----";
    }

    private static X509Certificate selfSigned(KeyPair kp, String dn) throws Exception {
        // Build a valid self-signed CA cert by using X509CertBuilder with a temporary issuer DN.
        // We sign tbs using kp.getPrivate() and subject=issuer=dn.
        X509Certificate stub = new DummyDnCert(new X500Principal(dn), kp.getPublic());
        byte[] der = X509CertBuilder.buildAttestedLeaf(
                kp.getPublic(),
                BigInteger.valueOf(1001),
                new X500Principal(dn).getEncoded(),
                new Date(System.currentTimeMillis() - 86400_000L),
                new Date(System.currentTimeMillis() + 365L * 86400_000L),
                stub,
                kp.getPrivate(),
                0x06,
                null);
        return (X509Certificate) CertificateFactory.getInstance("X.509")
                .generateCertificate(new ByteArrayInputStream(der));
    }

    private static X509Certificate issuedCert(KeyPair subjectKp, String dn, X509Certificate caCert, PrivateKey caKey) throws Exception {
        byte[] der = X509CertBuilder.buildAttestedLeaf(
                subjectKp.getPublic(),
                BigInteger.valueOf(2002),
                new X500Principal(dn).getEncoded(),
                new Date(System.currentTimeMillis() - 86400_000L),
                new Date(System.currentTimeMillis() + 365L * 86400_000L),
                caCert,
                caKey,
                0x80,
                null);
        return (X509Certificate) CertificateFactory.getInstance("X.509")
                .generateCertificate(new ByteArrayInputStream(der));
    }

    public static void main(String[] args) throws Exception {
        testPixelBetaFetcher();
        testPifImportAndProfile();
        testPlayIntegrityPropOverrides();
        testKeyboxImportAndProvider();
        testAttestationAndX509Builder();
        testRequestPolicyAndScope();
        testKeyboxHardwareSanitization();
        testAnimationScaleGuard();
        testKeyMintManifestParser();
        System.out.println("ALL HOST JVM TESTS PASSED");
    }

    private static void testPixelBetaFetcher() throws Exception {
        // Verify URL security checks
        PixelBetaFetcher.checkUrl(new URL(
                "https://raw.githubusercontent.com/PixelOS-External/pixel_catalog/main/catalog.json"));
        boolean rejected = false;
        try { PixelBetaFetcher.checkUrl(new URL(
                "http://raw.githubusercontent.com/PixelOS-External/pixel_catalog/main/catalog.json")); }
        catch (Exception e) { rejected = true; }
        check(rejected, "HTTP catalog URL must be rejected");
        rejected = false;
        try { PixelBetaFetcher.checkUrl(new URL("https://evil.example.com/catalog.json")); }
        catch (Exception e) { rejected = true; }
        check(rejected, "Unknown host must be rejected");
        rejected = false;
        try { PixelBetaFetcher.checkUrl(new URL(
                "https://raw.githubusercontent.com/Other/repo/main/catalog.json")); }
        catch (Exception e) { rejected = true; }
        check(rejected, "Other catalog repo must be rejected");

        String catalog = "{"
                + "\"default_codename\":\"grizzly\",\"default_initial_sdk\":\"37\","
                + "\"generation_order\":[\"grizzly\",\"cubs\"],"
                + "\"picker_order\":[\"grizzly\",\"cubs\",\"oriole\"],"
                + "\"models\":{\"grizzly\":\"Pixel 11 Pro\",\"oriole\":\"Pixel 6\"},"
                + "\"initial_sdk\":{\"grizzly\":\"37\",\"oriole\":\"31\"},"
                + "\"profiles\":["
                + "{\"codename\":\"grizzly\",\"model\":\"Pixel 11 Pro\",\"brand\":\"google\","
                + "\"device\":\"grizzly\",\"product\":\"grizzly_beta\","
                + "\"fingerprint\":\"google/grizzly_beta/grizzly:DEV/DP21.261204.009/17239458:user/release-keys\","
                + "\"buildId\":\"DP21.261204.009\",\"securityPatch\":\"2026-12-05\","
                + "\"releaseDate\":\"2026-12-17\",\"isCanary\":false,\"initialSdk\":\"37\"},"
                + "{\"codename\":\"cubs\",\"model\":\"Pixel 11\",\"brand\":\"google\","
                + "\"device\":\"cubs\",\"product\":\"cubs_beta\","
                + "\"fingerprint\":\"google/cubs_beta/cubs:DEV/DP21.261204.009/17239458:user/release-keys\","
                + "\"buildId\":\"DP21.261204.009\",\"securityPatch\":\"2026-12-05\","
                + "\"releaseDate\":\"2026-12-17\",\"isCanary\":true,\"initialSdk\":\"37\"}],"
                + "\"stable\":["
                + "{\"codename\":\"grizzly\",\"model\":\"Pixel 11 Pro\",\"brand\":\"google\","
                + "\"device\":\"grizzly\",\"product\":\"grizzly\","
                + "\"fingerprint\":\"google/grizzly/grizzly:17/CP4A.261205.008.A2/16938170:user/release-keys\","
                + "\"buildId\":\"CP4A.261205.008.A2\",\"securityPatch\":\"2026-12-05\","
                + "\"isCanary\":false},"
                + "{\"codename\":\"oriole\",\"model\":\"Pixel 6\",\"brand\":\"google\","
                + "\"device\":\"oriole\",\"product\":\"oriole\","
                + "\"fingerprint\":\"google/oriole/oriole:17/CP3A.261005.002.A2/16701390:user/release-keys\","
                + "\"buildId\":\"CP3A.261005.002.A2\",\"securityPatch\":\"2026-10-05\"}]"
                + "}";
        PixelBetaFetcher fetcher = new PixelBetaFetcher(url -> {
            check(url.equals("https://raw.githubusercontent.com/PixelOS-External/pixel_catalog/main/catalog.json"),
                    "catalog URL requested");
            return catalog;
        });
        PixelBetaFetcher.Catalog cat = fetcher.discover();
        check(cat.profiles.size() == 3, "Canary/beta entry must win duplicate stable entry");
        check("grizzly".equals(cat.defaultCodename), "default codename read");
        check("grizzly".equals(cat.profiles.get(0).codename), "catalog order preserved");
        check("37".equals(cat.profiles.get(0).initialSdk), "initialSdk read");
        check("31".equals(cat.profiles.get(2).initialSdk), "initial_sdk table fills missing entry sdk");
        JSONObject profile = fetcher.download(cat, cat.profiles.get(0), "17");
        check("Pixel 11 Pro".equals(profile.getString("MODEL")), "model");
        check("Google".equals(profile.getString("MANUFACTURER")), "manufacturer from brand");
        check("37".equals(profile.getString("FIRST_API_LEVEL")), "initial sdk");
        check("DP21.261204.009".equals(profile.getString("ID")), "build id");
        check("DEV".equals(profile.getString("RELEASE")), "release from fingerprint");
        check("2026-12-05".equals(profile.getString("SECURITY_PATCH")), "security patch");
        check("36".equals(PixelProfiles.initialSdk("stallion", "32")), "stallion first api 36");
        check("37".equals(PixelProfiles.initialSdk("cubs", "32")), "Pixel 11 cubs first api 37");

        PixelBetaFetcher.Catalog recommended = cat.withRecommended();
        check(recommended.profiles.size() == 4, "recommended profile inserted");
        check("shiba".equals(recommended.profiles.get(0).codename), "Pixel 8 recommended first");
        check("shiba".equals(recommended.defaultCodename), "Pixel 8 default codename");
        check("grizzly".equals(recommended.profiles.get(1).codename), "catalog order preserved after recommended");
        JSONObject shiba = fetcher.download(recommended, recommended.profiles.get(0), "17");
        check("Pixel 8".equals(shiba.getString("MODEL")), "Pixel 8 model");
        check("17".equals(shiba.getString("RELEASE")), "Pixel 8 release");
        check("CP4A.261205.008.B2".equals(shiba.getString("ID")), "Pixel 8 build id");
        check("2026-12-05".equals(shiba.getString("SECURITY_PATCH")), "Pixel 8 patch");
        check("34".equals(shiba.getString("FIRST_API_LEVEL")), "Pixel 8 initial sdk");
        check("shiba".equals(shiba.getString("PRODUCT")), "Pixel 8 product");
        check("Pixel 8".equals(PixelBetaFetcher.recommendedProfile().model), "recommended profile accessible");

        // Missing SECURITY_PATCH is inferred from the build ID.
        String noPatch = catalog.replace("\"securityPatch\":\"2026-12-05\",", "");
        PixelBetaFetcher.Catalog cat2 = new PixelBetaFetcher(url -> noPatch).discover();
        JSONObject profile2 = fetcher.download(cat2, cat2.profiles.get(0), "17");
        check("2026-12-04".equals(profile2.getString("SECURITY_PATCH")), "patch inferred from build id");
    }

    private static void testPifImportAndProfile() throws Exception {
        // PixelOS-style JSON with VERSION.* aliases and optional SECURITY_PATCH omitted
        String json = "{\"MANUFACTURER\":\"Google\",\"MODEL\":\"Pixel 6a\",\"BRAND\":\"google\","
                + "\"PRODUCT\":\"bluejay_beta\",\"DEVICE\":\"bluejay\","
                + "\"FINGERPRINT\":\"google/bluejay_beta/bluejay:CANARY/ZP11.261016.008/16754936:user/release-keys\","
                + "\"VERSION.DEVICE_INITIAL_SDK_INT\":\"32\"}";
        JSONObject norm = PifImport.normalizeJson(json.getBytes(StandardCharsets.UTF_8), "16");
        check("16".equals(norm.getString("RELEASE")), "Numeric release for CANARY");
        check("ZP11.261016.008".equals(norm.getString("ID")), "ID derived from fingerprint");
        check("16754936".equals(norm.getString("INCREMENTAL")), "INCREMENTAL derived");
        check("user".equals(norm.getString("TYPE")), "TYPE derived");
        check("release-keys".equals(norm.getString("TAGS")), "TAGS derived");
        check("2026-10-16".equals(norm.getString("SECURITY_PATCH")),
                "Missing SECURITY_PATCH inferred from build ID");

        // JSON with // line comments, *.security_patch / *api_level fallbacks, and auto MANUFACTURER=Google
        String commentedJson = "{\n"
                + "  // Build fields from community PIF file\n"
                + "  \"MODEL\": \"Pixel 8\",\n"
                + "  \"FINGERPRINT\": \"google/shiba/shiba:17/CP4A.261205.008.B2/16937301:user/release-keys\", // inline comment\n"
                + "  \"*.security_patch\": \"2026-12-05\",\n"
                + "  \"*api_level\": \"34\"\n"
                + "}";
        JSONObject normCommented = PifImport.normalizeJson(commentedJson.getBytes(StandardCharsets.UTF_8), "17");
        check("Google".equals(normCommented.getString("MANUFACTURER")), "MANUFACTURER derived for google brand");
        check("2026-12-05".equals(normCommented.getString("SECURITY_PATCH")), "*.security_patch fallback applied");
        check("34".equals(normCommented.getString("FIRST_API_LEVEL")), "*api_level fallback applied");

        // pif.prop with # and // comments, inline # comments, and fallback keys
        String propText = "# PIF prop\n"
                + "// Comment line\n"
                + "MODEL=Pixel 8 # inline comment\n"
                + "FINGERPRINT=google/shiba/shiba:17/CP4A.261205.008.B2/16937301:user/release-keys\n"
                + "*.security_patch=2026-12-05 # patch\n"
                + "*api_level=34\n";
        JSONObject normProp = PifImport.normalizeProperties(propText.getBytes(StandardCharsets.UTF_8), "17");
        check("Pixel 8".equals(normProp.getString("MODEL")), "Inline # comment stripped from pif.prop");
        check("Google".equals(normProp.getString("MANUFACTURER")), "pif.prop derives Google manufacturer");
        check("34".equals(normProp.getString("FIRST_API_LEVEL")), "pif.prop *api_level parsed");

        // Duplicate property key rejected
        boolean dupPropRejected = false;
        try {
            PifImport.normalizeProperties("MODEL=A\nMODEL=B\n".getBytes(StandardCharsets.UTF_8), "17");
        } catch (IllegalArgumentException e) { dupPropRejected = true; }
        check(dupPropRejected, "Duplicate pif.prop key must be rejected");

        // Invalid calendar date in build ID returns null
        check(PifImport.securityPatchFromBuildId("CP4A.260231.001") == null,
                "Invalid calendar date 2026-02-31 must return null");

        // Duplicate key rejection
        boolean dupRejected = false;
        try {
            PifImport.normalizeJson("{\"MODEL\":\"A\",\"MODEL\":\"B\"}".getBytes(StandardCharsets.UTF_8), "16");
        } catch (IllegalArgumentException e) { dupRejected = true; }
        check(dupRejected, "Duplicate JSON key must be rejected");

        // PifProfile CANARY derivation
        PifProfile prof = PifProfile.fromValues(
                "google/bluejay_beta/bluejay:CANARY/ZP11.261016.008/16754936:user/release-keys",
                null, null, "Google", null, "Pixel 6a",
                "CANARY", null, null, null, null,
                "2026-11-05", "32", null, null, "16");
        check("16".equals(prof.release), "PifProfile keeps numeric ROM release for CANARY");
        check("ZP11.261016.008".equals(prof.buildId), "PifProfile derives buildId");
        check("bluejay".equals(prof.device), "PifProfile derives device");
        check(Integer.valueOf(32).equals(prof.firstApiLevel), "PifProfile firstApiLevel");
    }

    private static void testPlayIntegrityPropOverrides() {
        PifProfile prof = PifProfile.fromValues(
                "google/shiba/shiba:17/CP4A.261205.008.B2/16937301:user/release-keys",
                "shiba", "shiba", "Google", "google", "Pixel 8",
                "17", "16937301", "CP4A.261205.008.B2", "user", "release-keys",
                "2026-12-05", "34", null, "36", "17");
        PlayIntegrityHooks.installDroidGuardProps(prof);
        try {
            check("34".equals(PlayIntegrityHooks.onSystemPropertiesGet("ro.product.first_api_level")),
                    "ro.product.first_api_level overridden");
            check("34".equals(PlayIntegrityHooks.onSystemPropertiesGet("ro.vendor.api_level")),
                    "ro.vendor.api_level overridden");
            check(PlayIntegrityHooks.onSystemPropertiesGet("ro.llndk.api_level") == null,
                    "ro.llndk.api_level must not be clobbered");
            check("36".equals(PlayIntegrityHooks.onSystemPropertiesGet("ro.build.version.sdk")),
                    "ro.build.version.sdk overridden");
            check("36.0".equals(PlayIntegrityHooks.onSystemPropertiesGet("ro.build.version.sdk_full")),
                    "ro.build.version.sdk_full overridden");
            check("2026-12-05".equals(PlayIntegrityHooks.onSystemPropertiesGet("ro.vendor.build.security_patch")),
                    "security patch overridden");
        } finally {
            PlayIntegrityHooks.installDroidGuardProps(null);
        }
    }

    private static void testKeyboxImportAndProvider() throws Exception {
        KeyPairGenerator ecGen = KeyPairGenerator.getInstance("EC");
        ecGen.initialize(new ECGenParameterSpec("secp256r1"));
        KeyPair ecRoot = ecGen.generateKeyPair();
        KeyPair ecLeaf = ecGen.generateKeyPair();
        X509Certificate ecRootCert = selfSigned(ecRoot, "CN=Test EC Root");
        X509Certificate ecLeafCert = issuedCert(ecLeaf, "CN=Test EC Leaf, O=TEE", ecRootCert, ecRoot.getPrivate());

        KeyPairGenerator rsaGen = KeyPairGenerator.getInstance("RSA");
        rsaGen.initialize(new RSAKeyGenParameterSpec(2048, RSAKeyGenParameterSpec.F4));
        KeyPair rsaRoot = rsaGen.generateKeyPair();
        KeyPair rsaLeaf = rsaGen.generateKeyPair();
        X509Certificate rsaRootCert = selfSigned(rsaRoot, "CN=Test RSA Root");
        X509Certificate rsaLeafCert = issuedCert(rsaLeaf, "CN=Test RSA Leaf, O=TEE", rsaRootCert, rsaRoot.getPrivate());

        // 1. Single-algorithm RKP EC-only keybox (with algorithm="ec" alias, XML comment, and stray watermark text)
        String ecOnlyXml = "<AndroidAttestation><NumberOfKeyboxes>1</NumberOfKeyboxes><Keybox DeviceID=\"rkp\">"
                + "<Key algorithm=\"ec\"><PrivateKey format=\"pem\">" + pem("PRIVATE KEY", ecLeaf.getPrivate().getEncoded()) + "</PrivateKey>"
                + "<CertificateChain><NumberOfCertificates>2</NumberOfCertificates>"
                + "<Certificate format=\"pem\">" + pem("CERTIFICATE", ecLeafCert.getEncoded()) + "</Certificate>"
                + "\nZXZva2Vycg\n"
                + "<Certificate format=\"pem\">" + pem("CERTIFICATE", ecRootCert.getEncoded()) + "</Certificate>"
                + "</CertificateChain></Key></Keybox><!-- comment --></AndroidAttestation>";
        String normEcOnly = KeyboxImport.normalize(ecOnlyXml, true);
        check(!normEcOnly.contains("ZXZva2Vycg"), "Stray watermark text must be stripped during normalization");
        IKeyboxProvider ecProvider = KeyProviderManager.parseXml(normEcOnly);
        check(ecProvider.hasKeybox(), "Single-algorithm EC RKP keybox must be accepted");
        check(ecProvider.getEcPrivateKey() != null && ecProvider.getEcCertificateChain().length == 2, "EC chain loaded");
        check(ecProvider.getRsaPrivateKey() != null && ecProvider.getRsaCertificateChain().length == 2,
                "Single-algorithm EC keybox must reuse EC issuer for RSA requests");

        // 2. Dual-algorithm keybox
        String dualXml = "<AndroidAttestation><NumberOfKeyboxes>1</NumberOfKeyboxes><Keybox DeviceID=\"dual\">"
                + "<Key algorithm=\"ecdsa\"><PrivateKey format=\"pem\">" + pem("PRIVATE KEY", ecLeaf.getPrivate().getEncoded()) + "</PrivateKey>"
                + "<CertificateChain><NumberOfCertificates>2</NumberOfCertificates>"
                + "<Certificate format=\"pem\">" + pem("CERTIFICATE", ecLeafCert.getEncoded()) + "</Certificate>"
                + "<Certificate format=\"pem\">" + pem("CERTIFICATE", ecRootCert.getEncoded()) + "</Certificate>"
                + "</CertificateChain></Key>"
                + "<Key algorithm=\"rsa\"><PrivateKey format=\"pem\">" + pem("PRIVATE KEY", rsaLeaf.getPrivate().getEncoded()) + "</PrivateKey>"
                + "<CertificateChain><NumberOfCertificates>2</NumberOfCertificates>"
                + "<Certificate format=\"pem\">" + pem("CERTIFICATE", rsaLeafCert.getEncoded()) + "</Certificate>"
                + "<Certificate format=\"pem\">" + pem("CERTIFICATE", rsaRootCert.getEncoded()) + "</Certificate>"
                + "</CertificateChain></Key></Keybox></AndroidAttestation>";
        String normDual = KeyboxImport.normalize(dualXml, true);
        IKeyboxProvider dualProvider = KeyProviderManager.parseXml(normDual);
        check(dualProvider.hasKeybox(), "Dual keybox accepted");
        check(!dualProvider.getEcPrivateKey().equals(dualProvider.getRsaPrivateKey()), "Distinct EC and RSA keys");

        // 3. Reject XXE
        boolean xxeRejected = false;
        try { KeyboxImport.normalize("<!DOCTYPE foo>" + ecOnlyXml, true); }
        catch (KeyboxImport.Invalid e) { xxeRejected = "K02".equals(e.code); }
        check(xxeRejected, "XXE must be rejected with K02");

        // 4. Reject mismatched key/cert pair
        KeyPair wrongEc = ecGen.generateKeyPair();
        String mismatchXml = "<AndroidAttestation><NumberOfKeyboxes>1</NumberOfKeyboxes><Keybox DeviceID=\"bad\">"
                + "<Key algorithm=\"ecdsa\"><PrivateKey format=\"pem\">" + pem("PRIVATE KEY", wrongEc.getPrivate().getEncoded()) + "</PrivateKey>"
                + "<CertificateChain><NumberOfCertificates>2</NumberOfCertificates>"
                + "<Certificate format=\"pem\">" + pem("CERTIFICATE", ecLeafCert.getEncoded()) + "</Certificate>"
                + "<Certificate format=\"pem\">" + pem("CERTIFICATE", ecRootCert.getEncoded()) + "</Certificate>"
                + "</CertificateChain></Key></Keybox></AndroidAttestation>";
        boolean mismatchRejected = false;
        try { KeyboxImport.normalize(mismatchXml, true); }
        catch (KeyboxImport.Invalid e) { mismatchRejected = "K16".equals(e.code); }
        check(mismatchRejected, "Mismatched private key must be rejected with K16");

        // 5. Base64-encoded XML, outer watermark text, advisory NumberOfKeyboxes=2 / NumberOfCertificates mismatch,
        //    and implicit single <Keybox> (direct <Key> under <AndroidAttestation>)
        String implicitXml = "watermark-prefix\n<!-- header -->\n"
                + "<AndroidAttestation><NumberOfKeyboxes>2</NumberOfKeyboxes>"
                + "<Key algorithm=\"ecdsa\"><PrivateKey format=\"pem\">"
                + pem("PRIVATE KEY", ecLeaf.getPrivate().getEncoded()) + "</PrivateKey>"
                + "<CertificateChain><NumberOfCertificates>3</NumberOfCertificates>"
                + "<Certificate format=\"pem\">" + pem("CERTIFICATE", ecLeafCert.getEncoded()) + "</Certificate>"
                + "<Certificate format=\"pem\">" + pem("CERTIFICATE", ecRootCert.getEncoded()) + "</Certificate>"
                + "</CertificateChain></Key></AndroidAttestation>\nwatermark-suffix";
        String b64Xml = Base64.getEncoder().encodeToString(implicitXml.getBytes(StandardCharsets.UTF_8));
        String decodedImplicit = KeyboxImport.decode(b64Xml.getBytes(StandardCharsets.UTF_8));
        String normImplicit = KeyboxImport.normalize(decodedImplicit, true);
        check(normImplicit.contains("<NumberOfCertificates>2</NumberOfCertificates>"),
                "Normalized keybox emits accurate certificate count");
        check(KeyProviderManager.parseXml(b64Xml).hasKeybox(),
                "KeyProviderManager accepts Base64-encoded XML");

        // 6. P-384 EC keybox with OpenSSL EC PARAMETERS block and 33/49-byte leading-zero SEC1 scalar
        KeyPairGenerator ec384Gen = KeyPairGenerator.getInstance("EC");
        ec384Gen.initialize(new ECGenParameterSpec("secp384r1"));
        KeyPair ec384Root = ec384Gen.generateKeyPair();
        KeyPair ec384Leaf = ec384Gen.generateKeyPair();
        X509Certificate ec384RootCert = selfSigned(ec384Root, "CN=Test P384 Root");
        X509Certificate ec384LeafCert = issuedCert(ec384Leaf, "CN=Test P384 Leaf", ec384RootCert, ec384Root.getPrivate());
        check("SHA384withECDSA".equals(PifCertificatePolicy.signatureAlgorithm(ec384LeafCert.getPublicKey(), ec384Leaf.getPrivate())),
                "P-384 issuer selects SHA384withECDSA");
        byte[] rawS = ((java.security.interfaces.ECPrivateKey) ec384Leaf.getPrivate()).getS().toByteArray();
        byte[] padded49 = new byte[49];
        int copyLen = Math.min(rawS.length, 48);
        System.arraycopy(rawS, rawS.length - copyLen, padded49, 49 - copyLen, copyLen);
        byte[] sec1Der = PifAttestation.der(0x30, PifAttestation.join(Arrays.asList(
                PifAttestation.integer(1),
                PifAttestation.der(0x04, padded49))));
        String ecParamsPem = "-----BEGIN EC PARAMETERS-----\nBgUrgQQAIg==\n-----END EC PARAMETERS-----\n"
                + pem("EC PRIVATE KEY", sec1Der);
        String p384Xml = "<AndroidAttestation><NumberOfKeyboxes>1</NumberOfKeyboxes><Keybox DeviceID=\"p384\">"
                + "<Key algorithm=\"ecdsa\"><PrivateKey format=\"pem\">" + ecParamsPem + "</PrivateKey>"
                + "<CertificateChain><NumberOfCertificates>2</NumberOfCertificates>"
                + "<Certificate format=\"pem\">" + pem("CERTIFICATE", ec384LeafCert.getEncoded()) + "</Certificate>"
                + "<Certificate format=\"pem\">" + pem("CERTIFICATE", ec384RootCert.getEncoded()) + "</Certificate>"
                + "</CertificateChain></Key></Keybox></AndroidAttestation>";
        String normP384 = KeyboxImport.normalize(p384Xml, true);
        check(normP384.contains("BEGIN PRIVATE KEY"), "P-384 SEC1 key with EC PARAMETERS + leading-zero scalar normalized to PKCS#8");
    }

    private static void testAttestationAndX509Builder() throws Exception {
        KeyPairGenerator ecGen = KeyPairGenerator.getInstance("EC");
        ecGen.initialize(new ECGenParameterSpec("secp256r1"));
        KeyPair issuerEc = ecGen.generateKeyPair();
        X509Certificate issuerEcCert = selfSigned(issuerEc, "CN=RKP Attest Issuer, O=TEE");

        KeyPairGenerator rsaGen = KeyPairGenerator.getInstance("RSA");
        rsaGen.initialize(new RSAKeyGenParameterSpec(2048, RSAKeyGenParameterSpec.F4));
        KeyPair issuerRsa = rsaGen.generateKeyPair();
        X509Certificate issuerRsaCert = selfSigned(issuerRsa, "CN=RSA Attest Issuer, O=TEE");

        byte[] bootKey = new byte[32];
        byte[] bootHash = new byte[32];
        Arrays.fill(bootKey, (byte) 0x5a);
        Arrays.fill(bootHash, (byte) 0xa5);
        byte[] challenge = "test-challenge-nonce".getBytes(StandardCharsets.UTF_8);
        byte[] appId = PifApplicationId.encode(
                new String[]{"com.google.android.gms"},
                new long[]{26123456L},
                new byte[][]{bootKey});
        byte[][] spoofed = {
                "google".getBytes(StandardCharsets.UTF_8),
                "bluejay".getBytes(StandardCharsets.UTF_8),
                "bluejay_beta".getBytes(StandardCharsets.UTF_8),
                "Google".getBytes(StandardCharsets.UTF_8),
                "Pixel 6a".getBytes(StandardCharsets.UTF_8)
        };

        check(PifAttestation.MODULE_HASH_TAG == 0x900002d4,
                "MODULE_HASH query tag must be full KeyMint TagType.BYTES|724 (0x900002d4)");

        // Standard attestation (without ATTESTATION_ID_* request) must NOT emit unsolicited device identity tags
        List<Object> plainEcParams = Arrays.asList(
                pAlg(3), pSize(256), pPurpose(2), pDigest(4), pCurve(1), pNoAuth(),
                pBlob(0x900002c4, challenge));
        byte[] plainExtDer = PifAttestation.build(
                plainEcParams, 36, "2026-11-05", System.currentTimeMillis(),
                bootKey, bootHash, challenge, appId, spoofed, 32, 0);
        String plainExtText = new String(plainExtDer, StandardCharsets.ISO_8859_1);
        check(!plainExtText.contains("bluejay") && !plainExtText.contains("Pixel 6a") && !plainExtText.contains("Google"),
                "Unsolicited ATTESTATION_ID_* tags must not be emitted when not requested");

        // Fresh plain leaf (no device IDs, current SDK/patch) must pass KeyboxCertificateHacker.isUpToDate
        // and hacking a plain leaf must never inject unsolicited ATTESTATION_ID_* tags.
        byte[] currentPlainExtDer = PifAttestation.build(
                plainEcParams, 36, "2026-01-05", System.currentTimeMillis(),
                bootKey, bootHash, challenge, appId, spoofed, 0, 0);
        KeyPair plainLeafKey = PifSoftwareKey.generateKeyPair(3, 256);
        byte[] currentPlainLeafDer = X509CertBuilder.buildAttestedLeaf(
                plainLeafKey.getPublic(), BigInteger.valueOf(777), null,
                new Date(0L), new Date(2461449600000L),
                issuerEcCert, issuerEc.getPrivate(), 0x80, currentPlainExtDer);
        X509Certificate currentPlainLeaf = (X509Certificate) CertificateFactory.getInstance("X.509")
                .generateCertificate(new ByteArrayInputStream(currentPlainLeafDer));
        check(KeyboxCertificateHacker.isUpToDate(currentPlainLeaf, issuerEcCert),
                "Fresh plain leaf without device IDs must be detected as up to date");
        byte[] hackedPlainDer = KeyboxCertificateHacker.hackLeaf(
                currentPlainLeaf, issuerEcCert, issuerEc.getPrivate(), issuerEcCert);
        String hackedPlainText = new String(hackedPlainDer, StandardCharsets.ISO_8859_1);
        check(!hackedPlainText.contains("SM-G973F") && !hackedPlainText.contains("beyond1lte"),
                "Hacking plain leaf must not inject unsolicited ATTESTATION_ID_* tags");

        // P-384 leaf key generation & attestation defaults
        KeyPair p384Leaf = PifSoftwareKey.generateKeyPair(3, 384, 2);
        check(((java.security.interfaces.ECPublicKey) p384Leaf.getPublic())
                .getParams().getCurve().getField().getFieldSize() == 384,
                "P-384 software key generated");
        List<Object> p384OnlyCurve = Arrays.asList(
                pAlg(3), pPurpose(2), pDigest(5), pCurve(2), pNoAuth(),
                pBlob(0x900002c4, challenge));
        byte[] p384ExtDer = PifAttestation.build(
                p384OnlyCurve, 36, "2026-01-05", System.currentTimeMillis(),
                bootKey, bootHash, challenge, appId, spoofed, 34, 0);
        // keySize 384 = 0x02 0x02 0x01 0x80 under tag 3 (0xa3)
        check(bytesToHex(p384ExtDer).contains("a30402020180"),
                "P-384 curve defaults keySize tag 3 to 384");
        byte[] android17ExtDer = PifAttestation.build(
                plainEcParams, 37, "2026-12-05", System.currentTimeMillis(),
                bootKey, bootHash, challenge, appId, spoofed, 32, 0);
        check(bytesToHex(android17ExtDer).contains("020164"),
                "Attestation version follows profile first API (32 -> KM 100)");
        byte[] pixel8ExtDer = PifAttestation.build(
                plainEcParams, 37, "2026-12-05", System.currentTimeMillis(),
                bootKey, bootHash, challenge, appId, spoofed, 34, 0);
        check(bytesToHex(pixel8ExtDer).contains("0202012c"),
                "Pixel 8 first API 34 -> KM 300");
        byte[] pixel11ExtDer = PifAttestation.build(
                plainEcParams, 37, "2026-12-05", System.currentTimeMillis(),
                bootKey, bootHash, challenge, appId, spoofed, 37, 0);
        check(bytesToHex(pixel11ExtDer).contains("020201f4"),
                "Pixel 11 first API 37 -> KM 500");

        // Auth-bound key (USER_AUTH_TYPE + AUTH_TIMEOUT without NO_AUTH_REQUIRED) must not falsely attest NO_AUTH_REQUIRED (tag 503)
        FakeVal authTypeVal = new FakeVal(); authTypeVal.hwAuthType = 2; // FINGERPRINT
        FakeVal authTimeoutVal = new FakeVal(); authTimeoutVal.integer = 86400;
        List<Object> authEcParams = Arrays.asList(
                pAlg(3), pSize(256), pPurpose(2), pDigest(4), pCurve(1),
                new FakeParam(0x100001f8, authTypeVal),
                new FakeParam(0x300001f9, authTimeoutVal),
                pBlob(0x900002c4, challenge));
        byte[] authExtDer = PifAttestation.build(
                authEcParams, 36, "2026-11-05", System.currentTimeMillis(),
                bootKey, bootHash, challenge, appId, spoofed, 32, 0);
        // Tag 503 context encoding is 0xbf 0x83 0x77; tag 504 is 0xbf 0x83 0x78; tag 505 is 0xbf 0x83 0x79
        String authHex = bytesToHex(authExtDer);
        check(!authHex.contains("bf8377"), "Auth-bound key must not emit NO_AUTH_REQUIRED (503)");
        check(authHex.contains("bf8378") && authHex.contains("bf8379"), "Auth-bound key must emit USER_AUTH_TYPE (504) and AUTH_TIMEOUT (505)");

        // Include Samsung ODM request tags + serial/IMEI to verify override and omission
        List<Object> ecParams = Arrays.asList(
                pAlg(3), pSize(256), pPurpose(2), pDigest(4), pCurve(1), pNoAuth(),
                pBlob(0x900002c4, challenge),
                pBlob(0x900002c6, "samsung".getBytes(StandardCharsets.UTF_8)),
                pBlob(0x900002c7, "beyond1lte".getBytes(StandardCharsets.UTF_8)),
                pBlob(0x900002c9, "REAL-SERIAL-123".getBytes(StandardCharsets.UTF_8)),
                pBlob(0x900002ca, "350000000000000".getBytes(StandardCharsets.UTF_8)));

        byte[] extDer = PifAttestation.build(
                ecParams, 36, "2026-11-05", System.currentTimeMillis(),
                bootKey, bootHash, challenge, appId, spoofed, 32, 0);
        String extText = new String(extDer, StandardCharsets.ISO_8859_1);
        check(extText.contains("bluejay_beta") && extText.contains("Pixel 6a"), "Spoofed identity present when requested");
        check(!extText.contains("samsung") && !extText.contains("beyond1lte"), "Samsung ODM tags must be replaced");
        check(!extText.contains("REAL-SERIAL-123") && !extText.contains("350000000000000"), "Serial/IMEI must never be attested");

        // Cross-algorithm signing: RSA leaf signed by EC-only RKP issuer
        KeyPair leafRsa = PifSoftwareKey.generateKeyPair(1, 2048);
        BigInteger serial1 = PifSoftwareKey.serial(Collections.emptyList());
        BigInteger serial2 = PifSoftwareKey.serial(Collections.emptyList());
        check(serial1.testBit(0) && !serial1.equals(serial2), "Leaf serial must be random odd");

        byte[] rsaLeafDer = X509CertBuilder.buildAttestedLeaf(
                leafRsa.getPublic(), serial1, null,
                new Date(0L), new Date(2461449600000L),
                issuerEcCert, issuerEc.getPrivate(), 0x80, extDer);
        X509Certificate rsaLeafCert = (X509Certificate) CertificateFactory.getInstance("X.509")
                .generateCertificate(new ByteArrayInputStream(rsaLeafDer));
        rsaLeafCert.verify(issuerEcCert.getPublicKey());
        check(rsaLeafCert.getExtensionValue(PifAttestation.ATTESTATION_OID) != null, "Attestation extension present");
        check(PifCertificatePolicy.existingChain(rsaLeafDer, Collections.singletonList(issuerEcCert)) != null,
                "existingChain verifies matching issuer");
        check(PifCertificatePolicy.existingChain(rsaLeafDer, Collections.singletonList(issuerRsaCert)) == null,
                "existingChain rejects different issuer");

        // Existing-key chain hacking preserves the public key and re-signs with the keybox issuer.
        byte[] hackedDer = KeyboxCertificateHacker.hackLeaf(
                rsaLeafCert, issuerEcCert, issuerEc.getPrivate());
        check(hackedDer != null, "KeyboxCertificateHacker produces a leaf");
        X509Certificate hackedCert = (X509Certificate) CertificateFactory.getInstance("X.509")
                .generateCertificate(new ByteArrayInputStream(hackedDer));
        hackedCert.verify(issuerEcCert.getPublicKey());
        check(hackedCert.getExtensionValue(PifAttestation.ATTESTATION_OID) != null,
                "Hacked certificate keeps the attestation extension");
        check(Arrays.equals(hackedCert.getPublicKey().getEncoded(),
                rsaLeafCert.getPublicKey().getEncoded()),
                "Hacked certificate preserves the hardware public key");
        check(hackedCert.getSubjectX500Principal().equals(rsaLeafCert.getSubjectX500Principal()),
                "Hacked certificate preserves the subject");
        check(!KeyboxCertificateHacker.isUpToDate(rsaLeafCert, issuerEcCert),
                "Old attestation version is detected as stale");
        check(KeyboxCertificateHacker.isUpToDate(hackedCert, issuerEcCert),
                "Hacked certificate is detected as up to date");

        // Verify RootOfTrust extraction from built certificate
        byte[][] extracted = PifAttestation.extractRootOfTrust(rsaLeafDer);
        check(Arrays.equals(bootKey, extracted[0]), "Extracted bootKey matches");
        check(Arrays.equals(bootHash, extracted[1]), "Extracted bootHash matches");
        check(PifAttestation.isNullOrZero(new byte[32]), "All-zero boot value treated as missing");

        // EC leaf signed by RSA issuer
        KeyPair leafEc = PifSoftwareKey.generateKeyPair(3, 256);
        byte[] ecLeafDer = X509CertBuilder.buildAttestedLeaf(
                leafEc.getPublic(), serial2, null,
                new Date(0L), new Date(2556144000000L), // year 2051 -> GeneralizedTime
                issuerRsaCert, issuerRsa.getPrivate(), 0x80, extDer);
        X509Certificate ecLeafCert = (X509Certificate) CertificateFactory.getInstance("X.509")
                .generateCertificate(new ByteArrayInputStream(ecLeafDer));
        ecLeafCert.verify(issuerRsaCert.getPublicKey());

        // Attestation version mapping
        check(PifAttestation.attestVersion(28, 36) == 4, "API 28 -> KM 4");
        check(PifAttestation.attestVersion(32, 36) == 100, "API 32 -> KM 100");
        check(PifAttestation.attestVersion(33, 36) == 200, "API 33 -> KM 200");
        check(PifAttestation.attestVersion(35, 36) == 300, "API 35 -> KM 300");
        check(PifAttestation.attestVersion(36, 36) == 400, "API 36 -> KM 400");
        check(PifAttestation.attestVersion(37, 36) == 500, "API 37 -> KM 500");
        check(PifAttestation.attestVersion(0, 36, 3) == 300, "HAL 3 caps SDK 36 when profile absent");

        // Oversized challenge rejected
        boolean oversizedRejected = false;
        try {
            PifAttestation.build(ecParams, 36, "2026-11-05", System.currentTimeMillis(),
                    bootKey, bootHash, new byte[129], appId, spoofed, 32, 0);
        } catch (IllegalArgumentException e) { oversizedRejected = true; }
        check(oversizedRejected, "Challenge > 128 bytes must be rejected");
    }

    private static void testRequestPolicyAndScope() {
        check(KeyboxImitationHooks.isScopedProcess("com.google.android.gms", "com.google.android.gms.unstable"), "GMS unstable scoped");
        check(KeyboxImitationHooks.isScopedProcess("com.google.android.gms", "com.google.android.gms.persistent"), "GMS persistent scoped");
        check(KeyboxImitationHooks.isScopedProcess("com.android.vending", "com.android.vending"), "Play Store scoped");
        check(KeyboxImitationHooks.isScopedProcess("com.android.vending", "com.android.vending:background"), "Play Store child scoped");
        check(KeyboxImitationHooks.isScopedProcess("com.google.android.apps.walletnfcrel", "com.google.android.apps.walletnfcrel"), "Wallet scoped");
        check(KeyboxImitationHooks.isScopedProcess("io.github.vvb2060.keyattestation", "io.github.vvb2060.keyattestation"), "KeyAttestation scoped");
        check(!KeyboxImitationHooks.isScopedProcess("com.samsung.android.spay", "com.samsung.android.spay"), "Other apps excluded");

        Object teeReceiver = new Object();
        Object sbReceiver = new Object();
        PifRequestPolicy.recordSecurityLevel(teeReceiver, 1);
        PifRequestPolicy.recordSecurityLevel(sbReceiver, 2);

        FakeDescriptor desc = new FakeDescriptor(0, "attest-key");
        List<Object> goodEc = Arrays.asList(
                pAlg(3), pSize(256), pPurpose(2), pDigest(4), pCurve(1), pNoAuth(),
                pBool(0x700000ca, true), // INCLUDE_UNIQUE_ID allowed in request, stripped on import
                pBlob(0x900002c4, new byte[]{1, 2, 3}));
        check(PifRequestPolicy.allows(teeReceiver, desc, goodEc), "TEE P-256 attestation allowed");
        check(!PifRequestPolicy.allows(sbReceiver, desc, goodEc), "StrongBox rejected");
        check(PifRequestPolicy.allowsFallback(goodEc), "Good EC fallback allowed");

        List<Object> goodP384 = Arrays.asList(
                pAlg(3), pSize(384), pPurpose(2), pDigest(5), pCurve(2), pNoAuth(),
                pBlob(0x900002c4, new byte[]{1, 2, 3}));
        check(PifRequestPolicy.allows(teeReceiver, desc, goodP384), "TEE P-384 attestation allowed");
        check(PifRequestPolicy.allowsFallback(goodP384), "Good P-384 EC fallback allowed");

        List<Object> mismatchedCurve = Arrays.asList(
                pAlg(3), pSize(256), pPurpose(2), pDigest(4), pCurve(2), pNoAuth(),
                pBlob(0x900002c4, new byte[]{1, 2, 3}));
        check(!PifRequestPolicy.allowsFallback(mismatchedCurve), "Mismatched keySize/ecCurve rejected in fallback");

        List<Object> curve25519 = Arrays.asList(
                pAlg(3), pSize(256), pPurpose(2), pDigest(0), pCurve(4), pNoAuth(),
                pBlob(0x900002c4, new byte[]{1}));
        check(!PifRequestPolicy.allows(teeReceiver, desc, curve25519), "Curve25519 stays native");

        List<Object> withSerial = new ArrayList<>(goodEc);
        withSerial.add(pBlob(0x900002c9, "SER".getBytes(StandardCharsets.UTF_8)));
        check(!PifRequestPolicy.allowsFallback(withSerial), "Serial tag rejected in fallback");

        List<Object> withImei = new ArrayList<>(goodEc);
        withImei.add(pBlob(0x900002ca, "IMEI".getBytes(StandardCharsets.UTF_8)));
        check(!PifRequestPolicy.allowsFallback(withImei), "IMEI tag rejected in fallback");

        List<Object> modern = new ArrayList<>(goodEc);
        modern.add(pTaggedDigest(0x200000cb, 4)); // RSA_OAEP_MGF_DIGEST
        modern.add(pBool(0x700003ec, true));       // RESET_SINCE_ID_ROTATION
        FakeVal dtVal = new FakeVal(); dtVal.dateTime = 1700000000000L;
        modern.add(new FakeParam(0x60000190, dtVal)); // ACTIVE_DATETIME
        modern.add(new FakeParam(0x60000191, dtVal)); // ORIGINATION_EXPIRE_DATETIME
        modern.add(new FakeParam(0x60000192, dtVal)); // USAGE_EXPIRE_DATETIME
        check(PifRequestPolicy.allowsFallback(modern), "Android 17 KeyMint tags and validity dates allowed in fallback");
        check(PifRequestPolicy.mayFallbackAfter(
                new android.os.ServiceSpecificException(-38)),
                "Any Keystore generation error can fall back after request validation");

        check(PifSoftwareKey.generationOnly(0x700000ca), "INCLUDE_UNIQUE_ID stripped on import");
        check(PifSoftwareKey.generationOnly(0x700003ec), "RESET_SINCE_ID_ROTATION stripped on import");
        check(PifSoftwareKey.generationOnly(0x900002c9), "SERIAL stripped on import");
        check(PifSoftwareKey.generationOnly(0x700002d0), "DEVICE_UNIQUE_ATTESTATION (TagType.BOOL|720) stripped on import");
        check(!PifSoftwareKey.generationOnly(0x900002d0), "Wrong BYTES|720 tag not matched");
        check(!PifSoftwareKey.generationOnly(0x20000001), "PURPOSE kept on import");
    }

    private static void testKeyboxHardwareSanitization() {
        check(KeyboxImitationHooks.isAttestationOnlyTag(0x900002c4), "challenge stripped for hardware keygen");
        check(KeyboxImitationHooks.isAttestationOnlyTag(0x900002c5), "application id stripped for hardware keygen");
        check(KeyboxImitationHooks.isAttestationOnlyTag(0x900002c6), "brand id stripped for hardware keygen");
        check(KeyboxImitationHooks.isAttestationOnlyTag(0x900002c7), "device id stripped for hardware keygen");
        check(KeyboxImitationHooks.isAttestationOnlyTag(0x900002c8), "product id stripped for hardware keygen");
        check(KeyboxImitationHooks.isAttestationOnlyTag(0x900002cc), "manufacturer id stripped for hardware keygen");
        check(KeyboxImitationHooks.isAttestationOnlyTag(0x900002cd), "model id stripped for hardware keygen");
        check(KeyboxImitationHooks.isAttestationOnlyTag(0x900002c9), "serial id stripped for hardware keygen");
        check(KeyboxImitationHooks.isAttestationOnlyTag(0x700002d0), "device unique attestation (BOOL|720) stripped");
        check(!KeyboxImitationHooks.isAttestationOnlyTag(0x900002d0), "wrong BYTES|720 tag not matched");
        check(KeyboxImitationHooks.isAttestationOnlyTag(0x800003ee), "certificate serial stripped for hardware keygen");
        check(KeyboxImitationHooks.isAttestationOnlyTag(0x900003ef), "certificate subject stripped for hardware keygen");
        check(KeyboxImitationHooks.isAttestationOnlyTag(0x600003f0), "certificate notBefore stripped");
        check(KeyboxImitationHooks.isAttestationOnlyTag(0x600003f1), "certificate notAfter stripped");
        check(!KeyboxImitationHooks.isAttestationOnlyTag(0x20000001), "purpose kept for hardware keygen");
        check(!KeyboxImitationHooks.isAttestationOnlyTag(0x10000002), "algorithm kept for hardware keygen");
        check(!KeyboxImitationHooks.isAttestationOnlyTag(0x30000003), "key size kept for hardware keygen");
        check(!KeyboxImitationHooks.isAttestationOnlyTag(0x20000005), "digest kept for hardware keygen");
        check(!KeyboxImitationHooks.isAttestationOnlyTag(0x1000000a), "ec curve kept for hardware keygen");
        check(!KeyboxImitationHooks.isAttestationOnlyTag(0x700001f7), "no-auth kept for hardware keygen");
        check(!KeyboxImitationHooks.isAttestationOnlyTag(0x200000cb), "RSA OAEP MGF digest kept for hardware keygen");

        List<android.hardware.security.keymint.KeyParameter> params = new ArrayList<>();
        android.hardware.security.keymint.KeyParameter purpose =
                new android.hardware.security.keymint.KeyParameter();
        purpose.tag = 0x20000001;
        params.add(purpose);
        android.hardware.security.keymint.KeyParameter challenge =
                new android.hardware.security.keymint.KeyParameter();
        challenge.tag = 0x900002c4;
        params.add(challenge);
        android.hardware.security.keymint.KeyParameter brand =
                new android.hardware.security.keymint.KeyParameter();
        brand.tag = 0x900002c6;
        params.add(brand);
        android.hardware.security.keymint.KeyParameter curve =
                new android.hardware.security.keymint.KeyParameter();
        curve.tag = 0x1000000a;
        params.add(curve);
        try {
            android.hardware.security.keymint.KeyParameter[] stripped =
                    KeyboxImitationHooks.stripAttestationParams(params);
            check(stripped.length == 2, "only key authorization tags survive hardware strip");
            check(stripped[0].tag == 0x20000001 && stripped[1].tag == 0x1000000a,
                    "hardware keygen keeps purpose and curve");
            check("ServiceSpecificException(-38)".equals(
                    KeyboxImitationHooks.describe(new android.os.ServiceSpecificException(-38))),
                    "service error code described");
        } catch (Exception e) {
            throw new AssertionError(e);
        }
    }

    private static void testAnimationScaleGuard() {
        check(AnimationScaleGuard.isAnimationScaleKey("window_animation_scale"), "window scale key recognized");
        check(AnimationScaleGuard.isAnimationScaleKey("transition_animation_scale"), "transition scale key recognized");
        check(AnimationScaleGuard.isAnimationScaleKey("animator_duration_scale"), "animator scale key recognized");
        check(!AnimationScaleGuard.isAnimationScaleKey("dc_backup_window_animation_scale"), "Device Care backup key ignored");
        check(!AnimationScaleGuard.isAnimationScaleKey("window_animation_scale_extra"), "unrelated key ignored");
        check(!AnimationScaleGuard.shouldBlockPutString("window_animation_scale"), "non Device Care process keeps write access");
        check(!AnimationScaleGuard.shouldBlockPutString(null), "null key not blocked");
    }

    private static void testKeyMintManifestParser() throws Exception {
        File f = File.createTempFile("vintf-km", ".xml");
        f.deleteOnExit();
        Files.writeString(f.toPath(),
                "<manifest version=\"1.0\" type=\"device\">"
                + "<hal format=\"aidl\"><name>android.hardware.security.keymint</name>"
                + "<version>3</version><fqname>IKeyMintDevice/default</fqname></hal>"
                + "<hal format=\"aidl\"><name>android.hardware.security.keymint</name>"
                + "<version>1</version><fqname>IKeyMintDevice/strongbox</fqname></hal>"
                + "</manifest>");
        check(PifKeyMintVersion.readManifest(f) == 3, "Default AIDL KeyMint v3 parsed, strongbox ignored");

        File xxe = File.createTempFile("vintf-xxe", ".xml");
        xxe.deleteOnExit();
        Files.writeString(xxe.toPath(),
                "<!DOCTYPE foo [<!ENTITY x SYSTEM \"file:///etc/passwd\">]><manifest>&x;</manifest>");
        check(PifKeyMintVersion.readManifest(xxe) == -1, "XXE VINTF manifest rejected");
    }

    private static final class DummyDnCert extends X509Certificate {
        private final X500Principal subject;
        private final java.security.PublicKey pub;
        DummyDnCert(X500Principal subject, java.security.PublicKey pub) { this.subject = subject; this.pub = pub; }
        @Override public X500Principal getSubjectX500Principal() { return subject; }
        @Override public java.security.PublicKey getPublicKey() { return pub; }
        @Override public void checkValidity() {}
        @Override public void checkValidity(Date d) {}
        @Override public int getVersion() { return 3; }
        @Override public BigInteger getSerialNumber() { return BigInteger.ONE; }
        @Override public java.security.Principal getIssuerDN() { return subject; }
        @Override public java.security.Principal getSubjectDN() { return subject; }
        @Override public Date getNotBefore() { return new Date(0); }
        @Override public Date getNotAfter() { return new Date(0); }
        @Override public byte[] getTBSCertificate() { return new byte[0]; }
        @Override public byte[] getSignature() { return new byte[0]; }
        @Override public String getSigAlgName() { return "SHA256withECDSA"; }
        @Override public String getSigAlgOID() { return ""; }
        @Override public byte[] getSigAlgParams() { return null; }
        @Override public boolean[] getIssuerUniqueID() { return null; }
        @Override public boolean[] getSubjectUniqueID() { return null; }
        @Override public boolean[] getKeyUsage() { return null; }
        @Override public int getBasicConstraints() { return -1; }
        @Override public byte[] getEncoded() { return new byte[0]; }
        @Override public void verify(java.security.PublicKey k) {}
        @Override public void verify(java.security.PublicKey k, String p) {}
        @Override public String toString() { return "DummyDnCert"; }
        @Override public java.util.Set<String> getCriticalExtensionOIDs() { return Collections.emptySet(); }
        @Override public java.util.Set<String> getNonCriticalExtensionOIDs() { return Collections.emptySet(); }
        @Override public byte[] getExtensionValue(String oid) { return null; }
        @Override public boolean hasUnsupportedCriticalExtension() { return false; }
    }
}
"""


class PifKeyboxTests(unittest.TestCase):
    def test_settings_strings_xml_and_keys(self):
        required = {
            "unica_pif_channel_beta",
            "unica_pif_channel_canary",
            "unica_pif_channel_title",
            "unica_pif_device_title",
            "unica_pif_dialog_cancel",
            "unica_pif_recommended",
            "unica_pif_toast_downloading",
            "unica_pif_toast_fetching_devices",
            "unica_pif_toast_updated",
            "unica_pif_toast_error",
            "unica_pif_toast_custom",
            "unica_pif_toast_error_custom",
            "unica_keybox_status_expired",
            "unica_keybox_toast_loaded",
            "unica_keybox_toast_error",
            "unica_keybox_toast_error_xml",
            "unica_keybox_toast_not_valid",
            "unica_keybox_wipe_playstore_message",
            "unica_pif_wipe_confirm",
            "unica_pif_wipe_done",
            "unica_pif_wipe_playstore_message",
            "unica_pif_wipe_playstore_title",
        }
        for rel in (
            "unica/mods/settings/SecSettings.apk/res/values/strings.xml",
            "unica/mods/settings/SecSettings.apk/res/values-ko/strings.xml",
        ):
            root = ET.parse(ROOT / rel).getroot()
            names = {el.attrib["name"] for el in root.findall("string")}
            missing = required - names
            self.assertFalse(missing, f"{rel} missing strings: {missing}")

    def test_no_legacy_github_static_pif_url_or_mgf_patch(self):
        pif_utils_smali = (
            ROOT / "unica/mods/settings/SecSettings.apk/smali_classes5/io/mesalabs/unica/settings/pif/PIFUtils.smali"
        ).read_text(encoding="utf-8")
        self.assertNotIn("static_resources", pif_utils_smali)
        self.assertNotIn("raw.githubusercontent.com", pif_utils_smali)
        self.assertIn("clearApplicationUserData(Ljava/lang/String;Landroid/content/pm/IPackageDataObserver;)Z", pif_utils_smali)
        self.assertIn("com.google.android.rkpdapp", pif_utils_smali)
        self.assertIn("confirmClearPlayStore", pif_utils_smali)
        keybox_utils_smali = (
            ROOT / "unica/mods/settings/SecSettings.apk/smali_classes5/io/mesalabs/unica/settings/keybox/KeyboxUtils.smali"
        ).read_text(encoding="utf-8")
        self.assertIn("unica_keybox_wipe_playstore_message", keybox_utils_smali)
        self.assertIn("confirmClearPlayStore", keybox_utils_smali)
        mgf_patch = (
            ROOT / "unica/mods/keybox/smali/system/framework/framework.jar/0002-Disable-MGF-digest-param-omit.patch"
        )
        self.assertTrue(mgf_patch.is_file())
        self.assertIn("persist.sys.unica.keybox", mgf_patch.read_text(encoding="utf-8"))

    def test_patches_have_expected_hooks_and_no_leaked_stubs(self):
        pif_patch = (ROOT / "unica/mods/pif/framework.jar/0001-Introduce-PlayIntegrityHooks.patch").read_text(encoding="utf-8")
        kb_patch = (ROOT / "unica/mods/keybox/smali/system/framework/framework.jar/0001-Introduce-KeyboxImitationHooks.patch").read_text(encoding="utf-8")

        self.assertIn("PlayIntegrityHooks;->onEngineGetCertificateChain()V", pif_patch)
        self.assertIn(".method private static shouldBlockKeyAttestation()Z", pif_patch)
        self.assertIn("KeyProviderManager;->isKeyboxAvailable()Z", pif_patch)
        self.assertIn(".method public static onSystemPropertiesGet(Ljava/lang/String;)Ljava/lang/String;", pif_patch)
        self.assertIn(".method public static onSystemPropertiesGetInt(Ljava/lang/String;)Ljava/lang/Integer;", pif_patch)
        self.assertIn(".method public static shouldOverrideSysprops(Ljava/lang/String;)Z", pif_patch)
        self.assertIn("onCertificateChain([Ljava/security/cert/Certificate;)", pif_patch)
        self.assertIn("onCertificate(Ljava/security/cert/Certificate;)", pif_patch)
        self.assertIn("sys.pif.overrides", pif_patch)

        pif_customize = (ROOT / "unica/mods/pif/customize.sh").read_text(encoding="utf-8")
        self.assertIn("smali_classes3/android/os/SystemProperties.smali", pif_customize)
        self.assertIn("onSystemPropertiesGet(Ljava/lang/String;)Ljava/lang/String;", pif_customize)
        self.assertIn("onSystemPropertiesGetInt(Ljava/lang/String;)Ljava/lang/Integer;", pif_customize)
        self.assertIn("smali/com/android/server/am/ProcessList.smali", pif_customize)
        self.assertIn("shouldOverrideSysprops(Ljava/lang/String;)Z", pif_customize)
        self.assertIn("engineGetCertificateChain(Ljava/lang/String;)[Ljava/security/cert/Certificate;", pif_customize)
        self.assertIn("onCertificateChain([Ljava/security/cert/Certificate;)", pif_customize)
        self.assertIn("engineGetCertificate(Ljava/lang/String;)Ljava/security/cert/Certificate;", pif_customize)
        self.assertIn("onCertificate(Ljava/security/cert/Certificate;)", pif_customize)
        self.assertIn("Settings$Global.smali", pif_customize)
        self.assertIn("AnimationScaleGuard;->shouldBlockPutString", pif_customize)
        self.assertIn("libandroid_runtime.so", pif_customize)
        self.assertIn("8ede0094201400b4212a0010e2030191ff7f04a9ff2b00f98cde0094", pif_customize)
        self.assertIn("const/16 v26, 0x0", pif_customize)
        self.assertIn("e023409100800a911f2003d5680240f9e00313aa081540f900013fd6e5fdff17", pif_customize)

        prophide_sh = (ROOT / "unica/mods/prophide/system/bin/prophide.sh").read_text(encoding="utf-8")
        self.assertIn("e3b0c44298fc1c149afbf4c8996fb92427ae41e4649b934ca495991b7852b855", prophide_sh)
        self.assertIn("ZERO_SHA", prophide_sh)
        self.assertIn("VB_DIGEST", prophide_sh)
        self.assertIn("PK_DIGEST", prophide_sh)
        self.assertIn("/system/bin/pif_prop_sync", prophide_sh)
        self.assertTrue((ROOT / "unica/mods/prophide/system/bin/pif_prop_sync").is_file())
        prophide_rc = (ROOT / "unica/mods/prophide/system/etc/init/prophide.rc").read_text(encoding="utf-8")
        self.assertIn("service pif_prop_sync /system/bin/pif_prop_sync", prophide_rc)
        self.assertIn("service pif_profile_migrate /system/bin/pif_prop_sync --migrate", prophide_rc)
        self.assertIn("on property:sys.boot_completed=1", prophide_rc)
        self.assertIn("on property:persist.sys.pif.fingerprint=*", prophide_rc)
        prophide_customize = (ROOT / "unica/mods/prophide/customize.sh").read_text(encoding="utf-8")
        self.assertIn("VB_DIGEST", prophide_customize)
        self.assertIn("PK_DIGEST", prophide_customize)
        self.assertIn("(allow prophide block_device (lnk_file (read getattr)))", prophide_customize)
        self.assertIn("(allow init properties_device (dir (mounton add_name remove_name write open)))",
                      prophide_customize)
        self.assertIn("persist.sys.pif.", prophide_customize)
        self.assertIn("persist.sys.unica.", prophide_customize)
        self.assertIn("ro.appcompat_override.", prophide_customize)
        self.assertIn("unica_pif_override_prop", prophide_customize)
        self.assertIn("(allow zygote unica_pif_override_prop (file (getattr open read map)))", prophide_customize)
        self.assertIn("(allow zygote unica_pif_prop (file (getattr open read map)))", prophide_customize)
        self.assertIn("system_internal_property_type", prophide_customize)
        self.assertIn("sys.pif.overrides", prophide_customize)
        self.assertNotIn("(allow appdomain unica_pif_prop", prophide_customize)
        self.assertIn("(allow system_app unica_pif_prop (property_service (set)))", prophide_customize)
        self.assertIn("(allow shell unica_pif_override_prop (file (getattr open read map)))", prophide_customize)
        pif_sync_c = (ROOT / "unica/mods/prophide/src/pif_prop_sync.c").read_text(encoding="utf-8")
        self.assertIn("ro.appcompat_override.", pif_sync_c)
        self.assertIn("ro.build.version.sdk_full", pif_sync_c)
        self.assertIn("apply_prefixed_overrides", pif_sync_c)
        self.assertIn("migrate_legacy_profile", pif_sync_c)
        self.assertIn("seed_default_profile", pif_sync_c)
        self.assertIn("OVERRIDE_ACTIVE_PROP", pif_sync_c)
        self.assertIn("sys.pif.overrides", pif_sync_c)
        self.assertIn("Pixel 8 (CP4A.261205.008.B2)", pif_sync_c)
        self.assertIn("google/shiba/shiba:17/CP4A.261205.008.B2/16937301:user/release-keys", pif_sync_c)
        self.assertIn("__android_log_print", pif_sync_c)
        pif_sync_bin = (ROOT / "unica/mods/prophide/system/bin/pif_prop_sync").read_bytes()
        self.assertIn(b"ro.appcompat_override.", pif_sync_bin)
        self.assertIn(b"ro.build.version.sdk_full", pif_sync_bin)
        self.assertIn(b"sys.pif.overrides", pif_sync_bin)
        self.assertIn(b"seeded default PIF profile", pif_sync_bin)
        self.assertIn(b"migrated legacy PIF profile to Pixel 8 (shiba)", pif_sync_bin)
        self.assertIn(b"pif_prop_sync", pif_sync_bin)
        pif_source = (
            ROOT / "unica/mods/pif/src/io/mesalabs/unica/PlayIntegrityHooks.java"
        ).read_text(encoding="utf-8")
        self.assertIn("PACKAGE_VENDING", pif_source)
        self.assertIn("spoofBuildVending", pif_source)
        self.assertIn("persist.sys.pif.spoof_vending", pif_source)
        self.assertIn("Spoofing fingerprint for Play Store", pif_source)
        self.assertIn("Enabling appcompat sysprop overrides", pif_source)
        self.assertIn("sys.pif.overrides", pif_source)
        self.assertIn("onCertificateChain", pif_source)
        self.assertIn("onCertificate(", pif_source)
        pif_profile_source = (
            ROOT / "unica/mods/pif/src/io/mesalabs/unica/PifProfile.java"
        ).read_text(encoding="utf-8")
        self.assertIn("defaultProfile", pif_profile_source)
        keybox_source = (
            ROOT / "unica/mods/keybox/src/io/mesalabs/unica/KeyboxImitationHooks.java"
        ).read_text(encoding="utf-8")
        self.assertIn("stripAttestationParams", keybox_source)
        self.assertIn("isAttestationOnlyTag", keybox_source)
        self.assertIn("Attested hardware TEE key with keybox certificate", keybox_source)
        self.assertIn("hackCertificateChain", keybox_source)
        self.assertIn("KeyboxCertificateHacker", keybox_source)
        self.assertIn("Hacked existing attestation chain with keybox certificate", keybox_source)
        hacker_source = (
            ROOT / "unica/mods/keybox/src/io/mesalabs/unica/KeyboxCertificateHacker.java"
        ).read_text(encoding="utf-8")
        self.assertIn("TAG_ROOT_OF_TRUST", hacker_source)
        self.assertIn("TAG_MODULE_HASH", hacker_source)
        self.assertIn("resolveBootRoot", hacker_source)
        pif_utils_smali = (
            ROOT / "unica/mods/settings/SecSettings.apk/smali_classes5/io/mesalabs/unica/settings/pif/PIFUtils.smali"
        ).read_text(encoding="utf-8")
        self.assertIn("pif_profile_recommended", pif_utils_smali)
        self.assertIn("withRecommended", pif_utils_smali)
        fetcher_smali = (
            ROOT / "unica/mods/settings/SecSettings.apk/smali_classes5/io/mesalabs/unica/settings/pif/PixelBetaFetcher.smali"
        ).read_text(encoding="utf-8")
        self.assertIn("PixelOS-External/pixel_catalog", fetcher_smali)
        self.assertIn("raw.githubusercontent.com", fetcher_smali)
        self.assertNotIn("developer.android.com", fetcher_smali)
        self.assertIn("CP4A.261205.008.B2", fetcher_smali)
        self.assertIn("Pixel 8", fetcher_smali)
        self.assertIn("shiba", fetcher_smali)

        self.assertIn("KeyboxImitationHooks;->setSecurityLevel(Landroid/system/keystore2/IKeystoreSecurityLevel;I)V", kb_patch)
        self.assertIn("invoke-static/range {p0 .. p5}, Lio/mesalabs/unica/KeyboxImitationHooks;->onGenerateKey(", kb_patch)
        self.assertIn("extractIssuerKeyIdentifier", kb_patch)
        self.assertIn("isInvalidBootBytes", kb_patch)
        self.assertNotIn("KeyboxDbHelper", kb_patch)
        self.assertNotIn("IKeystoreService$Stub$Proxy.smali", kb_patch)

        for label, text in (("pif", pif_patch), ("keybox", kb_patch)):
            self.assertNotIn("+++ b/smali_classes6/android/", text, f"Stub leaked in {label} patch")

    def test_sdk37_libandroid_runtime_and_processlist_dry_run(self):
        lib = ROOT / "out/target/beyond1lte/work_dir/system/system/lib64/libandroid_runtime.so"
        if lib.is_file():
            data = lib.read_bytes()
            source = bytes.fromhex(
                "e023409100800a912b0d0094680240f9e00313aa081540f900013fd6e5fdff17")
            replacement = bytes.fromhex(
                "e023409100800a911f2003d5680240f9e00313aa081540f900013fd6e5fdff17")
            self.assertEqual(data.count(source) + data.count(replacement), 1)
        process_list = (
            ROOT / "out/target/beyond1lte/apktool/system/framework/services.jar/"
                   "smali/com/android/server/am/ProcessList.smali"
        )
        if process_list.is_file():
            text = process_list.read_text(encoding="utf-8", errors="ignore")
            start = text.find(".method public final startProcess(Lcom/android/server/am/HostingRecord")
            end = text.find(".end method", start)
            body = text[start:end]
            self.assertEqual(
                body.count("const/16 v26, 0x0") + body.count("shouldOverrideSysprops(Ljava/lang/String;)Z"),
                1,
            )

    def test_java_host_jvm_suite(self):
        kxml2 = find_kxml2()
        if kxml2 is None:
            self.skipTest("kxml2 JAR not found in Android SDK")

        with tempfile.TemporaryDirectory() as tmp:
            tmp = Path(tmp)
            src = tmp / "src"
            cls = tmp / "cls"
            src.mkdir()
            cls.mkdir()

            # Write test-only shims for Android-only APIs used by compiled classes
            shims = {
                "org/json/JSONObject.java": JSON_SHIM,
                "android/os/Build.java": "package android.os; public class Build { public static String BRAND=\"samsung\"; public static String DEVICE=\"beyond1lte\"; public static String PRODUCT=\"beyond1ltexx\"; public static String MANUFACTURER=\"samsung\"; public static String MODEL=\"SM-G973F\"; public static String ID=\"ID\"; public static String DISPLAY=\"DISPLAY\"; public static String TYPE=\"user\"; public static String TAGS=\"release-keys\"; public static String FINGERPRINT=\"fp\"; public static String HARDWARE=\"hw\"; public static class VERSION { public static String RELEASE=\"16\"; public static String RELEASE_OR_CODENAME=\"16\"; public static String RELEASE_OR_PREVIEW_DISPLAY=\"16\"; public static String INCREMENTAL=\"1\"; public static String SECURITY_PATCH=\"2026-01-05\"; public static String SDK=\"36\"; public static int SDK_INT=36; public static int SDK_INT_FULL=3600000; public static int DEVICE_INITIAL_SDK_INT=0; } }",
                "android/os/Binder.java": "package android.os; public class Binder { public static int getCallingUid() { return 0; } }",
                "android/os/SemSystemProperties.java": "package android.os; public final class SemSystemProperties { public static String get(String k, String d) { return d; } public static boolean getBoolean(String k, boolean d) { return d; } }",
                "android/os/RemoteException.java": "package android.os; public class RemoteException extends Exception {}",
                "android/os/Process.java": "package android.os; public class Process { public static int myUid() { return 10100; } public static int myPid() { return 1; } public static void killProcess(int pid) {} }",
                "android/os/ServiceSpecificException.java": "package android.os; public class ServiceSpecificException extends RuntimeException { public final int errorCode; public ServiceSpecificException(int code) { errorCode = code; } }",
                "android/util/Log.java": "package android.util; public final class Log { public static int w(String t, String m) { return 0; } public static int i(String t, String m) { return 0; } public static int e(String t, String m, Throwable e) { return 0; } public static int d(String t, String m) { return 0; } }",
                "android/util/Xml.java": "package android.util; import org.xmlpull.v1.*; public final class Xml { public static XmlPullParser newPullParser() { try { return XmlPullParserFactory.newInstance().newPullParser(); } catch (Exception e) { throw new RuntimeException(e); } } }",
                "android/content/ComponentName.java": "package android.content; public class ComponentName { public static ComponentName unflattenFromString(String s) { return new ComponentName(); } }",
                "android/content/ContentResolver.java": "package android.content; public class ContentResolver {}",
                "android/content/Context.java": "package android.content; import android.content.pm.PackageManager; public class Context { public String getPackageName() { return null; } public ContentResolver getContentResolver() { return null; } public PackageManager getPackageManager() { return null; } }",
                "android/content/pm/ApplicationInfo.java": "package android.content.pm; public class ApplicationInfo { public int uid; }",
                "android/content/pm/Signature.java": "package android.content.pm; public class Signature { public byte[] toByteArray() { return new byte[0]; } }",
                "android/content/pm/SigningInfo.java": "package android.content.pm; public class SigningInfo { public boolean hasMultipleSigners() { return false; } public Signature[] getApkContentsSigners() { return new Signature[0]; } public Signature[] getSigningCertificateHistory() { return new Signature[0]; } }",
                "android/content/pm/PackageInfo.java": "package android.content.pm; public class PackageInfo { public SigningInfo signingInfo; public long getLongVersionCode() { return 1; } }",
                "android/content/pm/PackageManager.java": "package android.content.pm; public class PackageManager { public static final int GET_SIGNING_CERTIFICATES = 0; public String[] getPackagesForUid(int u) { return null; } public PackageInfo getPackageInfo(String p, int f) { return null; } public ApplicationInfo getApplicationInfo(String p, int f) { return new ApplicationInfo(); } }",
                "android/provider/Settings.java": "package android.provider; import android.content.ContentResolver; public final class Settings { public static final class Global { public static int getInt(ContentResolver c, String k, int d) { return d; } } public static final class Secure { public static String getString(ContentResolver c, String k) { return null; } } }",
                "android/app/Application.java": "package android.app; import android.content.Context; public class Application extends Context { public static String getProcessName() { return null; } }",
                "android/app/TaskStackListener.java": "package android.app; public abstract class TaskStackListener { public void onTaskStackChanged() {} }",
                "android/app/ActivityTaskManager.java": "package android.app; import android.content.ComponentName; public class ActivityTaskManager { public static class RootTaskInfo { public ComponentName topActivity; } public static class Service { public RootTaskInfo getFocusedRootTaskInfo() { return null; } public void registerTaskStackListener(TaskStackListener l) {} } public static Service getService() { return new Service(); } }",
                "android/app/ActivityThread.java": "package android.app; import android.content.Context; public final class ActivityThread { public static Application currentApplication() { return null; } public static ActivityThread currentActivityThread() { return null; } public static String currentPackageName() { return null; } public Context getSystemContext() { return null; } }",
                "android/hardware/security/keymint/KeyParameter.java": "package android.hardware.security.keymint; public class KeyParameter { public int tag; public Object value; }",
                "android/system/keystore2/KeyDescriptor.java": "package android.system.keystore2; public class KeyDescriptor { public int domain; public long nspace; public String alias; public byte[] blob; }",
                "android/system/keystore2/KeyMetadata.java": "package android.system.keystore2; public class KeyMetadata { public KeyDescriptor key; public int keySecurityLevel; public byte[] certificate; public byte[] certificateChain; }",
                "android/system/keystore2/IKeystoreSecurityLevel.java": "package android.system.keystore2; import android.hardware.security.keymint.KeyParameter; import android.os.RemoteException; public interface IKeystoreSecurityLevel { KeyMetadata generateKey(KeyDescriptor k, KeyDescriptor a, KeyParameter[] p, int f, byte[] e) throws RemoteException; KeyMetadata importKey(KeyDescriptor k, KeyDescriptor a, KeyParameter[] p, int f, byte[] d) throws RemoteException; }",
                "io/mesalabs/unica/HostTestDriver.java": HOST_TEST_DRIVER,
            }
            for rel, code in shims.items():
                p = src / rel
                p.parent.mkdir(parents=True, exist_ok=True)
                if rel == "org/json/JSONObject.java":
                    # Split top-level public classes cleanly for javac
                    (p.parent / "JSONException.java").write_text(
                        "package org.json; public class JSONException extends Exception { public JSONException(String m) { super(m); } }",
                        encoding="utf-8",
                    )
                    (p.parent / "JSONArray.java").write_text(
                        "package org.json; import java.util.*; public class JSONArray { final List<Object> items = new ArrayList<>(); public JSONArray() {} public int length() { return items.size(); } public JSONObject optJSONObject(int i) { if (i < 0 || i >= items.size()) return null; Object v = items.get(i); return v instanceof JSONObject ? (JSONObject) v : null; } public String optString(int i) { return optString(i, \"\"); } public String optString(int i, String def) { if (i < 0 || i >= items.size()) return def; Object v = items.get(i); return v == null ? def : String.valueOf(v); } }",
                        encoding="utf-8",
                    )
                    cleaned = re.sub(
                        r"public class JSONException .*?\n\}\n\npublic class JSONArray .*?\n\}\n\n",
                        "",
                        code,
                        flags=re.S,
                    )
                    p.write_text(cleaned, encoding="utf-8")
                else:
                    p.write_text(code, encoding="utf-8")

            real_sources = [
                ROOT / "unica/mods/pif/src/io/mesalabs/unica/PifProfile.java",
                ROOT / "unica/mods/pif/src/io/mesalabs/unica/PlayIntegrityHooks.java",
                ROOT / "unica/mods/pif/src/io/mesalabs/unica/AnimationScaleGuard.java",
                ROOT / "unica/mods/keybox/src/io/mesalabs/unica/IKeyboxProvider.java",
                ROOT / "unica/mods/keybox/src/io/mesalabs/unica/KeyProviderManager.java",
                ROOT / "unica/mods/keybox/src/io/mesalabs/unica/PifCertificatePolicy.java",
                ROOT / "unica/mods/keybox/src/io/mesalabs/unica/PifKeyMintVersion.java",
                ROOT / "unica/mods/keybox/src/io/mesalabs/unica/PifApplicationId.java",
                ROOT / "unica/mods/keybox/src/io/mesalabs/unica/PifAttestation.java",
                ROOT / "unica/mods/keybox/src/io/mesalabs/unica/X509CertBuilder.java",
                ROOT / "unica/mods/keybox/src/io/mesalabs/unica/PifRequestPolicy.java",
                ROOT / "unica/mods/keybox/src/io/mesalabs/unica/PifSoftwareKey.java",
                ROOT / "unica/mods/keybox/src/io/mesalabs/unica/KeyboxCertificateHacker.java",
                ROOT / "unica/mods/keybox/src/io/mesalabs/unica/KeyboxImitationHooks.java",
                ROOT / "unica/mods/settings/src/io/mesalabs/unica/settings/pif/PixelProfiles.java",
                ROOT / "unica/mods/settings/src/io/mesalabs/unica/settings/pif/PifImport.java",
                ROOT / "unica/mods/settings/src/io/mesalabs/unica/settings/pif/PixelBetaFetcher.java",
                ROOT / "unica/mods/settings/src/io/mesalabs/unica/settings/keybox/KeyboxKeyValidation.java",
                ROOT / "unica/mods/settings/src/io/mesalabs/unica/settings/keybox/KeyboxImport.java",
            ]
            all_sources = sorted(src.rglob("*.java")) + real_sources
            comp = subprocess.run(
                ["javac", "-classpath", str(kxml2), "-d", str(cls), *[str(s) for s in all_sources]],
                capture_output=True,
                text=True,
            )
            self.assertEqual(comp.returncode, 0, comp.stderr)
            res = subprocess.run(
                ["java", "-cp", os.pathsep.join([str(cls), str(kxml2)]), "io.mesalabs.unica.HostTestDriver"],
                capture_output=True,
                text=True,
            )
            self.assertEqual(res.returncode, 0, res.stderr + res.stdout)
            self.assertIn("ALL HOST JVM TESTS PASSED", res.stdout)


if __name__ == "__main__":
    unittest.main()
