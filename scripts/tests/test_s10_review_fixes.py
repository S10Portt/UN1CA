# SPDX-License-Identifier: GPL-3.0-or-later
from pathlib import Path
import re
import unittest
import xml.etree.ElementTree as ET

ROOT = Path(__file__).resolve().parents[2]


def hunk_count_errors(text):
    lines = text.splitlines()
    errors = []
    i = 0
    while i < len(lines):
        match = re.match(r'^@@ -(\d+)(?:,(\d+))? \+(\d+)(?:,(\d+))? @@', lines[i])
        if not match:
            i += 1
            continue
        old_expected = int(match.group(2)) if match.group(2) is not None else 1
        new_expected = int(match.group(4)) if match.group(4) is not None else 1
        old_count = new_count = 0
        j = i + 1
        while j < len(lines):
            line = lines[j]
            if line.startswith('@@ ') or line.startswith('diff --git '):
                break
            if line.startswith('+'):
                new_count += 1
            elif line.startswith('-'):
                old_count += 1
            elif line.startswith(' ') or line == '':
                old_count += 1
                new_count += 1
            elif line.startswith('\\ No newline'):
                pass
            else:
                break
            j += 1
        if (old_count, new_count) != (old_expected, new_expected):
            errors.append((i + 1, old_expected, old_count, new_expected, new_count))
        i = j
    return errors


class HmaMasterSwitchTest(unittest.TestCase):
    def test_recreate_lists_honor_master_switch_and_boot_phase(self):
        patch = (ROOT / 'unica/mods/hma/smali/system/framework/services.jar'
                 / '0001-Introduce-HideAppListUtils.patch').read_text()
        self.assertEqual(hunk_count_errors(patch), [])
        added = ''.join(
            line[1:] + '\n' for line in patch.splitlines()
            if line.startswith('+') and not line.startswith('+++')
        )
        for method in ('recreateApplicationList', 'recreatePackageList'):
            start = added.index(f'.method public {method}(')
            end = added.index('.end method', start) + len('.end method')
            block = added[start:end]
            self.assertIn('.locals 2', block)
            self.assertIn('ComputerEngine;->isBootCompleted()Z', block)
            self.assertIn('if-eqz v0, :unica_hma_list_unfiltered', block)
            self.assertIn('if-eqz p2, :unica_hma_list_unfiltered', block)
            self.assertIn('const-string v1, "unica_hma"', block)
            self.assertIn('Settings$System;->getInt', block)
            self.assertIn('if-ne v0, p4, :unica_hma_list_unfiltered', block)
            self.assertIn(':unica_hma_list_unfiltered\n    return-object p3', block)


class KoreanResourceTest(unittest.TestCase):
    def resources(self, path):
        root = ET.parse(path).getroot()
        return {item.get('name'): item.text for item in root.findall('string')}

    def test_settings_keyword_and_internal_key(self):
        base = self.resources(ROOT / 'unica/mods/settings/SecSettings.apk/res/values/strings.xml')
        ko = self.resources(ROOT / 'unica/mods/settings/SecSettings.apk/res/values-ko/strings.xml')
        self.assertEqual(set(base) - set(ko), {'menu_key_unica_top_settings'})
        self.assertEqual(ko['keywords_unica_settings'], 'UN1CA 설정')
        self.assertEqual(base['menu_key_unica_top_settings'], 'top_level_unica')
        self.assertEqual(ko['unica_settings_title'], 'UN1CA 설정')

    def test_setupwizard_and_safety_center_are_complete(self):
        for root in (ROOT / 'unica/mods/setupwizard/SecSetupWizard_Global.apk/res',
                     ROOT / 'unica/mods/settings/safety_center/src/res'):
            base = self.resources(root / 'values/strings.xml')
            ko = self.resources(root / 'values-ko/strings.xml')
            self.assertEqual(set(base), set(ko))
            if 'app_name' in base:
                self.assertEqual(base['app_name'], 'UN1CA Safety Center')
                self.assertEqual(ko['app_name'], 'UN1CA 안전 센터')


if __name__ == '__main__':
    unittest.main()
