# shellcheck shell=bash
# shellcheck disable=SC2034
SKIPUNZIP=1

[ "$SOURCE_PLATFORM_SDK_VERSION" -ge 37 ] || return 0

# Without a side key the framework drops the volume down + power gesture and
# never takes the screenshot. v6 is always 1 at this point.
SMALI_PATCH "system" "system/framework/framework.jar" \
    "smali_classes6/com/samsung/android/rune/InputRune.smali" "replace" \
    '<clinit>()V' \
    'sput-boolean v5, Lcom/samsung/android/rune/InputRune;->PWM_KEY_COMBINATION_SCREENSHOT_SIDE_KEY:Z' \
    'sput-boolean v6, Lcom/samsung/android/rune/InputRune;->PWM_KEY_COMBINATION_SCREENSHOT_SIDE_KEY:Z' || return 1

# The gesture is only accepted when the event says that the screen is on, but
# services fills that in only for devices with a side key.
SMALI_PATCH "system" "system/framework/services.jar" \
    "smali/com/android/server/input/KeyGestureController.smali" "replace" \
    'createKeyGestureEvent(I[IIIIIILandroid/hardware/input/AppLaunchData;[JZ)Landroid/hardware/input/AidlKeyGestureEvent;' \
    'sget-boolean p0, Lcom/samsung/android/rune/InputRune;->PWM_KEY_COMBINATION_GLOBAL_ACTION:Z' \
    'sget-boolean p0, Lcom/samsung/android/rune/InputRune;->PWM_KEY_COMBINATION_SCREENSHOT_SIDE_KEY:Z' || return 1
