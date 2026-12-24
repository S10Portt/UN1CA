/*
 * SPDX-License-Identifier: GPL-3.0-or-later
 */
package io.mesalabs.unica.settings.pif;

import android.app.Activity;
import android.app.ActivityManager;
import android.app.AlertDialog;
import android.content.Context;
import android.content.ContextWrapper;
import android.net.Uri;
import android.os.Build;
import android.os.Handler;
import android.os.SemSystemProperties;
import android.text.format.DateFormat;
import android.util.Log;
import android.widget.Toast;
import androidx.preference.Preference;
import com.android.settingslib.utils.ThreadUtils;
import io.mesalabs.unica.utils.Utils;
import java.io.ByteArrayOutputStream;
import java.io.InputStream;
import java.text.ParseException;
import java.text.SimpleDateFormat;
import java.util.Date;
import java.util.Locale;
import org.json.JSONException;
import org.json.JSONObject;

/** Settings PIF controller utilities with direct Google Pixel Beta/Canary fetching. */
public final class PIFUtils {
    private static final String TAG = "PIFUtils";
    private static final String PLAY_STORE_PACKAGE = "com.android.vending";
    private static final String[] GMS_FAMILY = {
            PLAY_STORE_PACKAGE,
            "com.google.android.gms.unstable",
            "com.google.android.gms",
            "com.google.android.gms.persistent",
            "com.google.android.rkpdapp",
            "com.google.android.gsf",
            "com.google.android.contactkeys",
            "com.google.android.safetycore",
            "com.google.android.googlequicksearchbox",
    };
    private static final int FILE_LIMIT = 128 * 1024;
    private static final int STATUS_CHECKING = 0;
    private static final int STATUS_UPDATED = 1;
    private static final int STATUS_UP_TO_DATE = 2;
    private static final int STATUS_CUSTOM = 3;
    private static final int STATUS_ERROR = 4;
    private static final int STATUS_ERROR_CUSTOM = 5;
    private static final int STATUS_FETCHING_DEVICES = 6;
    private static final int STATUS_DOWNLOADING = 7;

    private PIFUtils() {}

    public static CharSequence getFormattedPIFVersion() {
        String version = SemSystemProperties.get("persist.sys.pif.version", "");
        if (version == null || version.trim().isEmpty()) {
            String model = SemSystemProperties.get("persist.sys.pif.model", "null");
            String id = SemSystemProperties.get("persist.sys.pif.id", "null");
            if (!"null".equals(model) && !"null".equals(id)) {
                return model + " (" + id + ")";
            }
            return "20261004";
        }
        if (version.matches("\\d{8}")) {
            try {
                Date parsed = new SimpleDateFormat("yyyyMMdd", Locale.US).parse(version);
                String pattern = DateFormat.getBestDateTimePattern(Locale.getDefault(), "dMMMMyyyy");
                return DateFormat.format(pattern, parsed).toString();
            } catch (ParseException ignored) { }
        }
        return version;
    }

    public static boolean isPIFEnabled() {
        return SemSystemProperties.getBoolean("persist.sys.unica.pif", true);
    }

    public static boolean isPIFInstallable() {
        try {
            Class.forName("io.mesalabs.unica.PlayIntegrityHooks");
            return true;
        } catch (ClassNotFoundException e) {
            return false;
        }
    }

    public static void killGMS(Context context) {
        if (context == null) return;
        ActivityManager am = (ActivityManager) context.getSystemService(Context.ACTIVITY_SERVICE);
        if (am == null) return;
        for (String pkg : GMS_FAMILY) {
            try {
                am.forceStopPackage(pkg);
            } catch (RuntimeException e) {
                Log.w(TAG, "Could not stop " + pkg, e);
            }
        }
    }

    /**
     * Play Store caches integrity verdicts in its own app data; force-stopping does not drop that
     * cache. Mirrors PixelOS SpoofStore.confirmClearPlayStore() after saving a new PIF or keybox.
     */
    public static void confirmClearPlayStore(Context context, String messageResName) {
        if (!isUiContextAlive(context)) return;
        try {
            new AlertDialog.Builder(context)
                    .setTitle(getStringRes(context, "unica_pif_wipe_playstore_title"))
                    .setMessage(getStringRes(context, messageResName))
                    .setPositiveButton(getStringRes(context, "unica_pif_wipe_confirm"),
                            (dialog, which) -> clearPlayStoreData(context))
                    .setNegativeButton(getStringRes(context, "unica_pif_dialog_cancel"), null)
                    .show();
        } catch (RuntimeException e) {
            Log.w(TAG, "Could not show Play Store wipe confirmation dialog", e);
        }
    }

