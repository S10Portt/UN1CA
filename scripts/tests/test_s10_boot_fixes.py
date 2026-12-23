# SPDX-License-Identifier: GPL-3.0-or-later
"""Host contracts for S10 boot display, vendor aconfig and power sound fixes."""
import importlib.util
import os
from pathlib import Path
import shutil
import subprocess
import tempfile
import unittest

ROOT = Path(__file__).resolve().parents[2]


def prop_assignments(path):
    return [
        line.strip()
        for line in path.read_text().splitlines()
        if line.strip() and not line.lstrip().startswith('#')
    ]


class DisplayBootTests(unittest.TestCase):
    def test_props_replace_legacy_vendor_density_and_pin_system_size(self):
        module = ROOT / 'target/beyond1lte/patches/display_boot'
        self.assertTrue((module / 'module.prop').read_text().startswith('id=display_boot\n'))
        self.assertEqual(
            prop_assignments(module / 'system.prop'),
            ['ro.config.size_override=1440,3040'],
        )
        self.assertEqual(
            prop_assignments(module / 'vendor.prop'),
            ['ro.sf.lcd_density=560'],
        )

        with tempfile.TemporaryDirectory() as tmp:
            root = Path(tmp)
            work = root / 'work'
            (work / 'system/system').mkdir(parents=True)
            (work / 'vendor').mkdir()
            (work / 'system/system/build.prop').write_text('ro.build.version.sdk=37\n')
            (work / 'vendor/build.prop').write_text(
                'ro.sf.lcd_density=420\n'
                'ro.sf.init.lcd_density=560\n'
            )
            modules = root / 'modules'
            shutil.copytree(module, modules / 'display_boot')
            env = dict(
                os.environ,
                SRC_DIR=str(ROOT),
                WORK_DIR=str(work),
                TARGET_CODENAME='beyond1lte',
                TARGET_OS_SINGLE_SYSTEM_IMAGE='essi',
                TARGET_OS_BUILD_SYSTEM_EXT_PARTITION='false',
            )
            for _ in range(2):
                result = subprocess.run(
                    ['bash', str(ROOT / 'scripts/internal/apply_modules.sh'), str(modules)],
                    env=env,
                    capture_output=True,
                    text=True,
                )
                self.assertEqual(result.returncode, 0, result.stderr + result.stdout)

            vendor = (work / 'vendor/build.prop').read_text().splitlines()
            system = (work / 'system/system/build.prop').read_text().splitlines()
            self.assertEqual(vendor.count('ro.sf.lcd_density=560'), 1)
            self.assertNotIn('ro.sf.lcd_density=420', vendor)
            self.assertEqual(vendor.count('ro.sf.init.lcd_density=560'), 1)
            self.assertEqual(system.count('ro.config.size_override=1440,3040'), 1)
            self.assertNotIn('ro.sf.lcd_density=560', system)


class VendorAconfigTests(unittest.TestCase):
    def test_module_stages_donor_storage_with_s10_metadata(self):
        module = ROOT / 'target/beyond1lte/patches/vendor_aconfig'
        self.assertTrue((module / 'module.prop').read_text().startswith('id=vendor_aconfig\n'))

        with tempfile.TemporaryDirectory() as tmp:
            root = Path(tmp)
            firmware = root / 'fw' / 'SM-S942N_KOO'
            aconfig = firmware / 'vendor/etc/aconfig'
            aconfig.mkdir(parents=True)
            payload = {
                'flag.info': b'info',
                'flag.map': b'map',
                'flag.val': b'val',
                'package.map': b'package',
            }
            for name, data in payload.items():
                (aconfig / name).write_bytes(data)
            (firmware / 'vendor/etc/aconfig_flags.pb').write_bytes(b'')

            fs_rows = [
                'vendor/etc 0 2000 755 capabilities=0x0',
                'vendor/etc/aconfig 0 2000 755 capabilities=0x0',
                *[
                    f'vendor/etc/aconfig/{name} 0 0 644 capabilities=0x0'
                    for name in payload
                ],
                'vendor/etc/aconfig_flags.pb 0 0 644 capabilities=0x0',
            ]
            fc_rows = [
                '/vendor/etc u:object_r:vendor_configs_file:s0',
                '/vendor/etc/aconfig u:object_r:vendor_aconfig_storage_file:s0',
                r'/vendor/etc/aconfig/flag\.info u:object_r:vendor_aconfig_storage_file:s0',
                r'/vendor/etc/aconfig/flag\.map u:object_r:vendor_aconfig_storage_file:s0',
                r'/vendor/etc/aconfig/flag\.val u:object_r:vendor_aconfig_storage_file:s0',
                r'/vendor/etc/aconfig/package\.map u:object_r:vendor_aconfig_storage_file:s0',
                r'/vendor/etc/aconfig_flags\.pb u:object_r:vendor_configs_file:s0',
            ]
            (firmware / 'fs_config-vendor').write_text('\n'.join(fs_rows) + '\n')
            (firmware / 'file_context-vendor').write_text('\n'.join(fc_rows) + '\n')

            work = root / 'work'
            (work / 'vendor/etc').mkdir(parents=True)
            (work / 'configs').mkdir()
            (work / 'configs/fs_config-vendor').write_text(fs_rows[0] + '\n')
            (work / 'configs/file_context-vendor').write_text(fc_rows[0] + '\n')
            modules = root / 'modules'
            shutil.copytree(module, modules / 'vendor_aconfig')
            env = dict(
                os.environ,
                SRC_DIR=str(ROOT),
                FW_DIR=str(root / 'fw'),
                WORK_DIR=str(work),
                TARGET_CODENAME='beyond1lte',
                TARGET_OS_SINGLE_SYSTEM_IMAGE='essi',
                TARGET_OS_BUILD_SYSTEM_EXT_PARTITION='false',
                SOURCE_FIRMWARE='SM-S942N/KOO',
            )
            for _ in range(2):
                result = subprocess.run(
                    ['bash', str(ROOT / 'scripts/internal/apply_modules.sh'), str(modules)],
                    env=env,
                    capture_output=True,
                    text=True,
                )
                self.assertEqual(result.returncode, 0, result.stderr + result.stdout)

            for name, data in payload.items():
                self.assertEqual((work / 'vendor/etc/aconfig' / name).read_bytes(), data)
            self.assertEqual((work / 'vendor/etc/aconfig_flags.pb').read_bytes(), b'')
            fs_work = (work / 'configs/fs_config-vendor').read_text().splitlines()
            fc_work = (work / 'configs/file_context-vendor').read_text().splitlines()
            for row in fs_rows:
                self.assertEqual(fs_work.count(row), 1, row)
            for row in fc_rows:
                self.assertEqual(fc_work.count(row), 1, row)


