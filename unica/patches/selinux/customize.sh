# UN1CA SELinux entries removal list
# - Append new type entries to the ENTRIES list
# - Add the EXACT type entry, DO NOT just add a common pattern (eg. "fabriccrypto", "fabriccrypto_exec" and NOT just "fabriccrypto")
# - DO NOT add the API version at the end of the entry (eg. "fabriccrypto" and NOT "fabriccrypto_30_0")
# - DO NOT add any parenthesis or statements (eg. "fabriccrypto" and NOT "expanttypeattribute ... (fabriccrypto)")
# - DO NOT add unnecessary types or remove the existing ones unless they aren't necessary anymore for all devices

# One UI 9.0 additions
ENTRIES+="
mosey_app
"

# One UI 8.0 additions
ENTRIES+="
heatmap_default
heatmap_default_exec
"

DUPLICATES+="
init.svc.vendor.wvkprov_server_hal
"

# One UI 7.0 additions
ENTRIES+="
attiqi_app
attiqi_app_data_file
ker_app
kpp_app
kpp_data_file
"

# One UI 6.1.1 additions
ENTRIES+="
hal_dsms_default
hal_dsms_default_exec
proc_compaction_proactiveness
sbauth
sbauth_exec
"

# One UI 5.1.1 additions
ENTRIES+="
audiomirroring
audiomirroring_exec
audiomirroring_service
fabriccrypto
fabriccrypto_exec
fabriccrypto_data_file
hal_dsms_service
uwb_regulation_skip_prop
"

# [
GET_SYSTEM_EXT()
{
    if $TARGET_OS_BUILD_SYSTEM_EXT_PARTITION; then
        echo "system_ext"
    else
        echo "system/system/system_ext"
    fi
}

CIL_NAME="$(head -n 1 "$WORK_DIR/vendor/etc/selinux/plat_sepolicy_vers.txt")"
PATCHED=false
VENDOR_API_LIST="$(find "$WORK_DIR/$(GET_SYSTEM_EXT)/etc/selinux/mapping" -type f -printf "%f\n" | \
                    sed '/.compat./d' | sed 's/.cil//' | sed 's/\./_/' | sort)"
# ]

for e in $ENTRIES; do
    if grep -q -F "($e)" "$WORK_DIR/$(GET_SYSTEM_EXT)/etc/selinux/mapping/$CIL_NAME.cil" || \
         grep -q -F "${e}_${CIL_NAME//./_}" "$WORK_DIR/$(GET_SYSTEM_EXT)/etc/selinux/mapping/$CIL_NAME.cil"; then
        # the problematic entry is currently present in system_ext, check if we need to remove it
        if ! grep -q -F "(type $e)" "$WORK_DIR/vendor/etc/selinux/plat_pub_versioned.cil"; then
            PATCHED=true
            # the problematic entry is not supported by the target device
            LOG "- \"$e\" SELinux entry not supported. Removing"
            sed -i "/($e)/d" "$WORK_DIR/$(GET_SYSTEM_EXT)/etc/selinux/mapping/$CIL_NAME.cil"
            for a in $VENDOR_API_LIST; do
                sed -i "/${e}_${a}/d" "$WORK_DIR/$(GET_SYSTEM_EXT)/etc/selinux/mapping/$CIL_NAME.cil"
            done
            if grep -q "genfscon.*$e" "$WORK_DIR/$(GET_SYSTEM_EXT)/etc/selinux/system_ext_sepolicy.cil"; then
                sed -i "/genfscon.*$e/d" "$WORK_DIR/$(GET_SYSTEM_EXT)/etc/selinux/system_ext_sepolicy.cil"
            fi
            if grep -q "genfscon.*$e" "$WORK_DIR/system/system/etc/selinux/plat_sepolicy.cil"; then
                sed -i "/genfscon.*$e/d" "$WORK_DIR/system/system/etc/selinux/plat_sepolicy.cil"
            fi
        fi
    fi
done

for e in $DUPLICATES; do
    if grep -q "^$e.*" "$WORK_DIR/$(GET_SYSTEM_EXT)/etc/selinux/system_ext_property_contexts"; then
        # the problematic entry is currently present in system_ext, check if we need to remove it
        if grep -q "^$e.*" "$WORK_DIR/vendor/etc/selinux/vendor_property_contexts"; then
            PATCHED=true
            # Retain vendor's own context label (e.g. vendor_wvkprov_prop) by dropping duplicate in system_ext
            LOG "- \"$e\" SELinux duplicate entry found. Removing from system_ext"
            sed -i "/^$e[[:space:]]/d" "$WORK_DIR/$(GET_SYSTEM_EXT)/etc/selinux/system_ext_property_contexts"
        fi
    fi
done

