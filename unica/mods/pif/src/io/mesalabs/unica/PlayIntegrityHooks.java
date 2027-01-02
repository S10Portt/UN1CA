/*
 * SPDX-License-Identifier: GPL-3.0-or-later
 */
package io.mesalabs.unica;

import android.app.ActivityTaskManager;
import android.app.Application;
import android.app.TaskStackListener;
import android.content.ComponentName;
import android.content.Context;
import android.content.pm.ApplicationInfo;
import android.os.Binder;
import android.os.Build;
import android.os.Process;
import android.os.SemSystemProperties;
import android.util.Log;
import java.lang.reflect.Field;
import java.lang.reflect.Method;
import java.lang.reflect.Modifier;
import java.util.Arrays;
import java.util.Collections;
import java.util.HashMap;
import java.util.Map;
import java.util.Objects;

/**
 * Scoped Play Integrity Build and SystemProperties hooks (aligned with PixelOS / ColorOS):
 * - Build + SystemProperties overrides restricted strictly to com.google.android.gms.unstable.
 * - Unsafe static-final fallback with read-back verification.
 * - Canary numeric-release preservation and Build.DISPLAY consistency.
 */
public final class PlayIntegrityHooks {
    private static final String TAG = "PlayIntegrityHooks";
    private static final boolean DEBUG = false;
    private static final String PACKAGE_GMS = "com.google.android.gms";
    private static final String PROCESS_GMS_UNSTABLE = "com.google.android.gms.unstable";
    private static final String PACKAGE_VENDING = "com.android.vending";
    private static final String PROCESS_VENDING = "com.android.vending";
    private static final String SPOOF_VENDING_PROP = "persist.sys.pif.spoof_vending";
    private static final ComponentName GMS_ADD_ACCOUNT_ACTIVITY =
            ComponentName.unflattenFromString("com.google.android.gms/.auth.uiflows.minutemaid.MinuteMaidActivity");
    private static final String[] PARTITIONS = {
            "", "system.", "system_ext.", "vendor.", "odm.", "product.",
            "bootimage.", "system_dlkm.", "vendor_dlkm.", "odm_dlkm."
    };

    private static volatile String sProcessName;
    private static volatile Map<String, String> sDroidGuardProps;
    private static volatile String sDroidGuardPatch;

    private static final Object sUnsafeLock = new Object();
    private static boolean sUnsafeLookedUp;
    private static Object sUnsafe;
    private static Method sPutObject;
    private static Method sPutInt;
    private static Field sFieldOffset;
    private static Method sFieldGetOffset;

    private PlayIntegrityHooks() {}

    public static void setProps(Context context) {
        if (context == null) return;
        String packageName = context.getPackageName();
        String processName = Application.getProcessName();
        if (packageName == null || processName == null || packageName.isEmpty()) return;

        sProcessName = processName;
        if (!isPIFEnabled()) return;

        // Skip GMS spoofing during Setup Wizard / FRP so initial Google sign-in succeeds on Android 17.
        try {
            if (android.provider.Settings.Global.getInt(
                    context.getContentResolver(), "device_provisioned", 1) == 0) {
                dlog("Device not yet provisioned; skipping GMS spoof");
                return;
            }
        } catch (Throwable ignored) {
        }

        // Build + SystemProperties spoofing is scoped to DroidGuard
        // (com.google.android.gms.unstable). Play Store only gets the certified
        // fingerprint, matching PixelOS SpoofManager/PlayIntegritySpoofService.
        if (PACKAGE_GMS.equals(packageName) && shouldTryToCertifyDevice()) {
            Log.i(TAG, "Spoofing build for GMS unstable process");
            spoofBuildGms();
        } else if (PACKAGE_VENDING.equals(packageName)
                && PROCESS_VENDING.equals(processName)
                && isVendingFingerprintSpoofEnabled()) {
            spoofBuildVending();
        }
    }

    private static boolean isVendingFingerprintSpoofEnabled() {
        try {
            String value = SemSystemProperties.get(SPOOF_VENDING_PROP, "1");
            return value == null
                    || (!"0".equals(value.trim()) && !"false".equalsIgnoreCase(value.trim()));
        } catch (Throwable ignored) {
            return true;
        }
    }

    private static void spoofBuildVending() {
        PifProfile profile = PifProfile.load(PifProfile.currentRomRelease());
        if (profile.fingerprint == null) return;
        setPropValue("FINGERPRINT", profile.fingerprint);
        Log.i(TAG, "Spoofing fingerprint for Play Store");
    }

