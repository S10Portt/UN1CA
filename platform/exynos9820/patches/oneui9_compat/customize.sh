# SPDX-License-Identifier: GPL-3.0-or-later
# shellcheck disable=SC2034
SKIPUNZIP=1

if [ "$SOURCE_PLATFORM_SDK_VERSION" -lt 37 ]; then
    return 0
fi

LOG_STEP_IN "- Patching Mali-G76 libui.so and swcodec mapper@2.0/3.0 fallback"
python3 -B - "$WORK_DIR/system/system" <<'PY' || return 1
import hashlib
from pathlib import Path
import shutil
import subprocess
import sys
import tempfile
import zipfile

sys_dir = Path(sys.argv[1])

def patch_libui(data: bytes, expected_sha: str, sites: list[tuple[str, str, str]], label: str) -> bytes:
    parsed = [(name, bytes.fromhex(old), bytes.fromhex(new)) for name, old, new in sites]
    if all(data.count(new) == 1 and data.count(old) == 0 for _, old, new in parsed):
        print(f"{label}: already patched")
        return data
    actual = hashlib.sha256(data).hexdigest()
    if actual != expected_sha:
        raise SystemExit(f"{label}: unexpected SHA-256 {actual} (expected {expected_sha})")
    out = data
    for name, old, new in parsed:
        if out.count(old) != 1:
            raise SystemExit(f"{label}: pattern mismatch at {name}")
        out = out.replace(old, new, 1)
    print(f"{label}: patched {len(parsed)} mapper fallback sites")
    return out

# 1. System 64-bit libui.so
ui64 = sys_dir / "lib64/libui.so"
ui64_sites = [
    ("constructor", "1f8c0071ac03005400028052", "1f8c00711f2003d500028052"),
    ("inlined_graphic_buffer", "1f8c0071ac05005400028052", "1f8c00711f2003d500028052"),
    ("preload", "1f8c00716c000054f0a1ff97", "1f8c00711f2003d5f0a1ff97"),
]
ui64.write_bytes(patch_libui(
    ui64.read_bytes(),
    "466dffbd2087a5a0c18b84717437e7204128af9343a9ec42657ba9839a309d0f",
    ui64_sites,
    "system/lib64/libui.so",
))

# 2. Mainline swcodec APEX libui.so overlay (keeps signed APEX archive intact)
swcodec_candidates = [
    sys_dir / "apex/com.google.android.media.swcodec_compressed.apex",
    sys_dir / "apex/com.android.media.swcodec.capex",
]
swcodec_apex = next((p for p in swcodec_candidates if p.is_file()), None)
if swcodec_apex is None:
    raise SystemExit("Missing swcodec APEX archive in system/apex")

with tempfile.TemporaryDirectory(prefix="s10-swcodec-") as td:
    td_path = Path(td)
    with zipfile.ZipFile(swcodec_apex) as z1:
        if "original_apex" in z1.namelist():
            orig = td_path / "original.apex"
            with z1.open("original_apex") as src, orig.open("wb") as dst:
                shutil.copyfileobj(src, dst, 4 * 1024 * 1024)
            apex_zip = orig
        else:
            apex_zip = swcodec_apex
    payload = td_path / "apex_payload.img"
    with zipfile.ZipFile(apex_zip) as z2, z2.open("apex_payload.img") as src, payload.open("wb") as dst:
        shutil.copyfileobj(src, dst, 4 * 1024 * 1024)
    debugfs_bin = shutil.which("debugfs") or next(
        (p for p in ("/usr/sbin/debugfs", "/sbin/debugfs") if Path(p).is_file()), "debugfs"
    )
    raw_sw_ui = subprocess.check_output([debugfs_bin, "-R", "cat /lib64/libui.so", str(payload)])

