# Clean Python3 XML helper for Android 17 RRO compatibility
RRO_RESOURCES()
{
    python3 -B - "$@" <<'PY'
from pathlib import Path
import sys
import xml.etree.ElementTree as ET

action, res_dir = sys.argv[1], Path(sys.argv[2])
if action == "framework":
    removed = {
        "config_lowLimitAtHighestAutoBrightnessLevel",
        "config_minimumBrightnessStepValue",
        "config_dynamic_automatic_brightness_available",
    }
    for path in sorted(res_dir.glob("values*/*.xml")):
        tree = ET.parse(path)
        root = tree.getroot()
        if root.tag != "resources":
            continue
        changed = False
        for child in list(root):
            if child.attrib.get("name") in removed:
                root.remove(child)
                changed = True
        if changed:
            tree.write(path, encoding="utf-8", xml_declaration=True)
elif action == "cutout":
    value = sys.argv[3]
    if value not in ("true", "false"):
        raise SystemExit(f"Invalid cutout-protection boolean: {value}")
    path = res_dir / "values/bools.xml"
    path.parent.mkdir(parents=True, exist_ok=True)
    if path.is_file():
        tree = ET.parse(path)
        root = tree.getroot()
    else:
        root = ET.Element("resources")
        tree = ET.ElementTree(root)
    matches = [c for c in root if c.attrib.get("name") == "config_enableDisplayCutoutProtection"]
    if matches:
        matches[0].text = value
    else:
        elem = ET.SubElement(root, "bool", {"name": "config_enableDisplayCutoutProtection"})
        elem.text = value
    tree.write(path, encoding="utf-8", xml_declaration=True)
else:
    raise SystemExit(f"Unknown RRO action: {action}")
PY
}

SOURCE_PRODUCT_NAME="$(GET_PROP "system" "ro.product.system.name")"
TARGET_PRODUCT_NAME="$(GET_PROP "vendor" "ro.product.vendor.name")"

if [[ "$SOURCE_PRODUCT_NAME" == "$TARGET_PRODUCT_NAME" ]]; then
    LOG "\033[0;33m! Nothing to do\033[0m"
    unset SOURCE_PRODUCT_NAME TARGET_PRODUCT_NAME
    unset -f RRO_RESOURCES
    return 0
fi

_LOG() { if $DEBUG; then LOGW "$1"; else ABORT "$1"; fi }

while IFS= read -r f; do
    f="$(basename "$f")"

    DECODE_APK "product" "overlay/$f"
    LOG_STEP_IN "- Renaming $f to ${f//$SOURCE_PRODUCT_NAME/$TARGET_PRODUCT_NAME}"
    DELETE_FROM_WORK_DIR "product" "overlay/$f"
    EVAL "mv -f \"$APKTOOL_DIR/product/overlay/$f\" \"$APKTOOL_DIR/product/overlay/${f//$SOURCE_PRODUCT_NAME/$TARGET_PRODUCT_NAME}\""
    EVAL "sed -i \"s/${SOURCE_PRODUCT_NAME}/${TARGET_PRODUCT_NAME}/g\" \"$APKTOOL_DIR/product/overlay/${f//$SOURCE_PRODUCT_NAME/$TARGET_PRODUCT_NAME}/apktool.yml\""
    SET_METADATA "product" "overlay/${f//$SOURCE_PRODUCT_NAME/$TARGET_PRODUCT_NAME}" 0 0 644 "u:object_r:system_file:s0"

    if [[ "$f" == "framework-res"* ]]; then
        if [ ! -d "$SRC_DIR/target/$TARGET_CODENAME/overlay" ]; then
            _LOG "Folder not found: target/$TARGET_CODENAME/overlay"
            continue
        fi
        LOG_STEP_IN "- Applying target product overlay"
        EVAL "rm -rf \"$APKTOOL_DIR/product/overlay/${f//$SOURCE_PRODUCT_NAME/$TARGET_PRODUCT_NAME}/res\""
        EVAL "cp -a \"$SRC_DIR/target/$TARGET_CODENAME/overlay\" \"$APKTOOL_DIR/product/overlay/${f//$SOURCE_PRODUCT_NAME/$TARGET_PRODUCT_NAME}/res\""
        if [ "$SOURCE_PLATFORM_SDK_VERSION" -ge 37 ]; then
            RRO_RESOURCES framework \
                "$APKTOOL_DIR/product/overlay/${f//$SOURCE_PRODUCT_NAME/$TARGET_PRODUCT_NAME}/res" || return 1
        fi
        if [ "$(GET_FLOATING_FEATURE_CONFIG "SEC_FLOATING_FEATURE_LCD_SUPPORT_EXTRA_BRIGHTNESS")" ] && \
                ! grep -q -w "config_Extra_Brightness_Display_Solution_Brightness_Value" "$SRC_DIR/target/$TARGET_CODENAME/overlay/values/arrays.xml" 2> /dev/null; then
            _LOG "SEC_FLOATING_FEATURE_LCD_SUPPORT_EXTRA_BRIGHTNESS is set but \"config_Extra_Brightness_Display_Solution_Brightness_Value\" is missing in arrays.xml"
        fi
        if [[ "$(GET_FLOATING_FEATURE_CONFIG "SEC_FLOATING_FEATURE_FRAMEWORK_CONFIG_AOD_ITEM")" =~ activeclock|clocktransition ]] && \
                ! grep -q -w "physical_power_button_center_screen_location_y" "$SRC_DIR/target/$TARGET_CODENAME/overlay/values/dimens.xml" 2> /dev/null; then
            _LOG "AOD Clock Transition is enabled but \"physical_power_button_center_screen_location_y\" is missing in dimens.xml"
        fi
        LOG_STEP_OUT
    elif [[ "$f" == "SystemUI"* ]]; then
        EVAL "rm -f \"$APKTOOL_DIR/product/overlay/${f//$SOURCE_PRODUCT_NAME/$TARGET_PRODUCT_NAME}/res/values/public.xml\""
        LOG "- Setting camera cutout protection to $TARGET_CAMERA_SUPPORT_CUTOUT_PROTECTION"
        RRO_RESOURCES cutout \
            "$APKTOOL_DIR/product/overlay/${f//$SOURCE_PRODUCT_NAME/$TARGET_PRODUCT_NAME}/res" \
            "$TARGET_CAMERA_SUPPORT_CUTOUT_PROTECTION" || return 1
    fi

    LOG_STEP_OUT
done < <(find "$WORK_DIR/product/overlay" -maxdepth 1 -type f -name "*$SOURCE_PRODUCT_NAME*.apk")

unset SOURCE_PRODUCT_NAME TARGET_PRODUCT_NAME
unset -f _LOG RRO_RESOURCES