    /**
     * Returns a spoofed property value for android.os.SystemProperties.get(...) inside
     * com.google.android.gms.unstable only, or null for all other processes/keys.
     */
    public static String onSystemPropertiesGet(String key) {
        Map<String, String> props = sDroidGuardProps;
        if (props == null || key == null || key.isEmpty()) return null;
        String exact = props.get(key);
        if (exact != null) return exact;
        if (key.startsWith("ro.")) {
            String patch = sDroidGuardPatch;
            if (patch != null && (key.endsWith(".security_patch") || key.endsWith(".real_security_patch"))) {
                return patch;
            }
        }
        return null;
    }

    /**
     * Returns a spoofed integer value for android.os.SystemProperties.getInt(...) inside
     * com.google.android.gms.unstable only, or null when not overridden.
     */
    public static Integer onSystemPropertiesGetInt(String key) {
        String value = onSystemPropertiesGet(key);
        if (value == null) return null;
        try {
            return Integer.valueOf(value);
        } catch (NumberFormatException ignored) {
            return null;
        }
    }

    public static void onEngineGetCertificateChain() {
        if (!isPIFEnabled()) return;
        if (!isCallerSafetyNet()) return;
        if (shouldBlockKeyAttestation()) {
            dlog("Key attestation blocking is disabled because a keybox is defined to spoof");
            return;
        }
        dlog("Blocked key attestation");
        throw new UnsupportedOperationException();
    }

    /**
     * Applies keybox certificate-chain substitution to an existing attested
     * keystore chain. KeyboxImitationHooks lives in the optional keybox module,
     * so resolve it reflectively and leave the chain untouched when absent.
     */
    public static java.security.cert.Certificate[] onCertificateChain(
            java.security.cert.Certificate[] chain) {
        if (chain == null || chain.length == 0) return chain;
        try {
            Class<?> hooks = Class.forName("io.mesalabs.unica.KeyboxImitationHooks");
            Object result = hooks
                    .getMethod("hackCertificateChain",
                            java.security.cert.Certificate[].class)
                    .invoke(null, (Object) chain);
            return result instanceof java.security.cert.Certificate[]
                    ? (java.security.cert.Certificate[]) result : chain;
        } catch (Throwable ignored) {
            return chain;
        }
    }

    public static java.security.cert.Certificate onCertificate(
            java.security.cert.Certificate certificate) {
        if (certificate == null) return null;
        try {
            java.security.cert.Certificate[] result = onCertificateChain(
                    new java.security.cert.Certificate[]{certificate});
            return result != null && result.length > 0 ? result[0] : certificate;
        } catch (Throwable ignored) {
            return certificate;
        }
    }

    /**
     * Enables Zygote's bionic appcompat override reload for DroidGuard only,
     * mirroring PixelOS SpoofManager.shouldOverrideSysprops() + ProcessList.
     * The sys.pif.overrides flag is published by pif_prop_sync only after the
     * staging override props were successfully written for the active profile.
     */
    public static boolean shouldOverrideSysprops(String processName) {
        if (!PROCESS_GMS_UNSTABLE.equals(processName)) return false;
        if (!isPIFEnabled()) return false;
        try {
            boolean active = SemSystemProperties.getBoolean("sys.pif.overrides", false);
            if (active) {
                Log.i(TAG, "Enabling appcompat sysprop overrides for " + processName);
            }
            return active;
        } catch (Throwable ignored) {
            return false;
        }
    }

    public static boolean shouldBypassTaskPermission(Context context) {
        if (context == null || context.getPackageManager() == null) return false;
        int callingUid = Binder.getCallingUid();
        try {
            ApplicationInfo info = context.getPackageManager().getApplicationInfo(PACKAGE_GMS, 0);
            int gmsUid = info.uid;
            dlog("shouldBypassTaskPermission: gmsUid:" + gmsUid + " callingUid:" + callingUid);
            return gmsUid == callingUid;
        } catch (Exception e) {
            Log.e(TAG, "shouldBypassTaskPermission: unable to get gms uid", e);
            return false;
        }
    }

    private static boolean shouldBlockKeyAttestation() {
        return KeyProviderManager.isKeyboxAvailable();
    }

    private static boolean isPIFEnabled() {
        return SemSystemProperties.getBoolean("persist.sys.unica.pif", true);
    }

