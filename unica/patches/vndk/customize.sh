# Legacy vendor VNDK is independent of an absent/unknown board API property.
TARGET_VNDK_VERSION="${TARGET_LEGACY_VNDK_VERSION:-none}"
[[ "$TARGET_VNDK_VERSION" == "none" ]] && TARGET_VNDK_VERSION="$TARGET_BOARD_API_LEVEL"
if [[ ! "$TARGET_VNDK_VERSION" =~ ^[0-9]+$ ]]; then
    ABORT "No numeric target VNDK version is available"
fi

if [[ "$SOURCE_BOARD_API_LEVEL" != "$TARGET_VNDK_VERSION" ]]; then
    ADD_TARGET_VNDK_APEX() {
        case "$TARGET_VNDK_VERSION" in
            "30")
                ADD_TO_WORK_DIR "a73xqxx" "system_ext" "apex/com.android.vndk.v30.apex" 0 0 644 "u:object_r:system_file:s0"
                ;;
            "31")
                ADD_TO_WORK_DIR "b0qxxx" "system_ext" "apex/com.android.vndk.v31.apex" 0 0 644 "u:object_r:system_file:s0"
                ;;
            "32")
                ADD_TO_WORK_DIR "b4qxxx" "system_ext" "apex/com.android.vndk.v32.apex" 0 0 644 "u:object_r:system_file:s0"
                ;;
            "33")
                ADD_TO_WORK_DIR "dm1qxxx" "system_ext" "apex/com.android.vndk.v33.apex" 0 0 644 "u:object_r:system_file:s0"
                ;;
            "34")
                ADD_TO_WORK_DIR "gta9pxxx" "system_ext" "apex/com.android.vndk.v34.apex" 0 0 644 "u:object_r:system_file:s0"
                ;;
            *)
                ABORT "No APEX blob available for VNDK $TARGET_VNDK_VERSION"
                ;;
        esac
    }

    if $TARGET_OS_BUILD_SYSTEM_EXT_PARTITION; then
        SYS_EXT_DIR="$WORK_DIR/system_ext"
    else
        SYS_EXT_DIR="$WORK_DIR/system/system/system_ext"
    fi

    if [ "$SOURCE_BOARD_API_LEVEL" -gt "34" ] && [ "$TARGET_VNDK_VERSION" -gt "34" ]; then
        :
    elif [ "$SOURCE_BOARD_API_LEVEL" -gt "34" ] && [ "$TARGET_VNDK_VERSION" -le "34" ]; then
        ADD_TARGET_VNDK_APEX
        SET_PROP "system_ext" "ro.vndk.version" "$TARGET_VNDK_VERSION"
        LOG "- Patching ${SYS_EXT_DIR//$WORK_DIR/}/etc/vintf/manifest.xml"
        EVAL "sed -i \"\\\$d\" \"$SYS_EXT_DIR/etc/vintf/manifest.xml\""
        {
            echo "    <vendor-ndk>"
            echo "        <version>$TARGET_VNDK_VERSION</version>"
            echo "    </vendor-ndk>"
            echo "</manifest>"
        } >> "$SYS_EXT_DIR/etc/vintf/manifest.xml"
    elif [ "$SOURCE_BOARD_API_LEVEL" -le "34" ] && [ "$TARGET_VNDK_VERSION" -gt "34" ]; then
        DELETE_FROM_WORK_DIR "system_ext" "apex/com.android.vndk.v$SOURCE_BOARD_API_LEVEL.apex"
        LOG "- Patching ${SYS_EXT_DIR//$WORK_DIR/}/etc/vintf/manifest.xml"
        EVAL "sed -i -e \"/vendor-ndk/d\" -e \"/version>/d\" \"$SYS_EXT_DIR/etc/vintf/manifest.xml\""
    elif [ ! -f "$SYS_EXT_DIR/apex/com.android.vndk.v$TARGET_VNDK_VERSION.apex" ]; then
        DELETE_FROM_WORK_DIR "system_ext" "apex/com.android.vndk.v$SOURCE_BOARD_API_LEVEL.apex"
        ADD_TARGET_VNDK_APEX
        LOG "- Patching ${SYS_EXT_DIR//$WORK_DIR/}/etc/vintf/manifest.xml"
        EVAL "sed -i \"s/version>$SOURCE_BOARD_API_LEVEL/version>$TARGET_VNDK_VERSION/g\" \"$SYS_EXT_DIR/etc/vintf/manifest.xml\""
    fi

    unset SYS_EXT_DIR
    unset -f ADD_TARGET_VNDK_APEX
