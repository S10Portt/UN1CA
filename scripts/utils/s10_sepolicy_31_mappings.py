#!/usr/bin/env python3
# SPDX-License-Identifier: GPL-3.0-or-later
"""Restore safe Vendor SELinux 31.0 CIL type mappings for Exynos 9820 on Android 17."""
from pathlib import Path
import re
import sys

BLOCK_START = "; UN1CA-S10: restored 31.0 vendor type mappings"
BLOCK_END = "; UN1CA-S10: end restored 31.0 vendor type mappings"

EXTRA_START = "; UN1CA-S10: targeted multiclientd, tethering, and remotedisplay rules"
EXTRA_END = "; UN1CA-S10: end targeted multiclientd, tethering, and remotedisplay rules"

POWER_SOUND_START = "; UN1CA-S10: samsungpowersoundplay audio service find"
POWER_SOUND_END = "; UN1CA-S10: end samsungpowersoundplay audio service find"

AUDIO_SUSPEND_START = "; UN1CA-S10: hal_audio_default system suspend hwservice"
AUDIO_SUSPEND_END = "; UN1CA-S10: end hal_audio_default system suspend hwservice"

MULTICLIENTD_CLIENTS = (
    "at_distributor", "cameraserver", "connfwexe", "eris", "filtered_untrusted_app",
    "oneseg_mw", "platform_app", "radio", "rsudaemon", "sec_system_init_shell",
    "sem", "smdexe", "ssud", "system_app", "system_server", "tsdaemon",
)
_READ_PERMS = "read getattr map open"
MULTICLIENTD_RULES = (
    *(f"(allow {c} multiclientd (unix_stream_socket (connectto)))" for c in MULTICLIENTD_CLIENTS),
    "(allow hal_telephony_server multiclientd (binder (call transfer)))",
    "(allow hal_telephony_server multiclientd (fd (use)))",
    "(allow hwservicemanager multiclientd (binder (call transfer)))",
    "(allow hwservicemanager multiclientd (dir (search)))",
    "(allow hwservicemanager multiclientd (file (read map open)))",
    "(allow hwservicemanager multiclientd (process (getattr)))",
    "(allow multiclientd hal_telephony_hwservice (hwservice_manager (find)))",
    "(allow multiclientd hal_telephony_server (binder (call transfer)))",
    "(allow multiclientd hal_telephony_server (fd (use)))",
    "(allow multiclientd hidl_manager_hwservice (hwservice_manager (find)))",
    "(allow multiclientd hwservicemanager (binder (call transfer)))",
    "(allow multiclientd init (unix_stream_socket (connectto)))",
    "(allow multiclientd property_socket (sock_file (write)))",
    f"(allow multiclientd ctl_start_prop (file ({_READ_PERMS})))",
    "(allow multiclientd ctl_start_prop (property_service (set)))",
    f"(allow multiclientd ctl_restart_prop (file ({_READ_PERMS})))",
    "(allow multiclientd ctl_restart_prop (property_service (set)))",
    "(allow multiclientd radio_data_file (dir (ioctl read getattr lock open watch watch_reads search)))",
    "(allow multiclientd radio_data_file (file (ioctl read getattr lock map open watch watch_reads)))",
    "(allow multiclientd logd (unix_stream_socket (connectto)))",
    "(allow multiclientd logdr_socket (sock_file (write)))",
    "(allow netutils_wrapper multiclientd (fd (use)))",
    "(allow servicemanager multiclientd (binder (transfer)))",
)
TETHERING_RULES = (
    "(allow macloader exported_wifi_prop_31_0 (file (read getattr map open)))",
    "(allow macloader exported_wifi_prop_31_0 (property_service (set)))",
    "(allow hal_wifi_default exported_wifi_prop_31_0 (file (read getattr map open)))",
    "(allow hal_wifi_hostapd_default vendor_wifi_prop (file (read getattr map open)))",
    "(allow vendor_init exported_wifi_prop_31_0 (file (read getattr map open)))",
    "(allow vendor_init exported_wifi_prop_31_0 (property_service (set)))",
)
POWER_SOUND_RULES = (
    "(allow samsungpowersoundplay_31_0 audio_service_31_0 (service_manager (find)))",
)
AUDIO_SUSPEND_RULES = (
    "(allow hal_audio_default system_suspend_hwservice_31_0 (hwservice_manager (find)))",
)
_VOLD_CONFLICT_PREFIX = "(allow remotedisplay media_rw_data_file_31_0 (dir "

# Excluded 31.0 attributes that trigger strict SDK 37 neverallow violations on SM-G973F.
EXCLUDED_31_0_TYPES = {
    "Ifaa_service", "apaservice", "apexserver", "at_distributor",
    "bootchecker_exec", "charon", "dmb", "dsms_app", "dsms_exec",
    "dtvserver", "eris", "jackservice", "multiclientd", "oneseg_mw",
    "remotedisplay", "remotedisplay_service", "secure_storage", "sem",
    "ss_conn_daemon", "tlc_server", "trustonicpartner_app", "visiond",
    "wlandutservice",
}

TYPE_DECL_RE = re.compile(r"\(type\s+([^\s()]+)\)")
TYPEATTR_31_RE = re.compile(r"\(typeattribute\s+([^\s()]+_31_0)\)")
TYPEATTRSET_31_RE = re.compile(r"\(typeattributeset\s+([^\s()]+_31_0)\b")


def strip_block(text: str, start: str = BLOCK_START, end: str = BLOCK_END) -> str:
    lines = text.splitlines()
    out = []
    i = 0
    while i < len(lines):
        if lines[i].strip() == start:
            i += 1
            while i < len(lines) and lines[i].strip() != end:
                i += 1
            if i < len(lines) and lines[i].strip() == end:
                i += 1
            continue
        out.append(lines[i])
        i += 1
    return "\n".join(out).rstrip("\n") + "\n"