class PowerSoundSepolicyTests(unittest.TestCase):
    def load_module(self):
        spec = importlib.util.spec_from_file_location(
            's10_sepolicy_31_mappings_test',
            ROOT / 'scripts/utils/s10_sepolicy_31_mappings.py',
        )
        module = importlib.util.module_from_spec(spec)
        spec.loader.exec_module(module)
        return module

    def test_power_sound_audio_find_rule_is_added_once(self):
        module = self.load_module()
        customize = (ROOT / 'unica/patches/selinux/customize.sh').read_text()
        self.assertIn('s10_sepolicy_31_mappings.py', customize)
        with tempfile.TemporaryDirectory() as tmp:
            work = Path(tmp)
            selinux = work / 'vendor/etc/selinux'
            selinux.mkdir(parents=True)
            (selinux / 'vendor_sepolicy.cil').write_text('(allow foo bar (baz))\n')
            (selinux / 'plat_pub_versioned.cil').write_text(
                '(type samsungpowersoundplay)\n'
                '(typeattribute samsungpowersoundplay_31_0)\n'
                '(type audio_service)\n'
                '(typeattribute audio_service_31_0)\n'
            )
            sys_selinux = work / 'system/system/etc/selinux'
            sys_selinux.mkdir(parents=True)
            (sys_selinux / 'plat_sepolicy.cil').write_text('(type foo)\n')

            module.apply(work)
            module.apply(work)
            rule = '(allow samsungpowersoundplay_31_0 audio_service_31_0 (service_manager (find)))'
            self.assertEqual((selinux / 'vendor_sepolicy.cil').read_text().splitlines().count(rule), 1)

    def test_power_sound_rule_skipped_without_public_types(self):
        module = self.load_module()
        with tempfile.TemporaryDirectory() as tmp:
            work = Path(tmp)
            selinux = work / 'vendor/etc/selinux'
            selinux.mkdir(parents=True)
            (selinux / 'vendor_sepolicy.cil').write_text('(allow foo bar (baz))\n')
            (selinux / 'plat_pub_versioned.cil').write_text('(type foo)\n')

            module.apply(work)
            text = (selinux / 'vendor_sepolicy.cil').read_text()
            self.assertNotIn('samsungpowersoundplay_31_0', text)

    def test_hal_audio_system_suspend_find_rule_is_added_once(self):
        module = self.load_module()
        with tempfile.TemporaryDirectory() as tmp:
            work = Path(tmp)
            selinux = work / 'vendor/etc/selinux'
            selinux.mkdir(parents=True)
            (selinux / 'vendor_sepolicy.cil').write_text(
                '(type hal_audio_default)\n'
                '(allow foo bar (baz))\n'
            )
            (selinux / 'plat_pub_versioned.cil').write_text(
                '(typeattribute system_suspend_hwservice_31_0)\n'
            )

            module.apply(work)
            module.apply(work)
            rule = (
                '(allow hal_audio_default system_suspend_hwservice_31_0 '
                '(hwservice_manager (find)))'
            )
            self.assertEqual(
                (selinux / 'vendor_sepolicy.cil').read_text().splitlines().count(rule),
                1,
            )

    def test_hal_audio_suspend_rule_skipped_without_types(self):
        module = self.load_module()
        with tempfile.TemporaryDirectory() as tmp:
            work = Path(tmp)
            selinux = work / 'vendor/etc/selinux'
            selinux.mkdir(parents=True)
            (selinux / 'vendor_sepolicy.cil').write_text('(allow foo bar (baz))\n')
            (selinux / 'plat_pub_versioned.cil').write_text(
                '(typeattribute system_suspend_hwservice_31_0)\n'
            )

            module.apply(work)
            text = (selinux / 'vendor_sepolicy.cil').read_text()
            self.assertNotIn('hal_audio_default', text)


if __name__ == '__main__':
    unittest.main()
