/*
 * SPDX-License-Identifier: GPL-3.0-or-later
 */
package io.mesalabs.unica;

import android.app.ActivityThread;
import android.content.Context;
import android.os.SemSystemProperties;
import android.provider.Settings;
import android.util.Log;
import android.util.Xml;
import java.io.StringReader;
import java.nio.charset.StandardCharsets;
import java.util.ArrayList;
import java.util.Base64;
import java.util.HashMap;
import java.util.List;
import java.util.Locale;
import java.util.Map;
import java.util.Objects;
import java.util.regex.Pattern;
import org.xmlpull.v1.XmlPullParser;

/**
 * Loads keybox XML from Settings.Secure.unica_keybox_data.
 * Supports both dual-algorithm (EC+RSA) and single-algorithm (RKP EC-only / RSA-only) keyboxes.
 */
public final class KeyProviderManager {
    private static final String TAG = "KeyProviderManager";
    private static final String KEYBOX_SETTING = "unica_keybox_data";
    private static final int MAX_KEYBOX_BYTES = 128 * 1024;
    private static final Pattern XML_COMMENT = Pattern.compile("<!--.*?-->", Pattern.DOTALL);
    private static volatile IKeyboxProvider sInstance;
    private static String sCachedRawXml;
    private static boolean sHasCached;

    private KeyProviderManager() {}

    public static IKeyboxProvider getProvider() {
        String raw = readConfiguredKeyboxXml();
        synchronized (KeyProviderManager.class) {
            if (sHasCached && Objects.equals(sCachedRawXml, raw)) {
                return sInstance;
            }
            DefaultKeyboxProvider loaded = new DefaultKeyboxProvider(false);
            loaded.loadXml(raw);
            sCachedRawXml = raw;
            sInstance = loaded;
            sHasCached = true;
            return loaded;
        }
    }

    static void invalidateCache() {
        synchronized (KeyProviderManager.class) {
            sCachedRawXml = null;
            sInstance = null;
            sHasCached = false;
        }
    }

    private static String readConfiguredKeyboxXml() {
        try {
            Context ctx = getApplicationContext();
            if (ctx == null) return null;
            return Settings.Secure.getString(ctx.getContentResolver(), KEYBOX_SETTING);
        } catch (Throwable ignored) {
            return null;
        }
    }

    public static boolean isKeyboxAvailable() {
        if (!SemSystemProperties.getBoolean("persist.sys.unica.keybox", false)) return false;
        // Secure Wi-Fi (com.samsung.android.fast) requires real keystore2 SAK attestation.
        if ("com.samsung.android.fast".equals(ActivityThread.currentPackageName())) return false;
        return getProvider().hasKeybox();
    }

    static IKeyboxProvider parseXml(String xml) {
        DefaultKeyboxProvider provider = new DefaultKeyboxProvider(false);
        provider.loadXml(xml);
        return provider;
    }

    private static Context getApplicationContext() {
        try {
            Context app = ActivityThread.currentApplication();
            if (app != null) return app;
            ActivityThread thread = ActivityThread.currentActivityThread();
            return thread != null ? thread.getSystemContext() : null;
        } catch (Throwable ignored) {
            return null;
        }
    }

    static final class DefaultKeyboxProvider implements IKeyboxProvider {
        private final Map<String, String> privateKeys = new HashMap<>();
        private final Map<String, List<String>> certChains = new HashMap<>();

        DefaultKeyboxProvider() {
            this(true);
        }

        DefaultKeyboxProvider(boolean autoLoad) {
            if (!autoLoad) return;
            Context context = getApplicationContext();
            if (context == null) {
                Log.w(TAG, "Application context unavailable");
                return;
            }
            try {
                String xml = Settings.Secure.getString(context.getContentResolver(), KEYBOX_SETTING);
                loadXml(xml);
            } catch (Exception e) {
                Log.w(TAG, "Failed to read keybox setting");
            }
        }

