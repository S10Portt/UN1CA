# shellcheck shell=bash
# shellcheck disable=SC2034
SKIPUNZIP=1

ADD_TO_WORK_DIR "$MODPATH/files" "system" "system/etc/permissions/unica.hw_features.xml" 0 0 644 "u:object_r:system_file:s0"