    private static boolean isCallerSafetyNet() {
        return Arrays.stream(Thread.currentThread().getStackTrace())
                .anyMatch(frame -> frame.getClassName().toLowerCase().contains("droidguard"));
    }

    private static boolean shouldTryToCertifyDevice() {
        String process = Application.getProcessName();
        if (!PROCESS_GMS_UNSTABLE.equals(process)) return false;
        boolean was = isGmsAddAccountActivityOnTop();
        if (!was) return true;
        dlog("Skip spoofing build for GMS, because GmsAddAccountActivityOnTop!");
        TaskStackListener listener = new TaskStackListener() {
            @Override
            public void onTaskStackChanged() {
                boolean isNow = isGmsAddAccountActivityOnTop();
                if (isNow != was) {
                    dlog(String.format("%s changed: isNow=%b, was=%b, killing myself!",
                            "GmsAddAccountActivityOnTop", isNow, was));
                    Process.killProcess(Process.myPid());
                }
            }
        };
        try {
            ActivityTaskManager.getService().registerTaskStackListener(listener);
            return false;
        } catch (Exception e) {
            Log.e(TAG, "Failed to register task stack listener!", e);
            return true;
        }
    }

    private static boolean isGmsAddAccountActivityOnTop() {
        try {
            ActivityTaskManager.RootTaskInfo focused = ActivityTaskManager.getService().getFocusedRootTaskInfo();
            return focused != null
                    && focused.topActivity != null
                    && focused.topActivity.equals(GMS_ADD_ACCOUNT_ACTIVITY);
        } catch (Exception e) {
            Log.e(TAG, "Unable to get top activity!", e);
            return false;
        }
    }

    static Map<String, String> buildPropertyOverrides(PifProfile profile) {
        Map<String, String> map = new HashMap<>();
        for (String part : PARTITIONS) {
            if (profile.manufacturer != null) map.put("ro.product." + part + "manufacturer", profile.manufacturer);
            if (profile.brand != null) map.put("ro.product." + part + "brand", profile.brand);
            if (profile.model != null) map.put("ro.product." + part + "model", profile.model);
            if (profile.device != null) map.put("ro.product." + part + "device", profile.device);
            if (profile.product != null) map.put("ro.product." + part + "name", profile.product);

            if (profile.fingerprint != null) map.put("ro." + part + "build.fingerprint", profile.fingerprint);
            if (profile.buildId != null) map.put("ro." + part + "build.id", profile.buildId);
            if (profile.buildType != null) map.put("ro." + part + "build.type", profile.buildType);
            if (profile.buildTags != null) map.put("ro." + part + "build.tags", profile.buildTags);
            if (profile.release != null) map.put("ro." + part + "build.version.release", profile.release);
            if (profile.incremental != null) map.put("ro." + part + "build.version.incremental", profile.incremental);
        }
        if (profile.manufacturer != null) map.put("ro.product.manufacturer_for_attestation", profile.manufacturer);
        if (profile.brand != null) map.put("ro.product.brand_for_attestation", profile.brand);
        if (profile.model != null) map.put("ro.product.model_for_attestation", profile.model);
        if (profile.device != null) {
            map.put("ro.product.device_for_attestation", profile.device);
            map.put("ro.build.product", profile.device);
        }
        if (profile.product != null) map.put("ro.product.name_for_attestation", profile.product);
        if (profile.fingerprint != null) {
            map.put("ro.unica.fingerprint", profile.fingerprint);
            map.put("ro.build.version.base_os", profile.fingerprint);
            map.put("ro.build.version.base_os.from_build_opt", profile.fingerprint);
        }
        if (profile.release != null) {
            map.put("ro.build.version.release_or_codename", profile.release);
            map.put("ro.build.version.release_or_preview_display", profile.release);
        }
        if (profile.buildId != null) map.put("ro.build.display.id", profile.buildId);
        if (profile.product != null && profile.buildType != null) {
            String flavor = profile.product + "-" + profile.buildType;
            map.put("ro.build.flavor", flavor);
            if (profile.release != null && profile.buildId != null
                    && profile.incremental != null && profile.buildTags != null) {
                map.put("ro.build.description", flavor + " " + profile.release + " "
                        + profile.buildId + " " + profile.incremental + " " + profile.buildTags);
            }
        }
        if (profile.securityPatch != null) {
            map.put("ro.build.version.security_patch", profile.securityPatch);
            map.put("ro.build.version.real_security_patch", profile.securityPatch);
            map.put("ro.vendor.build.security_patch", profile.securityPatch);
            map.put("ro.bootimage.build.security_patch", profile.securityPatch);
        }
        if (profile.firstApiLevel != null) {
            String api = Integer.toString(profile.firstApiLevel);
            map.put("ro.product.first_api_level", api);
            map.put("ro.board.first_api_level", api);
            map.put("ro.board.api_level", api);
            map.put("ro.vendor.api_level", api);
            map.put("ro.vendor.radio.first_api_level", api);
        }
        if (profile.sdkInt != null) {
            String sdk = Integer.toString(profile.sdkInt);
            map.put("ro.build.version.sdk", sdk);
            map.put("ro.build.version.sdk_full", sdk + ".0");
        }
        if (profile.hardware != null) {
            map.put("ro.hardware", profile.hardware);
        }
        map.put("init.svc.adbd", "stopped");
        map.put("sys.usb.state", "mtp");
        return Collections.unmodifiableMap(map);
    }