    public static boolean clearPlayStoreData(Context context) {
        if (context == null) return false;
        ActivityManager am = (ActivityManager) context.getSystemService(Context.ACTIVITY_SERVICE);
        if (am == null) return false;
        try {
            boolean cleared = am.clearApplicationUserData(PLAY_STORE_PACKAGE, null);
            int resId = Utils.getResourceId("string",
                    cleared ? "unica_pif_wipe_done" : "unica_pif_toast_error");
            Toast.makeText(context, resId, Toast.LENGTH_SHORT).show();
            return cleared;
        } catch (RuntimeException e) {
            Log.w(TAG, "Could not clear Play Store data", e);
            showToast(context, STATUS_ERROR);
            return false;
        }
    }

    public static void updatePIF(Context context, Preference togglePref) {
        if (!isUiContextAlive(context)) return;
        discoverDevices(context, togglePref);
    }

    private static void discoverDevices(Context context, Preference togglePref) {
        showToast(context, STATUS_FETCHING_DEVICES);
        Handler uiHandler = ThreadUtils.getUiThreadHandler();
        ThreadUtils.postOnBackgroundThread(() -> {
            try {
                PixelBetaFetcher fetcher = new PixelBetaFetcher();
                PixelBetaFetcher.Catalog catalog = fetcher.discover().withRecommended();
                uiHandler.post(() -> showDevicePicker(context, togglePref, fetcher, catalog));
            } catch (Exception e) {
                Log.e(TAG, "Failed to fetch Pixel fingerprint catalog", e);
                uiHandler.post(() -> showToast(context, STATUS_ERROR));
            }
        });
    }

    private static int defaultProfileIndex(PixelBetaFetcher.Catalog catalog) {
        for (int i = 0; i < catalog.profiles.size(); i++) {
            if (PixelBetaFetcher.RECOMMENDED_CODENAME.equals(catalog.profiles.get(i).codename)) {
                return i;
            }
        }
        String recommended = catalog.defaultCodename;
        if (recommended != null) {
            for (int i = 0; i < catalog.profiles.size(); i++) {
                if (recommended.equals(catalog.profiles.get(i).codename)) return i;
            }
        }
        for (String codename : catalog.generationOrder) {
            for (int i = 0; i < catalog.profiles.size(); i++) {
                if (codename.equals(catalog.profiles.get(i).codename)) return i;
            }
        }
        return 0;
    }

    private static void showDevicePicker(
            Context context,
            Preference togglePref,
            PixelBetaFetcher fetcher,
            PixelBetaFetcher.Catalog catalog) {
        if (!isUiContextAlive(context)) return;
        String recommended = getStringRes(context, "unica_pif_recommended");
        int defaultIndex = defaultProfileIndex(catalog);
        String[] labels = new String[catalog.profiles.size()];
        for (int i = 0; i < catalog.profiles.size(); i++) {
            PixelBetaFetcher.Profile profile = catalog.profiles.get(i);
            labels[i] = profile.model + " (" + profile.codename + ")"
                    + (i == defaultIndex ? " · " + recommended : "");
        }
        final int[] choice = {defaultIndex};
        new AlertDialog.Builder(context)
                .setTitle(getStringRes(context, "unica_pif_device_title"))
                .setSingleChoiceItems(labels, defaultIndex, (dialog, which) -> choice[0] = which)
                .setPositiveButton(android.R.string.ok, (dialog, which) ->
                        downloadAndApply(context, togglePref, fetcher, catalog,
                                catalog.profiles.get(choice[0])))
                .setNegativeButton(getStringRes(context, "unica_pif_dialog_cancel"), null)
                .show();
    }

    private static void downloadAndApply(
            Context context,
            Preference togglePref,
            PixelBetaFetcher fetcher,
            PixelBetaFetcher.Catalog catalog,
            PixelBetaFetcher.Profile profile) {
        showToast(context, STATUS_DOWNLOADING);
        Handler uiHandler = ThreadUtils.getUiThreadHandler();
        ThreadUtils.postOnBackgroundThread(() -> {
            try {
                JSONObject normalized = fetcher.download(catalog, profile, Build.VERSION.RELEASE);
                uiHandler.post(() -> {
                    try {
                        setPIFProps(normalized);
                        showToast(context, STATUS_UPDATED);
                        killGMS(context);
                        if (togglePref != null) togglePref.setSummary(getFormattedPIFVersion());
                        confirmClearPlayStore(context, "unica_pif_wipe_playstore_message");
                    } catch (JSONException e) {
                        Log.e(TAG, "Failed to apply fetched PIF props", e);
                        showToast(context, STATUS_ERROR);
                    }
                });
            } catch (Exception e) {
                Log.e(TAG, "Failed to prepare Pixel profile", e);
                uiHandler.post(() -> showToast(context, STATUS_ERROR));
            }
        });
    }