sw_profiles = {
    "239ac5067f9b2df8e1aa59a156ab2253b168423a36550f515e3b66583461f80c": [
        ("constructor", "1f8c0071ac03005400028052", "1f8c00711f2003d500028052"),
        ("inlined_graphic_buffer", "1f8c0071ac05005400028052", "1f8c00711f2003d500028052"),
        ("preload", "1f8c00716c000054929aff97", "1f8c00711f2003d5929aff97"),
    ],
    "1ba2b7348b2235e0cbd604fc6dc4ad587682150585ffe1601b426c9538c94b71": [
        ("constructor", "1f8c0071ac03005400028052", "1f8c00711f2003d500028052"),
        ("inlined_graphic_buffer", "1f8c0071ac05005400028052", "1f8c00711f2003d500028052"),
        ("preload", "1f8c00716c000054149cff97", "1f8c00711f2003d5149cff97"),
    ],
}
sw_sha = hashlib.sha256(raw_sw_ui).hexdigest()
if sw_sha not in sw_profiles:
    raise SystemExit(f"Unsupported swcodec libui.so SHA-256: {sw_sha}")

patched_sw_ui = patch_libui(raw_sw_ui, sw_sha, sw_profiles[sw_sha], "swcodec/lib64/libui.so")
out_dir = sys_dir / "lib64/s10-swcodec"
out_dir.mkdir(parents=True, exist_ok=True)
out_lib = out_dir / "libui.so"
out_lib.write_bytes(patched_sw_ui)
out_lib.chmod(0o644)

init_rc = sys_dir / "etc/init/hw/init.rc"
rc_text = init_rc.read_text(encoding="utf-8")
marker = "    wait_for_prop keystore.module_hash.sent true\n    perform_apex_config\n"
binding = (
    "    # Bind patched mapper fallback over signed swcodec APEX libui.so.\n"
    "    mount none /system/lib64/s10-swcodec/libui.so "
    "/apex/com.android.media.swcodec/lib64/libui.so bind\n"
)
if "/system/lib64/s10-swcodec/libui.so" not in rc_text:
    if rc_text.count(marker) != 1:
        raise SystemExit("Unexpected init.rc perform_apex_config marker")
    init_rc.write_text(rc_text.replace(marker, marker + binding, 1), encoding="utf-8")
PY
SET_METADATA "system" "system/lib64/s10-swcodec" 0 0 755 "u:object_r:system_lib_file:s0" || return 1
SET_METADATA "system" "system/lib64/s10-swcodec/libui.so" 0 0 644 "u:object_r:system_lib_file:s0" || return 1

# init may only mount over directories. Without this rule the bind mount above is denied
# and every software video decoder still aborts on the unpatched libui.so of the APEX.
if $TARGET_OS_BUILD_SYSTEM_EXT_PARTITION; then
    SWCODEC_SEPOLICY="$WORK_DIR/system_ext/etc/selinux/system_ext_sepolicy.cil"
else
    SWCODEC_SEPOLICY="$WORK_DIR/system/system/system_ext/etc/selinux/system_ext_sepolicy.cil"
fi
if ! grep -q '^;; S10 swcodec libui bind mount' "$SWCODEC_SEPOLICY"; then
    LOG "- Allowing init to mount the patched libui.so over the swcodec APEX"
    cat >> "$SWCODEC_SEPOLICY" << 'CIL_EOF' || return 1
;; S10 swcodec libui bind mount: init mounts a file over the one in the APEX.
(allow init system_lib_file (file (mounton)))
CIL_EOF
fi
unset SWCODEC_SEPOLICY

# Surface::disconnect() of Android 17 resets the generation number of the Surface, its buffer queue keeps
# the old one. ACodec (OMX) can then not attach its buffers and MediaCodec.setOutputSurface() fails as soon
# as a playing video moves to another surface. Keep the number: [str wzr, [x19, #0x388]] -> [nop]
LOG "- Keeping the Surface generation number in /system/system/lib64/libgui.so"
python3 -B - "$WORK_DIR/system/system/lib64/libgui.so" <<'PY' || return 1
from pathlib import Path
import sys

path = Path(sys.argv[1])
data = path.read_bytes()
old = bytes.fromhex("7fa212397f8a03b968320e39")
new = bytes.fromhex("7fa212391f2003d568320e39")
if (data.count(old), data.count(new)) == (1, 0):
    path.write_bytes(data.replace(old, new, 1))