def derive_remotedisplay_rules(base_text: str, has_hal_allocator: bool) -> list[str]:
    rules: list[str] = []
    if has_hal_allocator:
        rules.append("(typeattributeset hal_allocator_client (remotedisplay))")
    seen: set[str] = set()
    for raw in base_text.splitlines():
        line = raw.strip()
        if not line.startswith("(allow "):
            continue
        if "remotedisplay_31_0" not in line and "remotedisplay_service_31_0" not in line:
            continue
        unversioned = (
            line.replace("remotedisplay_service_31_0", "remotedisplay_service")
            .replace("remotedisplay_31_0", "remotedisplay")
        )
        if unversioned in seen or unversioned.startswith(_VOLD_CONFLICT_PREFIX):
            continue
        seen.add(unversioned)
        rules.append(unversioned)
    return rules


def apply(work_dir: Path) -> None:
    sys_dir = work_dir / "system/system"
    sys_ext = work_dir / "system_ext" if (work_dir / "system_ext/etc/selinux").is_dir() else sys_dir / "system_ext"
    prod_dir = work_dir / "product"
    ven_dir = work_dir / "vendor"
    vendor_cil = ven_dir / "etc/selinux/vendor_sepolicy.cil"
    if not vendor_cil.is_file():
        return

    base = strip_block(vendor_cil.read_text(encoding="utf-8"), BLOCK_START, BLOCK_END)
    base = strip_block(base, EXTRA_START, EXTRA_END)
    base = strip_block(base, POWER_SOUND_START, POWER_SOUND_END)
    base = strip_block(base, AUDIO_SUSPEND_START, AUDIO_SUSPEND_END)

    plat_types = set()
    has_hal_allocator = False
    for p in (
        sys_dir / "etc/selinux/plat_sepolicy.cil",
        sys_ext / "etc/selinux/system_ext_sepolicy.cil",
        prod_dir / "etc/selinux/product_sepolicy.cil",
    ):
        if p.is_file():
            ptxt = p.read_text(encoding="utf-8")
            plat_types.update(TYPE_DECL_RE.findall(ptxt))
            if "(typeattribute hal_allocator_client)" in ptxt:
                has_hal_allocator = True

    declared_31 = set()
    already_mapped = set(TYPEATTRSET_31_RE.findall(base))
    pub_versioned = ""
    for p in (
        sys_dir / "etc/selinux/mapping/31.0.cil",
        sys_dir / "etc/selinux/mapping/31.0.compat.cil",
        sys_ext / "etc/selinux/mapping/31.0.cil",
        prod_dir / "etc/selinux/mapping/31.0.cil",
        ven_dir / "etc/selinux/plat_pub_versioned.cil",
    ):
        if p.is_file():
            txt = p.read_text(encoding="utf-8")
            if p == ven_dir / "etc/selinux/plat_pub_versioned.cil":
                pub_versioned = txt
            declared_31.update(TYPEATTR_31_RE.findall(txt))
            already_mapped.update(TYPEATTRSET_31_RE.findall(txt))
            if "(typeattribute hal_allocator_client)" in txt:
                has_hal_allocator = True

    restorable = sorted(
        attr[:-5]
        for attr in declared_31
        if attr[:-5] in plat_types and attr not in already_mapped
    )
    accepted = [t for t in restorable if t not in EXCLUDED_31_0_TYPES]

    out = base
    if accepted:
        block = [BLOCK_START] + [f"(typeattributeset {t}_31_0 ({t}))" for t in accepted] + [BLOCK_END]
        out += "\n".join(block) + "\n"

    rd_rules = derive_remotedisplay_rules(base, has_hal_allocator) if "remotedisplay" in plat_types else []
    extra_lines: list[str] = []
    if "multiclientd" in plat_types:
        extra_lines.extend(MULTICLIENTD_RULES)
    extra_lines.extend(TETHERING_RULES)
    extra_lines.extend(rd_rules)
    if extra_lines:
        out += "\n".join([EXTRA_START, *extra_lines, EXTRA_END]) + "\n"

    has_power_sound = (
        "(typeattribute samsungpowersoundplay_31_0)" in pub_versioned
        and "(typeattribute audio_service_31_0)" in pub_versioned
    )
    if has_power_sound:
        out += "\n".join([POWER_SOUND_START, *POWER_SOUND_RULES, POWER_SOUND_END]) + "\n"

    has_audio_suspend = (
        "(type hal_audio_default)" in base
        and "(typeattribute system_suspend_hwservice_31_0)" in pub_versioned
    )
    if has_audio_suspend:
        out += "\n".join([AUDIO_SUSPEND_START, *AUDIO_SUSPEND_RULES, AUDIO_SUSPEND_END]) + "\n"

    vendor_cil.write_text(out, encoding="utf-8")
    print(
        f"S10 SELinux 31.0: restored {len(accepted)} vendor type mappings, "
        f"{len(MULTICLIENTD_RULES) if 'multiclientd' in plat_types else 0} multiclientd, "
        f"{len(TETHERING_RULES)} tethering, {len(rd_rules)} remotedisplay, "
        f"{len(POWER_SOUND_RULES) if has_power_sound else 0} power sound, and "
        f"{len(AUDIO_SUSPEND_RULES) if has_audio_suspend else 0} audio suspend rules"
    )


if __name__ == "__main__":
    if len(sys.argv) != 2:
        raise SystemExit("usage: s10_sepolicy_31_mappings.py WORK_DIR")
    apply(Path(sys.argv[1]))
