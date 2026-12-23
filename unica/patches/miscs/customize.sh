SET_PROP_IF_DIFF "vendor" "ro.oem_unlock_supported" "0"

# Disable RescueParty (Samsung replaced AOSP RescueParty with SecRescueParty in SDK 37)
if [ "$SOURCE_PLATFORM_SDK_VERSION" -ge 37 ]; then
    SMALI_PATCH "system" "system/framework/services.jar" \
        "smali/com/android/server/SecRescueParty.smali" "null" \
        'secRescuePartyRegisterHealthObserver(Landroid/content/Context;)V'
else
    # shellcheck disable=SC2016
    SMALI_PATCH "system" "system/framework/services.jar" \
        "smali/com/android/server/RescueParty.smali" "return" \
        '-$$Nest$smisDisabled()Z' \
        'true'
fi
