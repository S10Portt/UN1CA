if [ "$SOURCE_PLATFORM_SDK_VERSION" -ge 37 ]; then
    DECODE_APK "system" "system/framework/framework.jar"
    # Leave headroom in classes3.dex for added cross-dex hook references.
    KEYBOX_BASE="$APKTOOL_DIR/system/framework/framework.jar"
    if [ -f "$KEYBOX_BASE/smali_classes3/android/os/BaseBundle.smali" ] && \
            [ ! -e "$KEYBOX_BASE/smali_classes8/android/os/BaseBundle.smali" ]; then
        EVAL "mkdir -p \"$KEYBOX_BASE/smali_classes8/android/os\""
        EVAL "mv \"$KEYBOX_BASE/smali_classes3/android/os/BaseBundle.smali\" \"$KEYBOX_BASE/smali_classes8/android/os/BaseBundle.smali\""
    fi
    unset KEYBOX_BASE
fi