        void loadXml(String xml) {
            privateKeys.clear();
            certChains.clear();
            if (xml == null) return;
            String trimmed = xml.trim();
            if (trimmed.isEmpty()) return;
            if (trimmed.startsWith("\ufeff")) trimmed = trimmed.substring(1).trim();
            String upper = trimmed.toUpperCase(Locale.ROOT);
            if (upper.contains("<!DOCTYPE") || upper.contains("<!ENTITY")) return;
            if (!trimmed.contains("<AndroidAttestation")) {
                try {
                    byte[] decoded = Base64.getDecoder().decode(trimmed.replaceAll("\\s+", ""));
                    if (decoded.length > MAX_KEYBOX_BYTES) return;
                    String asXml = new String(decoded, StandardCharsets.UTF_8).trim();
                    if (asXml.startsWith("\ufeff")) asXml = asXml.substring(1).trim();
                    String decodedUpper = asXml.toUpperCase(Locale.ROOT);
                    if (decodedUpper.contains("<!DOCTYPE") || decodedUpper.contains("<!ENTITY")) return;
                    trimmed = asXml;
                } catch (IllegalArgumentException ignored) {
                    return;
                }
            }
            trimmed = XML_COMMENT.matcher(trimmed).replaceAll("").trim();
            int rootStart = trimmed.indexOf("<AndroidAttestation");
            int rootEnd = trimmed.lastIndexOf("</AndroidAttestation>");
            if (rootStart >= 0 && rootEnd > rootStart) {
                trimmed = trimmed.substring(rootStart, rootEnd + "</AndroidAttestation>".length());
            }

            try {
                XmlPullParser parser = Xml.newPullParser();
                parser.setInput(new StringReader(trimmed));
                String currentAlg = null;
                List<String> currentCerts = null;
                String currentPriv = null;
                int keyboxCount = 0;

                for (int event = parser.getEventType(); event != XmlPullParser.END_DOCUMENT; event = parser.next()) {
                    if (event == XmlPullParser.START_TAG) {
                        String tag = parser.getName();
                        if ("Keybox".equals(tag)) {
                            if (++keyboxCount > 1) {
                                privateKeys.clear();
                                certChains.clear();
                                return;
                            }
                        } else if ("Key".equals(tag)) {
                            String alg = parser.getAttributeValue(null, "algorithm");
                            currentAlg = canonicalAlgorithm(alg);
                            currentPriv = null;
                            currentCerts = currentAlg == null ? null : new ArrayList<>();
                        } else if ("PrivateKey".equals(tag) && currentAlg != null) {
                            String format = parser.getAttributeValue(null, "format");
                            if (format != null && !"pem".equalsIgnoreCase(format.trim())) {
                                currentAlg = null;
                                currentCerts = null;
                                continue;
                            }
                            String text = parser.nextText();
                            if (text != null && !text.trim().isEmpty()) currentPriv = text.trim();
                        } else if ("Certificate".equals(tag) && currentAlg != null && currentCerts != null) {
                            String format = parser.getAttributeValue(null, "format");
                            if (format != null && !"pem".equalsIgnoreCase(format.trim())) {
                                currentAlg = null;
                                currentCerts = null;
                                continue;
                            }
                            String text = parser.nextText();
                            if (text != null && !text.trim().isEmpty()) currentCerts.add(text.trim());
                        }
                    } else if (event == XmlPullParser.END_TAG && "Key".equals(parser.getName())) {
                        if (currentAlg != null && currentPriv != null
                                && currentCerts != null && !currentCerts.isEmpty() && currentCerts.size() <= 9) {
                            privateKeys.put(currentAlg, currentPriv);
                            certChains.put(currentAlg, new ArrayList<>(currentCerts));
                        }
                        currentAlg = null;
                        currentPriv = null;
                        currentCerts = null;
                    }
                }
            } catch (Exception e) {
                privateKeys.clear();
                certChains.clear();
                Log.w(TAG, "XML keybox parse failed");
            }
        }

        private static String canonicalAlgorithm(String alg) {
            if (alg == null) return null;
            String lower = alg.trim().toLowerCase(Locale.ROOT);
            if ("ec".equals(lower) || "ecdsa".equals(lower)) return "EC";
            if ("rsa".equals(lower)) return "RSA";
            return null;
        }

        private boolean hasAlgorithm(String alg) {
            List<String> chain = certChains.get(alg);
            return privateKeys.containsKey(alg) && chain != null && !chain.isEmpty();
        }

        private String resolveAlgorithm(String requested) {
            if (hasAlgorithm(requested)) return requested;
            String other = "EC".equals(requested) ? "RSA" : "EC";
            return hasAlgorithm(other) ? other : null;
        }

        @Override
        public boolean hasKeybox() {
            return hasAlgorithm("EC") || hasAlgorithm("RSA");
        }

        @Override
        public String getEcPrivateKey() {
            String alg = resolveAlgorithm("EC");
            return alg == null ? null : privateKeys.get(alg);
        }

        @Override
        public String[] getEcCertificateChain() {
            String alg = resolveAlgorithm("EC");
            if (alg == null) return new String[0];
            List<String> chain = certChains.get(alg);
            return chain.toArray(new String[0]);
        }

        @Override
        public String getRsaPrivateKey() {
            String alg = resolveAlgorithm("RSA");
            return alg == null ? null : privateKeys.get(alg);
        }

        @Override
        public String[] getRsaCertificateChain() {
            String alg = resolveAlgorithm("RSA");
            if (alg == null) return new String[0];
            List<String> chain = certChains.get(alg);
            return chain.toArray(new String[0]);
        }
    }
}
