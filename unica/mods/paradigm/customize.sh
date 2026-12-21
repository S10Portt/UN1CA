# shellcheck disable=SC2034
SKIPUNZIP=1

if [ ! "$(GET_PROP "system" "ro.unica.codename")" ]; then
    LOG "- Patching /system/system/etc/selinux/plat_property_contexts"
    EVAL "echo \"ro.unica.codename u:object_r:build_prop:s0 exact string\" >> \"$WORK_DIR/system/system/etc/selinux/plat_property_contexts\""
    ROM_CODENAME="$(basename "$MODPATH")"
    SET_PROP "system" "ro.unica.codename" "${ROM_CODENAME^}"
    unset ROM_CODENAME
fi

# On SDK 37 (S26 One UI 9.0), retain One UI 9 apps/native cohort cleanly without
# downgrading to SDK 36 payloads or pulling experimental QPR2 backports.
if [ "$SOURCE_PLATFORM_SDK_VERSION" -ge 37 ]; then
    LOG_STEP_IN "- Selecting target-compatible Samsung brand sounds"
    if ! $TARGET_AUDIO_SUPPORT_ACH_RINGTONE; then
        DELETE_FROM_WORK_DIR "system" "system/media/audio/notifications"
        DELETE_FROM_WORK_DIR "system" "system/media/audio/ringtones"
        ADD_TO_WORK_DIR "a56xnaxx" "system" "system/etc/ringtones_count_list.txt" 0 0 644 "u:object_r:system_file:s0"
        ADD_TO_WORK_DIR "a56xnaxx" "system" "system/media/audio/notifications" 0 0 755 "u:object_r:system_file:s0"
        ADD_TO_WORK_DIR "a56xnaxx" "system" "system/media/audio/ringtones" 0 0 755 "u:object_r:system_file:s0"
        PARADIGM_AUDIO_PREFIX=""
    else
        PARADIGM_AUDIO_PREFIX="ACH_"
    fi
    SET_PROP "vendor" "ro.config.ringtone" "${PARADIGM_AUDIO_PREFIX}Galaxy_Bells.ogg"
    SET_PROP "vendor" "ro.config.notification_sound" "${PARADIGM_AUDIO_PREFIX}Brightline.ogg"
    SET_PROP "vendor" "ro.config.alarm_alert" "${PARADIGM_AUDIO_PREFIX}Morning_Xylophone.ogg"
    SET_PROP "vendor" "ro.config.media_sound" "Media_preview_Over_the_horizon.ogg"
    SET_PROP "vendor" "ro.config.ringtone_2" "${PARADIGM_AUDIO_PREFIX}Atomic_Bell.ogg"
    SET_PROP "vendor" "ro.config.notification_sound_2" "${PARADIGM_AUDIO_PREFIX}Three_Star.ogg"
    unset PARADIGM_AUDIO_PREFIX
    APPLY_PATCH "system" "system/priv-app/SecSoundPicker/SecSoundPicker.apk" \
        "$MODPATH/brandsound/SecSoundPicker.apk/0001-Enable-SUPPORT_SAMSUNG_BRAND_SOUND_ONEUI_7.patch"
    LOG_STEP_OUT

    LOG_STEP_IN "- Adding Pet Detector support in Galaxy AI features"
    (cd "$SRC_DIR/prebuilts/samsung/pa2qxxx/vendor" && sha256sum -c "$MODPATH/petdetector.sha256")
    ADD_TO_WORK_DIR "pa2qxxx" "vendor" "etc/petdetector/studio_pd/config_thresholds.json" 0 0 644 "u:object_r:vendor_configs_file:s0"
    ADD_TO_WORK_DIR "pa2qxxx" "vendor" "etc/petdetector/studio_pd/studio_pd_cnn.info" 0 0 644 "u:object_r:vendor_configs_file:s0"
    ADD_TO_WORK_DIR "pa2qxxx" "vendor" "etc/petdetector/studio_pd/studio_pd_cnn.tflite" 0 0 644 "u:object_r:vendor_configs_file:s0"
    LOG_STEP_OUT

    return 0
fi
