# SPDX-License-Identifier: GPL-3.0-or-later
# shellcheck disable=SC2034
SKIPUNZIP=1

if [ "$SOURCE_PLATFORM_SDK_VERSION" -ge 37 ]; then
    if ! $TARGET_WLAN_SUPPORT_MOBILEAP_DUALAP; then
        LOG_STEP_IN "- Normalizing unsupported bridged multi-AP hotspot configs (semwifi-service.jar)"
        APPLY_PATCH "system" "system/framework/semwifi-service.jar" \
            "$MODPATH/0001-Normalize-unsupported-bridged-hotspot-configurations.patch" || return 1
        LOG_STEP_OUT
    fi

    if [ -f "$WORK_DIR/vendor/overlay/SoftapOverlay/SoftapOverlay.apk" ]; then
        for _OVL in "overlay/SoftapOverlay" "overlay/SoftapOverlayQC"; do
            if [ -d "$WORK_DIR/product/$_OVL" ]; then
                LOG "- Removing conflicting donor product/$_OVL (retaining vendor SoftapOverlay)"
                DELETE_FROM_WORK_DIR "product" "$_OVL" || return 1
            fi
        done
        unset _OVL

        # Exynos 9820 hostapd fails to start SoftAP with ACS enabled (no explicit channel).
        _SOFTAP_BOOLS="$APKTOOL_DIR/vendor/overlay/SoftapOverlay/SoftapOverlay.apk/res/values/bools.xml"
        DECODE_APK "vendor" "overlay/SoftapOverlay/SoftapOverlay.apk" || return 1
        LOG "- Disabling automatic channel selection in /vendor/overlay/SoftapOverlay/SoftapOverlay.apk"
        EVAL "sed -i \"/config_wifi_softap_acs_supported/s/true/false/\" \"$_SOFTAP_BOOLS\"" || return 1
        if ! grep -q "config_wifi_softap_acs_supported\">false" "$_SOFTAP_BOOLS"; then
            LOGE "config_wifi_softap_acs_supported not found in /vendor/overlay/SoftapOverlay/SoftapOverlay.apk"
            unset _SOFTAP_BOOLS
            return 1
        fi
        unset _SOFTAP_BOOLS
    fi
fi
