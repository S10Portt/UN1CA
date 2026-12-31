APPLY_PATCH "system" "system/framework/framework.jar" \
    "$MODPATH/framework.jar/0001-Introduce-PlayIntegrityHooks.patch"
# Route existing certificate-chain / certificate lookups through the optional
# keybox chain hacker so keys created before keybox activation are covered.
SMALI_PATCH "system" "system/framework/framework.jar" \
    "smali_classes2/android/security/keystore2/AndroidKeyStoreSpi.smali" "replace" \
    'engineGetCertificateChain(Ljava/lang/String;)[Ljava/security/cert/Certificate;' \
    'return-object v1' \
    '    invoke-static {v1}, Lio/mesalabs/unica/PlayIntegrityHooks;->onCertificateChain([Ljava/security/cert/Certificate;)[Ljava/security/cert/Certificate;\n\n    move-result-object v1\n\n    return-object v1' \
    > /dev/null
SMALI_PATCH "system" "system/framework/framework.jar" \
    "smali_classes2/android/security/keystore2/AndroidKeyStoreSpi.smali" "replace" \
    'engineGetCertificate(Ljava/lang/String;)Ljava/security/cert/Certificate;' \
    'return-object p0' \
    '    invoke-static {p0}, Lio/mesalabs/unica/PlayIntegrityHooks;->onCertificate(Ljava/security/cert/Certificate;)Ljava/security/cert/Certificate;\n\n    move-result-object p0\n\n    return-object p0' \
    > /dev/null
SMALI_PATCH "system" "system/framework/framework.jar" \
    "smali/android/app/Instrumentation.smali" "replace" \
    'newApplication(Ljava/lang/Class;Landroid/content/Context;)Landroid/app/Application;' \
    'return-object p0' \
    '    invoke-static {p1}, Lio/mesalabs/unica/PlayIntegrityHooks;->setProps(Landroid/content/Context;)V\n\n    return-object p0' \
    > /dev/null
SMALI_PATCH "system" "system/framework/framework.jar" \
    "smali/android/app/Instrumentation.smali" "replace" \
    'newApplication(Ljava/lang/ClassLoader;Ljava/lang/String;Landroid/content/Context;)Landroid/app/Application;' \
    'return-object p0' \
    '    invoke-static {p3}, Lio/mesalabs/unica/PlayIntegrityHooks;->setProps(Landroid/content/Context;)V\n\n    return-object p0' \
    > /dev/null
SMALI_PATCH "system" "system/framework/framework.jar" \
    "smali_classes3/android/os/SystemProperties.smali" "replace" \
    'get(Ljava/lang/String;)Ljava/lang/String;' \
    'invoke-static {p0}, Landroid/os/SystemProperties;->native_get(Ljava/lang/String;)Ljava/lang/String;' \
    '    invoke-static {p0}, Lio/mesalabs/unica/PlayIntegrityHooks;->onSystemPropertiesGet(Ljava/lang/String;)Ljava/lang/String;\n\n    move-result-object v0\n\n    if-eqz v0, :cond_pif_get\n\n    return-object v0\n\n    :cond_pif_get\n    invoke-static {p0}, Landroid/os/SystemProperties;->native_get(Ljava/lang/String;)Ljava/lang/String;' \
    > /dev/null
SMALI_PATCH "system" "system/framework/framework.jar" \
    "smali_classes3/android/os/SystemProperties.smali" "replace" \
    'get(Ljava/lang/String;Ljava/lang/String;)Ljava/lang/String;' \
    'invoke-static {p0, p1}, Landroid/os/SystemProperties;->native_get(Ljava/lang/String;Ljava/lang/String;)Ljava/lang/String;' \
    '    invoke-static {p0}, Lio/mesalabs/unica/PlayIntegrityHooks;->onSystemPropertiesGet(Ljava/lang/String;)Ljava/lang/String;\n\n    move-result-object v0\n\n    if-eqz v0, :cond_pif_get2\n\n    return-object v0\n\n    :cond_pif_get2\n    invoke-static {p0, p1}, Landroid/os/SystemProperties;->native_get(Ljava/lang/String;Ljava/lang/String;)Ljava/lang/String;' \
    > /dev/null
SMALI_PATCH "system" "system/framework/framework.jar" \
    "smali_classes3/android/os/SystemProperties.smali" "replace" \
    'getInt(Ljava/lang/String;I)I' \
    '.locals 0' \
    '.locals 1' \
    > /dev/null
SMALI_PATCH "system" "system/framework/framework.jar" \
    "smali_classes3/android/os/SystemProperties.smali" "replace" \
    'getInt(Ljava/lang/String;I)I' \
    'invoke-static {p0, p1}, Landroid/os/SystemProperties;->native_get_int(Ljava/lang/String;I)I' \
    '    invoke-static {p0}, Lio/mesalabs/unica/PlayIntegrityHooks;->onSystemPropertiesGetInt(Ljava/lang/String;)Ljava/lang/Integer;\n\n    move-result-object v0\n\n    if-eqz v0, :cond_pif_int\n\n    invoke-virtual {v0}, Ljava/lang/Integer;->intValue()I\n\n    move-result p0\n\n    return p0\n\n    :cond_pif_int\n    invoke-static {p0, p1}, Landroid/os/SystemProperties;->native_get_int(Ljava/lang/String;I)I' \
    > /dev/null
