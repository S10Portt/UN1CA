#!/usr/bin/env bash
# UN1CA Settings module with clean Python3 XML injector (no Perl XML::Parser dep)
SETTINGS_INJECT()
{
    python3 -B - "$@" <<'PY'
from pathlib import Path
import re
import shutil
import sys
import xml.etree.ElementTree as ET

decoded = Path(sys.argv[1])
overlay = Path(sys.argv[2])

if not (decoded / "AndroidManifest.xml").is_file():
    raise SystemExit(f"Missing decoded Settings AndroidManifest.xml in {decoded}")

ANDROID_NS = "http://schemas.android.com/apk/res/android"

def inject_xml_directive(target: Path, directive: str, content: str):
    text = target.read_text(encoding="utf-8")
    # Remove any previously injected elements with matching android:name or android:key
    # Parse fragments using a dummy wrapper declaring common Android namespaces.
    wrapper = (
        '<payload xmlns:android="http://schemas.android.com/apk/res/android" '
        'xmlns:app="http://schemas.android.com/apk/res-auto" '
        'xmlns:settings="http://schemas.android.com/apk/res-auto">'
        f"{content}</payload>"
    )
    ET.fromstring(wrapper)  # Validate well-formed XML

    if directive == "/application>/i":
        anchor = "</application>"
        idx = text.rfind(anchor)
        if idx < 0:
            raise SystemExit(f"Missing </application> in {target}")
        new_text = text[:idx] + content.strip() + "\n    " + text[idx:]
    elif directive == "/TopLevelAdvancedFeatures/a":
        m = re.search(r"<[^<>]*TopLevelAdvancedFeatures[^<>]*/>", text, re.S)
        if not m:
            raise SystemExit(f"Missing TopLevelAdvancedFeatures anchor in {target}")
        new_text = text[:m.end()] + "\n    " + content.strip() + text[m.end():]
    elif directive == "/sec_ic_settings_user_manual/i":
        m = re.search(r"<[^<>]*sec_ic_settings_user_manual[^<>]*/>", text, re.S)
        if not m:
            raise SystemExit(f"Missing sec_ic_settings_user_manual anchor in {target}")
        new_text = text[:m.start()] + content.strip() + "\n    " + text[m.start():]
    else:
        raise SystemExit(f"Unsupported Settings injection directive: {directive}")

    ET.fromstring(new_text)  # Validate resulting document
    target.write_text(new_text, encoding="utf-8")

def merge_values_xml(src: Path, dst: Path):
    src_tree = ET.parse(src)
    src_root = src_tree.getroot()
    if not dst.is_file():
        dst.parent.mkdir(parents=True, exist_ok=True)
        shutil.copyfile(src, dst)
        return
    dst_tree = ET.parse(dst)
    dst_root = dst_tree.getroot()
    for elem in list(src_root):
        name = elem.attrib.get("name")
        kind = elem.attrib.get("type") if elem.tag == "item" else elem.tag
        for existing in list(dst_root):
            ex_kind = existing.attrib.get("type") if existing.tag == "item" else existing.tag
            if ex_kind == kind and existing.attrib.get("name") == name:
                dst_root.remove(existing)
        dst_root.append(elem)
    dst_tree.write(dst, encoding="utf-8", xml_declaration=True)

for src in sorted(overlay.rglob("*")):
    if not src.is_file():
        continue
    rel = src.relative_to(overlay)
    dst = decoded / rel
    if src.suffix != ".xml":
        dst.parent.mkdir(parents=True, exist_ok=True)
        shutil.copyfile(src, dst)
        continue
    if len(rel.parts) >= 3 and rel.parts[0] == "res" and rel.parts[1].startswith("values"):
        merge_values_xml(src, dst)
        continue
    data = src.read_text(encoding="utf-8")
    if data.lstrip().startswith("<"):
        dst.parent.mkdir(parents=True, exist_ok=True)
        shutil.copyfile(src, dst)
    else:
        directive, content = data.split("\n", 1)
        inject_xml_directive(dst, directive.strip(), content)
PY
}

if [[ "${BASH_SOURCE[0]}" == "$0" && "${1:-}" == "--inject" ]]; then
    shift
    SETTINGS_INJECT "$@"
    exit $?
fi