elif (data.count(old), data.count(new)) != (0, 1):
    raise SystemExit("libgui.so: unexpected Surface::disconnect() code")
PY
SET_PROP "system" "debug.renderengine.backend" "skiaglthreaded"
SET_PROP "system" "debug.hwui.renderer" "skiagl"
SET_PROP "system" "service.sf.prime_shader_cache" "0"
SET_PROP "system" "debug.codec2.stop_hal_before_surface" "1"
SET_PROP "system" "ro.config.isolated_compilation_enabled" "false"
# Exynos 9820 uses Keymaster 4.0 (no IRemotelyProvisionedComponent / RKPD).
SET_PROP "product" "remote_provisioning.tee.rkp_only" "0"
LOG_STEP_OUT

LOG_STEP_IN "- Configuring /metadata cache bind, ueventd, MediaProvider, and SurfaceFlinger cpuset"
python3 -B - "$WORK_DIR/system/system" "$WORK_DIR/vendor" <<'PY' || return 1
import json
from pathlib import Path
import sys

sys_dir = Path(sys.argv[1])
ven_dir = Path(sys.argv[2])

# 1. /metadata -> /cache/oneui9-metadata early-init bind mount & file_contexts aliases
aconfig_rc = sys_dir / "etc/init/aconfigd.rc"
rc_text = aconfig_rc.read_text(encoding="utf-8")
if "/cache/oneui9-metadata" not in rc_text:
    if rc_text.count("on early-init\n") != 1:
        raise SystemExit("Unexpected aconfigd.rc on early-init block")
    init_block = (
        "on early-init\n"
        "    # Cache is mounted in first stage on S10.\n"
        "    mkdir /cache/oneui9-metadata 0755 root system\n"
        "    mount none /cache/oneui9-metadata /metadata bind\n"
        "    restorecon_recursive /metadata\n"
    )
    aconfig_rc.write_text(rc_text.replace("on early-init\n", init_block, 1), encoding="utf-8")

plat_fc = sys_dir / "etc/selinux/plat_file_contexts"
fc_text = plat_fc.read_text(encoding="utf-8")
if "/cache/oneui9-metadata" not in fc_text:
    aliases = [
        line.replace("/metadata", "/cache/oneui9-metadata", 1)
        for line in fc_text.splitlines()
        if line.startswith("/metadata")
    ]
    if not aliases or not any("aconfig_storage_metadata_file" in l for l in aliases):
        raise SystemExit("Expected /metadata aconfig_storage_metadata_file contexts")
    plat_fc.write_text(
        fc_text.rstrip("\n") + "\n\n# S10 metadata backing aliases.\n" + "\n".join(aliases) + "\n",
        encoding="utf-8",
    )

# 2. Import legacy /vendor/ueventd.rc (/dev/tzdev TEEGRIS permissions)
ueventd = sys_dir / "etc/ueventd.rc"
uev_text = ueventd.read_text(encoding="utf-8")
marker = "import /vendor/etc/ueventd.rc\n"
if "import /vendor/ueventd.rc" not in uev_text and (ven_dir / "ueventd.rc").is_file():
    if uev_text.count(marker) != 1:
        raise SystemExit("Unexpected system/etc/ueventd.rc import marker")
    ueventd.write_text(uev_text.replace(marker, marker + "import /vendor/ueventd.rc\n", 1), encoding="utf-8")

# 3. Mainline MediaProvider seapp context fix
seapp = sys_dir / "etc/selinux/plat_seapp_contexts"
seapp_text = seapp.read_text(encoding="utf-8")
for pkg in ("com.android.providers.media.module", "com.android.providers.media.module:*"):
    old = (
        f"user=_app seinfo=media isPrivApp=true name={pkg} "
        "domain=mediaprovider_app type=privapp_data_file levelFrom=all\n"
    )
    if old in seapp_text:
        seapp_text = seapp_text.replace(old, old.replace(" seinfo=media", ""), 1)
seapp.write_text(seapp_text, encoding="utf-8")