if [ "$SOURCE_PLATFORM_SDK_VERSION" -ge 37 ] && [ "$TARGET_PLATFORM" = "exynos9820" ]; then
    PATCHED=true
    if ! grep -q "^/dev/ion[[:space:]]" "$WORK_DIR/system/system/etc/selinux/plat_file_contexts"; then
        LOG "- Restoring /dev/ion SELinux file context for legacy Exynos 9820 vendor"
        echo "/dev/ion                u:object_r:ion_device:s0" >> "$WORK_DIR/system/system/etc/selinux/plat_file_contexts"
    fi
    if ! grep -q "^/metadata/sec_backup" "$WORK_DIR/system/system/etc/selinux/plat_file_contexts"; then
        LOG "- Labeling /metadata/sec_backup as vold_metadata_file in /system/etc/selinux/plat_file_contexts"
        echo "/metadata/sec_backup(/.*)?    u:object_r:vold_metadata_file:s0" >> "$WORK_DIR/system/system/etc/selinux/plat_file_contexts"
    fi
    _SEXT_CIL="$WORK_DIR/$(GET_SYSTEM_EXT)/etc/selinux/system_ext_sepolicy.cil"
    if [ -f "$_SEXT_CIL" ]; then
        if ! grep -q '^;; UN1CA Exynos 9820 gpu_ion_compat' "$_SEXT_CIL"; then
            LOG "- Restoring Android 16 ion_device/gpu_device/sysfs_gpu SELinux rules"
            printf '\n' >> "$_SEXT_CIL"
            cat "$MODPATH/exynos9820/gpu_ion_compat.cil" >> "$_SEXT_CIL" || return 1
        fi
        if ! grep -q '^;; UN1CA Exynos 9820 fs-verity' "$_SEXT_CIL"; then
            LOG "- Allowing system_server fs-verity ioctl (0x6685) on users_system_data_file"
            printf '\n' >> "$_SEXT_CIL"
            cat "$MODPATH/exynos9820/fsverity.cil" >> "$_SEXT_CIL" || return 1
        fi
    fi
    unset _SEXT_CIL
    LOG "- Restoring Exynos 9820 Enforcing property contexts (Wi-Fi AP, RIL, security patch)"
    python3 -B - "$WORK_DIR/system/system/etc/selinux/plat_property_contexts" \
        "$WORK_DIR/$(GET_SYSTEM_EXT)/etc/selinux/system_ext_property_contexts" \
        "$WORK_DIR/vendor/etc/selinux/vendor_property_contexts" <<'PY' || return 1
from pathlib import Path
import sys

plat_pc = Path(sys.argv[1])
sext_pc = Path(sys.argv[2])
ven_pc = Path(sys.argv[3])

plat_entries = [
    "ro.vendor.build.security_patch u:object_r:vendor_security_patch_level_prop:s0 exact string",
    "vendor.sec.rild.libpath u:object_r:vendor_default_prop:s0 exact string",
    "vendor.rild.libargs u:object_r:vendor_default_prop:s0 exact string",
]
plat_txt = plat_pc.read_text(encoding="utf-8")
plat_add = [e for e in plat_entries if e.split()[0] not in plat_txt]
if plat_add:
    plat_pc.write_text(plat_txt.rstrip("\n") + "\n" + "\n".join(plat_add) + "\n", encoding="utf-8")

wifi_ap_names = (
    "11acmode 5gbandcountry 5gindoor 6gbandcountry MacAclMode "
    "autohotspot.btadapterenable autohotspot.btadapterenable.smartd2dclient "
    "autohotspot.btadapterenable.smartgattclient autohotspot.btadapterenable.smartmhs "
    "axmode country debug.BridgedApSta debug.channel debug.dualap debug.maxclient "
    "defaultmaxclient first_api_level force.mdefamily force.safamily guest.toast "
    "guest_mode_enabled guest_mode_isolation guest_mode_passsword ih.enable kernel.datausage "
    "l4s.bottleneck.speed l4s.graph_display l4s.public_ip l4s.target maxclient newUX nsd.service "
    "owe_security pmf provisioning.backup provisioning.disable simcheck.disable twt vendorie "
    "wifiprofileshare.autohotspot wifisharinglite"
).split()
sext_entries = ["vendor.wifi.dualconcurrent.interface u:object_r:exported_wifi_prop:s0 exact string"] + [
    f"vendor.wifiap.{n} u:object_r:exported_wifi_prop:s0 exact string" for n in sorted(wifi_ap_names)
]
sext_txt = sext_pc.read_text(encoding="utf-8")
sext_add = [e for e in sext_entries if e.split()[0] not in sext_txt]
if sext_add:
    sext_pc.write_text(sext_txt.rstrip("\n") + "\n" + "\n".join(sext_add) + "\n", encoding="utf-8")

if ven_pc.is_file():
    ven_entries = [
        "vendor.wifiap.isolate              u:object_r:vendor_wifi_prop:s0",
        "vendor.wifiap.sar                  u:object_r:vendor_wifi_prop:s0",
        "vendor.wifiap.wps_state            u:object_r:vendor_wifi_prop:s0",
    ]
    ven_txt = ven_pc.read_text(encoding="utf-8")
    ven_add = [e for e in ven_entries if e.split()[0] not in ven_txt]
    if ven_add:
        ven_pc.write_text(
            ven_txt.rstrip("\n") + "\n# UN1CA-S10: tethering and SoftAp properties\n" + "\n".join(ven_add) + "\n",
            encoding="utf-8",
        )
PY
    python3 -B "$SRC_DIR/scripts/utils/s10_sepolicy_31_mappings.py" "$WORK_DIR" || return 1
fi

if ! $PATCHED; then
    LOG "\033[0;33m! Nothing to do\033[0m"
fi

unset ENTRIES DUPLICATES CIL_NAME PATCHED VENDOR_API_LIST
unset -f GET_SYSTEM_EXT
