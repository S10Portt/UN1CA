# SPDX-License-Identifier: GPL-3.0-or-later
"""Contract tests for the camera, codec, VaultKeeper and boot profile fixes of the S10 One UI 9 port."""
import hashlib
import os
from pathlib import Path
import re
import subprocess
import tempfile
import unittest

ROOT = Path(__file__).resolve().parents[2]
PATCHES = ROOT / "platform/exynos9820/patches"
COMPAT = PATCHES / "oneui9_compat/customize.sh"
VENDOR = PATCHES / "vendor/customize.sh"
STOCK_BLOBS = PATCHES / "stock_blobs/customize.sh"


def sha256(data: bytes) -> str:
    return hashlib.sha256(data).hexdigest()


def python_block(script: Path, target: str) -> str:
    """Returns the embedded python program that customize.sh runs on the given file."""
    text = script.read_text(encoding="utf-8")
    match = re.search(re.escape(f'{target}" <<\'PY\' || return 1\n') + r"(.*?)^PY$", text, re.M | re.S)
    if not match:
        raise AssertionError(f"{script}: no python block for {target}")
    return match.group(1)


def run_python(program: str, *args) -> subprocess.CompletedProcess:
    return subprocess.run(["python3", "-B", "-", *map(str, args)], input=program, capture_output=True, text=True)


def exports(library: Path) -> set:
    out = subprocess.check_output(["readelf", "--dyn-syms", "-W", str(library)], text=True)
    rows = (line.split() for line in out.splitlines())
    return {row[7].split("@")[0] for row in rows if len(row) >= 8 and row[4] == "GLOBAL" and row[6] != "UND"}


def needed(library: Path) -> set:
    out = subprocess.check_output(["readelf", "-d", str(library)], text=True)
    return set(re.findall(r"\(NEEDED\).*\[(.+?)\]", out))


class CodecTests(unittest.TestCase):
    def test_init_may_mount_the_swcodec_library_once(self):
        text = COMPAT.read_text(encoding="utf-8")
        self.assertIn("mount none /system/lib64/s10-swcodec/libui.so ", text)
        block = re.search(r"^if \$TARGET_OS_BUILD_SYSTEM_EXT_PARTITION; then\n    SWCODEC_SEPOLICY=.*?"
                          r"^unset SWCODEC_SEPOLICY$", text, re.M | re.S).group()
        for separate, policy in (("true", "system_ext/etc/selinux"), ("false", "system/system/system_ext/etc/selinux")):
            with self.subTest(separate=separate), tempfile.TemporaryDirectory() as temp:
                cil = Path(temp) / policy / "system_ext_sepolicy.cil"
                cil.parent.mkdir(parents=True)
                cil.write_text("(type base)\n")
                shell = f"LOG() {{ :; }}\napply() {{\n{block}\n}}\napply && apply\n"
                env = dict(os.environ, WORK_DIR=temp, TARGET_OS_BUILD_SYSTEM_EXT_PARTITION=separate)
                subprocess.run(["bash", "-c", shell], env=env, check=True)
                self.assertEqual(cil.read_text().count("(allow init system_lib_file (file (mounton)))"), 1)
                self.assertTrue(cil.read_text().startswith("(type base)\n"))

    def test_surface_generation_patch_is_exact_and_idempotent(self):
        program = python_block(COMPAT, "$WORK_DIR/system/system/lib64/libgui.so")
        old, new = bytes.fromhex("7fa212397f8a03b968320e39"), bytes.fromhex("7fa212391f2003d568320e39")
        with tempfile.TemporaryDirectory() as temp:
            lib = Path(temp) / "libgui.so"
            lib.write_bytes(b"head" + old + b"tail")
            for _ in range(2):
                result = run_python(program, lib)
                self.assertEqual(result.returncode, 0, result.stderr)
                self.assertEqual(lib.read_bytes(), b"head" + new + b"tail")
            for bad in (b"nothing", old + old, old + new):
                lib.write_bytes(bad)
                self.assertNotEqual(run_python(program, lib).returncode, 0)
                self.assertEqual(lib.read_bytes(), bad)