# 4. SurfaceFlinger GPIS /dev/cpuset/sf creation
sf_rc = sys_dir / "etc/init/surfaceflinger.rc"
sf_text = sf_rc.read_text(encoding="utf-8")
if "/dev/cpuset/sf" not in sf_text:
    sf_block = (
        "\non init\n"
        "    mkdir /dev/cpuset/sf 0755 system system\n"
        "    copy /dev/cpuset/cpus /dev/cpuset/sf/cpus\n"
        "    copy /dev/cpuset/mems /dev/cpuset/sf/mems\n"
        "    chown system system /dev/cpuset/sf/cpus\n"
        "    chmod 0664 /dev/cpuset/sf/cpus\n"
        "    chown system system /dev/cpuset/sf/tasks\n"
        "    chmod 0664 /dev/cpuset/sf/tasks\n"
        "    chown system system /dev/cpuset/sf/cgroup.procs\n"
        "    chmod 0664 /dev/cpuset/sf/cgroup.procs\n"
    )
    sf_rc.write_text(sf_text.rstrip("\n") + "\n" + sf_block, encoding="utf-8")

# 5. Mark unsupported cgroup controllers optional on Linux 4.14
sys_cgroups = sys_dir / "etc/cgroups.json"
if sys_cgroups.is_file():
    available = {"cpuset", "cpu", "cpuacct", "blkio", "memory", "schedtune"}
    cg_data = json.loads(sys_cgroups.read_text(encoding="utf-8"))
    for entry in cg_data.get("Cgroups", []):
        if entry.get("Controller") not in available:
            entry["Optional"] = True
    for entry in cg_data.get("Cgroups2", {}).get("Controllers", []):
        if entry.get("Controller") not in available:
            entry["Optional"] = True
    sys_cgroups.write_text(json.dumps(cg_data, indent=2) + "\n", encoding="utf-8")

# 6. Vendor SchedTune cgroups, task_profiles, and init RC for Linux 4.14
cpu_groups = {
    "HighEnergySaving": ("background", "background"),
    "NormalPerformance": ("system", ""),
    "ServicePerformance": ("system-background", "background"),
    "HighPerformance": ("foreground", "foreground"),
    "HighPerformanceWI": ("foreground_window", "foreground"),
    "SystemServicePerformance": ("foreground", "foreground"),
    "MaxPerformance": ("top-app", "top-app"),
    "RealtimePerformance": ("rt", "top-app"),
}
sys_profiles = json.loads((sys_dir / "etc/task_profiles.json").read_text(encoding="utf-8"))
overrides = []
for name, (cpu, stune) in cpu_groups.items():
    matches = [p for p in sys_profiles.get("Profiles", []) if p.get("Name") == name]
    if len(matches) == 1:
        prof = {
            "Name": name,
            "Actions": list(matches[0]["Actions"]) + [
                {"Name": "JoinCgroup", "Params": {"Controller": "schedtune", "Path": stune}}
            ],
        }
        overrides.append(prof)

(ven_dir / "etc/cgroups.json").write_text(
    json.dumps({"Cgroups": [{"Controller": "schedtune", "Path": "/dev/stune", "Mode": "0755", "UID": "system", "GID": "system"}]}, indent=2) + "\n",
    encoding="utf-8",
)
(ven_dir / "etc/task_profiles.json").write_text(
    json.dumps({"Profiles": overrides}, indent=2) + "\n",
    encoding="utf-8",
)
stune_rc = """# Restore legacy HWC1 SchedTune groups before framework services start.
on init
    mkdir /dev/stune/foreground 0755 system system
    mkdir /dev/stune/background 0755 system system
    mkdir /dev/stune/top-app 0755 system system
    chown system system /dev/stune/tasks
    chown system system /dev/stune/cgroup.procs
    chown system system /dev/stune/foreground/tasks
    chown system system /dev/stune/foreground/cgroup.procs
    chown system system /dev/stune/background/tasks
    chown system system /dev/stune/background/cgroup.procs
    chown system system /dev/stune/top-app/tasks
    chown system system /dev/stune/top-app/cgroup.procs
    write /dev/stune/foreground/schedtune.util_est_en 1
    write /dev/stune/foreground/schedtune.ontime_en 1
    write /dev/stune/top-app/schedtune.boost 5
    write /dev/stune/top-app/schedtune.prefer_idle 1
    write /dev/stune/top-app/schedtune.prefer_perf 0
    write /dev/stune/top-app/schedtune.util_est_en 1
    write /dev/stune/top-app/schedtune.ontime_en 1
"""
(ven_dir / "etc/init/00-s10-schedtune.rc").write_text(stune_rc, encoding="utf-8")
PY
SET_PROP "system" "external_storage.sdcardfs.enabled" "false"
SET_METADATA "vendor" "etc/cgroups.json" 0 0 644 "u:object_r:vendor_configs_file:s0" || return 1
SET_METADATA "vendor" "etc/task_profiles.json" 0 0 644 "u:object_r:vendor_configs_file:s0" || return 1
SET_METADATA "vendor" "etc/init/00-s10-schedtune.rc" 0 0 644 "u:object_r:vendor_configs_file:s0" || return 1

