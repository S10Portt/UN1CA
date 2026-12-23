DECODE_APK "system" "system/app/DAAgent/DAAgent.apk"

DAAGENT_MANIFEST="$APKTOOL_DIR/system/app/DAAgent/DAAgent.apk/AndroidManifest.xml"
if [ ! -f "$DAAGENT_MANIFEST" ]; then
    ABORT "AndroidManifest.xml not found in /system/system/app/DAAgent/DAAgent.apk"
fi

# Patch DualAppIntentReceiver in AndroidManifest.xml dynamically so apktool or manifest context changes do not break git apply.
LOG "- Patching /system/system/app/DAAgent/DAAgent.apk/AndroidManifest.xml"
if ! awk '
    /<receiver([[:space:]]|$)/ {
        in_tag = 1
        is_target = 0
    }
    in_tag && /DualAppIntentReceiver"/ {
        is_target = 1
        found = 1
    }
    in_tag && />/ {
        if (is_target) {
            in_receiver = 1
            has_pkg_filter = 0
        }
        in_tag = 0
    }
    in_receiver && /android\.intent\.action\.PACKAGE_(ADDED|REMOVED)/ {
        has_pkg_filter = 1
    }
    in_receiver && /<\/receiver>/ {
        if (!has_pkg_filter) {
            match($0, /^[[:space:]]*/)
            indent = substr($0, RSTART, RLENGTH)
            print indent "    <intent-filter android:priority=\"1000\">"
            print indent "        <action android:name=\"android.intent.action.PACKAGE_ADDED\"/>"
            print indent "        <action android:name=\"android.intent.action.PACKAGE_REMOVED\"/>"
            print indent "        <data android:scheme=\"package\"/>"
            print indent "    </intent-filter>"
        }
        in_receiver = 0
    }
    { print }
    END {
        if (!found || in_receiver) {
            exit 1
        }
    }
' "$DAAGENT_MANIFEST" > "$DAAGENT_MANIFEST.tmp" || ! mv "$DAAGENT_MANIFEST.tmp" "$DAAGENT_MANIFEST"; then
    rm -f "$DAAGENT_MANIFEST.tmp"
    ABORT "Failed to patch DualAppIntentReceiver in /system/system/app/DAAgent/DAAgent.apk/AndroidManifest.xml"
fi
unset DAAGENT_MANIFEST

# The app process can be restarted after BOOT_COMPLETED or a package broadcast.
# Refresh at query entry, while p0 still denotes the provider and all locals
# are dead.
SMALI_PATCH "system" "system/app/DAAgent/DAAgent.apk" \
    "smali/com/samsung/android/da/daagent/provider/DualAppProvider.smali" "replace" \
    'query(Landroid/net/Uri;[Ljava/lang/String;Ljava/lang/String;[Ljava/lang/String;Ljava/lang/String;)Landroid/database/Cursor;' \
    'sget-object p2, Lcom/samsung/android/da/daagent/provider/DualAppProvider;->COLUMN_LIST_APPS:[Ljava/lang/String;' \
    '    invoke-virtual {p0}, Landroid/content/ContentProvider;->getContext()Landroid/content/Context;\n\n    move-result-object v0\n\n    invoke-static {v0}, Lcom/samsung/android/da/daagent/provider/WhiteListApps;->refreshWhiteList(Landroid/content/Context;)V\n\n    sget-object p2, Lcom/samsung/android/da/daagent/provider/DualAppProvider;->COLUMN_LIST_APPS:[Ljava/lang/String;'
