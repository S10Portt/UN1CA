#!/usr/bin/env bash
# Copyright (c) 2026 GoRhanHee
# SPDX-License-Identifier: GPL-3.0-or-later

# The boot image is compiled on the device and odrefresh only compiles what the boot image profile lists.
# The stock profile does not match our patched framework.jar (and _debloat removes it with the other
# dexpreopt files), which leaves nearly the whole framework interpreted until the JIT gets to it.
# Create a profile for the JARs of this very build instead:
# - the methods of the stock profile, looked up by name in the new JARs
# - all methods of the classes every app uses to draw, animate and handle its input
#
# create_boot_profile.sh fetch : get the pinned profman, cached in out/tools. Runs before anything is built.
# create_boot_profile.sh       : create the profile. Has to run after the APKs/JARs are built.

# [
source "$SRC_DIR/scripts/utils/module_utils.sh" || exit 1

# https://android.googlesource.com/platform/prebuilts/module_sdk/art/+/refs/heads/android17-release
PROFMAN_URL="https://android.googlesource.com/platform/prebuilts/module_sdk/art/+/28d24261d3f7d9b43e71feb9ecbfdbc2a4261457/current/host-exports/x86_64/bin/profman?format=TEXT"
PROFMAN_SHA256="351bd9af4eb92c535cb90f04ca8a269bafd32de956a1461d91665b7493b601d2"
PROFMAN="$TOOLS_DIR/bin/profman"

SOURCE_SYSTEM="$FW_DIR/$(cut -d "/" -f 1 -s <<< "$SOURCE_FIRMWARE")_$(cut -d "/" -f 2 -s <<< "$SOURCE_FIRMWARE")/system/system"
SOURCE_PROFILE="$SOURCE_SYSTEM/etc/boot-image.prof"
FRAMEWORK_DIR="$WORK_DIR/system/system/framework"
FRAMEWORK_SMALI="$APKTOOL_DIR/system/framework/framework.jar"
BOOT_PROFILE="$WORK_DIR/system/system/etc/boot-image.prof"

CLASSES="android/(view|widget|animation|graphics|os|text|util|content|app|window|transition|hardware/display|database|net/Uri|provider|media/Audio)"
CLASSES+="|com/android/internal/(os|policy|util|graphics|view|widget|jank|protolog)"
CLASSES+="|com/samsung/android/(view|widget|animation|rune)"

CHECK_PROFMAN()
{
    [ -x "$1" ] && [[ "$(sha256sum "$1" | cut -d " " -f 1)" == "$PROFMAN_SHA256" ]]
}

FETCH_PROFMAN()
{
    CHECK_PROFMAN "$PROFMAN" && return 0

    LOG "- Downloading profman"
    DOWNLOAD_FILE "$PROFMAN_URL" "$TMP/profman.txt" || return 1
    base64 -d "$TMP/profman.txt" > "$TMP/profman" 2> /dev/null
    chmod 755 "$TMP/profman"
    if ! CHECK_PROFMAN "$TMP/profman"; then
        LOGE "profman could not be downloaded or its checksum does not match (SHA-256 $PROFMAN_SHA256)"
        return 1
    fi

    mkdir -p "$(dirname "$PROFMAN")" && mv -f "$TMP/profman" "$PROFMAN"
}
# ]

TMP="$(mktemp -d)" || exit 1
trap 'rm -rf "$TMP"' EXIT

if [[ "$1" == "fetch" ]]; then
    FETCH_PROFMAN
    exit $?
fi

LOG_STEP_IN true "Creating the boot image profile"

FETCH_PROFMAN || exit 1

for f in "$SOURCE_PROFILE" "$FRAMEWORK_DIR/framework.jar" "$FRAMEWORK_SMALI"; do
    if [ ! -e "$f" ]; then
        LOGE "File not found: ${f//$SRC_DIR\//}"
        exit 1
    fi
done

LOG "- Reading the methods of the stock profile"
# The JARs of the ART APEX have their own profile, only those in /system/framework are left to us
SOURCE_JARS=()
TARGET_JARS=()
while IFS= read -r f; do
    [ -f "$SOURCE_SYSTEM/framework/$f" ] && [ -f "$FRAMEWORK_DIR/$f" ] || continue
    SOURCE_JARS+=("--apk=$SOURCE_SYSTEM/framework/$f" "--dex-location=/system/framework/$f")
    TARGET_JARS+=("--apk=$FRAMEWORK_DIR/$f" "--dex-location=/system/framework/$f")
done < <("$PROFMAN" --dump-only --profile-file="$SOURCE_PROFILE" 2> /dev/null \
    | sed -nE 's/^([^! ]+\.jar) \[index=.*/\1/p' | LC_ALL=C sort -u)
if [[ " ${TARGET_JARS[*]} " != *"/framework.jar "* ]]; then
    LOGE "The stock profile does not list framework.jar"
    exit 1
fi
"$PROFMAN" --dump-classes-and-methods --profile-file="$SOURCE_PROFILE" "${SOURCE_JARS[@]}" \
    > "$TMP/stock.txt" 2> /dev/null
if [ "$(grep -c -e "->" "$TMP/stock.txt")" -lt "10000" ]; then
    LOGE "Not enough methods found in the stock profile"
    exit 1
fi

LOG "- Listing the framework classes"
find "$FRAMEWORK_SMALI" -type f -path "$FRAMEWORK_SMALI/smali*" -name "*.smali" -printf "%P\n" \
    | cut -d "/" -f 2- | grep -E "^($CLASSES)" | LC_ALL=C sort -u \
    | sed -e "s/^/HSPL/" -e "s/\.smali$/;->*/" > "$TMP/classes.txt"
if [ "$(wc -l < "$TMP/classes.txt")" -lt "10000" ]; then
    LOGE "Not enough framework classes found: $(wc -l < "$TMP/classes.txt")"
    exit 1
fi

LOG "- Creating /system/system/etc/boot-image.prof"
cat "$TMP/stock.txt" "$TMP/classes.txt" > "$TMP/rules.txt"
if ! "$PROFMAN" --create-profile-from="$TMP/rules.txt" "${TARGET_JARS[@]}" \
        --reference-profile-file="$TMP/boot-image.prof" --output-profile-type=boot > "$TMP/profman.log" 2>&1; then
    LOGE "profman failed"
    tail -n 20 "$TMP/profman.log" >&2
    exit 1
fi
if [ "$(wc -c < "$TMP/boot-image.prof")" -lt "10000" ]; then
    LOGE "The boot image profile is empty"
    exit 1
fi
install -m 644 "$TMP/boot-image.prof" "$BOOT_PROFILE" || exit 1
SET_METADATA "system" "system/etc/boot-image.prof" 0 0 644 "u:object_r:system_file:s0" || exit 1
# Belongs to the stock profile
if [ -f "$BOOT_PROFILE.fsv_meta" ]; then
    DELETE_FROM_WORK_DIR "system" "system/etc/boot-image.prof.fsv_meta" || exit 1
fi

LOG_STEP_OUT

exit 0
