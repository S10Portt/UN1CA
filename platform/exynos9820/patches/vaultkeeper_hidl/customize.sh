# shellcheck disable=SC2034
SKIPUNZIP=1

# From SM-S711B (S711BXXSHGZG1). The native methods are the same as in the One UI 9 libvkjni.so.
LOG_STEP_IN "- Adding the HIDL VaultKeeper libraries"
(cd "$MODPATH/system/lib64" && sha256sum --quiet --strict -c ../../SHA256SUMS) || {
    ABORT "vaultkeeper_hidl: libraries failed SHA256SUMS verification"
    return 1
}
for f in "libvkjni.so" "libvkmanhidl.so" "vendor.samsung.hardware.security.vaultkeeper@2.0.so"; do
    ADD_TO_WORK_DIR "$MODPATH" "system" "system/lib64/$f" 0 0 644 "u:object_r:system_lib_file:s0" || return 1
done

# Leave /system/lib64/libvkmanager.so (AIDL) to its other user, scs. VaultKeeperService gets the HIDL one
# under its own name: libvkmanager.so -> libvkmanhidl.so. The Bluetooth APEX has its own copy (see bluetooth).
for f in "libvkjni.so" "libvkmanhidl.so"; do
    HEX_PATCH "$WORK_DIR/system/system/lib64/$f" \
        "6c6962766b6d616e616765722e736f" "6c6962766b6d616e6869646c2e736f" || return 1
done
LOG_STEP_OUT
