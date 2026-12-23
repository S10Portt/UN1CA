# shellcheck shell=bash
# Read by apply_modules.sh before sourcing this file.
# shellcheck disable=SC2034
SKIPUNZIP=1

# From MinsOS c38ed9c20, first done in ssch71/UN1CA d1de564c. Not tried on a phone yet.
for _F in audio_policy_configuration.xml audio_policy_configuration_base.xml; do
    _X="$WORK_DIR/vendor/etc/$_F"
    [ -f "$_X" ] || continue
    grep -q "call_screen_mode_supported=" "$_X" && continue
    if [ "$(grep -c "<globalConfiguration " "$_X")" = 1 ]; then
        LOG "- Patching /vendor/etc/$_F"
        sed -i 's|<globalConfiguration |<globalConfiguration call_screen_mode_supported="true" |' "$_X"
    else
        LOGW "No single <globalConfiguration> in /vendor/etc/$_F, leaving it as is"
    fi
done
unset _F _X