# Show battery regulatory info in Settings
if [ "$(GET_FLOATING_FEATURE_CONFIG "SEC_FLOATING_FEATURE_BATTERY_SUPPORT_BSOH_SETTINGS")" ]; then
    SET_FLOATING_FEATURE_CONFIG "SEC_FLOATING_FEATURE_BATTERY_SUPPORT_BSOH_SETTINGS" --delete
fi
SET_FLOATING_FEATURE_CONFIG "SEC_FLOATING_FEATURE_SETTINGS_ENABLE_EU_BATTERY_REGULATORY" "TRUE"

SMALI_PATCH "system" "system/framework/framework.jar" \
    "smali/android/app/Instrumentation.smali" "replace" \
    'newApplication(Ljava/lang/Class;Landroid/content/Context;)Landroid/app/Application;' \
    'invoke-virtual {p0, p1}, Landroid/app/Application;->attach(Landroid/content/Context;)V' \
    '    invoke-virtual {p0, p1}, Landroid/app/Application;->attach(Landroid/content/Context;)V\n\n    invoke-static {p1}, Lio/mesalabs/unica/SamsungPropsHooks;->init(Landroid/content/Context;)V' \
    > /dev/null
SMALI_PATCH "system" "system/framework/framework.jar" \
    "smali/android/app/Instrumentation.smali" "replace" \
    'newApplication(Ljava/lang/ClassLoader;Ljava/lang/String;Landroid/content/Context;)Landroid/app/Application;' \
    'invoke-virtual {p0, p3}, Landroid/app/Application;->attach(Landroid/content/Context;)V' \
    '    invoke-virtual {p0, p3}, Landroid/app/Application;->attach(Landroid/content/Context;)V\n\n    invoke-static {p3}, Lio/mesalabs/unica/SamsungPropsHooks;->init(Landroid/content/Context;)V' \
    > /dev/null

DECODE_APK "system" "system/priv-app/SecSettings/SecSettings.apk"

# Disable stock OTA references when ChoiDujour is not installed
if [ ! -f "$WORK_DIR/system/system/priv-app/ChoiDujour/ChoiDujour.apk" ]; then
    APPLY_PATCH "system" "system/priv-app/SecSettings/SecSettings.apk" \
        "$MODPATH/ota/SecSettings.apk/0001-Hide-unsupported-stock-OTA.patch"
fi

LOG_STEP_IN "- Adding UN1CA Settings"

SETTINGS_INJECT "$APKTOOL_DIR/system/priv-app/SecSettings/SecSettings.apk" "$MODPATH/SecSettings.apk" || return 1

for SETTINGS_ARCHIVE in SecSettings SecSettingsIntelligence; do
    for SETTINGS_PATCH in "$MODPATH/patches/$SETTINGS_ARCHIVE.apk/"*.patch; do
        APPLY_PATCH "system" "system/priv-app/$SETTINGS_ARCHIVE/$SETTINGS_ARCHIVE.apk" "$SETTINGS_PATCH"
    done
done

# Keep the user's animation scales when Developer options is turned off.
for ANIMATION_CONTROLLER in WindowAnimationScalePreferenceController \
        TransitionAnimationScalePreferenceController AnimatorDurationScalePreferenceController; do
    SMALI_PATCH "system" "system/priv-app/SecSettings/SecSettings.apk" \
        "smali/com/android/settings/development/${ANIMATION_CONTROLLER}.smali" "replace" \
        'onDeveloperOptionsSwitchDisabled()V' \
        'invoke-interface {v0, v1, v2}, Landroid/view/IWindowManager;->setAnimationScale(IF)V' \
        'nop' > /dev/null || return 1
done

# Show Vulkan renderer toggle if required
if [[ "$(GET_PROP "ro.hwui.use_vulkan")" != "true" ]]; then
    SET_PROP "system" "persist.sys.unica.vulkan" "false"
fi

for SETTINGS_ARCHIVE in "system/framework/framework.jar" "system/framework/services.jar" \
        "system/priv-app/MultiSoundSetting/MultiSoundSetting.apk"; do
    APPLY_SMALI_PATCHES "$MODPATH/patches/smali" "$SETTINGS_ARCHIVE"
done

(
    MODPATH="$MODPATH/safety_center"
    source "$MODPATH/customize.sh"
) || return 1

unset SETTINGS_ARCHIVE SETTINGS_PATCH
unset -f SETTINGS_INJECT

LOG_STEP_OUT