    static void installDroidGuardProps(PifProfile profile) {
        if (profile == null || profile.isEmpty()) {
            sDroidGuardProps = null;
            sDroidGuardPatch = null;
            return;
        }
        sDroidGuardPatch = profile.securityPatch;
        sDroidGuardProps = buildPropertyOverrides(profile);
    }

    private static void spoofBuildGms() {
        PifProfile profile = PifProfile.load(PifProfile.currentRomRelease());
        if (profile.isEmpty()) return;

        installDroidGuardProps(profile);

        if (profile.product != null) {
            setPropValue("PRODUCT", profile.product);
            setOptionalPropValue("PRODUCT_FOR_ATTESTATION", profile.product);
        }
        if (profile.device != null) {
            setPropValue("DEVICE", profile.device);
            setOptionalPropValue("DEVICE_FOR_ATTESTATION", profile.device);
        }
        if (profile.manufacturer != null) {
            setPropValue("MANUFACTURER", profile.manufacturer);
            setOptionalPropValue("MANUFACTURER_FOR_ATTESTATION", profile.manufacturer);
        }
        if (profile.brand != null) {
            setPropValue("BRAND", profile.brand);
            setOptionalPropValue("BRAND_FOR_ATTESTATION", profile.brand);
        }
        if (profile.model != null) {
            setPropValue("MODEL", profile.model);
            setOptionalPropValue("MODEL_FOR_ATTESTATION", profile.model);
        }
        if (profile.buildId != null) {
            setPropValue("ID", profile.buildId);
            setPropValue("DISPLAY", profile.buildId);
        }
        if (profile.buildType != null) setPropValue("TYPE", profile.buildType);
        if (profile.buildTags != null) setPropValue("TAGS", profile.buildTags);
        if (profile.fingerprint != null) setPropValue("FINGERPRINT", profile.fingerprint);
        if (profile.hardware != null) setPropValue("HARDWARE", profile.hardware);

        if (profile.release != null) {
            setVersionFieldString("RELEASE", profile.release);
            setOptionalVersionFieldString("RELEASE_OR_CODENAME", profile.release);
            setOptionalVersionFieldString("RELEASE_OR_PREVIEW_DISPLAY", profile.release);
        }
        if (profile.incremental != null) setVersionFieldString("INCREMENTAL", profile.incremental);
        if (profile.securityPatch != null) setVersionFieldString("SECURITY_PATCH", profile.securityPatch);
        if (profile.firstApiLevel != null) setVersionFieldInt("DEVICE_INITIAL_SDK_INT", profile.firstApiLevel);
        if (profile.sdkInt != null) {
            setVersionFieldInt("SDK_INT", profile.sdkInt);
            setOptionalVersionFieldString("SDK", Integer.toString(profile.sdkInt));
            setOptionalVersionFieldInt("SDK_INT_FULL", profile.sdkInt * 100000);
        }
    }

    private static void setPropValue(String key, Object value) {
        try {
            dlog("Defining prop " + key + " to " + value.toString());
            setStaticField(Build.class.getDeclaredField(key), value);
        } catch (Exception e) {
            Log.e(TAG, "Failed to set prop " + key, e);
        }
    }

    private static void setOptionalPropValue(String key, Object value) {
        try {
            setStaticField(Build.class.getDeclaredField(key), value);
        } catch (NoSuchFieldException ignored) {
        } catch (Exception e) {
            Log.e(TAG, "Failed to set optional prop " + key, e);
        }
    }

