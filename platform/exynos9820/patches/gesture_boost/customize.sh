# shellcheck shell=bash
# shellcheck disable=SC2034
SKIPUNZIP=1

HYPER_CONFIG="$WORK_DIR/vendor/etc/hyper/config_chipset.json"

# The stock floor (175.5 MHz) is the lowest clock, so the request does nothing. Use the one of the launcher and
# gallery touch requests. It only applies for a moment after each gesture.
LOG "- Raising the CPU boost of scroll gestures to 1144 MHz"
sed -i '/"Hint": "GESTURE_DETECTED"/,/"Value"/s/"175500"/"1144000"/' "$HYPER_CONFIG"
if ! grep -A 7 '"Hint": "GESTURE_DETECTED"' "$HYPER_CONFIG" | grep -q '"1144000"'; then
    ABORT "Failed to patch GESTURE_DETECTED in vendor/etc/hyper/config_chipset.json"
fi

unset HYPER_CONFIG
