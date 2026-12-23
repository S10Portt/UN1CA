# Rootless Bluetooth APEX patching for Android 17 / One UI 9.0 (and legacy SDK 36)
(
set -e

SOURCE_FIRMWARE_PATH="$(cut -d "/" -f 1 -s <<< "$SOURCE_FIRMWARE")_$(cut -d "/" -f 2 -s <<< "$SOURCE_FIRMWARE")"
TARGET_FIRMWARE_PATH="$(cut -d "/" -f 1 -s <<< "$TARGET_FIRMWARE")_$(cut -d "/" -f 2 -s <<< "$TARGET_FIRMWARE")"

# On Exynos 9820 (BCM4375), disable unsupported LE Audio ISO profiles and keep classic BT.
if [ "$SOURCE_PLATFORM_SDK_VERSION" -ge 37 ] && [ "$TARGET_PLATFORM" = "exynos9820" ]; then
    for BT_PROP in \
        bluetooth.profile.bap.broadcast.assist.enabled \
        bluetooth.profile.bap.broadcast.source.enabled \
        bluetooth.profile.bap.unicast.client.enabled \
        bluetooth.profile.csip.set_coordinator.enabled \
        bluetooth.profile.hap.client.enabled \
        bluetooth.profile.mcp.server.enabled \
        bluetooth.profile.ccp.server.enabled \
        bluetooth.profile.vcp.controller.enabled \
        persist.bluetooth.samsung.leaudio.livecast; do
        SET_PROP "product" "$BT_PROP" "false"
    done
fi

BLUETOOTH_DEST="$WORK_DIR/system/system/apex/com.android.bt.apex"
CERT_PREFIX="aosp"
$ROM_IS_OFFICIAL && CERT_PREFIX="unica"

STAGE="$(mktemp -d "$OUT_DIR/bt-apex.XXXXXXXX")"
trap 'rm -rf -- "$STAGE"' EXIT

REAL_WORK_DIR="$WORK_DIR"
REAL_APKTOOL_DIR="$APKTOOL_DIR"
export WORK_DIR="$STAGE/work"
export APKTOOL_DIR="$STAGE/apktool"
mkdir -p "$WORK_DIR/system/system/framework" "$STAGE/fw"
cp -a "$REAL_WORK_DIR/system/system/framework/framework-res.apk" "$WORK_DIR/system/system/framework/framework-res.apk"
cp -a "$REAL_WORK_DIR/system/system/build.prop" "$WORK_DIR/system/system/build.prop"

LOG "- Decoding Bluetooth APEX (rootless debugfs)"
apktool d -j 1 -s -r -p "$STAGE/fw" -o "$STAGE/apex" "$BLUETOOTH_DEST" > /dev/null
IMAGE="$STAGE/apex/unknown/apex_payload.img"
PAYLOAD="$STAGE/payload"
FS_CFG="$STAGE/fs_config"
FC_CFG="$STAGE/file_contexts"

python3 -B "$SRC_DIR/scripts/utils/apex_ext4.py" extract "$IMAGE" "$PAYLOAD" "$FS_CFG" "$FC_CFG"
rm -f "$IMAGE"

BT_APK_REL="$(cd "$PAYLOAD" && find app -mindepth 2 -maxdepth 2 -type f -name Bluetooth.apk)"
[ -n "$BT_APK_REL" ] || { ABORT "Bluetooth.apk not found inside com.android.bt.apex"; exit 1; }

BT_PATCHED_APK=false
BT_PATCHED_JAR=false

PATCH_BT_MEMBER() {
    local MEMBER="$1" PATCH_FILE="$2"
    if [[ "$MEMBER" == app/* ]]; then
        if ! $BT_PATCHED_APK; then
            mkdir -p "$(dirname "$WORK_DIR/system/system/$MEMBER")"
            cp "$PAYLOAD/$MEMBER" "$WORK_DIR/system/system/$MEMBER"
            BT_PATCHED_APK=true
        fi
        APPLY_PATCH "system" "system/$MEMBER" "$PATCH_FILE"
    else
        local BASE; BASE="$(basename "$MEMBER")"
        if ! $BT_PATCHED_JAR; then
            cp "$PAYLOAD/$MEMBER" "$WORK_DIR/system/system/framework/$BASE"
            BT_PATCHED_JAR=true
        fi
        APPLY_PATCH "system" "system/framework/$BASE" "$PATCH_FILE"
    fi
}

if $SOURCE_BLUETOOTH_SUPPORT_A2DPSINK_PROFILE && ! $TARGET_BLUETOOTH_SUPPORT_A2DPSINK_PROFILE; then
    PATCH_BT_MEMBER "$BT_APK_REL" "$MODPATH/a2dp_sink/Bluetooth.apk/0001-Disable-SUPPORT_A2DPSINK_PROFILE-support.patch"
    PATCH_BT_MEMBER "javalib/framework-bluetooth.jar" "$MODPATH/a2dp_sink/framework-bluetooth.jar/0001-Disable-SUPPORT_A2DPSINK_PROFILE-support.patch"
fi
if ! $SOURCE_BLUETOOTH_SUPPORT_A2DP_SBM && $TARGET_BLUETOOTH_SUPPORT_A2DP_SBM; then
    PATCH_BT_MEMBER "$BT_APK_REL" "$MODPATH/sbm/Bluetooth.apk/0001-Enable-SUPPORT_A2DP_SBM-support.patch"
fi
if ! $SOURCE_BLUETOOTH_SUPPORT_HEAD_SAR_BACKOFF && $TARGET_BLUETOOTH_SUPPORT_HEAD_SAR_BACKOFF; then
    PATCH_BT_MEMBER "$BT_APK_REL" "$MODPATH/head_sar/Bluetooth.apk/0001-Enable-SUPPORT_HEAD_SAR_BACKOFF-support.patch"
fi
if [[ "$SOURCE_BLUETOOTH_SUPPORT_XLNA_CONTROL" != "$TARGET_BLUETOOTH_SUPPORT_XLNA_CONTROL" ]]; then
    ACTION="Disable"
    $TARGET_BLUETOOTH_SUPPORT_XLNA_CONTROL && ACTION="Enable"
    PATCH_BT_MEMBER "$BT_APK_REL" "$MODPATH/xlna/Bluetooth.apk/0001-$ACTION-SUPPORT_XLNA_CONTROL-support.patch"
fi

if [ "$SOURCE_PLATFORM_SDK_VERSION" -ge 37 ]; then
    LOG "- Adapting Bluetooth APEX VaultKeeper for target HIDL backend"
    python3 -B "$SRC_DIR/scripts/utils/apex_ext4.py" vaultkeeper \
        "$FW_DIR/$SOURCE_FIRMWARE_PATH" "$FW_DIR/$TARGET_FIRMWARE_PATH" \
        "$PAYLOAD" "$FS_CFG" "$FC_CFG"
    # Bypass VaultKeeper root-state gate so paired devices survive reboot on unlocked bootloaders:
    # ldrb w8, [x20, #0x4b5]; tbnz w8, #0, +0xa8 -> b +0xa8
    HEX_PATCH "$PAYLOAD/lib64/libbluetooth_jni.so" "88d6523948050037" "88d652392a000014"
else
    HEX_PATCH "$PAYLOAD/lib64/libbluetooth_jni.so" "28f7773948050037" "28f777392a000014"
fi

if $BT_PATCHED_APK; then
    "$SRC_DIR/scripts/apktool.sh" b system "system/$BT_APK_REL"
    cp "$WORK_DIR/system/system/$BT_APK_REL" "$PAYLOAD/$BT_APK_REL"
fi
if $BT_PATCHED_JAR; then
    "$SRC_DIR/scripts/apktool.sh" b system "system/framework/framework-bluetooth.jar"
    cp "$WORK_DIR/system/system/framework/framework-bluetooth.jar" "$PAYLOAD/javalib/framework-bluetooth.jar"
fi

LOG "- Rebuilding and signing Bluetooth APEX"
"$SRC_DIR/scripts/build_fs_image.sh" ext4 --no-avb --force -o "$IMAGE" -p system "$PAYLOAD" "$FC_CFG" "$FS_CFG" > /dev/null
DEBUGFS_BIN="$(command -v debugfs || ([ -x /usr/sbin/debugfs ] && echo /usr/sbin/debugfs) || ([ -x /sbin/debugfs ] && echo /sbin/debugfs) || echo debugfs)"
"$DEBUGFS_BIN" -w -R 'set_inode_field /lost+found uid 0' "$IMAGE" > /dev/null 2>&1
"$DEBUGFS_BIN" -w -R 'set_inode_field /lost+found gid 0' "$IMAGE" > /dev/null 2>&1

SALT="$(sha256sum "$STAGE/apex/unknown/apex_manifest.pb" | cut -d ' ' -f 1)"
avbtool add_hashtree_footer --do_not_generate_fec --algorithm SHA256_RSA4096 --hash_algorithm sha256 \
    --key "$SRC_DIR/security/avb/testkey_rsa4096.pem" --prop apex.key:com.android.bt --salt "$SALT" --image "$IMAGE"
avbtool extract_public_key --key "$SRC_DIR/security/avb/testkey_rsa4096.pem" --output "$STAGE/apex/unknown/apex_pubkey"
avbtool verify_image --image "$IMAGE" --key "$SRC_DIR/security/avb/testkey_rsa4096.pem"

mkdir -p "$STAGE/apex/build/apk"
cp -a "$STAGE/apex/original/META-INF" "$STAGE/apex/build/apk/META-INF"
apktool b -j 1 -p "$STAGE/fw" "$STAGE/apex" > /dev/null
signapk -a 4096 --align-file-size "$SRC_DIR/security/${CERT_PREFIX}_platform.x509.pem" \
    "$SRC_DIR/security/${CERT_PREFIX}_platform.pk8" \
    "$STAGE/apex/dist/com.android.bt.apex" "$STAGE/com.android.bt.apex"
zipalign -c 4096 "$STAGE/com.android.bt.apex"

cp "$STAGE/com.android.bt.apex" "$BLUETOOTH_DEST"
chmod 644 "$BLUETOOTH_DEST"
LOG "- Bluetooth APEX built and signed"
)