    public static void loadCustomPropsFromUri(Context context, Preference togglePref, Uri uri) {
        try {
            byte[] raw;
            try (InputStream input = context.getContentResolver().openInputStream(uri)) {
                if (input == null) return;
                raw = readBounded(input);
            }
            JSONObject normalized;
            try {
                normalized = PifImport.normalizeJson(raw, Build.VERSION.RELEASE);
            } catch (Exception jsonFailed) {
                normalized = PifImport.normalizeProperties(raw, Build.VERSION.RELEASE);
            }
            setPIFProps(normalized);
            showToast(context, STATUS_CUSTOM);
            killGMS(context);
            if (togglePref != null) togglePref.setSummary(getFormattedPIFVersion());
            confirmClearPlayStore(context, "unica_pif_wipe_playstore_message");
        } catch (Exception e) {
            Log.e(TAG, "Failed to import custom PIF file", e);
            showToast(context, STATUS_ERROR_CUSTOM);
        }
    }

    private static byte[] readBounded(InputStream input) throws Exception {
        ByteArrayOutputStream out = new ByteArrayOutputStream();
        byte[] buf = new byte[4096];
        int n;
        while ((n = input.read(buf)) != -1) {
            if (out.size() + n > FILE_LIMIT) {
                throw new IllegalArgumentException("PIF file exceeds 128 KiB limit");
            }
            out.write(buf, 0, n);
        }
        return out.toByteArray();
    }

    private static void setPIFProps(JSONObject json) throws JSONException {
        SemSystemProperties.set("persist.sys.pif.version", json.optString("VERSION", "Custom"));
        SemSystemProperties.set("persist.sys.pif.product", json.optString("PRODUCT", "null"));
        SemSystemProperties.set("persist.sys.pif.device", json.optString("DEVICE", "null"));
        SemSystemProperties.set("persist.sys.pif.manufacturer", json.optString("MANUFACTURER", "null"));
        SemSystemProperties.set("persist.sys.pif.brand", json.optString("BRAND", "null"));
        SemSystemProperties.set("persist.sys.pif.model", json.optString("MODEL", "null"));
        SemSystemProperties.set("persist.sys.pif.release", json.optString("RELEASE", "null"));
        SemSystemProperties.set("persist.sys.pif.incremental", json.optString("INCREMENTAL", "null"));
        SemSystemProperties.set("persist.sys.pif.id", json.optString("ID", "null"));
        SemSystemProperties.set("persist.sys.pif.type", json.optString("TYPE", "null"));
        SemSystemProperties.set("persist.sys.pif.tags", json.optString("TAGS", "null"));
        SemSystemProperties.set("persist.sys.pif.security_patch", json.optString("SECURITY_PATCH", "null"));
        SemSystemProperties.set("persist.sys.pif.first_api_level", json.optString("FIRST_API_LEVEL", "null"));
        SemSystemProperties.set("persist.sys.pif.hardware", json.optString("HARDWARE", "null"));
        SemSystemProperties.set("persist.sys.pif.sdk_int", json.optString("SDK_INT", "null"));
        // Write fingerprint last so init's on property:persist.sys.pif.fingerprint=* trigger
        // runs pif_prop_sync after every other field is committed.
        SemSystemProperties.set("persist.sys.pif.fingerprint", json.getString("FINGERPRINT"));
        // Any profile chosen in Settings is an explicit user choice; stop the one-time
        // legacy default migration in pif_prop_sync from replacing it on the next boot.
        SemSystemProperties.set("persist.sys.unica.pif_profile_recommended", "1");
    }

    private static boolean isUiContextAlive(Context context) {
        if (context == null) return false;
        Context current = context;
        while (current instanceof ContextWrapper && !(current instanceof Activity)) {
            Context base = ((ContextWrapper) current).getBaseContext();
            if (base == null || base == current) break;
            current = base;
        }
        if (current instanceof Activity) {
            Activity activity = (Activity) current;
            return !activity.isFinishing() && !activity.isDestroyed();
        }
        return false;
    }

    private static String getStringRes(Context context, String name) {
        return context.getString(Utils.getResourceId("string", name));
    }

    private static void showToast(Context context, int status) {
        String key;
        switch (status) {
            case STATUS_CHECKING:
                key = "unica_pif_toast_checking";
                break;
            case STATUS_UPDATED:
                key = "unica_pif_toast_updated";
                break;
            case STATUS_UP_TO_DATE:
                key = "unica_pif_toast_up_to_date";
                break;
            case STATUS_CUSTOM:
                key = "unica_pif_toast_custom";
                break;
            case STATUS_ERROR:
                key = "unica_pif_toast_error";
                break;
            case STATUS_ERROR_CUSTOM:
                key = "unica_pif_toast_error_custom";
                break;
            case STATUS_FETCHING_DEVICES:
                key = "unica_pif_toast_fetching_devices";
                break;
            case STATUS_DOWNLOADING:
                key = "unica_pif_toast_downloading";
                break;
            default:
                return;
        }
        int resId = Utils.getResourceId("string", key);
        Toast.makeText(context, resId, Toast.LENGTH_SHORT).show();
    }
}
