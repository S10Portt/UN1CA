# Selected from the reference stock_blobs module; see target/beyond1lte/README.md
# Hotword and 32-bit WFD replacements still need base-specific validation.
LOG_STEP_IN "- Replacing GameDriver"
if [ -d "$WORK_DIR/system/system/priv-app/GameDriver-EX2600" ]; then
    DELETE_FROM_WORK_DIR "system" "system/priv-app/GameDriver-EX2600"
fi
if [ -d "$WORK_DIR/system/system/priv-app/DevGPUDriver-EX2600" ]; then
    DELETE_FROM_WORK_DIR "system" "system/priv-app/DevGPUDriver-EX2600"
fi
ADD_TO_WORK_DIR "$TARGET_FIRMWARE" "system" "system/priv-app/GameDriver-EX9820/GameDriver-EX9820.apk" 0 0 644 "u:object_r:system_file:s0"
ADD_TO_WORK_DIR "$TARGET_FIRMWARE" "system" "system/priv-app/DevGPUDriver-EX9820/DevGPUDriver-EX9820.apk" 0 0 644 "u:object_r:system_file:s0"
if [ "$SOURCE_PLATFORM_SDK_VERSION" -ge 37 ]; then
    # One UI 9 selects GameDriver via product build.prop; override the donor's EX2600 entries.
    SET_PROP "product" "ro.gfx.driver.0" "com.samsung.gamedriver.ex9820"
    SET_PROP "product" "ro.gfx.driver.1" "com.samsung.pregpudriver.ex9820"
fi
LOG_STEP_OUT