if [ -e "$WORK_DIR/system/system/bin/lpm" ] && [ -e "$WORK_DIR/system/system/bin/charger" ]; then
    LOG "- Removing conflicting AOSP /system/bin/charger (keeping Samsung lpm)"
    DELETE_FROM_WORK_DIR "system" "system/bin/charger"
fi
LOG_STEP_OUT

LOG_STEP_IN "- Patching services.jar (tokenless CE unlock & DisplayQuality non-blocking checkService)"
DECODE_APK "system" "system/framework/services.jar"
python3 -B - "$APKTOOL_DIR/system/framework/services.jar" <<'PY' || return 1
from pathlib import Path
import re
import sys

svc_dir = Path(sys.argv[1])

# 1. Tokenless CE storage unlock for SDK 37 vold (pass legacy-HAT "!" sentinel, keep p3 CE secret)
ce_matches = list(svc_dir.glob("smali*/com/android/server/StorageManagerService$StorageManagerInternalImpl.smali"))
if len(ce_matches) != 1:
    raise SystemExit(f"Expected 1 StorageManagerInternalImpl.smali, found {len(ce_matches)}")
ce_path = ce_matches[0]
ce_text = ce_path.read_text(encoding="utf-8")
call = "    invoke-interface {v0, p1, p2, p3, v1}, Landroid/os/IVold;->unlockCeStorage(ILjava/lang/String;[BZ)V"
replacement = '    const-string p2, "!"\n\n' + call
method = re.search(r"^\.method public final unlockCeStorage\(I\[B\[B\)V\n.*?^\.end method$", ce_text, re.M | re.S)
if not method or call not in method.group(0) or ce_text.count(call) != 1:
    raise SystemExit("Unexpected StorageManagerInternalImpl.unlockCeStorage smali")
if replacement not in method.group(0):
    ce_path.write_text(ce_text.replace(call, replacement, 1), encoding="utf-8")
    print("Patched StorageManagerInternalImpl.unlockCeStorage with tokenless '!' sentinel")

# 2. Non-blocking DisplayQuality AIDL service check (prevents 66s watchdog stall)
dq_matches = list(svc_dir.glob("smali*/com/samsung/android/displayquality/SemDisplayQualityAidlClient.smali"))
for dq_path in dq_matches:
    dq_text = dq_path.read_text(encoding="utf-8")
    old = "Landroid/os/ServiceManager;->waitForService(Ljava/lang/String;)Landroid/os/IBinder;"
    new = "Landroid/os/ServiceManager;->checkService(Ljava/lang/String;)Landroid/os/IBinder;"
    if old in dq_text:
        dq_path.write_text(dq_text.replace(old, new), encoding="utf-8")
        print(f"Patched {dq_path.relative_to(svc_dir)}: waitForService -> checkService")
    else:
        print(f"Skipping {dq_path.relative_to(svc_dir)}: dummy client without waitForService")

