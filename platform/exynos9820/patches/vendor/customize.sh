LOG_STEP_IN "- Updating Vendor HALs"
BLOBS_LIST="
bin/hw/vendor.samsung.hardware.vibrator@2.2-service
bin/hw/vendor.samsung.hardware.sysinput@1.2-service
bin/hw/vendor.samsung.hardware.snap@1.2-service
etc/audio_policy_configuration_sec.xml
etc/init/vendor.samsung.hardware.sysinput@1.2-service.rc
etc/init/vendor.samsung.hardware.vibrator@2.2-service.rc
lib/hw/android.hardware.graphics.mapper@2.0-impl.so
lib/hw/vendor.samsung.hardware.snap@1.2-impl.so
lib/vendor.samsung.hardware.snap@1.0.so
lib/vendor.samsung.hardware.snap@1.1.so
lib/vendor.samsung.hardware.snap@1.2.so
lib64/vendor.samsung.hardware.snap@1.0.so
lib64/vendor.samsung.hardware.snap@1.1.so
lib64/vendor.samsung.hardware.snap@1.2.so
lib64/vendor.samsung.hardware.vibrator@2.0.so
lib64/vendor.samsung.hardware.vibrator@2.1.so
lib64/vendor.samsung.hardware.vibrator@2.2.so
lib64/hw/android.hardware.graphics.mapper@2.0-impl.so
lib64/hw/vendor.samsung.hardware.snap@1.2-impl.so
"
for blob in $BLOBS_LIST
do
    DELETE_FROM_WORK_DIR "vendor" "$blob"
done
LOG_STEP_OUT

LOG_STEP_IN "- Removing RenderScript"
BLOBS_LIST="
bin/bcc_mali
lib/libmalicore.bc
lib/libclcore.bc
lib/libclcore_neon.bc
lib/libRSDriverArm.so
lib64/libLLVM_android_mali.so
lib64/libbcc_mali.so
lib64/libbccArm.so
lib64/libclcore.bc
lib64/libmalicore.bc
lib64/libRSDriverArm.so
"
for blob in $BLOBS_LIST
do
    DELETE_FROM_WORK_DIR "vendor" "$blob"
done
LOG_STEP_OUT

# SnapliteSession::Close() passes its native session on without checking it, so closing one that was never
# opened is a null pointer crash. Use the place of the debug log at the start of the method for a check:
#   0x27dbc: mov x19, x0; b 0x27dd8; cbz x0, 0x27ec0; bl 0x3b844; b 0x27ec0; nop; nop
#   0x27ebc: b 0x27dc4 (was: bl 0x3b844)
LOG "- Checking for closed sessions in /vendor/lib64/libsnaplite_native.so"
python3 -B - "$WORK_DIR/vendor/lib64/libsnaplite_native.so" <<'PY' || return 1
import hashlib
from pathlib import Path
import sys

STOCK = "1d7b16d932b589de7fe87d993ac2ed877b4f83b25fcc440757820f366962953f"
PATCHED = "b058cfc1521dc789a35383db12630fbe01413704fa45441c129315fe9d9a947f"
SITES = (
    (0x27DBC, "412000b0422000d0f30300aa21543691423c0991600080520ff0ff97", "f30300aa06000014e00700b49f4e00943d0000141f2003d51f2003d5"),
    (0x27EBC, "624e0094", "c2ffff17"),
)

path = Path(sys.argv[1])
data = bytearray(path.read_bytes())
digest = hashlib.sha256(data).hexdigest()
if digest != PATCHED:
    if digest != STOCK:
        raise SystemExit(f"libsnaplite_native.so: unexpected SHA-256 {digest}")
    for offset, old, new in SITES:
        old, new = bytes.fromhex(old), bytes.fromhex(new)
        if data[offset:offset + len(old)] != old or len(old) != len(new):
            raise SystemExit(f"libsnaplite_native.so: unexpected code at {offset:#x}")
        data[offset:offset + len(new)] = new
    if hashlib.sha256(data).hexdigest() != PATCHED:
        raise SystemExit("libsnaplite_native.so: unexpected result")
    path.write_bytes(data)
PY

LOG "- Fixing SNAP AIDL SELinux rule"
SNAP_POLICY="$WORK_DIR/vendor/etc/selinux/vendor_sepolicy.cil"
SNAP_OLD="(allow snap_hidl hal_snap_service (service_manager (find)))"
SNAP_NEW="(allow snap_hidl hal_snap_service (service_manager (add find)))"
if ! grep -q -F "$SNAP_NEW" "$SNAP_POLICY"; then
    if ! grep -q -F "$SNAP_OLD" "$SNAP_POLICY"; then
        ABORT "SNAP policy does not match the Exynos 9820 reference"
        return 1
    fi
    sed -i "s/$SNAP_OLD/$SNAP_NEW/g" "$SNAP_POLICY"
fi
unset SNAP_POLICY SNAP_OLD SNAP_NEW

