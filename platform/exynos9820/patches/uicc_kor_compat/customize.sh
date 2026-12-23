# SPDX-License-Identifier: GPL-3.0-or-later
# shellcheck disable=SC2034
SKIPUNZIP=1

if [ "$SOURCE_PLATFORM_SDK_VERSION" -lt 37 ]; then
    return 0
fi

LOG_STEP_IN "- Applying Korean SIM UICC compatibility guards (telephony-common.jar)"
DECODE_APK "system" "system/framework/telephony-common.jar" || return 1

# 1. Treat unknown (null) mUiccApplicationsEnabled as enabled (MinsOS uicc_apps_enabled)
SMALI_PATCH "system" "system/framework/telephony-common.jar" \
    "smali/com/android/internal/telephony/GsmCdmaPhone.smali" "replace" \
    "isUiccApplicationsEnabled()Z" \
    "const/4 p0, 0x0" \
    "const/4 p0, 0x1" || return 1

# 2. Guard EVENT_GET_PERSO_STATUS_COMPLETE against < 2-byte RIL responses (MinsOS uicc_oem_guard)
python3 -B - "$APKTOOL_DIR/system/framework/telephony-common.jar" <<'PY' || return 1
from pathlib import Path
import sys

root = Path(sys.argv[1])
matches = list(root.glob("smali*/com/android/internal/telephony/uicc/UiccProfile$5.smali"))
if len(matches) != 1:
    raise SystemExit(f"Expected 1 UiccProfile$5.smali, found {len(matches)}")
path = matches[0]
text = path.read_text(encoding="utf-8")

if ":unica_perso_short" in text:
    print("UiccProfile$5.smali already guarded")
    sys.exit(0)

anchor_start = (
    "    check-cast p1, [B\n\n"
    "    iget-object v0, p0, Lcom/android/internal/telephony/uicc/UiccProfile$5;->this$0:Lcom/android/internal/telephony/uicc/UiccProfile;\n\n"
    "    new-instance v1, Ljava/lang/StringBuilder;\n\n"
    '    const-string v2, "EVENT_GET_PERSO_STATUS_COMPLETE"\n'
)
anchor_end = (
    '    const-string p1, "EVENT_GET_PERSO_STATUS_COMPLETE ar.result null"\n\n'
    "    invoke-static {p0, p1}, Lcom/android/internal/telephony/uicc/UiccProfile;->-$$Nest$mloge(Lcom/android/internal/telephony/uicc/UiccProfile;Ljava/lang/String;)V\n\n"
    "    return-void\n"
)
if text.count(anchor_start) != 1 or text.count(anchor_end) != 1:
    raise SystemExit("Unexpected UiccProfile$5 EVENT_GET_PERSO_STATUS_COMPLETE smali layout")

guard_check = (
    "    check-cast p1, [B\n\n"
    "    array-length v0, p1\n\n"
    "    const/4 v1, 0x2\n\n"
    "    if-lt v0, v1, :unica_perso_short\n\n"
    "    iget-object v0, p0, Lcom/android/internal/telephony/uicc/UiccProfile$5;->this$0:Lcom/android/internal/telephony/uicc/UiccProfile;\n\n"
    "    new-instance v1, Ljava/lang/StringBuilder;\n\n"
    '    const-string v2, "EVENT_GET_PERSO_STATUS_COMPLETE"\n'
)
guard_exit = (
    anchor_end
    + "\n    :unica_perso_short\n"
    + "    iget-object p0, p0, Lcom/android/internal/telephony/uicc/UiccProfile$5;->this$0:Lcom/android/internal/telephony/uicc/UiccProfile;\n\n"
    + '    const-string p1, "EVENT_GET_PERSO_STATUS_COMPLETE short result, perso lock unchanged"\n\n'
    + "    invoke-static {p0, p1}, Lcom/android/internal/telephony/uicc/UiccProfile;->-$$Nest$mloge(Lcom/android/internal/telephony/uicc/UiccProfile;Ljava/lang/String;)V\n\n"
    + "    return-void\n"
)

text = text.replace(anchor_start, guard_check, 1).replace(anchor_end, guard_exit, 1)
path.write_text(text, encoding="utf-8")
print("Guarded UiccProfile$5 EVENT_GET_PERSO_STATUS_COMPLETE against short responses")
PY
LOG_STEP_OUT
