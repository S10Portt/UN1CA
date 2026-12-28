#!/usr/bin/env bash
# SPDX-License-Identifier: GPL-3.0-or-later
set -e
[[ "$TARGET_CODENAME" == "beyond1lte" ]] || exit 0
# Validate/patch the selected donor on every SDK: SDK 36 GZH3 is patched and
# SDK 37 S26 is verified against its upstream-fixed/registered profile.
python3 -B "$SRC_DIR/scripts/utils/s10_display_port.py" \
    "$WORK_DIR/system/system/bin/surfaceflinger"
python3 -B "$SRC_DIR/unica/patches/camera/s10_stagefright.py" \
    "$WORK_DIR/system/system/lib64/libstagefright.so"
if [ -f "$WORK_DIR/system/system/lib/libstagefright.so" ]; then
    python3 -B - "$WORK_DIR/system/system/lib/libstagefright.so" <<'PY'
from pathlib import Path
import sys

data = Path(sys.argv[1]).read_bytes()
stale = (
    ("legacy-s23", "002847d102205390"),
    ("legacy-ceec", "ceec002848d1724c0620"),
    ("legacy-aaea", "aaea002879d1264c0620"),
    ("wfd-fortify-1", "204601214ff400722b46"),
    ("wfd-fortify-2", "01214ff4007230462b460097"),
)
found = [name for name, pat in stale if bytes.fromhex(pat) in data]
if found:
    raise SystemExit(f"32-bit libstagefright.so still contains unpatched patterns: {', '.join(found)}")
PY
fi
python3 -B "$SRC_DIR/scripts/utils/s10_hdmi_audio.py" \
    "$WORK_DIR/vendor/lib/hw/audio.primary.exynos9820.so"
python3 -B "$SRC_DIR/scripts/utils/s10_build_preflight.py" work "$WORK_DIR"