    private static void setVersionFieldString(String key, String value) {
        try {
            setStaticField(Build.VERSION.class.getDeclaredField(key), value);
        } catch (Exception e) {
            Log.e(TAG, "Failed to spoof Build." + key, e);
        }
    }

    private static void setOptionalVersionFieldString(String key, String value) {
        try {
            setStaticField(Build.VERSION.class.getDeclaredField(key), value);
        } catch (NoSuchFieldException ignored) {
        } catch (Exception e) {
            Log.e(TAG, "Failed to spoof optional Build.VERSION." + key, e);
        }
    }

    private static void setVersionFieldInt(String key, int value) {
        try {
            setStaticField(Build.VERSION.class.getDeclaredField(key), Integer.valueOf(value));
        } catch (Exception e) {
            Log.e(TAG, "Failed to spoof Build." + key, e);
        }
    }

    private static void setOptionalVersionFieldInt(String key, int value) {
        try {
            setStaticField(Build.VERSION.class.getDeclaredField(key), Integer.valueOf(value));
        } catch (NoSuchFieldException ignored) {
        } catch (Exception e) {
            Log.e(TAG, "Failed to spoof optional Build.VERSION." + key, e);
        }
    }

    private static void setStaticField(Field field, Object value) throws Exception {
        field.setAccessible(true);
        try {
            try {
                field.set(null, value);
            } catch (IllegalAccessException e) {
                putStaticViaUnsafe(field, value);
            }
            Object now = field.get(null);
            if (!Objects.equals(now, value)) {
                putStaticViaUnsafe(field, value);
                now = field.get(null);
                if (!Objects.equals(now, value)) {
                    throw new IllegalStateException("write to " + field.getName()
                            + " did not stick (still " + now + ")");
                }
            }
        } finally {
            field.setAccessible(false);
        }
    }

    private static boolean initUnsafe() {
        synchronized (sUnsafeLock) {
            if (sUnsafeLookedUp) {
                return sUnsafe != null && sPutObject != null
                        && (sFieldOffset != null || sFieldGetOffset != null);
            }
            sUnsafeLookedUp = true;
            try {
                Class<?> unsafeClass = Class.forName("sun.misc.Unsafe");
                Object unsafe = null;
                for (String name : new String[]{"theUnsafe", "THE_ONE"}) {
                    try {
                        Field f = unsafeClass.getDeclaredField(name);
                        f.setAccessible(true);
                        unsafe = f.get(null);
                        if (unsafe != null) break;
                    } catch (Throwable ignored) { }
                }
                if (unsafe == null) {
                    try {
                        unsafe = unsafeClass.getMethod("getUnsafe").invoke(null);
                    } catch (Throwable ignored) { }
                }
                if (unsafe == null) return false;
                sPutObject = unsafeClass.getMethod("putObject", Object.class, long.class, Object.class);
                sPutInt = unsafeClass.getMethod("putInt", Object.class, long.class, int.class);
                sUnsafe = unsafe;
            } catch (Throwable ignored) {
                return false;
            }
            try {
                Field f = Field.class.getDeclaredField("offset");
                f.setAccessible(true);
                sFieldOffset = f;
            } catch (Throwable ignored) { }
            if (sFieldOffset == null) {
                try {
                    Method m = Field.class.getDeclaredMethod("getOffset");
                    m.setAccessible(true);
                    sFieldGetOffset = m;
                } catch (Throwable ignored) { }
            }
            return sFieldOffset != null || sFieldGetOffset != null;
        }
    }

    private static void putStaticViaUnsafe(Field field, Object value) throws ReflectiveOperationException {
        if (!initUnsafe() || !Modifier.isStatic(field.getModifiers())) {
            throw new IllegalStateException("Unsafe fallback unavailable");
        }
        long offset = sFieldOffset != null
                ? ((Number) sFieldOffset.get(field)).longValue()
                : ((Number) sFieldGetOffset.invoke(field)).longValue();
        Class<?> base = field.getDeclaringClass();
        Class<?> type = field.getType();
        if (!type.isPrimitive()) {
            sPutObject.invoke(sUnsafe, base, offset, value);
        } else if (type == int.class) {
            sPutInt.invoke(sUnsafe, base, offset, ((Number) value).intValue());
        } else {
            throw new IllegalArgumentException("Unsupported static type " + type);
        }
    }

    private static void dlog(String msg) {
        if (DEBUG) Log.d(TAG, msg);
    }
}