# 3. Resync wallpaper tokens on aborted boot transition (prevents black lock wallpaper until first unlock)
wm = "Lcom/android/server/wm/"
helper = wm + "SecWallpaperAbort;"
tr_matches = list(svc_dir.glob("smali*/com/android/server/wm/Transition.smali"))
if len(tr_matches) != 1:
    raise SystemExit(f"Expected 1 Transition.smali, found {len(tr_matches)}")
tr_path = tr_matches[0]
tr_text = tr_path.read_text(encoding="utf-8")
tr_m = re.search(
    r"^\.method public final onTransactionReady\(Landroid/view/SurfaceControl\$Transaction;I\)V\n.*?^\.end method\n",
    tr_text,
    re.M | re.S,
)
if not tr_m:
    raise SystemExit("Missing Transition.onTransactionReady")
tr_body = tr_m.group(0)
this_m = re.match(r".*\n    \.locals \d+\n\n    move-object/from16 (v\d+), p0\n", tr_body)
if not this_m or int(this_m.group(1)[1:]) >= 16:
    raise SystemExit("Unexpected Transition.onTransactionReady this register")
this_reg = this_m.group(1)
clean_call = f"    invoke-virtual {{{this_reg}}}, {wm}Transition;->cleanUpInternal()V\n"
if tr_body.count(clean_call) != 1 or '"AbortTransition_SyncId<"' not in tr_body[:tr_body.index(clean_call)]:
    raise SystemExit("Unexpected Transition.onTransactionReady abort branch")
hook_call = f"    invoke-static {{{this_reg}}}, {helper}->onAborted({wm}Transition;)V\n\n"
if hook_call + clean_call not in tr_body:
    tr_text = tr_text[:tr_m.start()] + tr_body.replace(clean_call, hook_call + clean_call, 1) + tr_text[tr_m.end():]
    tr_path.write_text(tr_text, encoding="utf-8")
    print("Patched Transition.onTransactionReady abort branch -> SecWallpaperAbort.onAborted()")
