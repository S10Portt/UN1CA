LOG "- Setting key code 703 to VOICE_ASSIST"
KEYLAYOUT="$WORK_DIR/system/system/usr/keylayout/Generic_internal.kl"
if grep -q -E '^key[[:space:]]+703[[:space:]]+WINK([[:space:]]|$)' "$KEYLAYOUT"; then
    sed -i -E '/^key[[:space:]]+703[[:space:]]+WINK([[:space:]]|$)/s/WINK/VOICE_ASSIST/' "$KEYLAYOUT"
elif ! grep -q -E '^key[[:space:]]+703([[:space:]]|$)' "$KEYLAYOUT"; then
    # One UI 9 dropped legacy key 703 (WINK) from Generic_internal.kl; add VOICE_ASSIST mapping for S10 Bixby key.
    sed -i '/^key[[:space:]]\+701[[:space:]]\+DEX_ON_OFF/a key 703   VOICE_ASSIST' "$KEYLAYOUT"
elif ! grep -q -E '^key[[:space:]]+703[[:space:]]+VOICE_ASSIST([[:space:]]|$)' "$KEYLAYOUT"; then
    ABORT "Key 703 does not match the Exynos 9820 reference"
    return 1
fi
unset KEYLAYOUT

# S26 Bixby throws IllegalStateException ("No matching ComponentResult found!") on boot when
# Bixby is enabled without a side key. Report side-key support only to the Bixby package so the
# power button behavior stays unchanged for the rest of the system.
LOG "- Reporting side key support to the Bixby app"
DECODE_APK "system" "system/framework/framework.jar" || return 1
SMALI_PATCH "system" "system/framework/framework.jar" \
    "smali_classes6/com/samsung/android/feature/SemFloatingFeature.smali" "replace" \
    "getInstance()Lcom/samsung/android/feature/SemFloatingFeature;" \
    '.locals 1' \
    '.locals 4' \
    > /dev/null || return 1
SMALI_PATCH "system" "system/framework/framework.jar" \
    "smali_classes6/com/samsung/android/feature/SemFloatingFeature.smali" "replace" \
    "getInstance()Lcom/samsung/android/feature/SemFloatingFeature;" \
    'return-object v0' \
    '    const-string v1, "com.samsung.android.bixby.agent"\n\n    invoke-static {}, Landroid/app/ActivityThread;->currentPackageName()Ljava/lang/String;\n\n    move-result-object v2\n\n    invoke-virtual {v1, v2}, Ljava/lang/String;->equals(Ljava/lang/Object;)Z\n\n    move-result v1\n\n    if-eqz v1, :cond_bixby_sff\n\n    iget-object v1, v0, Lcom/samsung/android/feature/SemFloatingFeature;->mFeatureList:Ljava/util/Hashtable;\n\n    const-string v2, "SEC_FLOATING_FEATURE_SETTINGS_SUPPORT_FUNCTION_KEY_MENU"\n\n    const-string v3, "TRUE"\n\n    invoke-virtual {v1, v2, v3}, Ljava/util/Hashtable;->put(Ljava/lang/Object;Ljava/lang/Object;)Ljava/lang/Object;\n\n    :cond_bixby_sff\n    return-object v0' \
    > /dev/null || return 1
