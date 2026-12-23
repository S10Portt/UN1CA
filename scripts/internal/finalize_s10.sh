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
python3 -B "$SRC_DIR/scripts/utils/s10_hdmi_audio.py" \
    "$WORK_DIR/vendor/lib/hw/audio.primary.exynos9820.so"
python3 -B "$SRC_DIR/scripts/utils/s10_build_preflight.py" work "$WORK_DIR"