helper_path = tr_path.parent / "SecWallpaperAbort.smali"
helper_path.write_text(f"""\
.class public final {helper}
.super Ljava/lang/Object;
.source "SecWallpaperAbort.java"


.method private constructor <init>()V
    .locals 0

    invoke-direct {{p0}}, Ljava/lang/Object;-><init>()V

    return-void
.end method

.method public static onAborted({wm}Transition;)V
    .locals 9

    :try_start_0
    iget-object v0, p0, {wm}Transition;->mParticipants:Landroid/util/ArraySet;

    iget-object v1, p0, {wm}Transition;->mWmService:{wm}WindowManagerService;

    iget-object v1, v1, {wm}WindowManagerService;->mAnimator:{wm}WindowAnimator;

    iget-object v2, p0, {wm}Transition;->mController:{wm}TransitionController;

    invoke-virtual {{v0}}, Landroid/util/ArraySet;->size()I

    move-result v3

    add-int/lit8 v3, v3, -0x1

    :goto_0
    if-ltz v3, :cond_done

    invoke-virtual {{v0, v3}}, Landroid/util/ArraySet;->valueAt(I)Ljava/lang/Object;

    move-result-object v4

    check-cast v4, {wm}WindowContainer;

    invoke-virtual {{v4}}, {wm}WindowContainer;->asWallpaperToken(){wm}WallpaperWindowToken;

    move-result-object v4

    if-eqz v4, :cond_next

    invoke-static {{p0, v2, v4}}, {helper}->heldElsewhere({wm}Transition;{wm}TransitionController;{wm}WindowContainer;)Z

    move-result v5

    if-nez v5, :cond_next

    invoke-virtual {{v4}}, {wm}WindowContainer;->isVisibleRequested()Z

    move-result v5

    iget-boolean v6, v4, {wm}WindowToken;->mClientVisible:Z

    if-nez v5, :cond_queue

    if-eqz v6, :cond_queue

    const/4 v7, 0x0

    invoke-virtual {{v4, v7}}, {wm}WallpaperWindowToken;->commitVisibility(Z)V

    :cond_queue
    invoke-virtual {{v1, v4}}, {wm}WindowAnimator;->addSurfaceVisibilityUpdate({wm}WindowContainer;)V

    :cond_next
    add-int/lit8 v3, v3, -0x1

    goto :goto_0

    :cond_done
    :try_end_0
    .catch Ljava/lang/Throwable; {{:try_start_0 .. :try_end_0}} :catch_0

    return-void

    :catch_0
    move-exception v0

    const-string v1, "SecWallpaperAbort"

    const-string v2, "resync failed"

    invoke-static {{v1, v2, v0}}, Landroid/util/Slog;->w(Ljava/lang/String;Ljava/lang/String;Ljava/lang/Throwable;)I

    return-void
.end method

.method private static heldElsewhere({wm}Transition;{wm}TransitionController;{wm}WindowContainer;)Z
    .locals 4

    invoke-virtual {{p1, p2}}, {wm}TransitionController;->inPlayingTransition({wm}WindowContainer;)Z

    move-result v0

    if-nez v0, :cond_yes

    iget-object v0, p1, {wm}TransitionController;->mCollectingTransition:{wm}Transition;

    if-eqz v0, :cond_waiting

    if-eq v0, p0, :cond_waiting

    invoke-virtual {{v0, p2}}, {wm}Transition;->isInTransition({wm}WindowContainer;)Z

    move-result v0

    if-nez v0, :cond_yes

    :cond_waiting
    iget-object v0, p1, {wm}TransitionController;->mWaitingTransitions:Ljava/util/ArrayList;

    if-eqz v0, :cond_no

    invoke-virtual {{v0}}, Ljava/util/ArrayList;->size()I

    move-result v1

    const/4 v2, 0x0

    :goto_0
    if-ge v2, v1, :cond_no

    invoke-virtual {{v0, v2}}, Ljava/util/ArrayList;->get(I)Ljava/lang/Object;

    move-result-object v3

    check-cast v3, {wm}Transition;

    if-eq v3, p0, :cond_skip

    invoke-virtual {{v3, p2}}, {wm}Transition;->isInTransition({wm}WindowContainer;)Z

    move-result v3

    if-nez v3, :cond_yes

    :cond_skip
    add-int/lit8 v2, v2, 0x1

    goto :goto_0

    :cond_no
    const/4 v0, 0x0

    return v0

    :cond_yes
    const/4 v0, 0x1

    return v0
.end method
""", encoding="utf-8")
PY

LOG "- Redirecting UDFPS sysfs symlink to /sys/devices/virtual/fingerprint/fingerprint/position"
DECODE_APK "system_ext" "priv-app/SystemUI/SystemUI.apk" || return 1
for _FP_DIR in \
    "$APKTOOL_DIR/system/framework/services.jar" \
    "$APKTOOL_DIR/system_ext/priv-app/SystemUI/SystemUI.apk"; do
    while IFS= read -r _FP_SMALI; do
        [ -n "$_FP_SMALI" ] || continue
        sed -i 's|/sys/class/fingerprint/fingerprint/position|/sys/devices/virtual/fingerprint/fingerprint/position|g' "$_FP_SMALI"
    done < <(grep -rl -F "/sys/class/fingerprint/fingerprint/position" "$_FP_DIR"/smali* 2>/dev/null || true)
done
unset _FP_DIR _FP_SMALI

LOG "- Preventing ScreenCaptureHelper double-crop and fixing MobileData QS ToggleClick (SystemUI.apk)"
python3 -B - "$APKTOOL_DIR/system_ext/priv-app/SystemUI/SystemUI.apk" <<'PY' || return 1
from pathlib import Path
import re
import sys

ui_dir = Path(sys.argv[1])
matches = list(ui_dir.glob("smali*/com/android/systemui/screenshot/sep/ScreenCaptureHelper.smali"))
if len(matches) != 1:
    raise SystemExit(f"Expected 1 ScreenCaptureHelper.smali, found {len(matches)}")
