/*
 * SPDX-License-Identifier: GPL-3.0-or-later
 */
package io.mesalabs.unica.settings.keybox;

import android.content.Context;
import android.net.Uri;
import android.os.Handler;
import android.os.SemSystemProperties;
import android.provider.Settings;
import android.util.Base64;
import android.util.Log;
import android.widget.Toast;
import androidx.preference.Preference;
import com.android.settingslib.utils.ThreadUtils;
import io.mesalabs.unica.settings.pif.PIFUtils;
import io.mesalabs.unica.utils.Utils;
import java.io.ByteArrayInputStream;
import java.io.ByteArrayOutputStream;
import java.io.InputStream;
import java.io.StringReader;
import java.net.HttpURLConnection;
import java.net.URL;
import java.nio.charset.StandardCharsets;
import java.security.cert.CertificateExpiredException;
import java.security.cert.CertificateFactory;
import java.security.cert.CertificateNotYetValidException;
import java.security.cert.X509Certificate;
import java.util.ArrayList;
import java.util.List;
import java.util.Locale;
import org.json.JSONObject;
import org.xmlpull.v1.XmlPullParser;
import org.xmlpull.v1.XmlPullParserFactory;

/**
 * Settings keybox utilities aligned with ColorOS KR keybox import/validation:
 * cryptographic validation, PKCS#8 normalization, single-algorithm RKP support, no secret logging.
 */
public final class KeyboxUtils {
    private static final String TAG = "KeyboxUtils";
    private static final String REVOCATION_LIST_URL = "https://android.googleapis.com/attestation/status";
    private static final int STATUS_LOADED = 0;
    private static final int STATUS_ERROR = 1;
    private static final int STATUS_ERROR_XML = 2;
    private static final int STATUS_NOT_VALID = 3;

    private KeyboxUtils() {}

    public static boolean hasKeyboxData(Context context) {
        String data = Settings.Secure.getString(context.getContentResolver(), "unica_keybox_data");
        return data != null && !data.trim().isEmpty();
    }

    public static boolean isKeyboxInstallable() {
        try {
            Class.forName("io.mesalabs.unica.KeyboxImitationHooks");
            return true;
        } catch (ClassNotFoundException e) {
            return false;
        }
    }

    public static boolean isKeyboxSpoofEnabled() {
        return SemSystemProperties.getBoolean("persist.sys.unica.keybox", false);
    }

    public static void setKeyboxData(Context context, Uri uri) {
        try {
            byte[] raw;
            try (InputStream input = context.getContentResolver().openInputStream(uri)) {
                if (input == null) {
                    showToast(context, STATUS_ERROR);
                    return;
                }
                raw = readBounded(input);
            }
            String normalized = KeyboxImport.normalize(KeyboxImport.decode(raw), true);
            Settings.Secure.putString(context.getContentResolver(), "unica_keybox_data", normalized);
            showToast(context, STATUS_LOADED);
            PIFUtils.killGMS(context);
            PIFUtils.confirmClearPlayStore(context, "unica_keybox_wipe_playstore_message");
        } catch (KeyboxImport.Invalid e) {
            // Log only error code, never raw key material or parser message details.
            Log.w(TAG, "Keybox validation failed: " + e.code);
            if ("K02".equals(e.code) || "K03".equals(e.code) || "K04".equals(e.code) || "K14".equals(e.code)) {
                showToast(context, STATUS_ERROR_XML);
            } else {
                showToast(context, STATUS_NOT_VALID);
            }
        } catch (Exception e) {
            Log.w(TAG, "Keybox import failed: " + e.getClass().getSimpleName());
            showToast(context, STATUS_ERROR);
        }
    }

    public static void setKeyboxPrefSummary(Context context, Preference pref) {
        Handler uiHandler = ThreadUtils.getUiThreadHandler();
        ThreadUtils.postOnBackgroundThread(() -> {
            int result = verifyKeybox(context);
            uiHandler.post(() -> {
                int summaryRes = Utils.getResourceId("string", "unica_keybox_status_loaded");
                int colorRes = Utils.getResourceId("color", "sec_widget_color_primary");
                if (result == 0) {
                    summaryRes = Utils.getResourceId("string", "unica_keybox_status_valid");
                } else if (result == 1) {
                    summaryRes = Utils.getResourceId("string", "unica_keybox_status_revoked");
                    colorRes = Utils.getResourceId("color", "sesl_date_picker_sunday_number_text_color_light");
                } else if (result == 2) {
                    summaryRes = Utils.getResourceId("string", "unica_keybox_status_expired");
                    colorRes = Utils.getResourceId("color", "sesl_date_picker_sunday_number_text_color_light");
                }
                if (pref != null) {
                    pref.setSummary(context.getString(summaryRes));
                    pref.seslSetSummaryColor(context.getColor(colorRes));
                }
            });
        });
    }

