# SPDX-License-Identifier: GPL-3.0-or-later
# shellcheck disable=SC2034
SKIPUNZIP=1

if [ "$SOURCE_PLATFORM_SDK_VERSION" -lt 37 ]; then
    return 0
fi

TETH_CAPEX="$WORK_DIR/system/system/apex/com.google.android.tethering_compressed.apex"
if [ ! -f "$TETH_CAPEX" ]; then
    ABORT "tethering: missing $TETH_CAPEX"
    return 1
fi
if [ "$(sha256sum "$TETH_CAPEX" | cut -d ' ' -f 1)" != "540ee27099939f2d1e698228ced265b2505dca1f82af2d785c43b37e0c2b652d" ]; then
    ABORT "tethering: unexpected source Tethering compressed APEX SHA-256"
    return 1
fi

LOG_STEP_IN "- Installing 5.4-compat netbpfload and ringbuf-stubbed Tethering APEX for Linux 4.14"

(cd "$MODPATH" && sha256sum --quiet --strict -c SHA256SUMS) || {
    ABORT "tethering: loader binaries failed SHA256SUMS verification"
    return 1
}

EVAL "cp -a \"$MODPATH/netbpfload_a52b\" \"$WORK_DIR/system/system/bin/netbpfload_a52b\""
EVAL "cp -a \"$MODPATH/libbasB.so\" \"$WORK_DIR/system/system/lib64/libbasB.so\""
EVAL "cp -a \"$MODPATH/libcBB.so\" \"$WORK_DIR/system/system/lib64/libcBB.so\""
EVAL "cp -a \"$MODPATH/libbpB.so\" \"$WORK_DIR/system/system/lib64/libbpB.so\""
SET_METADATA "system" "system/bin/netbpfload_a52b" 0 2000 755 "u:object_r:bpfloader_exec:s0" || return 1
SET_METADATA "system" "system/lib64/libbasB.so" 0 0 644 "u:object_r:system_lib_file:s0" || return 1
SET_METADATA "system" "system/lib64/libcBB.so" 0 0 644 "u:object_r:system_lib_file:s0" || return 1
SET_METADATA "system" "system/lib64/libbpB.so" 0 0 644 "u:object_r:system_lib_file:s0" || return 1

TETH_CERT_PREFIX="aosp"
$ROM_IS_OFFICIAL && TETH_CERT_PREFIX="unica"
TETH_OUT_APEX="$WORK_DIR/system/system/apex/com.google.android.tethering.apex"

python3 -B "$MODPATH/s10_tethering_bpf.py" \
    "$TETH_CAPEX" \
    "$WORK_DIR/system/system/etc/bpf/a52_netd.o" \
    "$WORK_DIR/system/system/lib64/libbpf.so" \
    "$TETH_OUT_APEX" \
    "$SRC_DIR/security/avb/testkey_rsa4096.pem" \
    "$SRC_DIR/security/${TETH_CERT_PREFIX}_platform.x509.pem" \
    "$SRC_DIR/security/${TETH_CERT_PREFIX}_platform.pk8" || return 1

DELETE_FROM_WORK_DIR "system" "system/apex/com.google.android.tethering_compressed.apex"
SET_METADATA "system" "system/apex/com.google.android.tethering.apex" 0 0 644 "u:object_r:system_file:s0" || return 1
SET_METADATA "system" "system/etc/bpf/a52_netd.o" 0 0 644 "u:object_r:system_file:s0" || return 1
SET_METADATA "system" "system/lib64/libbpf.so" 0 0 644 "u:object_r:system_lib_file:s0" || return 1

NB_RC="$WORK_DIR/system/system/etc/init/netbpfload.rc"
NB_HDR="$(head -n 1 "$NB_RC")"
[[ "$NB_HDR" == "# "*" #"* ]] || {
    ABORT "tethering: unexpected netbpfload.rc header: $NB_HDR"
    return 1
}
{
    echo "$NB_HDR"
    echo
    cat << 'EOF'
on load-bpf-programs
    write /proc/sys/kernel/kptr_restrict 1
    exec_start bpfloader
    wait_for_prop bpf.progs_loaded 1
    write /proc/sys/kernel/kptr_restrict 2
    exec_start netd1shot
    start netd

# Non-updatable so the Tethering APEX's stock netbpfload (kernel >= 5.10 gate) cannot override it.
service bpfloader /system/bin/netbpfload_a52b
    disabled
    capabilities CHOWN SYS_ADMIN NET_ADMIN SYSLOG
    group root graphics network_stack net_admin net_bw_acct net_bw_stats net_raw system
    user root
    file /dev/kmsg w
    rlimit memlock 1073741824 1073741824
    oneshot
    reboot_on_failure reboot,bpfloader-failed

service mdnsd_netbpfload /system/bin/netbpfload_a52b
    disabled
    capabilities CHOWN SYS_ADMIN NET_ADMIN
    group system root graphics network_stack net_admin net_bw_acct net_bw_stats net_raw
    user root
    rlimit memlock 1073741824 1073741824
    oneshot
    reboot_on_failure reboot,netbpfload-failed
EOF
} > "$NB_RC"

unset TETH_CAPEX TETH_CERT_PREFIX TETH_OUT_APEX NB_RC NB_HDR
LOG_STEP_OUT
