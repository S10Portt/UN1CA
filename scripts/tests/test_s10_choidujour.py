# SPDX-License-Identifier: GPL-3.0-or-later
"""Contract checks for the S10 ChoiDujour OTA fixes ported from UN1CA."""
from pathlib import Path
import re
import subprocess
import tempfile
import unittest
import xml.etree.ElementTree as ET

ROOT = Path(__file__).resolve().parents[2]
MODULE = ROOT / 'unica/mods/choidujour'


class ChoiDujourTests(unittest.TestCase):
    def setUp(self):
        self.tmp = tempfile.TemporaryDirectory()
        self.addCleanup(self.tmp.cleanup)
        self.root = Path(self.tmp.name)
        (self.root / 'security').mkdir()
        for name in ('unica_ota.x509.pem', 'unica_ota.pk8'):
            (self.root / 'security' / name).write_text('dummy\n')
        policy = self.root / 'work/system/system/etc/selinux/plat_sepolicy.cil'
        policy.parent.mkdir(parents=True)
        policy.write_text('(allow uncrypt userdata_block_device (blk_file (write lock append map open)))\n')
        self.work = self.root / 'work'
        self.calls = self.root / 'calls.txt'
        self.script = self.root / 'run.sh'
        self.script.write_text('''set -u
LOG() { :; }
ABORT() { printf 'ABORT:%s\\n' "$*" >&2; return 1; }
ADD_TO_WORK_DIR() { calls+=("ADD:$1:$2:$3"); }
DECODE_APK() { calls+=("DECODE:$1:$2"); }
APPLY_PATCH() { calls+=("PATCH:$(basename "$3")"); }
SMALI_PATCH() { calls+=("SMALI:$2:$3:$4:$5"); }
EVAL() { calls+=("EVAL:$1"); }
calls=()
source "$MODPATH/customize.sh"
rc=$?
printf '%s\\n' "${calls[@]}" > "$CALLS"
exit "$rc"
''')

    def run_module(self, official='true'):
        return subprocess.run(
            ['bash', str(self.script)],
            env={
                'PATH': '/usr/bin:/bin',
                'ROM_IS_OFFICIAL': official,
                'SRC_DIR': str(self.root),
                'MODPATH': str(MODULE),
                'WORK_DIR': str(self.work),
                'APKTOOL_DIR': str(self.root / 'apktool'),
                'CALLS': str(self.calls),
            },
            capture_output=True,
            text=True,
        )

    def test_preload_metadata_and_controller_summary(self):
        xml = ET.parse(MODULE / 'system/etc/sysconfig/unica-updates.xml').getroot()
        self.assertEqual(xml.tag, 'config')
        self.assertEqual(
            [(e.tag, e.attrib) for e in xml],
            [('allowed-system-preload', {'package': 'io.mesalabs.choidujour'})],
        )
        self.assertIn(
            'system/etc/sysconfig/unica-updates.xml 0 0 644 capabilities=0x0\n',
            (MODULE / 'fs_config-system').read_text(),
        )
        self.assertIn(
            r'/system/etc/sysconfig/unica-updates\.xml u:object_r:system_file:s0' + '\n',
            (MODULE / 'file_context-system').read_text(),
        )
        controller = (
            MODULE
            / 'SecSettings.apk/smali_classes4/io/mesalabs/unica/settings/ChoiDujourPreferenceController.smali'
        ).read_text()
        summary = re.search(r'\.method public getSummary\(\).*?\.end method', controller, re.S)
        self.assertIsNotNone(summary)
        body = summary.group()
        self.assertIn('sec_download_and_install', body)
        self.assertIn('getIdentifier', body)
        self.assertNotIn('TopLevelSoftwareUpdatePreferenceController', body)

    def test_customize_applies_ota_patches_and_selinux_rule_once(self):
        result = self.run_module()
        self.assertEqual(result.returncode, 0, result.stderr)
        calls = self.calls.read_text().splitlines()
        patches = [line for line in calls if line.startswith('PATCH:')]
        self.assertEqual(patches, [
            'PATCH:0002-Use-identity-encoding-for-download-size-checks.patch',
            'PATCH:0003-Prepare-package-before-recovery-reboot.patch',
            'PATCH:0004-Handle-empty-OTA-lists.patch',
            'PATCH:0005-Register-OTA-installation-in-the-bootloader-message.patch',
            'PATCH:0001-Launch-UN1CA-Updates-from-suggestions.patch',
        ])
        self.assertIn('DECODE:system:system/priv-app/ChoiDujour/ChoiDujour.apk', calls)
        self.assertIn('DECODE:system:system/priv-app/SecSettings/SecSettings.apk', calls)
        self.assertTrue(any('zip -q -j' in line for line in calls if line.startswith('EVAL:')))
        self.assertTrue(any('settings/customize.sh" --inject' in line for line in calls if line.startswith('EVAL:')))
        policy = self.work / 'system/system/etc/selinux/plat_sepolicy.cil'
        allow = '(allow uncrypt userdata_block_device (blk_file (getattr)))'
        self.assertEqual(policy.read_text().splitlines().count(allow), 1)
        result = self.run_module()
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertEqual(policy.read_text().splitlines().count(allow), 1)

    def test_non_official_and_missing_keys_do_not_patch(self):
        result = self.run_module(official='false')
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertEqual(self.calls.read_text(), '\n')
        (self.root / 'security/unica_ota.pk8').unlink()
        result = self.run_module()
        self.assertNotEqual(result.returncode, 0)
        self.assertIn('ABORT:OTA updates require security/unica_ota.{x509.pem,pk8}', result.stderr)
        self.assertEqual(self.calls.read_text(), '\n')


if __name__ == '__main__':
    unittest.main()