    private static byte[] readBounded(InputStream input) throws Exception {
        ByteArrayOutputStream out = new ByteArrayOutputStream();
        byte[] buf = new byte[4096];
        int n;
        while ((n = input.read(buf)) != -1) {
            if (out.size() + n > KeyboxImport.LIMIT) {
                throw new KeyboxImport.Invalid("K01", "Keybox exceeds 128 KiB limit");
            }
            out.write(buf, 0, n);
        }
        return out.toByteArray();
    }

    private static X509Certificate parseCertificate(String pem) throws Exception {
        String body = pem
                .replaceAll("-----BEGIN [^-]+-----", "")
                .replaceAll("-----END [^-]+-----", "")
                .replaceAll("\\s+", "");
        CertificateFactory cf = CertificateFactory.getInstance("X.509");
        return (X509Certificate) cf.generateCertificate(new ByteArrayInputStream(Base64.decode(body, 0)));
    }

    private static int verifyKeybox(Context context) {
        String xml = Settings.Secure.getString(context.getContentResolver(), "unica_keybox_data");
        if (xml == null || xml.trim().isEmpty()) return -1;
        String upper = xml.toUpperCase(Locale.ROOT);
        if (upper.contains("<!DOCTYPE") || upper.contains("<!ENTITY")) return -1;

        List<String> certs = new ArrayList<>();
        try {
            XmlPullParser parser = XmlPullParserFactory.newInstance().newPullParser();
            parser.setInput(new StringReader(xml));
            for (int e = parser.getEventType(); e != XmlPullParser.END_DOCUMENT; e = parser.next()) {
                if (e == XmlPullParser.START_TAG && "Certificate".equals(parser.getName())) {
                    String text = parser.nextText();
                    if (text != null && !text.trim().isEmpty()) certs.add(text.trim());
                }
            }
        } catch (Exception e) {
            return -1;
        }
        if (certs.isEmpty()) return -1;

        List<X509Certificate> parsedCerts = new ArrayList<>(certs.size());
        boolean expired = false;
        try {
            for (String pem : certs) {
                X509Certificate cert = parseCertificate(pem);
                parsedCerts.add(cert);
                try {
                    cert.checkValidity();
                } catch (CertificateExpiredException | CertificateNotYetValidException e) {
                    expired = true;
                }
            }
        } catch (Exception e) {
            return -1;
        }

        try {
            HttpURLConnection conn = (HttpURLConnection) new URL(REVOCATION_LIST_URL).openConnection();
            conn.setRequestMethod("GET");
            conn.setConnectTimeout(3000);
            conn.setReadTimeout(3000);
            conn.setRequestProperty("User-Agent", "UN1CA Settings");
            conn.setRequestProperty("Cache-Control", "no-cache, no-store, no-transform, max-age=0");
            String body;
            try {
                if (conn.getResponseCode() != HttpURLConnection.HTTP_OK) {
                    return expired ? 2 : -1;
                }
                try (InputStream is = conn.getInputStream()) {
                    body = new String(is.readAllBytes(), StandardCharsets.UTF_8);
                }
            } finally {
                conn.disconnect();
            }
            JSONObject entries = new JSONObject(body).getJSONObject("entries");
            for (X509Certificate cert : parsedCerts) {
                // Google's revocation list encodes 128-bit serials as lowercase hex without
                // leading zeros and legacy 64-bit serials as decimal; check both.
                String serialHex = cert.getSerialNumber().toString(16).toLowerCase(Locale.ROOT);
                String serialDec = cert.getSerialNumber().toString();
                if (entries.optJSONObject(serialHex) != null
                        || entries.optJSONObject(serialDec) != null) {
                    return 1;
                }
            }
            return expired ? 2 : 0;
        } catch (Exception e) {
            return expired ? 2 : -1;
        }
    }

    private static void showToast(Context context, int status) {
        String key;
        switch (status) {
            case STATUS_LOADED:
                key = "unica_keybox_toast_loaded";
                break;
            case STATUS_ERROR:
                key = "unica_keybox_toast_error";
                break;
            case STATUS_ERROR_XML:
                key = "unica_keybox_toast_error_xml";
                break;
            case STATUS_NOT_VALID:
                key = "unica_keybox_toast_not_valid";
                break;
            default:
                return;
        }
        Toast.makeText(context, Utils.getResourceId("string", key), Toast.LENGTH_SHORT).show();
    }
}
