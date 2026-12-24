/*
 * SPDX-License-Identifier: GPL-3.0-or-later
 */
package io.mesalabs.unica;

import android.app.ActivityThread;
import android.app.Application;

/**
 * Stops Samsung Device Care (com.samsung.android.lool) power-mode handling
 * from overwriting the three animation scale settings chosen by the user.
 */
public final class AnimationScaleGuard {
    private static final String DEVICE_CARE_PACKAGE = "com.samsung.android.lool";

    private AnimationScaleGuard() {}

    public static boolean isAnimationScaleKey(String key) {
        return "window_animation_scale".equals(key)
                || "transition_animation_scale".equals(key)
                || "animator_duration_scale".equals(key);
    }

    public static boolean shouldBlockPutString(String key) {
        if (!isAnimationScaleKey(key)) return false;
        return isDeviceCareProcess();
    }

    private static boolean isDeviceCareProcess() {
        try {
            String process = Application.getProcessName();
            if (process != null
                    && (DEVICE_CARE_PACKAGE.equals(process)
                            || process.startsWith(DEVICE_CARE_PACKAGE + ":"))) {
                return true;
            }
        } catch (Throwable ignored) {
        }
        try {
            return DEVICE_CARE_PACKAGE.equals(ActivityThread.currentPackageName());
        } catch (Throwable ignored) {
            return false;
        }
    }
}
