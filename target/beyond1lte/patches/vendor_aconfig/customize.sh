# SPDX-License-Identifier: GPL-3.0-or-later
# shellcheck disable=SC2034
SKIPUNZIP=1

# aconfigd-system requires vendor storage files even when the vendor package
# defines no flags. The S10 target vendor tree has no /vendor/etc/aconfig,
# causing early-platform-init and platform-init to exit with status 5 and 6.
ADD_TO_WORK_DIR "$SOURCE_FIRMWARE" "vendor" "etc/aconfig" \
    0 2000 755 "u:object_r:vendor_aconfig_storage_file:s0" || return 1
ADD_TO_WORK_DIR "$SOURCE_FIRMWARE" "vendor" "etc/aconfig_flags.pb" \
    0 0 644 "u:object_r:vendor_configs_file:s0" || return 1
