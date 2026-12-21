#!/usr/bin/env python3
# SPDX-License-Identifier: GPL-3.0-or-later
"""Restore safe Vendor SELinux 31.0 CIL type mappings for Exynos 9820 on Android 17."""
from pathlib import Path
import re
import sys

BLOCK_START = "; UN1CA-S10: restored 31.0 vendor type mappings"
BLOCK_END = "; UN1CA-S10: end restored 31.0 vendor type mappings"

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


def strip_block(text: str) -> str:
    lines = text.splitlines()
    out = []
    i = 0
    while i < len(lines):
        if lines[i].strip() == BLOCK_START:
            i += 1
            while i < len(lines) and lines[i].strip() != BLOCK_END:
                i += 1
            if i < len(lines) and lines[i].strip() == BLOCK_END:
                i += 1
            continue
        out.append(lines[i])
        i += 1
    return "\n".join(out).rstrip("\n") + "\n"


def apply(work_dir: Path) -> None:
    sys_dir = work_dir / "system/system"
    sys_ext = work_dir / "system_ext" if (work_dir / "system_ext/etc/selinux").is_dir() else sys_dir / "system_ext"
    prod_dir = work_dir / "product"
    ven_dir = work_dir / "vendor"
    vendor_cil = ven_dir / "etc/selinux/vendor_sepolicy.cil"
    if not vendor_cil.is_file():
        return

    base = strip_block(vendor_cil.read_text(encoding="utf-8"))

    plat_types = set()
    for p in (
        sys_dir / "etc/selinux/plat_sepolicy.cil",
        sys_ext / "etc/selinux/system_ext_sepolicy.cil",
        prod_dir / "etc/selinux/product_sepolicy.cil",
    ):
        if p.is_file():
            plat_types.update(TYPE_DECL_RE.findall(p.read_text(encoding="utf-8")))

    declared_31 = set()
    already_mapped = set(TYPEATTRSET_31_RE.findall(base))
    for p in (
        sys_dir / "etc/selinux/mapping/31.0.cil",
        sys_dir / "etc/selinux/mapping/31.0.compat.cil",
        sys_ext / "etc/selinux/mapping/31.0.cil",
        prod_dir / "etc/selinux/mapping/31.0.cil",
        ven_dir / "etc/selinux/plat_pub_versioned.cil",
    ):
        if p.is_file():
            txt = p.read_text(encoding="utf-8")
            declared_31.update(TYPEATTR_31_RE.findall(txt))
            already_mapped.update(TYPEATTRSET_31_RE.findall(txt))

    restorable = sorted(
        attr[:-5]
        for attr in declared_31
        if attr[:-5] in plat_types and attr not in already_mapped
    )
    accepted = [t for t in restorable if t not in EXCLUDED_31_0_TYPES]
    if accepted:
        block = [BLOCK_START] + [f"(typeattributeset {t}_31_0 ({t}))" for t in accepted] + [BLOCK_END]
        vendor_cil.write_text(base + "\n".join(block) + "\n", encoding="utf-8")
    print(f"S10 SELinux 31.0: restored {len(accepted)} vendor type mappings")


if __name__ == "__main__":
    if len(sys.argv) != 2:
        raise SystemExit("usage: s10_sepolicy_31_mappings.py WORK_DIR")
    apply(Path(sys.argv[1]))
