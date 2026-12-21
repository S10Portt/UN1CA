NFC_ANTENNA()
{
    python3 -B - "$@" <<'PY'
import json
from pathlib import Path
import re
import sys
import zipfile

decoded = Path(sys.argv[1])
target_apk = Path(sys.argv[2])
position = sys.argv[3]

resources = {
    "0": "center", "1": "center", "2": "above", "3": "bottom", "4": "above_mid",
    "5": "right_top", "6": "left", "7": "right", "8": "above", "9": "above_mid",
    "10": "flex", "11": "right_center", "12": "bottom", "13": "flip",
    "14": "right_top_port_tab", "15": "left_dcm", "16": "right_top_port",
    "17": "right_center_delta", "18": "center_tab", "19": "flip_b5",
    "20": "flip_b6", "21": "flex_q6", "22": "active5pro", "27": "antenna_animation",
}
if position not in resources:
    raise SystemExit(f"Unsupported target NFC antenna position: {position}")

base = decoded / "smali_classes3/com/samsung/android/settings/nfc"
owners = {
    "NfcSettings": "populateViewForOrientation(Lcom/android/settingslib/widget/LayoutPreference;)V",
    "NfcAntennaGuideDialog": "onCreate(Landroid/os/Bundle;)V",
}
for owner, sig in owners.items():
    path = base / f"{owner}.smali"
    text = path.read_text()
    m = re.search(rf"(\.method[^\n]*\b{re.escape(sig)}\n.*?^\.end method)", text, re.S | re.M)
    if not m:
        raise SystemExit(f"Missing NFC method {owner}.{sig}")
    body = m.group(1)
    new_body, count = re.subn(
        rf'^    const-string v1, "(?:27|{re.escape(position)})"$',
        f'    const-string v1, "{position}"',
        body,
        flags=re.M,
    )
    if count != 1:
        raise SystemExit(f"Expected 1 NFC antenna constant in {owner}.{sig}, got {count}")
    path.write_text(text.replace(body, new_body, 1))

# Copy target Lottie animation only if target SecSettings ships one (API 31 targets may not).
if target_apk.is_file():
    anim_name = "sec_nfc_antenna_animation.json" if position == "27" else f"sec_nfc_ant_{resources[position]}.json"
    with zipfile.ZipFile(target_apk) as zf:
        members = set(zf.namelist())
        for q in ("raw", "raw-night"):
            candidates = [f"res/{q}/{anim_name}"]
            if q == "raw-night":
                candidates.append(f"res/raw-night-v8/{anim_name}")
            found = [c for c in candidates if c in members]
            if len(found) == 1:
                data = zf.read(found[0])
                j = json.loads(data)
                if isinstance(j, dict) and all(k in j for k in ("v", "fr", "w", "h", "layers")):
                    dest = decoded / "res" / q / "sec_nfc_antenna_animation.json"
                    if dest.parent.is_dir():
                        dest.write_bytes(data)
PY
}

# [
_LOG() { if $DEBUG; then LOGW "$1"; else ABORT "$1"; fi }
# ]

TARGET_FIRMWARE_PATH="$(cut -d "/" -f 1 -s <<< "$TARGET_FIRMWARE")_$(cut -d "/" -f 2 -s <<< "$TARGET_FIRMWARE")"

if [ -f "$FW_DIR/$TARGET_FIRMWARE_PATH/system/system/etc/libnfc-nci.conf" ]; then
    ADD_TO_WORK_DIR "$TARGET_FIRMWARE" "system" "system/etc/libnfc-nci.conf" 0 0 644 "u:object_r:system_file:s0"
else
    DELETE_FROM_WORK_DIR "system" "system/etc/libnfc-nci.conf"
fi
if [ -f "$FW_DIR/$TARGET_FIRMWARE_PATH/system/system/etc/libnfc-nci_temp.conf" ]; then
    ADD_TO_WORK_DIR "$TARGET_FIRMWARE" "system" "system/etc/libnfc-nci_temp.conf" 0 0 644 "u:object_r:system_file:s0"
else
    DELETE_FROM_WORK_DIR "system" "system/etc/libnfc-nci_temp.conf"
fi

# Android 17 ships a complete modular NFC APEX (com.android.nfcservices.capex)
# whose adaptation still supports HIDL INfc@1.0/1.1/1.2 (both NXP and SLSI).
if [ "$SOURCE_PLATFORM_SDK_VERSION" -ge 37 ]; then
    LOG "- Retaining modular One UI 9 NFC APEX for target HIDL NFC HAL"
    NFC_ANTENNA_POSITION="$(GET_PROP "vendor" "ro.vendor.nfc.info.antpos")"
    if [[ "$NFC_ANTENNA_POSITION" =~ ^[0-9]+$ ]]; then
        DECODE_APK "system" "system/priv-app/SecSettings/SecSettings.apk" || return 1
        NFC_ANTENNA "$APKTOOL_DIR/system/priv-app/SecSettings/SecSettings.apk" \
            "$FW_DIR/$TARGET_FIRMWARE_PATH/system/system/priv-app/SecSettings/SecSettings.apk" \
            "$NFC_ANTENNA_POSITION" || return 1
    fi
    unset NFC_ANTENNA_POSITION TARGET_FIRMWARE_PATH
    unset -f _LOG NFC_ANTENNA
    return 0
fi

unset TARGET_FIRMWARE_PATH
unset -f _LOG NFC_ANTENNA