APPLY_PATCH "system" "system/framework/services.jar" \
    "$MODPATH/services.jar/0001-Introduce-PlayIntegrityHooks.patch"

# Keep Samsung Device Care power-mode handling from overwriting the user's
# animation scales (all Settings.Global putString/putFloat/putInt overloads
# funnel through putStringForUser).
SMALI_PATCH "system" "system/framework/framework.jar" \
    'smali_classes3/android/provider/Settings$Global.smali' "replace" \
    'putStringForUser(Landroid/content/ContentResolver;Ljava/lang/String;Ljava/lang/String;Ljava/lang/String;ZIZ)Z' \
    'sget-object v0, Landroid/provider/Settings$Global;->MOVED_TO_SECURE:Ljava/util/HashSet;' \
    '    invoke-static {p1}, Lio/mesalabs/unica/AnimationScaleGuard;->shouldBlockPutString(Ljava/lang/String;)Z\n\n    move-result v0\n\n    if-eqz v0, :cond_unica_animation_scale_guard\n\n    const/4 v0, 0x0\n\n    return v0\n\n    :cond_unica_animation_scale_guard\n    sget-object v0, Landroid/provider/Settings$Global;->MOVED_TO_SECURE:Ljava/util/HashSet;' \
    > /dev/null

if [ "$SOURCE_PLATFORM_SDK_VERSION" -lt 37 ]; then
    SMALI_PATCH "system" "system/framework/services.jar" \
        "smali/com/android/server/am/ProcessList.smali" "replace" \
        'startProcess(Lcom/android/server/am/HostingRecord;Lcom/android/server/am/ProcessRecord;I[IIIILjava/lang/String;Ljava/lang/String;Ljava/lang/String;Ljava/lang/String;J)Landroid/os/Process$ProcessStartResult;' \
        'iget-object v10, v10, Lcom/android/server/am/ActiveServices;->mAppStateTracker:Lcom/android/server/AppStateTracker;' \
        '    if-nez v15, :cond_pif_sysprop\n\n    iget-object v11, v2, Lcom/android/server/am/ProcessRecord;->processName:Ljava/lang/String;\n\n    invoke-static {v11}, Lio/mesalabs/unica/PlayIntegrityHooks;->shouldOverrideSysprops(Ljava/lang/String;)Z\n\n    move-result v15\n\n    :cond_pif_sysprop\n    iget-object v10, v10, Lcom/android/server/am/ActiveServices;->mAppStateTracker:Lcom/android/server/AppStateTracker;' \
        > /dev/null

    # Skip Zygote MountInitOverride (/system/etc/init tmpfs mount) which fails SELinux on user builds,
    # and guard ReloadBuildJavaConstant against NULL prop_info (e.g. unset ro.hardware.sku on Samsung)
    # while preserving BindMountSyspropOverride (/dev/__properties__/appcompat_override -> /dev/__properties__).
    HEX_PATCH "$WORK_DIR/system/system/lib64/libandroid_runtime.so" \
        "e00316aae10315aae20316aac3018052e40317aa051701941f04003141090054" \
        "e00316aae10315aae20316aac3018052e40317aa000080521f04003141090054" \
        > /dev/null
    HEX_PATCH "$WORK_DIR/system/system/lib64/libandroid_runtime.so" \
        "8ede00941f2003d5212a0010e2030191ff7f04a9ff2b00f98cde0094" \
        "8ede0094201400b4212a0010e2030191ff7f04a9ff2b00f98cde0094" \
        > /dev/null
else
    # Android 17 ProcessList passes bindOverrideSysprops as the third boolean in
    # Process.start(...). Enable it only for DroidGuard so zygote reloads the
    # ro.appcompat_override.* properties for that process.
    SMALI_PATCH "system" "system/framework/services.jar" \
        "smali/com/android/server/am/ProcessList.smali" "replace" \
        'startProcess(Lcom/android/server/am/HostingRecord;Lcom/android/server/am/ProcessRecord;I[IIIILjava/lang/String;Ljava/lang/String;Ljava/lang/String;Ljava/lang/String;J)Landroid/os/Process$ProcessStartResult;' \
        'const/16 v26, 0x0' \
        '    invoke-static {v4}, Lio/mesalabs/unica/PlayIntegrityHooks;->shouldOverrideSysprops(Ljava/lang/String;)Z\n\n    move-result v26' \
        > /dev/null

    # Zygote's BindMountSyspropOverride already reloads the property area and
    # Build constants with the Android 17 override logic. Skip MountInitOverride
    # (/system/etc/init tmpfs mount), which fails SELinux on user builds.
    HEX_PATCH "$WORK_DIR/system/system/lib64/libandroid_runtime.so" \
        "e023409100800a912b0d0094680240f9e00313aa081540f900013fd6e5fdff17" \
        "e023409100800a911f2003d5680240f9e00313aa081540f900013fd6e5fdff17" \
        > /dev/null
fi

if [ ! -f "$APKTOOL_DIR/system/framework/framework.jar/smali_classes6/io/mesalabs/unica/KeyboxImitationHooks.smali" ]; then
    SMALI_PATCH "system" "system/framework/framework.jar" \
        "smali_classes6/io/mesalabs/unica/PlayIntegrityHooks.smali" "return" \
        'shouldBlockKeyAttestation()Z' 'true'
fi
