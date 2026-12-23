# shellcheck disable=SC2034
SKIPUNZIP=1

if ! $ROM_IS_OFFICIAL; then
    LOG "\033[0;33m! Build is not official. Skipping\033[0m"
    return 0
fi

if [ ! -s "$SRC_DIR/security/unica_ota.x509.pem" ] || [ ! -s "$SRC_DIR/security/unica_ota.pk8" ]; then
    ABORT "OTA updates require security/unica_ota.{x509.pem,pk8}"
    return 1
fi

ADD_TO_WORK_DIR "$MODPATH" "system" "." 0 0 755 "u:object_r:system_file:s0"

# Rebuild with the same platform certificate as Settings (shared android.uid.system).
DECODE_APK "system" "system/priv-app/ChoiDujour/ChoiDujour.apk"

APPLY_PATCH "system" "system/priv-app/ChoiDujour/ChoiDujour.apk" \
    "$MODPATH/ChoiDujour.apk/0002-Use-identity-encoding-for-download-size-checks.patch"
APPLY_PATCH "system" "system/priv-app/ChoiDujour/ChoiDujour.apk" \
    "$MODPATH/ChoiDujour.apk/0003-Prepare-package-before-recovery-reboot.patch"
APPLY_PATCH "system" "system/priv-app/ChoiDujour/ChoiDujour.apk" \
    "$MODPATH/ChoiDujour.apk/0004-Handle-empty-OTA-lists.patch"
APPLY_PATCH "system" "system/priv-app/ChoiDujour/ChoiDujour.apk" \
    "$MODPATH/ChoiDujour.apk/0005-Register-OTA-installation-in-the-bootloader-message.patch" || return 1

# uncrypt's realpath(userdata) needs getattr before it can create block.map.
CHOIDUJOUR_SEPOLICY="$WORK_DIR/system/system/etc/selinux/plat_sepolicy.cil"
[ -s "$CHOIDUJOUR_SEPOLICY" ] || { ABORT "Missing platform SELinux policy"; return 1; }
if ! grep -qFx '(allow uncrypt userdata_block_device (blk_file (getattr)))' "$CHOIDUJOUR_SEPOLICY"; then
    printf '\n(allow uncrypt userdata_block_device (blk_file (getattr)))\n' >> "$CHOIDUJOUR_SEPOLICY" || return 1
fi
unset CHOIDUJOUR_SEPOLICY

LOG "- Patching /system/system/etc/security/otacerts.zip"
EVAL "rm \"$WORK_DIR/system/system/etc/security/otacerts.zip\""
EVAL "zip -q -j \"$WORK_DIR/system/system/etc/security/otacerts.zip\" \"$SRC_DIR/security/unica_ota.x509.pem\"" || return 1

DECODE_APK "system" "system/priv-app/SecSettings/SecSettings.apk"

APPLY_PATCH "system" "system/priv-app/SecSettings/SecSettings.apk" \
    "$MODPATH/suggestions/SecSettings.apk/0001-Launch-UN1CA-Updates-from-suggestions.patch"

# Android 17 removed SoftwareUpdateUtils.isOTAUpgradeAllowed. Hide the stock
# FOTA entry points without hiding GPSU/Mainline or our updater.
SMALI_PATCH "system" "system/priv-app/SecSettings/SecSettings.apk" \
    "smali_classes3/com/samsung/android/settings/privacy/SecurityDashboardUtils.smali" "return" \
    'isSecurityUpdateSupported(Landroid/content/Context;)Z' 'false'
SMALI_PATCH "system" "system/priv-app/SecSettings/SecSettings.apk" \
    "smali_classes3/com/samsung/android/settings/homepage/TopLevelSoftwareUpdatePreferenceController.smali" "return" \
    'getAvailabilityStatus()I' '3'

# ChoiDujour's Settings payload uses the same bounded literal injector as the
# Settings module (including its first-line homepage insertion directive).
EVAL "bash \"$SRC_DIR/unica/mods/settings/customize.sh\" --inject \"$APKTOOL_DIR/system/priv-app/SecSettings/SecSettings.apk\" \"$MODPATH/SecSettings.apk\""