class CameraTests(unittest.TestCase):
    def test_snaplite_close_checks_the_session(self):
        program = python_block(VENDOR, "$WORK_DIR/vendor/lib64/libsnaplite_native.so")
        asset = PATCHES / "vendor/vendor/lib64/libsnaplite_native.so"
        with tempfile.TemporaryDirectory() as temp:
            lib = Path(temp) / asset.name
            lib.write_bytes(asset.read_bytes())
            for _ in range(2):
                result = run_python(program, lib)
                self.assertEqual(result.returncode, 0, result.stderr)
                self.assertEqual(sha256(lib.read_bytes()),
                                 "b058cfc1521dc789a35383db12630fbe01413704fa45441c129315fe9d9a947f")
            lib.write_bytes(asset.read_bytes()[:-1] + b"\x01")
            self.assertNotEqual(run_python(program, lib).returncode, 0)

    def test_night_mode_uses_the_aidl_snap_client(self):
        text = STOCK_BLOBS.read_text(encoding="utf-8")
        donor = re.search(r"for _NIGHT in(.*?)done", text, re.S).group(1)
        for lib in ("libMultiFrameProcessing30.snapwrapper", "libAIQSolution_MPI", "libLocalTM_pcc"):
            self.assertIn(f"{lib}.camera.samsung.so", donor)
        self.assertIn('ADD_TO_WORK_DIR "SM-S901B/EUX"', donor)
        # The stock wrapper links to libsnap_hidl, which is not part of the image
        stock = re.search(r"for _CAM64 in(.*?)done", text, re.S).group(1)
        self.assertNotIn("snapwrapper", stock)

        prebuilt = ROOT / "prebuilts/samsung/p3sxxx"
        self.assertIn("libsnap_aidl.snap.samsung.so",
                      needed(prebuilt / "system/lib64/libSwIsp_core.camera.samsung.so"))
        core = (prebuilt / "system/lib64/libSwIsp_core.camera.samsung.so").read_bytes()
        models = set(re.findall(rb"/vendor/saiv/swisp_1\.0/db/([\w.]+\.pb)", core))
        shipped = {p.name.encode() for p in (prebuilt / "vendor/saiv/swisp_1.0/db").iterdir()}
        self.assertEqual(models, shipped)
        for model in shipped:
            self.assertIn(model.decode(), text)

    def test_hdr_nodes_have_matching_libraries(self):
        sff = (ROOT / "target/beyond1lte/sff.sh").read_text(encoding="utf-8")
        nodes = re.search(r"^SEC_FLOATING_FEATURE_CAMERA_CONFIG_VENDOR_LIB_INFO=(.*)$", sff, re.M).group(1).split(",")
        self.assertIn("mfhdr.arcsoft.v1", nodes)
        self.assertIn("llhdr.arcsoft.v1", nodes)
        self.assertFalse([node for node in nodes if re.match(r"(mf|ll)hdr\.mpi\.", node)])
        # Everything the v1 wrappers in libnode-jni.so look up with dlsym()
        libs = ROOT / "prebuilts/samsung/p3qxxx/system/lib64"
        hdr = {f"ARC_HDR_{n}" for n in ("GetVersion", "Init", "Uninit", "PreProcess", "Process", "GetDefaultParam")}
        llhdr = {f"ARC_LLHDR_{n}" for n in ("GetVersion", "Init", "Uninit", "GetDefaultParam", "SetDRCGain",
                                            "SetISPGain", "SetEVValue", "SetImgOri", "Process")}
        self.assertLessEqual(hdr, exports(libs / "libhigh_dynamic_range.arcsoft.so"))
        self.assertLessEqual(llhdr, exports(libs / "liblow_light_hdr.arcsoft.so"))

    def test_app_loaded_libraries_are_public(self):
        text = STOCK_BLOBS.read_text(encoding="utf-8")
        for variable, listing in (("_HDR", "arcsoft"), ("_FOOD", "camera.samsung"), ("_NIGHT", "camera.samsung")):
            self.assertIn(f'echo "${variable}" >> "$WORK_DIR/system/system/etc/public.libraries-{listing}.txt"', text)


class SmaliModuleTests(unittest.TestCase):
    def test_patches_target_the_module_apk(self):
        for module, target in (
            ("camera_hyperlapse", "system/priv-app/SamsungCamera/SamsungCamera.apk"),
            ("home_blur", "system/priv-app/TouchWizHome_2017/TouchWizHome_2017.apk"),
            ("shade_blur", "system_ext/priv-app/SystemUI/SystemUI.apk"),
        ):
            with self.subTest(module=module):
                patches = list((PATCHES / module / "smali" / target).glob("*.patch"))
                self.assertEqual(len(patches), 1)
                subject = [l for l in patches[0].read_text().splitlines() if l.startswith("Subject: [PATCH] ")]
                self.assertEqual(len(subject), 1)
                # Without customize.sh there is nothing else the module could do
                self.assertFalse((PATCHES / module / "customize.sh").exists())

    def test_boot_receiver_is_the_only_nfc_change(self):
        text = (PATCHES / "nfc_boot/customize.sh").read_text(encoding="utf-8")
        self.assertEqual(text.count("SMALI_PATCH"), 1)
        self.assertIn('"system/priv-app/SKMSAgent/SKMSAgent.apk"', text)
        self.assertIn("eSEStateCheckReceiver.smali\" \"null\"", text)


