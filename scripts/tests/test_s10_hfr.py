# SPDX-License-Identifier: GPL-3.0-or-later
from pathlib import Path
import os
import subprocess
import tempfile
import unittest
ROOT=Path(__file__).resolve().parents[2]

class HfrTests(unittest.TestCase):
    def block(self, start_marker, end_marker):
        text=(ROOT/'unica/patches/product_feature/customize.sh').read_text()
        start=text.index(start_marker)
        return text[start:text.index(end_marker,start)]

    def test_sdk37_refresh_rate_config_ns_contract(self):
        block=self.block('# Apply before SEC_PRODUCT_FEATURE_LCD_CONFIG_HFR_* to avoid conflicts',
                         '# SEC_PRODUCT_FEATURE_LCD_CONFIG_HFR_DEFAULT_REFRESH_RATE')
        self.assertIn('"CONFIG_HFR_NS" "${TARGET_LCD_CONFIG_HFR_SUPPORTED_REFRESH_RATE_NS//none/}"', block)
        self.assertIn('RefreshRateConfig.smali" "replaceall"', block)
        patch=(ROOT/'unica/patches/product_feature/hfr/framework.jar/0001-Allow-custom-refresh-rate-thresholds.patch').read_text()
        self.assertIn('HFR_SUPPORTED_REFRESH_RATE_NS: CONFIG_HFR_NS', patch)
        self.assertIn('const-string v3, "CONFIG_HFR_NS"', patch)
        with tempfile.TemporaryDirectory() as temp:
            fixture=Path(temp)/'RefreshRateConfig.smali'
            template=('const-string v1, "4"\n'
                      'const-string v2, "1,60,120"\n'
                      'const-string v3, "CONFIG_HFR_NS"\n'
                      'const-string v0, "HFR_SUPPORTED_REFRESH_RATE_NS: CONFIG_HFR_NS"\n'
                      'const-string v0, "SEAMLESS_BRT: CONFIG_SEAMLESS_BRT"\n'
                      'const-string p1, "SEAMLESS_LUX: CONFIG_SEAMLESS_LUX"\n')
            script='''set -e
SOURCE_PLATFORM_SDK_VERSION=37
TARGET_CODENAME=beyond1lte
SOURCE_LCD_CONFIG_SEAMLESS_BRT=416
SOURCE_LCD_CONFIG_SEAMLESS_LUX=500
TARGET_LCD_CONFIG_SEAMLESS_BRT=none
TARGET_LCD_CONFIG_SEAMLESS_LUX=none
SOURCE_LCD_CONFIG_HFR_SUPPORTED_REFRESH_RATE_NS=60
TARGET_LCD_CONFIG_HFR_SUPPORTED_REFRESH_RATE_NS="$TARGET_NS"
MODPATH=/fixture
APPLY_PATCH() { printf '%s\\n' "$*" >> "$LOG"; }
SMALI_PATCH() {
    if [ "$4" = replaceall ]; then
        python3 -B - "$FIXTURE" "$5" "$6" <<'P'
from pathlib import Path
import sys
p=Path(sys.argv[1]);s=p.read_text()
assert sys.argv[2] in s
p.write_text(s.replace(sys.argv[2], sys.argv[3]))
P
    else
        return 12
    fi
}
'''+block
            for target_ns, expected_ns in (('none', ''), ('60', '60')):
                fixture.write_text(template)
                log=Path(temp)/'log';log.write_text('')
                result=subprocess.run(['bash','-c',script],
                    env=dict(os.environ,FIXTURE=str(fixture),TARGET_NS=target_ns,LOG=str(log)),
                    capture_output=True,text=True)
                self.assertEqual(result.returncode,0,result.stderr)
                data=fixture.read_text()
                self.assertNotIn('CONFIG_HFR_NS',data)
                self.assertNotIn('CONFIG_SEAMLESS_BRT',data)
                self.assertNotIn('CONFIG_SEAMLESS_LUX',data)
                self.assertIn('const-string v2, "1,60,120"',data)
                self.assertIn(f'const-string v3, "{expected_ns}"',data)
                self.assertIn(f'HFR_SUPPORTED_REFRESH_RATE_NS: {expected_ns}"',data)
                self.assertIn('0001-Allow-custom-refresh-rate-thresholds.patch',log.read_text())

    def test_sdk37_ns_floating_feature_contract(self):
        block=self.block('# SEC_PRODUCT_FEATURE_LCD_CONFIG_HFR_SUPPORTED_REFRESH_RATE_NS',
                         '# SEC_PRODUCT_FEATURE_LCD_SUPPORT_MDNIE_HW')
        self.assertIn('SET_FLOATING_FEATURE_CONFIG "SEC_FLOATING_FEATURE_LCD_CONFIG_HFR_SUPPORTED_REFRESH_RATE_NS" --delete', block)
        sdk37_start = block.index('if [ "$SOURCE_PLATFORM_SDK_VERSION" = "37" ]; then')
        sdk37_end = block.index('\nelse\n    if [[ "$SOURCE_LCD_CONFIG_HFR_SUPPORTED_REFRESH_RATE_NS"', sdk37_start)
        sdk37_branch = block[sdk37_start:sdk37_end]
        self.assertNotIn('LOG_MISSING_PATCHES', sdk37_branch)
        with tempfile.TemporaryDirectory() as temp:
            log=Path(temp)/'log'
            script='''set -e
SOURCE_PLATFORM_SDK_VERSION=37
TARGET_CODENAME=beyond1lte
SOURCE_LCD_CONFIG_HFR_SUPPORTED_REFRESH_RATE_NS=60
TARGET_LCD_CONFIG_HFR_SUPPORTED_REFRESH_RATE_NS="$TARGET_NS"
SET_FLOATING_FEATURE_CONFIG() { printf '%s\\n' "$*" >> "$LOG"; }
LOG_MISSING_PATCHES() { printf 'missing:%s\\n' "$*" >> "$LOG"; return 1; }
'''+block
            for target_ns, expected in (('none', 'SEC_FLOATING_FEATURE_LCD_CONFIG_HFR_SUPPORTED_REFRESH_RATE_NS --delete'),
                                        ('120', 'SEC_FLOATING_FEATURE_LCD_CONFIG_HFR_SUPPORTED_REFRESH_RATE_NS 120')):
                log.write_text('')
                result=subprocess.run(['bash','-c',script],
                    env=dict(os.environ,TARGET_NS=target_ns,LOG=str(log)),
                    capture_output=True,text=True)
                self.assertEqual(result.returncode,0,result.stderr)
                lines=log.read_text().splitlines()
                self.assertEqual(lines,[expected])

if __name__=='__main__':unittest.main()
