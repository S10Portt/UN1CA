#!/system/bin/sh
# SPDX-License-Identifier: GPL-3.0-or-later
# One-time Settings migration for clean installs and data-preserving upgrades.
# SetupWizard may rewrite defaults after sys.boot_completed, so wait for it to
# finish before applying. Later user animation preferences survive reboot.
MARKER=artisanrom_s10_animation_defaults_version
TARGET_VERSION=2
if [ "$(settings get global "$MARKER")" = "$TARGET_VERSION" ]; then
    exit 0
fi

MAX_WAIT="${S10_USER_DEFAULTS_MAX_WAIT:-300}"
WAITED=0
while [ "$WAITED" -lt "$MAX_WAIT" ]; do
    if [ "$(settings get global device_provisioned)" = "1" ] &&
       [ "$(settings get secure user_setup_complete)" = "1" ]; then
        break
    fi
    sleep 2
    WAITED=$((WAITED + 1))
done
if [ "$(settings get global device_provisioned)" != "1" ] ||
   [ "$(settings get secure user_setup_complete)" != "1" ]; then
    exit 0
fi
sleep 2

for KEY in window_animation_scale transition_animation_scale animator_duration_scale; do
    settings put global "$KEY" 0.5 || exit 1
    VALUE="$(settings get global "$KEY")" || exit 1
    case "$VALUE" in
        0.5|0.50|0.500) ;;
        *) exit 1 ;;
    esac
done
settings put global "$MARKER" "$TARGET_VERSION"
