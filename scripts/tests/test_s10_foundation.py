# SPDX-License-Identifier: GPL-3.0-or-later
"""Host checks for the incomplete S10 port's configuration and fail-closed gates."""
import hashlib
import importlib.util
import os
from pathlib import Path
import re
import shutil
import struct
import subprocess
import tempfile
import unittest

ROOT = Path(__file__).resolve().parents[2]

class S10FoundationTests(unittest.TestCase):
    def config(self, root, target, output):
        env = dict(os.environ, SRC_DIR=str(root), OUT_DIR=str(output), ROM_BUILD_TIMESTAMP='1')
        return subprocess.run(['bash', str(root/'scripts/internal/gen_config_file.sh'), target],
                              env=env, capture_output=True, text=True)

    def test_measured_static_limits_and_legacy_identity(self):
        with tempfile.TemporaryDirectory() as tmp:
            result = self.config(ROOT, 'beyond1lte', tmp)
            self.assertEqual(result.returncode, 0, result.stderr)
            data = dict(re.findall(r'^(\w+)="(.*)"$', (Path(tmp)/'config.sh').read_text(), re.M))
            expected = {'SOURCE_FIRMWARE': 'SM-S942N/KOO', 'SOURCE_EXTRA_FIRMWARES': 'SM-S901B/EUX',
                        'SOURCE_PLATFORM_SDK_VERSION': '37', 'SOURCE_BOARD_API_LEVEL': '202504',
                        'TARGET_FIRMWARE': 'SM-G973F/AUT',
                        'TARGET_BOARD_API_LEVEL': 'none', 'TARGET_LEGACY_VNDK_VERSION': '31',
                        'TARGET_OS_SINGLE_SYSTEM_IMAGE': 'essi', 'SOURCE_LCD_CONFIG_HFR_MODE': '4',
                        'SOURCE_LCD_CONFIG_HFR_SUPPORTED_REFRESH_RATE_NS': 'none',
                        'TARGET_USE_DYNAMIC_PARTITIONS': 'false',
                        'TARGET_SYSTEM_PARTITION_SIZE': '7340032000',
                        'TARGET_VENDOR_PARTITION_SIZE': '1572864000',
                        'TARGET_PRODUCT_PARTITION_SIZE': '1572864000',
                        'TARGET_BOOT_PARTITION_SIZE': '57671680',
                        'TARGET_DTB_PARTITION_SIZE': '8388608', 'TARGET_DTBO_PARTITION_SIZE': '8388608'}
            for name, value in expected.items():self.assertEqual(data[name], value, name)

    def test_tampered_measurement_prevents_config_publication(self):
        with tempfile.TemporaryDirectory() as tmp:
            root=Path(tmp)/'repo';out=Path(tmp)/'out';out.mkdir()
            for path in ['scripts/internal','scripts/utils','unica/configs','platform/exynos9820']:
                shutil.copytree(ROOT/path, root/path)
            (root/'target/beyond1lte').mkdir(parents=True)
            shutil.copy(ROOT/'target/beyond1lte/config.sh',root/'target/beyond1lte/config.sh')
            shutil.copytree(ROOT/'target/beyond1lte/layouts',root/'target/beyond1lte/layouts')
            p=root/'target/beyond1lte/layouts/measurement/s10-partition-bytes.txt'
            p.write_text(p.read_text()+'\n')
            self.assertNotEqual(self.config(root,'beyond1lte',out).returncode,0)
            self.assertFalse((out/'config.sh').exists())

    def test_kernel_set_matches_pinned_hashes(self):
        root=ROOT/'target/beyond1lte/kernel'
        expected={name:digest for digest,name in (l.split() for l in (root/'SHA256SUMS').read_text().splitlines())}
        self.assertEqual(set(expected),{'boot.img','dtb.img','dtbo.img'})
        for name,digest in expected.items():self.assertEqual(hashlib.sha256((root/name).read_bytes()).hexdigest(),digest)

    def test_kernel_git_attributes_preserve_bytes(self):
        paths=['target/beyond1lte/kernel/'+n for n in ['boot.img','dtb.img','dtbo.img']]
        result=subprocess.run(['git','check-attr','text','--',*paths],cwd=ROOT,capture_output=True,text=True,check=True)
        self.assertEqual(len(result.stdout.splitlines()),3)
        self.assertTrue(all(line.endswith(': text: unset') for line in result.stdout.splitlines()))

    def test_legacy_vndk_does_not_require_board_api(self):
        script='''set -e
SOURCE_BOARD_API_LEVEL=31
TARGET_BOARD_API_LEVEL=none
TARGET_LEGACY_VNDK_VERSION=31
LOG() { :; }
ABORT() { echo "$*" >&2; exit 9; }
source "$1"
test "$TARGET_BOARD_API_LEVEL" = none
'''
        p=subprocess.run(['bash','-c',script,'test',str(ROOT/'unica/patches/vndk/customize.sh')],capture_output=True,text=True)
        self.assertEqual(p.returncode,0,p.stderr)

    def test_unknown_vndk_rejected(self):
        p=subprocess.run(['bash','-c','''SOURCE_BOARD_API_LEVEL=31
TARGET_BOARD_API_LEVEL=none
ABORT() { exit 9; }
source "$1"
''','test',str(ROOT/'unica/patches/vndk/customize.sh')],capture_output=True)
        self.assertEqual(p.returncode,9)

    def test_make_rom_stops_before_tools_or_downloads(self):
        p=subprocess.run(['bash',str(ROOT/'scripts/make_rom.sh')],env=dict(os.environ,SRC_DIR=str(ROOT),TARGET_CODENAME='beyond1lte'),capture_output=True,text=True)
        self.assertNotEqual(p.returncode,0)
        self.assertIn('S10 preflight:',p.stderr+p.stdout)

    def test_controlled_installation_is_explicit(self):
        p=ROOT/'target/beyond1lte/installer/assertions.edify'
        lines = [line.strip() for line in p.read_text().splitlines() if line.strip()]
        self.assertTrue(lines)
        self.assertTrue(all(line.startswith('#') for line in lines))

    def load_module(self, relative, name):
        spec = importlib.util.spec_from_file_location(name, ROOT / relative)
        module = importlib.util.module_from_spec(spec)
        spec.loader.exec_module(module)
        return module

    def test_s26_display_port_profile_is_read_only(self):
        module = self.load_module('scripts/utils/s10_display_port.py', 's10_display_port_test')
        image = bytearray(0x4bc260)
        image[0x4bc250:0x4bc258] = bytes.fromhex('1f05007101020054')
        image = bytes(image)
        module.S26_SHA256 = hashlib.sha256(image).hexdigest()
        with tempfile.TemporaryDirectory() as tmp:
            path = Path(tmp) / 'surfaceflinger'
            path.write_bytes(image)
            path.chmod(0o751)
            mtime = path.stat().st_mtime_ns
            module.apply(path)
            self.assertEqual(path.read_bytes(), image)
            self.assertEqual(path.stat().st_mode & 0o777, 0o751)
            self.assertEqual(path.stat().st_mtime_ns, mtime)
        corrupt = bytearray(image)
        corrupt[0x4bc250] ^= 1
        corrupt = bytes(corrupt)
        module.S26_SHA256 = hashlib.sha256(corrupt).hexdigest()
        with self.assertRaisesRegex(ValueError, 'S26 SurfaceFlinger'):
            module.patched(corrupt)

    def test_s26_stagefright_profile_and_legacy_dedup(self):
        module = self.load_module('unica/patches/camera/s10_stagefright.py', 's10_stagefright_test')
        size = 0xf4000
        image = bytearray(size)
        image[:6] = b'\x7fELF\x02\x01'
        struct.pack_into('<H', image, 18, 183)
        struct.pack_into('<Q', image, 32, 64)
        struct.pack_into('<H', image, 54, 56)
        struct.pack_into('<H', image, 56, 1)
        struct.pack_into('<IIQQQQQQ', image, 64, 1, 5, 0, 0, size, size, 0, 0x1000)
        old = {0xec86c: '47feff17', 0xec1c0: '00470034',
               0xec1cc: 'e0460054', 0xefcec: '02408052', 0xf3118: '02408052'}
        new = {0xec86c: '18000014', 0xec1c0: '1f2003d5',
               0xec1cc: '1f2003d5', 0xefcec: 'c21f8052', 0xf3118: 'c21f8052'}
        old = {offset: bytes.fromhex(value) for offset, value in old.items()}
        new = {offset: bytes.fromhex(value) for offset, value in new.items()}
        # Smart View and wireless DeX need the buffer path to the 32-bit OMX service.
        self.assertEqual([change[0] for change in module.S26_WFD_CHANGES], [0xcc7a0, 0xdc11c])
        for offset, before, patched in module.S26_WFD_CHANGES:
            self.assertEqual(len(before), len(patched))
            old[offset], new[offset] = before, patched
        for offset, value in old.items():
            image[offset:offset + len(value)] = value
        camera_before = bytes(image)
        for offset, value in new.items():
            image[offset:offset + len(value)] = value
        after = bytes(image)
        intermediate = bytearray(camera_before)
        intermediate[0xec1cc:0xec1d0] = new[0xec1cc]
        intermediate = bytes(intermediate)
        module.S26_CAMERA_BEFORE = hashlib.sha256(camera_before).hexdigest()
        module.S26_BEFORE = hashlib.sha256(intermediate).hexdigest()
        module.S26_AFTER = hashlib.sha256(after).hexdigest()
        self.assertEqual(module.transform(camera_before), after)
        self.assertEqual(module.transform(intermediate), after)
        self.assertEqual(module.transform(after), after)
        legacy = (ROOT / 'unica/patches/legacy/customize.sh').read_text()
        stage = legacy.index('s10_stagefright.py')
        start = legacy.rindex('if [[ "$TARGET_CODENAME" == "beyond1lte" ]]; then', 0, stage)
        fallback = legacy.index('elif xxd', stage)
        s10_branch = legacy[start:fallback]
        self.assertIn('s10_stagefright.py', s10_branch)
        self.assertNotIn('HEX_PATCH', s10_branch)
        self.assertIn('1f090071e04600547a9a40f9', legacy[fallback:])
        finalize = (ROOT / 'scripts/internal/finalize_s10.sh').read_text()
        self.assertNotIn('SOURCE_PLATFORM_SDK_VERSION', finalize)

    def test_tethering_module_contract(self):
        directory = ROOT / 'platform/exynos9820/patches/tethering'
        manifest = {}
        for line in (directory / 'SHA256SUMS').read_text().splitlines():
            digest, name = line.split()
            manifest[name] = digest
        self.assertEqual(set(manifest), {'netbpfload_a52b', 'libbasB.so', 'libcBB.so', 'libbpB.so'})
        for name, digest in manifest.items():
            self.assertEqual(hashlib.sha256((directory / name).read_bytes()).hexdigest(), digest, name)
        customize = (directory / 'customize.sh').read_text()
        self.assertIn('540ee27099939f2d1e698228ced265b2505dca1f82af2d785c43b37e0c2b652d', customize)
        self.assertIn('"# "*" #"*', customize)
        for service in ('bpfloader', 'mdnsd_netbpfload'):
            block = re.search(rf'service {service} /system/bin/netbpfload_a52b\n(.*?)(?:\n\n|\nEOF)',
                              customize, re.S)
            self.assertIsNotNone(block, service)
            self.assertRegex(block.group(1), r'(?m)^    user root$')
        rc_template = customize[customize.index("cat << 'EOF'"):customize.index('\nEOF')]
        self.assertNotRegex(rc_template, r'(?m)^\s*updatable(?:\s|$)')
        script = (directory / 's10_tethering_bpf.py').read_text()
        self.assertIn('540ee27099939f2d1e698228ced265b2505dca1f82af2d785c43b37e0c2b652d', script)
        self.assertIn('_elf64_sections(netd_bytes, EM_BPF)', script)
        module = self.load_module('platform/exynos9820/patches/tethering/s10_tethering_bpf.py',
                                  's10_tethering_bpf_test')
        elf = bytearray(192)
        elf[:6] = b'\x7fELF\x02\x01'
        struct.pack_into('<H', elf, 18, 247)
        struct.pack_into('<Q', elf, 40, 64)
        struct.pack_into('<HHH', elf, 58, 64, 1, 0)
        self.assertEqual(len(module._elf64_sections(bytes(elf), module.EM_BPF)), 1)
        with self.assertRaisesRegex(ValueError, 'AArch64'):
            module._elf64_sections(bytes(elf))

if __name__=='__main__':unittest.main()
