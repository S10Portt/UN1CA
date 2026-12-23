# SPDX-License-Identifier: GPL-3.0-or-later
# shellcheck disable=SC2034
SKIPUNZIP=1

LOG_STEP_IN "- Guarding GPU memory BPF reads on Linux 4.14 (framework.jar / services.jar)"
_SDK="$(GET_PROP "system" "ro.build.version.sdk")"
if [ "${_SDK:-0}" -lt 37 ]; then
    LOG "- Skipped: SDK ${_SDK:-0} libmeminfo does not abort on missing gpu_mem BPF map"
else
    DECODE_APK "system" "system/framework/framework.jar" || return 1
    DECODE_APK "system" "system/framework/services.jar" || return 1
    _N=0
    for _J in framework.jar services.jar; do
        _D="$APKTOOL_DIR/system/framework/$_J"
        while IFS= read -r _F; do
            perl -0777 -i -pe '
                s{invoke-static \{\}, Landroid/os/Debug;->getGpu(?:TotalUsageKb|PrivateMemoryKb)\(\)J\n\n(\s*)move-result-wide (v\d+)}
                 {const-wide/16 $2, -0x1}g;
            ' "$_F" || return 1
            if grep -q 'Landroid/os/Debug;->getGpu\(TotalUsageKb\|PrivateMemoryKb\)()J' "$_F"; then
                ABORT "Unpatched Debug.getGpu* call remains in ${_F#"$APKTOOL_DIR"/}"
                return 1
            fi
            _N=$((_N + 1))
            LOG "- ${_F#"$APKTOOL_DIR"/}"
        done < <(grep -rl 'Landroid/os/Debug;->getGpu\(TotalUsageKb\|PrivateMemoryKb\)()J' "$_D" 2>/dev/null)
    done
    LOG "- Patched $_N file(s) to return -1 instead of aborting on missing gpuMem BPF map"
fi
LOG_STEP_OUT
unset _SDK _N _J _D _F
