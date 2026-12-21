# SetupWizard customization with clean Python3 XML resource merger
DECODE_APK "system" "system/priv-app/SecSetupWizard_Global/SecSetupWizard_Global.apk"

LOG "- Enabling navigation bar type settings step"
if [ "$SOURCE_PLATFORM_SDK_VERSION" -ge 37 ]; then
    SMALI_PATCH "system" "system/priv-app/SecSetupWizard_Global/SecSetupWizard_Global.apk" \
        "smali/e7/f.smali" "replace" \
        "d(Landroid/content/Context;Z)Ljava/util/ArrayList;" \
        "navigationbar_setting" "this_string_does_not_exist" > /dev/null
    SMALI_PATCH "system" "system/priv-app/SecSetupWizard_Global/SecSetupWizard_Global.apk" \
        "smali/com/sec/android/app/SecSetupWizard/SecSetupWizardActivity.smali" "replace" \
        'e(Ljava/lang/String;)Z' "navigationbar_setting" "this_string_does_not_exist" > /dev/null
else
    SMALI_PATCH "system" "system/priv-app/SecSetupWizard_Global/SecSetupWizard_Global.apk" \
        "smali/S2/f.smali" "replace" \
        "d(Landroid/content/Context;Z)Ljava/util/ArrayList;" \
        "navigationbar_setting" "this_string_does_not_exist" > /dev/null
    SMALI_PATCH "system" "system/priv-app/SecSetupWizard_Global/SecSetupWizard_Global.apk" \
        "smali/com/sec/android/app/SecSetupWizard/SecSetupWizardActivity.smali" "replace" \
        'f(Ljava/lang/String;)Z' "navigationbar_setting" "this_string_does_not_exist" > /dev/null
fi

LOG "- Disabling Recommended apps step and merging UN1CA disclaimer resources"
python3 -B - "$APKTOOL_DIR/system/priv-app/SecSetupWizard_Global/SecSetupWizard_Global.apk" \
    "$MODPATH/SecSetupWizard_Global.apk" <<'PY'
from pathlib import Path
import re
import shutil
import sys
import xml.etree.ElementTree as ET

decoded = Path(sys.argv[1])
overlay = Path(sys.argv[2])
res = decoded / "res"

# 1. Strip omc_agent_setup items from sequence_list* string-arrays
for arr_path in sorted(res.glob("values*/arrays.xml")):
    tree = ET.parse(arr_path)
    root = tree.getroot()
    changed = False
    for arr in root.findall("string-array"):
        if not arr.attrib.get("name", "").startswith("sequence_list"):
            continue
        for item in list(arr.findall("item")):
            val = (item.text or "").strip()
            if re.match(r"^(@string/sequenceitem_omcagent_setup(_for_fota)?|omc_agent_setup(_for_fota)?(;|$))", val):
                arr.remove(item)
                changed = True
    if changed:
        tree.write(arr_path, encoding="utf-8", xml_declaration=True)

# 2. Copy drawable assets and merge strings.xml entries
for src in sorted(overlay.rglob("*")):
    if not src.is_file():
        continue
    rel = src.relative_to(overlay)
    dst = decoded / rel
    if rel.parts[0] == "res" and rel.parts[1].startswith("drawable"):
        dst.parent.mkdir(parents=True, exist_ok=True)
        shutil.copyfile(src, dst)
    elif rel.parts[0] == "res" and rel.parts[1].startswith("values") and rel.name == "strings.xml":
        src_tree = ET.parse(src)
        src_root = src_tree.getroot()
        if dst.is_file():
            dst_tree = ET.parse(dst)
            dst_root = dst_tree.getroot()
            for elem in list(src_root):
                name = elem.attrib.get("name")
                for existing in list(dst_root):
                    if existing.tag == elem.tag and existing.attrib.get("name") == name:
                        dst_root.remove(existing)
                dst_root.append(elem)
            dst_tree.write(dst, encoding="utf-8", xml_declaration=True)
        else:
            dst.parent.mkdir(parents=True, exist_ok=True)
            shutil.copyfile(src, dst)
PY