class VaultKeeperTests(unittest.TestCase):
    def test_hidl_libraries(self):
        module = PATCHES / "vaultkeeper_hidl"
        libs = module / "system/lib64"
        sums = dict(reversed(line.split()) for line in (module / "SHA256SUMS").read_text().splitlines())
        self.assertEqual(set(sums), {p.name for p in libs.iterdir()})
        for name, digest in sums.items():
            self.assertEqual(sha256((libs / name).read_bytes()), digest, name)

        # customize.sh renames the manager with a same-size replacement of its single occurrence
        text = (module / "customize.sh").read_text(encoding="utf-8")
        old, new = re.search(r'"([0-9a-f]+)" "([0-9a-f]+)"', text).groups()
        self.assertEqual(bytes.fromhex(old), b"libvkmanager.so"[:len(old) // 2])
        self.assertEqual(bytes.fromhex(new), b"libvkmanhidl.so"[:len(new) // 2])
        self.assertEqual(len(old), len(new))
        for name in ("libvkjni.so", "libvkmanhidl.so"):
            self.assertEqual((libs / name).read_bytes().count(bytes.fromhex(old)), 1, name)
        # scs still needs the AIDL library of the donor
        self.assertNotRegex(text, r'DELETE_FROM_WORK_DIR.*libvkmanager|lib64/libvkmanager\.so" 0')


class BootProfileTests(unittest.TestCase):
    SCRIPT = ROOT / "scripts/internal/create_boot_profile.sh"

    def test_build_order(self):
        text = (ROOT / "scripts/make_rom.sh").read_text(encoding="utf-8")
        steps = [text.index(step) for step in (
            'create_boot_profile.sh" fetch || exit 1',
            'create_work_dir.sh" || exit 1',
            "\n    BUILD_APKS\n",
            'create_boot_profile.sh" || exit 1',
            'finalize_s10.sh" || exit 1',
        )]
        self.assertEqual(steps, sorted(steps))

    def fetch(self, temp: Path, payload: str):
        stub = temp / "bin"
        stub.mkdir(exist_ok=True)
        curl = stub / "curl"
        curl.write_text('#!/bin/bash\nwhile [ "$1" != "-o" ]; do shift; done\nprintf %s "$PAYLOAD" > "$2"\n'
                        'echo called >> "$CALLS"\n')
        curl.chmod(0o755)
        env = dict(os.environ, SRC_DIR=str(ROOT), TOOLS_DIR=str(temp / "tools"), WORK_DIR=str(temp / "work"),
                   FW_DIR=str(temp / "fw"), APKTOOL_DIR=str(temp / "apktool"), SOURCE_FIRMWARE="SM-S942N/KOO",
                   TARGET_CODENAME="beyond1lte", PAYLOAD=payload, CALLS=str(temp / "calls"),
                   PATH=f"{stub}:{os.environ['PATH']}")
        return subprocess.run(["bash", str(self.SCRIPT), "fetch"], env=env, capture_output=True, text=True)

    def test_unverified_profman_is_not_installed(self):
        with tempfile.TemporaryDirectory() as temp:
            temp = Path(temp)
            result = self.fetch(temp, "bm90IHByb2ZtYW4=")
            self.assertNotEqual(result.returncode, 0)
            self.assertIn("checksum", result.stdout + result.stderr)
            self.assertFalse((temp / "tools/bin/profman").exists())
            # A damaged cached copy is not trusted either
            (temp / "tools/bin").mkdir(parents=True)
            (temp / "tools/bin/profman").write_bytes(b"damaged")
            (temp / "tools/bin/profman").chmod(0o755)
            self.assertNotEqual(self.fetch(temp, "").returncode, 0)
            self.assertEqual((temp / "calls").read_text().count("called"), 2)


if __name__ == "__main__":
    unittest.main()