sc_path = matches[0]
sc_text = sc_path.read_text(encoding="utf-8")
owner = "Lcom/android/systemui/screenshot/sep/ScreenCaptureHelper;"
m = re.search(r"^\.method public final getExcludeSystemUIRect\(\)V\n.*?^\.end method$", sc_text, re.M | re.S)
if not m:
    raise SystemExit("Missing ScreenCaptureHelper.getExcludeSystemUIRect()V")
new_lines = []
changed = 0
already = 0
for line in m.group(0).splitlines():
    if "iget " in line and f"{owner}->screenWidth:I" in line:
        new_lines.append(line.replace("->screenWidth:I", "->displayWidth:I"))
        changed += 1
    elif "iget " in line and f"{owner}->screenHeight:I" in line:
        new_lines.append(line.replace("->screenHeight:I", "->displayHeight:I"))
        changed += 1
    else:
        if "iget " in line and (f"{owner}->displayWidth:I" in line or f"{owner}->displayHeight:I" in line):
            already += 1
        new_lines.append(line)
if changed == 6 and already == 0:
    sc_path.write_text(sc_text[:m.start()] + "\n".join(new_lines) + sc_text[m.end():], encoding="utf-8")
    print("Patched ScreenCaptureHelper.getExcludeSystemUIRect() to read displayWidth/displayHeight")
elif not (changed == 0 and already == 6):
    raise SystemExit(f"Unexpected ScreenCaptureHelper field reads: changed={changed}, already={already}")
PY

if [ -f "$MODPATH/SystemUI.apk/0001-Fix-mobile-data-QS-tile-toggle-click.patch" ]; then
    if LC_ALL=C git -C "$SRC_DIR" apply --check --directory="$APKTOOL_DIR/system_ext/priv-app/SystemUI/SystemUI.apk" --unsafe-paths \
            "$MODPATH/SystemUI.apk/0001-Fix-mobile-data-QS-tile-toggle-click.patch" 2>/dev/null; then
        APPLY_PATCH "system_ext" "priv-app/SystemUI/SystemUI.apk" \
            "$MODPATH/SystemUI.apk/0001-Fix-mobile-data-QS-tile-toggle-click.patch" || return 1
    else
        LOGW "0001-Fix-mobile-data-QS-tile-toggle-click.patch does not fit this donor, skipping"
    fi
fi
LOG_STEP_OUT

if [ -f "$MODPATH/services.jar/0001-Recover-from-RemoteDisplay-listen-failure.patch" ]; then
    LOG_STEP_IN "- Guarding WifiDisplayController against RemoteDisplay.listen failures (services.jar)"
    DECODE_APK "system" "system/framework/services.jar" || return 1
    if LC_ALL=C git -C "$SRC_DIR" apply --check --directory="$APKTOOL_DIR/system/framework/services.jar" --unsafe-paths \
            "$MODPATH/services.jar/0001-Recover-from-RemoteDisplay-listen-failure.patch" 2>/dev/null; then
        APPLY_PATCH "system" "system/framework/services.jar" \
            "$MODPATH/services.jar/0001-Recover-from-RemoteDisplay-listen-failure.patch" || return 1
    else
        LOGW "0001-Recover-from-RemoteDisplay-listen-failure.patch does not fit this donor, skipping"
    fi
    LOG_STEP_OUT
fi

if [ -f "$MODPATH/framework.jar/0001-Do-not-advertise-detached-Surface-support.patch" ]; then
    LOG_STEP_IN "- Disabling unsupported detached-surface feature on legacy OMX (framework.jar)"
    DECODE_APK "system" "system/framework/framework.jar" || return 1
    if LC_ALL=C git apply --check --directory="$APKTOOL_DIR/system/framework/framework.jar" --unsafe-paths \
            "$MODPATH/framework.jar/0001-Do-not-advertise-detached-Surface-support.patch" 2>/dev/null; then
        APPLY_PATCH "system" "system/framework/framework.jar" \
            "$MODPATH/framework.jar/0001-Do-not-advertise-detached-Surface-support.patch" || return 1
    else
        LOGW "0001-Do-not-advertise-detached-Surface-support.patch does not fit this donor, skipping"
    fi
    LOG_STEP_OUT
fi