LOG "- Fixing JSQZ node permission"
if ! grep -q -E '^/dev/jsqz[[:space:]]+0660[[:space:]]+mediacodec[[:space:]]+camera$' "$WORK_DIR/vendor/ueventd.rc"; then
    if grep -q -E '^/dev/jsqz[[:space:]]' "$WORK_DIR/vendor/ueventd.rc"; then
        ABORT "Unexpected existing /dev/jsqz permissions"
        return 1
    fi
    echo "/dev/jsqz                 0660   mediacodec     camera" >> "$WORK_DIR/vendor/ueventd.rc"
fi

if [ "$SOURCE_PLATFORM_SDK_VERSION" -ge 37 ] && \
        [ -f "$WORK_DIR/vendor/etc/seccomp_policy/samsung.software.media.c2-base-policy" ]; then
    C2_SECCOMP="$WORK_DIR/vendor/etc/seccomp_policy/samsung.software.media.c2-base-policy"
    if ! grep -q "MREMAP_MAYMOVE" "$C2_SECCOMP"; then
        LOG "- Allowing MREMAP_MAYMOVE in Codec2 seccomp policy for Android 17"
        if grep -q "^mremap:" "$C2_SECCOMP"; then
            sed -i 's|^mremap:.*|mremap: arg3 == 3 \|\| arg3 == MREMAP_MAYMOVE|' "$C2_SECCOMP"
        else
            echo "mremap: arg3 == 3 || arg3 == MREMAP_MAYMOVE" >> "$C2_SECCOMP"
        fi
    fi
    unset C2_SECCOMP
fi

if [ -f "$WORK_DIR/vendor/etc/audio_policy_configuration_base.xml" ] && \
        ! grep -q "call_screen_mode_supported=" "$WORK_DIR/vendor/etc/audio_policy_configuration_base.xml"; then
    if [ "$(grep -c "<globalConfiguration " "$WORK_DIR/vendor/etc/audio_policy_configuration_base.xml")" = 1 ]; then
        LOG "- Enabling call_screen_mode_supported in /vendor/etc/audio_policy_configuration_base.xml"
        sed -i 's|<globalConfiguration |<globalConfiguration call_screen_mode_supported="true" |' \
            "$WORK_DIR/vendor/etc/audio_policy_configuration_base.xml"
    fi
fi

LOG "- Adding legacy vendor property compatibility attributes"
# The Android 16 system_ext mapping references these versioned attributes.
# Base perf_prop/qb_id_prop types are already supplied by system_ext policy.
PLAT_PUB="$WORK_DIR/vendor/etc/selinux/plat_pub_versioned.cil"
if ! grep -q -F "(typeattribute perf_prop_31_0)" "$PLAT_PUB"; then
    if grep -q -F "perf_prop_31_0" "$PLAT_PUB" || grep -q -F "qb_id_prop_31_0" "$PLAT_PUB"; then
        ABORT "plat_pub_versioned.cil already has unexpected perf_prop_31_0/qb_id_prop_31_0 content"
        return 1
    fi
    cat >> "$PLAT_PUB" << 'CIL_EOF'
(typeattribute perf_prop_31_0)
(roletype object_r perf_prop_31_0)
(typeattribute qb_id_prop_31_0)
(roletype object_r qb_id_prop_31_0)
CIL_EOF
fi
unset PLAT_PUB

LOG_STEP_IN "- Adding S21 (p3sxxx) Light HAL"
if [[ "$TARGET_CODENAME" == "beyond1lte" ]]; then
    python3 "$SRC_DIR/scripts/utils/s10_light_policy.py" pre \
        "$SRC_DIR/prebuilts/samsung/p3sxxx" "$WORK_DIR" || return 1
    # Explicit destination policy; capability=0 for new ADD entries. Existing
    # entries must already match the complete policy, including capability.
    ADD_TO_WORK_DIR "p3sxxx" "vendor" "bin/hw/vendor.samsung.hardware.light-service" \
        0 2000 755 "u:object_r:hal_light_default_exec:s0" || return 1
    ADD_TO_WORK_DIR "p3sxxx" "vendor" "lib64/android.hardware.light-V1-ndk_platform.so" \
        0 0 644 "u:object_r:vendor_file:s0" || return 1
    ADD_TO_WORK_DIR "p3sxxx" "vendor" "lib64/vendor.samsung.hardware.light-V1-ndk_platform.so" \
        0 0 644 "u:object_r:vendor_file:s0" || return 1
    python3 "$SRC_DIR/scripts/utils/s10_light_policy.py" post \
        "$SRC_DIR/prebuilts/samsung/p3sxxx" "$WORK_DIR" || return 1
else
    ADD_TO_WORK_DIR "p3sxxx" "vendor" "bin/hw/vendor.samsung.hardware.light-service"
    ADD_TO_WORK_DIR "p3sxxx" "vendor" "lib64/android.hardware.light-V1-ndk_platform.so"
    ADD_TO_WORK_DIR "p3sxxx" "vendor" "lib64/vendor.samsung.hardware.light-V1-ndk_platform.so"
fi
LOG_STEP_OUT
