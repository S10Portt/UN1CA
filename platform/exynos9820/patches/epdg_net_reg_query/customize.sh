# shellcheck shell=bash
# Read by apply_modules.sh before sourcing this file.
# shellcheck disable=SC2034
SKIPUNZIP=1

# From MinsOS da44bfa33. The class names are obfuscated, so another donor may not take the patch.
DECODE_APK "system" "system/priv-app/EpdgService/EpdgService.apk" || return 1
if LC_ALL=C git apply --check --directory="$APKTOOL_DIR/system/priv-app/EpdgService/EpdgService.apk" --unsafe-paths "$MODPATH/0001-Answer-the-RIL-IPC_NET_REGIST-query.patch" 2> /dev/null; then
    APPLY_PATCH "system" "system/priv-app/EpdgService/EpdgService.apk" "$MODPATH/0001-Answer-the-RIL-IPC_NET_REGIST-query.patch" || return 1
else
    LOGW "0001-Answer-the-RIL-IPC_NET_REGIST-query.patch does not fit this donor, leaving EpdgService.apk as is"
fi
