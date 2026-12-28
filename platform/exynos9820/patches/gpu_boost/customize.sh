HYPER_CONFIG="$WORK_DIR/vendor/etc/hyper/config_vendor.json"

# The stock floor (40%, 260 MHz) is too low for the One UI 9 blurs. It only applies for 2 seconds after each request.
LOG "- Raising the GPU composition boost to 433 MHz"
sed -i '/"Hint": "SF_GPU_MINLOCK"/,/"Value"/s/"40%"/"433000"/' "$HYPER_CONFIG"
if ! grep -A 7 '"Hint": "SF_GPU_MINLOCK"' "$HYPER_CONFIG" | grep -q '"433000"'; then
    ABORT "Failed to patch SF_GPU_MINLOCK in vendor/etc/hyper/config_vendor.json"
fi

unset HYPER_CONFIG