if [[ "$TARGET_CODENAME" == "beyond1lte" ]]; then
    # Match the SoundBooster library generation to HWC1 vendor parameter files.
    LOG_STEP_IN "- Replacing stock SoundBooster libs with the HWC1 (SM-G973F) donor's own matched version"
    for _SB_DIR in "lib" "lib64"; do
        while IFS= read -r _SB_OLD; do
            [ -n "$_SB_OLD" ] || continue
            [[ "$_SB_OLD" == "lib_SoundBooster_ver1000.so" ]] && continue
            DELETE_FROM_WORK_DIR "system" "system/$_SB_DIR/$_SB_OLD"
        done < <(find "$WORK_DIR/system/system/$_SB_DIR" -maxdepth 1 -name "lib_SoundBooster_ver*.so" -printf "%f\n" 2> /dev/null)
        ADD_TO_WORK_DIR "$TARGET_FIRMWARE" "system" "system/$_SB_DIR/lib_SoundBooster_ver1000.so" 0 0 644 "u:object_r:system_lib_file:s0"
        ADD_TO_WORK_DIR "$TARGET_FIRMWARE" "system" "system/$_SB_DIR/libsamsungSoundbooster_plus_legacy.so" 0 0 644 "u:object_r:system_lib_file:s0"
    done
    unset _SB_DIR _SB_OLD
    LOG_STEP_OUT

    # Restore legacy MFP libraries and system-side HIDL clients required by
    # the S10 camera nodes. Vendor copies are not visible in the app namespace.
    LOG_STEP_IN "- Adding HWC1 (SM-G973F) donor's own libMultiFrameProcessing{10,20,20Day}.camera.samsung.so (missing from GZD7, crashes stock Camera app's HIFI_LLS/LLHDR/MFHDR nodes)"
    for _MFP_VER in 10 20 20Day; do
        ADD_TO_WORK_DIR "$TARGET_FIRMWARE" "system" "system/lib/libMultiFrameProcessing${_MFP_VER}.camera.samsung.so" 0 0 644 "u:object_r:system_lib_file:s0"
        ADD_TO_WORK_DIR "$TARGET_FIRMWARE" "system" "system/lib64/libMultiFrameProcessing${_MFP_VER}.camera.samsung.so" 0 0 644 "u:object_r:system_lib_file:s0"
        if ! grep -qF "libMultiFrameProcessing${_MFP_VER}.camera.samsung.so" "$WORK_DIR/system/system/etc/public.libraries-camera.samsung.txt"; then
            EVAL "echo \"libMultiFrameProcessing${_MFP_VER}.camera.samsung.so\" >> \"$WORK_DIR/system/system/etc/public.libraries-camera.samsung.txt\""
        fi
    done
    unset _MFP_VER
    for _MFP_DEP in "vendor.samsung_slsi.hardware.iva@1.0.so" "vendor.samsung_slsi.hardware.MultiFrameProcessing20@1.0.so"; do
        ADD_TO_WORK_DIR "$TARGET_FIRMWARE" "system" "system/lib/${_MFP_DEP}" 0 0 644 "u:object_r:system_lib_file:s0"
        ADD_TO_WORK_DIR "$TARGET_FIRMWARE" "system" "system/lib64/${_MFP_DEP}" 0 0 644 "u:object_r:system_lib_file:s0"
    done
    unset _MFP_DEP
    for _CAM64 in \
        "libPortraitDistortionCorrectionCali.arcsoft.so" \
        "libMultiFrameProcessing30.camera.samsung.so" \
        "libMultiFrameProcessing30Tuning.camera.samsung.so"; do
        ADD_TO_WORK_DIR "$TARGET_FIRMWARE" "system" "system/lib64/${_CAM64}" 0 0 644 "u:object_r:system_lib_file:s0" || return 1
    done
    unset _CAM64
    LOG_STEP_OUT

    # Night mode: libAIQSolution_MPI (super_night.mpi.v2) loads MFP30, LocalTM_pcc and SwIsp by path.
    # The S10 snapwrapper links to libsnap_hidl, which is gone with the HIDL SNAP HAL (see vendor), and
    # its SwIsp does as well. The S22 wrapper has the same interface on top of libsnap_aidl. The S22
    # SwIsp needs a newer NPU, the S21 one runs the network of the S10 from .pb models.
    LOG_STEP_IN "- Adding the night mode libraries for the AIDL SNAP HAL"
    for _NIGHT in \
        "libMultiFrameProcessing30.snapwrapper.camera.samsung.so" \
        "libAIQSolution_MPI.camera.samsung.so" \
        "libLocalTM_pcc.camera.samsung.so"; do
        ADD_TO_WORK_DIR "SM-S901B/EUX" "system" "system/lib64/${_NIGHT}" 0 0 644 "u:object_r:system_lib_file:s0" || return 1
    done
    for _NIGHT in "libSwIsp_core.camera.samsung.so" "libSwIsp_wrapper_v1.camera.samsung.so"; do
        ADD_TO_WORK_DIR "p3sxxx" "system" "system/lib64/${_NIGHT}" 0 0 644 "u:object_r:system_lib_file:s0" || return 1
    done
    if [ -d "$WORK_DIR/vendor/saiv/swisp_1.0" ]; then
        DELETE_FROM_WORK_DIR "vendor" "saiv/swisp_1.0" || return 1
    fi
    SET_METADATA "vendor" "saiv/swisp_1.0" 0 2000 755 "u:object_r:vendor_file:s0" || return 1
    SET_METADATA "vendor" "saiv/swisp_1.0/db" 0 2000 755 "u:object_r:vendor_file:s0" || return 1
    for _NIGHT in \
        "denoise_model_832x1072x4_0818.pb" \
        "denoise_model_e734_832x1072x4_PRECONV.pb" \
        "denoise_model_e765_832x1072x4_PRECONV.pb"; do
        ADD_TO_WORK_DIR "p3sxxx" "vendor" "saiv/swisp_1.0/db/${_NIGHT}" 0 0 644 "u:object_r:vendor_file:s0" || return 1
    done
    for _NIGHT in \
        "libAIQSolution_MPI.camera.samsung.so" \
        "libSwIsp_wrapper_v1.camera.samsung.so" \
        "libMultiFrameProcessing30.camera.samsung.so" \
        "libLocalTM_pcc.camera.samsung.so"; do
        if ! grep -qxF "$_NIGHT" "$WORK_DIR/system/system/etc/public.libraries-camera.samsung.txt"; then
            echo "$_NIGHT" >> "$WORK_DIR/system/system/etc/public.libraries-camera.samsung.txt" || return 1
        fi
    done
    unset _NIGHT
    LOG_STEP_OUT

    # The One UI 9 camera has no mfhdr/llhdr.mpi nodes, sff.sh declares the ArcSoft v1 ones instead.
    LOG_STEP_IN "- Adding S21 Ultra (p3qxxx) HDR libraries for the ArcSoft v1 nodes"
    for _HDR in "libhigh_dynamic_range.arcsoft.so" "liblow_light_hdr.arcsoft.so"; do
        ADD_TO_WORK_DIR "p3qxxx" "system" "system/lib64/${_HDR}" 0 0 644 "u:object_r:system_lib_file:s0" || return 1
        if ! grep -qxF "$_HDR" "$WORK_DIR/system/system/etc/public.libraries-arcsoft.txt"; then
            echo "$_HDR" >> "$WORK_DIR/system/system/etc/public.libraries-arcsoft.txt" || return 1
        fi
    done
    unset _HDR
    LOG_STEP_OUT

    # food.samsung.v1 is declared, but the donor ships neither the detector nor the enhancer.
    LOG_STEP_IN "- Adding HWC1 (SM-G973F) food mode libraries"
    for _FOOD in "libFood.camera.samsung.so" "libFoodDetector.camera.samsung.so"; do
        ADD_TO_WORK_DIR "$TARGET_FIRMWARE" "system" "system/lib64/${_FOOD}" 0 0 644 "u:object_r:system_lib_file:s0" || return 1
        if ! grep -qxF "$_FOOD" "$WORK_DIR/system/system/etc/public.libraries-camera.samsung.txt"; then
            echo "$_FOOD" >> "$WORK_DIR/system/system/etc/public.libraries-camera.samsung.txt" || return 1
        fi
    done
    unset _FOOD
    LOG_STEP_OUT

    LOG_STEP_IN "- Adding Polarr SDK blobs for shot suggestions"
    (cd "$MODPATH/polarr/system" && sha256sum --quiet --strict -c ../SHA256SUMS) || {
        ABORT "stock_blobs: Polarr SDK blobs failed SHA256SUMS verification"
        return 1
    }
    ADD_TO_WORK_DIR "$MODPATH/polarr" "system" "system/etc/public.libraries-polarr.txt" 0 0 644 "u:object_r:system_file:s0" || return 1
    for _POLARR in "libBestComposition.polarr.so" "libFeature.polarr.so" "libTracking.polarr.so"; do
        ADD_TO_WORK_DIR "$MODPATH/polarr" "system" "system/lib64/${_POLARR}" 0 0 644 "u:object_r:system_lib_file:s0" || return 1
    done
    unset _POLARR
    LOG_STEP_OUT

    # GZD7 task profiles require sf and foreground-boost groups absent in HWC1.
    # Use HWC1 foreground/top-app CPU masks; root cpuset cpus is not writable.
    LOG_STEP_IN "- Restoring GZD7-expected 'sf'/'foreground-boost' cpuset groups in HWC1 (SM-G973F) vendor init (missing from stock S10, referenced by GZD7's task_profiles.json/surfaceflinger.rc)"
    _CPUSET_RC="$WORK_DIR/vendor/etc/init/init.exynos9820.rc"
    if [ ! -f "$_CPUSET_RC" ]; then
        LOGE "File not found: ${_CPUSET_RC//$WORK_DIR/}"
        return 1
    fi
    _CPUSET_BLOCK="$(
        {
            echo ""
            echo "# GZD7 compatibility cpusets (sf / foreground-boost) -- see target/beyond1lte/README.md"
            echo "on init"
            echo "    mkdir /dev/cpuset/sf"
            echo "    copy /dev/cpuset/cpus /dev/cpuset/sf/cpus"
            echo "    copy /dev/cpuset/mems /dev/cpuset/sf/mems"
            echo "    chown system system /dev/cpuset/sf/tasks"
            echo "    chown system system /dev/cpuset/sf/cgroup.procs"
            echo "    chown system system /dev/cpuset/sf/cpus"
            echo "    chmod 0664 /dev/cpuset/sf/cpus"
            echo "    write /dev/cpuset/sf/cpus 0-2,4-7"
            echo ""
            echo "    mkdir /dev/cpuset/foreground-boost"
            echo "    copy /dev/cpuset/cpus /dev/cpuset/foreground-boost/cpus"
            echo "    copy /dev/cpuset/mems /dev/cpuset/foreground-boost/mems"
            echo "    chown system system /dev/cpuset/foreground-boost"
            echo "    chown system system /dev/cpuset/foreground-boost/tasks"
            echo "    chown system system /dev/cpuset/foreground-boost/cgroup.procs"
            echo "    chown system system /dev/cpuset/foreground-boost/cpus"
            echo "    chmod 0664 /dev/cpuset/foreground-boost/tasks"
            echo "    chmod 0664 /dev/cpuset/foreground-boost/cgroup.procs"
            echo "    chmod 0664 /dev/cpuset/foreground-boost/cpus"
            echo "    write /dev/cpuset/foreground-boost/cpus 0-7"
        }
    )"
    if grep -qE '^[[:space:]]*mkdir /dev/cpuset/(sf|foreground-boost)([[:space:]]|$)' "$_CPUSET_RC"; then
        # A previous/partial patch must not silently suppress either group.
        while IFS= read -r _CPUSET_LINE; do
            [[ "$_CPUSET_LINE" == "    "* ]] || continue
            if ! grep -qxF "$_CPUSET_LINE" "$_CPUSET_RC"; then
                LOGE "Incomplete compatibility cpuset configuration: $_CPUSET_LINE"
                return 1
            fi
        done <<< "$_CPUSET_BLOCK"
    else
        printf '%s\n' "$_CPUSET_BLOCK" >> "$_CPUSET_RC"
    fi
    unset _CPUSET_RC _CPUSET_BLOCK _CPUSET_LINE
    LOG_STEP_OUT

    # Software A2DP default. The beyond1lte user_defaults module also restores
    # this after /data properties load, overriding a saved incompatible value.
    # Only SBC playback is validated; AAC/LDAC remain unverified.
    SET_PROP "system" "persist.bluetooth.a2dp_offload.disabled" "true"
