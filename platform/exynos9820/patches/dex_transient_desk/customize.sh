# shellcheck shell=bash
# Read by apply_modules.sh before sourcing this file.
# shellcheck disable=SC2034
SKIPUNZIP=1

# From MinsOS 1f793aa19 (I-217). The two copies differ only in the id of the lambda they remove.
DECODE_APK "system" "system/system_ext/priv-app/SystemUI/SystemUI.apk" || return 1
_HIT=""
for _P in 0001-Do-not-save-transient-desks.patch 0001-Do-not-save-transient-desks-alt.patch; do
    LC_ALL=C git apply --check --directory="$APKTOOL_DIR/system/system_ext/priv-app/SystemUI/SystemUI.apk" --unsafe-paths "$MODPATH/$_P" 2> /dev/null || continue
    APPLY_PATCH "system" "system/system_ext/priv-app/SystemUI/SystemUI.apk" "$MODPATH/$_P" || return 1
    _HIT="$_P"
    break
done
[ "$_HIT" ] || LOGW "No transient desk patch fits this donor, leaving SystemUI.apk as is"
unset _HIT _P
