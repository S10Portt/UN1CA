#!/system/bin/sh
# SPDX-License-Identifier: GPL-3.0-or-later
# One-time Settings migration for clean installs and data-preserving upgrades.
# SetupWizard may rewrite defaults after sys.boot_completed, so wait for it to
# finish before applying. Later user animation preferences survive reboot.
# v3 restores 0.5 for v2 installs whose three scales were reset to 1.0 by the
# old developer-options / Device Care paths, without touching custom values.
MARKER=artisanrom_s10_animation_defaults_version
TARGET_VERSION=3
MARKER_VALUE="$(settings get global "$MARKER")"
if [ "$MARKER_VALUE" = "$TARGET_VERSION" ]; then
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

# Re-read marker after waiting in case another path updated it while SetupWizard ran.
MARKER_VALUE="$(settings get global "$MARKER")"
if [ "$MARKER_VALUE" = "$TARGET_VERSION" ]; then
    exit 0
fi

NEED_APPLY=true
if [ "$MARKER_VALUE" = "2" ]; then
    for KEY in window_animation_scale transition_animation_scale animator_duration_scale; do
        VALUE="$(settings get global "$KEY")" || exit 1
        case "$VALUE" in
            1|1.0|1.00|1.000) ;;
            *) NEED_APPLY=false; break ;;
        esac
    done
fi

if [ "$NEED_APPLY" = true ]; then
    for KEY in window_animation_scale transition_animation_scale animator_duration_scale; do
        settings put global "$KEY" 0.5 || exit 1
        VALUE="$(settings get global "$KEY")" || exit 1
        case "$VALUE" in
            0.5|0.50|0.500) ;;
            *) exit 1 ;;
        esac
    done
fi
settings put global "$MARKER" "$TARGET_VERSION" || exit 1
[ "$(settings get global "$MARKER")" = "$TARGET_VERSION" ] || exit 1