fi

# S26 (SDK 37) is 64-bit-only. Graft native ARM32 libraries, linker, boringssl
# self-test, and dual-ABI runtime/i18n APEX payloads from the offline SDK 36
# ARM32 donor so 32-bit vendor HALs continue working while apps remain arm64-v8a.
if [ "$SOURCE_PLATFORM_SDK_VERSION" -ge 37 ] && [ ! -e "$WORK_DIR/system/system/bin/linker" ] && \
        [ -n "$SOURCE_EXTRA_FIRMWARES" ]; then
    COMPAT32_FW="${SOURCE_EXTRA_FIRMWARES%%:*}"
    COMPAT32_ROOT="$FW_DIR/$(cut -d "/" -f 1 -s <<< "$COMPAT32_FW")_$(cut -d "/" -f 2 -s <<< "$COMPAT32_FW")"
    if [ ! -d "$COMPAT32_ROOT/system/system/lib" ]; then
        ABORT "ARM32 native donor not found: $COMPAT32_ROOT"
        return 1
    fi
    LOG_STEP_IN "- Grafting native ARM32 compatibility from $COMPAT32_FW"

    COMPAT32_STAGEFRIGHT_ADDED=false
    while IFS= read -r -d '' COMPAT32_FILE; do
        COMPAT32_FILE="${COMPAT32_FILE#"$COMPAT32_ROOT/system/"}"
        case "$COMPAT32_FILE" in
            system/lib/lib_SoundAlive_play_plus_ver*.so|system/lib/libaudiosaplus_sec_legacy.so|\
            system/lib/lib_SoundBooster_ver*.so|system/lib/libsamsungSoundbooster_plus_legacy.so|\
            system/lib/libmysound_legacy.so|system/lib/modules)
                continue
                ;;
        esac
        if [ ! -e "$WORK_DIR/system/$COMPAT32_FILE" ] && [ ! -L "$WORK_DIR/system/$COMPAT32_FILE" ]; then
            ADD_TO_WORK_DIR "$COMPAT32_FW" "system" "$COMPAT32_FILE" || return 1
            if [ "$COMPAT32_FILE" = "system/lib/libstagefright.so" ]; then
                COMPAT32_STAGEFRIGHT_ADDED=true
            fi
        fi
    done < <(find "$COMPAT32_ROOT/system/system/lib" \( -type f -o -type l \) -print0)
    unset COMPAT32_FILE

    if $COMPAT32_STAGEFRIGHT_ADDED; then
        HEX_PATCH "$WORK_DIR/system/system/lib/libstagefright.so" \
            "726f2e70726f647563742e6d6f64656c00" "726f2e626f6f742e656d2e6d6f64656c00" || return 1
        # Legacy runs alphabetically before vndk, so apply 32-bit libstagefright.so
        # HDR10+ and FORTIFY fread bounds fixes immediately after compat32 graft.
        if [ "$TARGET_PLATFORM_SDK_VERSION" -lt "35" ]; then
            if xxd -p -c 0 "$WORK_DIR/system/system/lib/libstagefright.so" | grep -q "002847d102205390"; then
                HEX_PATCH "$WORK_DIR/system/system/lib/libstagefright.so" \
                    "002847d102205390" "002847e002205390" || return 1
            elif xxd -p -c 0 "$WORK_DIR/system/system/lib/libstagefright.so" | grep -q "ceec002848d1724c0620"; then
                HEX_PATCH "$WORK_DIR/system/system/lib/libstagefright.so" \
                    "ceec002848d1724c0620" "ceec002848e0724c0620" || return 1
            elif xxd -p -c 0 "$WORK_DIR/system/system/lib/libstagefright.so" | grep -q "aaea002879d1264c0620"; then
                HEX_PATCH "$WORK_DIR/system/system/lib/libstagefright.so" \
                    "aaea002879d1264c0620" "aaea002879e0264c0620" || return 1
            elif ! xxd -p -c 0 "$WORK_DIR/system/system/lib/libstagefright.so" | \
                    grep -qE "002847e002205390|ceec002848e0724c0620|aaea002879e0264c0620"; then
                ABORT "No known legacy HDR patch available for grafted 32-bit libstagefright.so"
                return 1
            fi
        fi
        if xxd -p -c 0 "$WORK_DIR/system/system/lib/libstagefright.so" | grep -q "204601214ff400722b46"; then
            HEX_PATCH "$WORK_DIR/system/system/lib/libstagefright.so" \
                "204601214ff400722b46" "204601214ff0fe022b46" || return 1
        elif xxd -p -c 0 "$WORK_DIR/system/system/lib/libstagefright.so" | grep -q "01214ff4007230462b460097"; then
            HEX_PATCH "$WORK_DIR/system/system/lib/libstagefright.so" \
                "01214ff4007230462b460097" "01214ff0fe0230462b460097" || return 1
        fi
    fi
    unset COMPAT32_STAGEFRIGHT_ADDED

    ADD_TO_WORK_DIR "$COMPAT32_FW" "system" "system/bin/linker" 0 2000 755 "u:object_r:system_linker_exec:s0" || return 1
    ADD_TO_WORK_DIR "$COMPAT32_FW" "system" "system/bin/bootstrap/linker" 0 2000 755 "u:object_r:system_linker_exec:s0" || return 1
    ADD_TO_WORK_DIR "$COMPAT32_FW" "system" "system/bin/boringssl_self_test32" 0 2000 755 "u:object_r:boringssl_self_test_exec:s0" || return 1
    ADD_TO_WORK_DIR "$MODPATH/compat32/boot" "system" "system/etc/init/unica.native32-selftest.rc" 0 0 644 "u:object_r:system_file:s0" || return 1

    # 32-bit OMX HAL loads libmedia.so which links libandroidicu.so; install the
    # matching 32-bit ICU runtime directly into /system/lib.
    (cd "$MODPATH/compat32/icu/system/lib" && sha256sum --quiet --strict -c ../SHA256SUMS) || {
        ABORT "compat32: 32-bit ICU libraries failed SHA256SUMS verification"
        return 1
    }
    for _ICU_LIB in "libandroidicu.so" "libicu.so" "libicui18n.so" "libicuuc.so"; do
        ADD_TO_WORK_DIR "$MODPATH/compat32/icu" "system" "system/lib/$_ICU_LIB" 0 0 644 "u:object_r:system_lib_file:s0" || return 1
    done
    unset _ICU_LIB

    SOURCE_FW_ROOT="$FW_DIR/$(cut -d "/" -f 1 -s <<< "$SOURCE_FIRMWARE")_$(cut -d "/" -f 2 -s <<< "$SOURCE_FIRMWARE")"
    for APEX_KIND in runtime i18n; do
        python3 -B "$SRC_DIR/scripts/utils/apex_ext4.py" graft-compat32 "$APEX_KIND" \
            "$SOURCE_FW_ROOT/system/system/apex/com.android.${APEX_KIND}.apex" \
            "$COMPAT32_ROOT/system/system/apex/com.android.${APEX_KIND}.apex" \
            "$WORK_DIR/system/system/apex/com.android.${APEX_KIND}.apex" || return 1
    done
    unset APEX_KIND SOURCE_FW_ROOT

    # Keep 64-bit-only ART/Zygote (no app_process32 in S26).
    SET_PROP "vendor" "ro.zygote" "zygote64" || return 1
    SET_PROP "system" "ro.product.cpu.abilist" "arm64-v8a" || return 1
    SET_PROP "system" "ro.product.cpu.abilist64" "arm64-v8a" || return 1
    SET_PROP "system" "ro.product.cpu.abilist32" "" || return 1
    SET_PROP "product" "ro.product.product.cpu.abilist" "arm64-v8a" || return 1
    SET_PROP "product" "ro.product.product.cpu.abilist64" "arm64-v8a" || return 1
    SET_PROP "product" "ro.product.product.cpu.abilist32" "" || return 1

    LOG_STEP_OUT
    unset COMPAT32_FW COMPAT32_ROOT
fi

unset TARGET_VNDK_VERSION
