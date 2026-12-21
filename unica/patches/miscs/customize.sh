SET_PROP_IF_DIFF "vendor" "ro.oem_unlock_supported" "0"

# On SDK 37, RescueParty moved into Mainline com.google.android.crashrecovery;
# __props sets persist.sys.disable_rescue=true instead of patching services.jar.
if [ "$SOURCE_PLATFORM_SDK_VERSION" -lt 37 ]; then
    # shellcheck disable=SC2016
    SMALI_PATCH "system" "system/framework/services.jar" \
        "smali/com/android/server/RescueParty.smali" "return" \
        '-$$Nest$smisDisabled()Z' \
        'true'
fi
