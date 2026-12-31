# SPDX-License-Identifier: GPL-3.0-or-later
"""Regression & contract tests for S10 One UI 9 audit, P0/P1, DRM, WFD, and camera fixes."""
import hashlib
from pathlib import Path
import re
import subprocess
import tempfile
import unittest

ROOT = Path(__file__).resolve().parents[2]


def _sha256(path: Path) -> str:
    return hashlib.sha256(path.read_bytes()).hexdigest()


def _verify_sha256sums(sums_path: Path, base_dir: Path) -> dict[str, str]:
    entries = {}
    for line in sums_path.read_text(encoding="utf-8").splitlines():
        line = line.strip()
        if not line:
            continue
        digest, rel = line.split(None, 1)
        rel = rel.lstrip("*")
        target = base_dir / rel
        if not target.is_file():
            raise AssertionError(f"Missing checksummed file: {target}")
        actual = _sha256(target)
        if actual != digest:
            raise AssertionError(f"SHA-256 mismatch for {rel}: {actual} != {digest}")
        entries[rel] = digest
    return entries


class S10AuditFixesTests(unittest.TestCase):
    def test_ce_unlock_and_displayquality_script_behavior(self):
        script = (ROOT / "platform/exynos9820/patches/oneui9_compat/customize.sh").read_text(encoding="utf-8")
        # Extract the services.jar python block.
        m = re.search(
            r'python3 -B - "\$APKTOOL_DIR/system/framework/services\.jar" <<\'PY\' \|\| return 1\n(.*?)\nPY\n',
            script,
            re.S,
        )
        self.assertIsNotNone(m)
        py_code = m.group(1)
        # Only run sections 1 & 2 against a synthetic services.jar fixture.
        head = py_code.split("# 3. Resync wallpaper tokens")[0]

        ce_fixture = (
            ".class final Lcom/android/server/StorageManagerService$StorageManagerInternalImpl;\n"
            ".method public final unlockCeStorage(I[B[B)V\n"
            "    .locals 2\n"
            '    const-string p2, "!"\n'
            "    :cond_non_empty\n"
            "    invoke-interface {v0, p1, p2, p3, v1}, Landroid/os/IVold;->unlockCeStorage(ILjava/lang/String;[BZ)V\n"
            "    return-void\n"
            ".end method\n"
        )
        dq_dummy = (
            ".class public Lcom/samsung/android/displayquality/SemDisplayQualityAidlClient;\n"
            ".method public constructor <init>()V\n    return-void\n.end method\n"
        )
        with tempfile.TemporaryDirectory() as tmp:
            svc = Path(tmp)
            ce = svc / "smali/com/android/server/StorageManagerService$StorageManagerInternalImpl.smali"
            ce.parent.mkdir(parents=True)
            ce.write_text(ce_fixture, encoding="utf-8")
            dq = svc / "smali_classes2/com/samsung/android/displayquality/SemDisplayQualityAidlClient.smali"
            dq.parent.mkdir(parents=True)
            dq.write_text(dq_dummy, encoding="utf-8")

            res = subprocess.run(["python3", "-B", "-c", head, str(svc)], capture_output=True, text=True)
            self.assertEqual(res.returncode, 0, res.stderr)
            self.assertIn("tokenless '!' sentinel", res.stdout)
            self.assertIn("dummy client without waitForService", res.stdout)
            patched = ce.read_text(encoding="utf-8")
            self.assertIn(
                '    const-string p2, "!"\n\n'
                "    invoke-interface {v0, p1, p2, p3, v1}, Landroid/os/IVold;->unlockCeStorage(ILjava/lang/String;[BZ)V",
                patched,
            )

            # Second run must be idempotent.
            res2 = subprocess.run(["python3", "-B", "-c", head, str(svc)], capture_output=True, text=True)
            self.assertEqual(res2.returncode, 0, res2.stderr)
            self.assertEqual(ce.read_text(encoding="utf-8"), patched)

    def test_32bit_stagefright_and_finalize_guard(self):
        vndk = (ROOT / "unica/patches/vndk/customize.sh").read_text(encoding="utf-8")
        for pat in (
            "002847d102205390",
            "ceec002848d1724c0620",
            "aaea002879d1264c0620",
            "204601214ff400722b46",
            "01214ff4007230462b460097",
        ):
            self.assertIn(pat, vndk)
        finalize = (ROOT / "scripts/internal/finalize_s10.sh").read_text(encoding="utf-8")
        self.assertIn("32-bit libstagefright.so still contains unpatched patterns", finalize)

    def test_donor_wfd_stack_is_kept(self):
        # A 32-bit WFD stack runs on the Android 16 compat32 libraries and can't talk to the Android 17 audioserver.
        for script in ROOT.glob("platform/exynos9820/patches/*/customize.sh"):
            text = script.read_text(encoding="utf-8")
            for name in ("bin/remotedisplay", "libremotedisplay_wfd.so", "libremotedisplayservice.so"):
                self.assertNotIn(name, text, script)

    def test_vendor_odm_arm64_abi_alignment(self):
        mod = ROOT / "target/beyond1lte/patches/product_abilist"
        vendor_prop = (mod / "vendor.prop").read_text(encoding="utf-8")
        self.assertIn("ro.zygote=zygote64", vendor_prop)
        self.assertIn("ro.vendor.product.cpu.abilist=arm64-v8a", vendor_prop)
        self.assertIn("ro.vendor.product.cpu.abilist32=\n", vendor_prop)
        self.assertIn("ro.vendor.product.cpu.abilist64=arm64-v8a", vendor_prop)
        with tempfile.TemporaryDirectory() as tmp:
            odm = Path(tmp) / "vendor/odm/etc/build.prop"
            odm.parent.mkdir(parents=True)
            odm.write_text(
                "ro.odm.product.cpu.abilist=arm64-v8a,armeabi-v7a,armeabi\n"
                "ro.odm.product.cpu.abilist32=armeabi-v7a,armeabi\n"
                "ro.odm.product.cpu.abilist64=arm64-v8a\n",
                encoding="utf-8",
            )
            res = subprocess.run(
                ["bash", "-c", 'LOG() { :; }; source "$1"', "t", str(mod / "customize.sh")],
                env={"PATH": "/usr/bin:/bin", "WORK_DIR": tmp},
                capture_output=True,
                text=True,
            )
            self.assertEqual(res.returncode, 0, res.stderr)
            updated = odm.read_text(encoding="utf-8")
            self.assertIn("ro.odm.product.cpu.abilist=arm64-v8a\n", updated)
            self.assertIn("ro.odm.product.cpu.abilist32=\n", updated)
            self.assertIn("ro.odm.product.cpu.abilist64=arm64-v8a\n", updated)

    def test_prophide_partial_property_contexts_and_pif_prop_sync_cleanup(self):
        prophide = (ROOT / "unica/mods/prophide/customize.sh").read_text(encoding="utf-8")
        block = prophide[prophide.index('PROP_CONTEXTS="$WORK_DIR'):prophide.index("unset VBIMG")]
        with tempfile.TemporaryDirectory() as tmp:
            pc = Path(tmp) / "system/system/etc/selinux/plat_property_contexts"
            pc.parent.mkdir(parents=True)
            pc.write_text("persist.sys.pif. u:object_r:unica_pif_prop:s0\n", encoding="utf-8")
            cmd = ["bash", "-c", block]
            for _ in range(2):
                res = subprocess.run(cmd, env={"PATH": "/usr/bin:/bin", "WORK_DIR": tmp}, capture_output=True, text=True)
                self.assertEqual(res.returncode, 0, res.stderr)
            lines = pc.read_text(encoding="utf-8").splitlines()
            self.assertEqual(sum(1 for l in lines if l.startswith("persist.sys.pif.")), 1)
            self.assertEqual(sum(1 for l in lines if l.startswith("persist.sys.unica.")), 1)
            self.assertEqual(sum(1 for l in lines if l.startswith("ro.appcompat_override.")), 1)

        self.assertIn("(allow zygote unica_pif_override_prop (file (getattr open read map)))", prophide)
        self.assertIn("(allow zygote unica_pif_prop (file (getattr open read map)))", prophide)
        self.assertIn("system_internal_property_type", prophide)
        self.assertIn("sys.pif.overrides", prophide)
        src = (ROOT / "unica/mods/prophide/src/pif_prop_sync.c").read_text(encoding="utf-8")
        self.assertIn("APPLIED_KEYS_FILE", src)
        self.assertIn("clear_active_overrides", src)
        self.assertIn("OVERRIDE_ACTIVE_PROP", src)
        self.assertIn("seed_default_profile", src)
        self.assertNotIn('"-d"', src)
        binary = (ROOT / "unica/mods/prophide/system/bin/pif_prop_sync").read_bytes()
        self.assertIn(b".pif_applied_keys", binary)
        self.assertIn(b"sys.pif.overrides", binary)
        self.assertIn(b"seeded default PIF profile", binary)

    def test_keybox_cache_invalidation_and_prevalidation(self):
        kpm = (ROOT / "unica/mods/keybox/src/io/mesalabs/unica/KeyProviderManager.java").read_text(encoding="utf-8")
        self.assertIn("sCachedRawXml", kpm)
        self.assertIn("invalidateCache", kpm)
        hooks = (ROOT / "unica/mods/keybox/src/io/mesalabs/unica/KeyboxImitationHooks.java").read_text(encoding="utf-8")
        self.assertNotIn("runtimeHalVersion()", hooks)
        self.assertLess(hooks.index("loadIssuer(algorithm)"), hooks.index("security.generateKey("))
        self.assertIn("hackCertificateChain", hooks)
        self.assertTrue((ROOT / "unica/mods/keybox/src/io/mesalabs/unica/KeyboxCertificateHacker.java").is_file())
        self.assertTrue(
            (ROOT / "unica/mods/keybox/smali/system/framework/framework.jar/0002-Disable-MGF-digest-param-omit.patch").is_file()
        )

    def test_p0_p1_modules_and_checksums(self):
        # RKP-only=0 & shader cache=0
        compat = (ROOT / "platform/exynos9820/patches/oneui9_compat/customize.sh").read_text(encoding="utf-8")
        self.assertIn('SET_PROP "product" "remote_provisioning.tee.rkp_only" "0"', compat)
        self.assertIn('SET_PROP "system" "service.sf.prime_shader_cache" "0"', compat)
        self.assertIn("ScreenCaptureHelper.smali", compat)
        self.assertIn("0001-Fix-mobile-data-QS-tile-toggle-click.patch", compat)
        self.assertIn("0001-Recover-from-RemoteDisplay-listen-failure.patch", compat)

        # PASS system_ext check & Face HAL 2.0 SDK 37
        legacy = (ROOT / "unica/patches/legacy/customize.sh").read_text(encoding="utf-8")
        self.assertIn("system_ext_file_contexts", legacy)
        self.assertIn("vendor.samsung.hardware.biometrics.face@2.0::ISehBiometricsFace", legacy)

        # Screenshot keys (both InputRune & KeyGestureController)
        sk = (ROOT / "platform/exynos9820/patches/screenshot_keys/customize.sh").read_text(encoding="utf-8")
        self.assertIn("PWM_KEY_COMBINATION_SCREENSHOT_SIDE_KEY", sk)
        self.assertIn("KeyGestureController.smali", sk)

        # Hotspot ACS
        hb = (ROOT / "platform/exynos9820/patches/hotspot_bridge/customize.sh").read_text(encoding="utf-8")
        self.assertIn("config_wifi_softap_acs_supported", hb)

        # Suspend HIDL bridge
        self.assertEqual(
            _sha256(ROOT / "platform/exynos9820/patches/suspend_hidl/files/system/bin/hw/unica.system.suspend-hidl"),
            "168d2792982acfafa11a44b6c4d060a01fbf18633bed1fcb6f567d72f9b78be7",
        )

        # 32-bit ICU, engmode_hidl, Polarr checksums
        icu = _verify_sha256sums(
            ROOT / "unica/patches/vndk/compat32/icu/system/SHA256SUMS",
            ROOT / "unica/patches/vndk/compat32/icu/system/lib",
        )
        self.assertEqual(set(icu), {"libandroidicu.so", "libicu.so", "libicui18n.so", "libicuuc.so"})
        eng = _verify_sha256sums(
            ROOT / "platform/exynos9820/patches/engmode_hidl/SHA256SUMS",
            ROOT / "platform/exynos9820/patches/engmode_hidl/system/lib64",
        )
        self.assertEqual(len(eng), 3)
        polarr = _verify_sha256sums(
            ROOT / "platform/exynos9820/patches/stock_blobs/polarr/SHA256SUMS",
            ROOT / "platform/exynos9820/patches/stock_blobs/polarr/system",
        )
        self.assertEqual(len(polarr), 4)

        # SystemUI single decode path + guard
        dex = (ROOT / "platform/exynos9820/patches/dex_transient_desk/customize.sh").read_text(encoding="utf-8")
        self.assertIn('DECODE_APK "system_ext" "priv-app/SystemUI/SystemUI.apk"', dex)
        self.assertNotIn('DECODE_APK "system" "system/system_ext/', dex)
        res = subprocess.run(
            [
                "bash",
                "-c",
                'source "$1"; _CHECK_NON_EMPTY_PARAM() { return 0; }; LOGE() { echo "ERR:$*"; }; '
                'DECODE_APK "system" "system/system_ext/priv-app/SystemUI/SystemUI.apk"',
                "t",
                str(ROOT / "scripts/utils/module_utils.sh"),
            ],
            capture_output=True,
            text=True,
        )
        self.assertNotEqual(res.returncode, 0)
        self.assertIn('Use the "system_ext" partition', res.stdout)

        # eSIM/LPA debloat & SAIV models & Bixby sff & DRM S26 profile
        debloat = (ROOT / "unica/debloat.sh").read_text(encoding="utf-8")
        for item in (
            "privapp-permissions-com.samsung.euicc.mep.xml",
            "privapp-permissions-google-euicc.xml",
            "system/priv-app/EuiccGoogle",
            "app/GoogleLpaOverlay",
        ):
            self.assertIn(item, debloat)
        saiv = (ROOT / "unica/patches/saiv/customize.sh").read_text(encoding="utf-8")
        self.assertIn('"imageCropper" "text_alignment"', saiv)
        bixby = (ROOT / "platform/exynos9820/patches/bixbykey/customize.sh").read_text(encoding="utf-8")
        self.assertIn("com.samsung.android.bixby.agent", bixby)
        drm = (ROOT / "platform/exynos9820/patches/drm_requires_secure_decoder/apply_drm_secure_decoder.py").read_text(encoding="utf-8")
        self.assertIn("SM-S942N_KOO_BZL5", drm)
        self.assertIn("617336", drm)

    def test_camera_feature_s10_contract(self):
        cam = (ROOT / "target/beyond1lte/camera/camera-feature.xml").read_text(encoding="utf-8")
        self.assertNotIn("SUPPORT_FRONT_DUAL_PORTRAIT", cam)
        self.assertIn('name="BACK_TELE_CAMERA_ZOOM_LEVEL" value="2.0"', cam)
        for flag in (
            "SUPPORT_BOKEH_FOCUSED_REGION",
            "SUPPORT_VIDEO_BOKEH_EFFECT",
            "SUPPORT_LIVE_FOCUS_BIG_BOKEH_EFFECT",
        ):
            self.assertIn(flag, cam)
        self.assertIn(
            'name="BACK_CAMCORDER_RESOLUTION_FEATURE_MAP_3840X2160_60FPS"',
            cam,
        )
        line_4k60 = next(
            l for l in cam.splitlines() if 'name="BACK_CAMCORDER_RESOLUTION_FEATURE_MAP_3840X2160_60FPS"' in l
        )
        self.assertIn('physical-zoom-supported="false"', line_4k60)


if __name__ == "__main__":
    unittest.main()