fi

LOG_STEP_IN "- Adding stock NFC Case features"
ADD_TO_WORK_DIR "$TARGET_FIRMWARE" "system" "system/etc/permissions/com.sec.feature.cover.sview.xml" 0 0 644 "u:object_r:system_file:s0"
ADD_TO_WORK_DIR "$TARGET_FIRMWARE" "system" "system/etc/permissions/com.sec.feature.cover.xml" 0 0 644 "u:object_r:system_file:s0"
ADD_TO_WORK_DIR "$TARGET_FIRMWARE" "system" "system/etc/permissions/com.sec.feature.nfc_authentication_cover.xml" 0 0 644 "u:object_r:system_file:s0"
ADD_TO_WORK_DIR "$TARGET_FIRMWARE" "system" "system/etc/permissions/com.sec.feature.cover.clearcover.xml" 0 0 644 "u:object_r:system_file:s0"

if [[ "$TARGET_CODENAME" != "beyondx" ]]; then
    ADD_TO_WORK_DIR "$TARGET_FIRMWARE" "system" "system/etc/permissions/com.sec.feature.cover.flip.xml" 0 0 644 "u:object_r:system_file:s0"
    ADD_TO_WORK_DIR "$TARGET_FIRMWARE" "system" "system/etc/permissions/com.sec.feature.cover.ledbackcover.xml" 0 0 644 "u:object_r:system_file:s0"
    ADD_TO_WORK_DIR "$TARGET_FIRMWARE" "system" "system/etc/permissions/com.sec.feature.cover.nfcledcover.xml" 0 0 644 "u:object_r:system_file:s0"
