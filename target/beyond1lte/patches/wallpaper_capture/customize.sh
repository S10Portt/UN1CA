# SPDX-License-Identifier: GPL-3.0-or-later
# shellcheck disable=SC2034
SKIPUNZIP=1

# One UI 9 (SDK 37) DressRoom already invokes the completion callback when
# object capture returns null; only apply the SDK 36 smali patch on SDK < 37.
if [ "$SOURCE_PLATFORM_SDK_VERSION" -ge 37 ]; then
    LOG "- One UI 9 DressRoom already handles null object capture; skipping SDK 36 patch"
    return 0
fi

APPLY_PATCH "system" "system/priv-app/DressRoom/DressRoom.apk" \
    "$MODPATH/smali/system/priv-app/DressRoom/DressRoom.apk/0001-Complete-wallpaper-loading-on-capture-failure.patch"