fi

ADD_TO_WORK_DIR "$TARGET_FIRMWARE" "system" "system/priv-app/LedBackCoverAppBeyond/LedBackCoverAppBeyond.apk" 0 0 644 "u:object_r:system_file:s0"
ADD_TO_WORK_DIR "$TARGET_FIRMWARE" "system" "system/etc/permissions/privapp-permissions-com.samsung.android.app.ledbackcover.xml" 0 0 644 "u:object_r:system_file:s0"
LOG_STEP_OUT

LOG_STEP_IN "- Adding 32-bit WFD blobs (r9sxxx)"
ADD_TO_WORK_DIR "r9sxxx" "system" "system/bin/insthk" 0 2000 755 "u:object_r:insthk_exec:s0" || return 1
ADD_TO_WORK_DIR "r9sxxx" "system" "system/bin/remotedisplay" 0 2000 755 "u:object_r:remotedisplay_exec:s0" || return 1
for _WFD32 in \
    "android.hardware.graphics.extension.composer3-V1-ndk.so" \
    "libhdcp_client_aidl.so" \
    "libhdcp2.so" \
    "libremotedisplay_wfd.so" \
    "libremotedisplayservice.so" \
    "librepeater.so" \
    "libsecuibc.so" \
    "libstagefright_hdcp.so" \
    "libtsmux.so" \
    "vendor.samsung.hardware.security.hdcp.wifidisplay-V2-ndk.so" \
    "vendor.samsung_slsi.hardware.ExynosHWCServiceTW@1.0.so" \
    "vendor.samsung_slsi.hardware.graphics.extension.composer3-V4-ndk.so" \
    "wfd_log.so"; do
    ADD_TO_WORK_DIR "r9sxxx" "system" "system/lib/$_WFD32" 0 0 644 "u:object_r:system_lib_file:s0" || return 1
done
for _WFD64 in \
    "android.hardware.graphics.extension.composer3-V1-ndk.so" \
    "libhdcp_client_aidl.so" \
    "libhdcp2.so" \
    "libremotedisplay_wfd.so" \
    "libremotedisplayservice.so" \
    "librepeater.so" \
    "libsecuibc.so" \
    "libstagefright_hdcp.so" \
    "libtsmux.so" \
    "vendor.samsung.hardware.security.hdcp.wifidisplay-V2-ndk.so" \
    "wfd_log.so"; do
    if [ -f "$WORK_DIR/system/system/lib64/$_WFD64" ]; then
        DELETE_FROM_WORK_DIR "system" "system/lib64/$_WFD64" || return 1
    fi
done
unset _WFD32 _WFD64
LOG_STEP_OUT

LOG_STEP_IN "- Adding stock cutout assets"
DECODE_APK "system_ext" "priv-app/SystemUI/SystemUI.apk"
cp -a "$MODPATH/assets/"* "$APKTOOL_DIR/system_ext/priv-app/SystemUI/SystemUI.apk/assets/"
LOG_STEP_OUT
