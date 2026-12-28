# SPDX-License-Identifier: GPL-3.0-or-later
import hashlib
import json
import os
from pathlib import Path
import shutil
import subprocess
import sys
import tempfile
import unittest
import xml.etree.ElementTree as ET
import zipfile

ROOT = Path(__file__).resolve().parents[2]
sys.path.insert(0, str(ROOT / 'scripts/utils'))
import s10_korean_omc as omc


TARGET_SW = b'''<?xml version="1.0" encoding="utf-8"?>
<SW-Configuration>
    <CustomerDataSet>
        <CSCName>S938BOXM</CSCName>
        <CSCVersion>5BYI3</CSCVersion>
        <NbCustomer>1</NbCustomer>
        <CustomerData src="/Customer/EUX/customer.xml" />
    </CustomerDataSet>
    <OmcInfo>
        <OmcCode>
            <CustomerCode>EUX</CustomerCode>
            <Version>SAOMC_SM-S938B_OXM_EUX_16_0040</Version>
            <CustomerEdition>ED0001</CustomerEdition>
        </OmcCode>
    </OmcInfo>
</SW-Configuration>
'''
SOURCE_SW = b'''<?xml version="1.0" encoding="utf-8"?>
<SW-Configuration>
    <CustomerDataSet>
        <NbCustomer>4</NbCustomer>
        <CustomerData src="/Customer/SKC/customer.xml" />
        <CustomerData src="/Customer/KTC/customer.xml" />
        <CustomerData src="/Customer/LUC/customer.xml" />
        <CustomerData src="/Customer/KOO/customer.xml" />
    </CustomerDataSet>
    <OmcInfo>
        <OmcCode>
            <CustomerCode>KOO</CustomerCode>
            <Version>SAOMC_SM-S942N_OKR_KOO_17_0011</Version>
            <CustomerEdition>ED0001</CustomerEdition>
        </OmcCode>
        <OmcCode>
            <CustomerCode>KTC</CustomerCode>
            <Version>SAOMC_SM-S942N_OKR_KTC_17_0009</Version>
            <CustomerEdition>ED0001</CustomerEdition>
            <Packages><package name="com.kt.ktauth" /></Packages>
        </OmcCode>
        <OmcCode>
            <CustomerCode>LUC</CustomerCode>
            <Version>SAOMC_SM-S942N_OKR_LUC_17_0010</Version>
            <CustomerEdition>ED0001</CustomerEdition>
            <Packages><package name="lgt.call" /></Packages>
        </OmcCode>
        <OmcCode>
            <CustomerCode>SKC</CustomerCode>
            <Version>SAOMC_SM-S942N_OKR_SKC_17_0009</Version>
            <CustomerEdition>ED0001</CustomerEdition>
            <Packages><package name="com.sktelecom.tauth" /></Packages>
        </OmcCode>
    </OmcInfo>
</SW-Configuration>
'''


class MetadataMergeTest(unittest.TestCase):
    def test_sales_code_list_merges_korean_entries_idempotently(self):
        existing = 'single/EUX\nXID\n'
        source = 'SKC\nKTC\nLUC\nsingle/KOO\n'
        merged = omc.merge_sales_code_list(existing, source)
        lines = merged.splitlines()
        self.assertEqual(lines[:2], ['single/EUX', 'XID'])
        for value in ('SKC', 'KTC', 'LUC', 'single/KOO'):
            self.assertEqual(lines.count(value), 1)
        self.assertEqual(omc.merge_sales_code_list(merged, source), merged)
        with self.assertRaises(ValueError):
            omc.merge_sales_code_list(existing, 'SKC\nKTC\n')

    def test_omc_data_merges_lists_and_netbased_mapping(self):
        target = {
            'unified_sales_code_list': {'EUX': ['AT']},
            'sales_code_list': {'normal': ['XID'], 'single': ['EUX', 'XSA']},
            'netbased_code_list': {'EUX': ['EEX', 'EUX']},
            'customer_countryiso_list': {'EUX': ['AT']},
        }
        source = {
            'sales_code_list': {'normal': ['SKC', 'KTC', 'LUC'], 'single': ['KOO']},
            'netbased_code_list': {'KOO': ['SKC', 'KTC', 'LUC', 'KOO']},
        }
        merged = json.loads(omc.merge_omc_data(json.dumps(target), json.dumps(source)))
        self.assertEqual(merged['sales_code_list']['normal'], ['KTC', 'LUC', 'SKC', 'XID'])
        self.assertEqual(merged['sales_code_list']['single'], ['EUX', 'KOO', 'XSA'])
        self.assertEqual(merged['netbased_code_list']['KOO'], ['SKC', 'KTC', 'LUC', 'KOO'])
        self.assertEqual(merged['unified_sales_code_list'], {'EUX': ['AT']})
        self.assertEqual(merged['customer_countryiso_list'], {'EUX': ['AT']})
        again = omc.merge_omc_data(json.dumps(merged), json.dumps(source))
        self.assertEqual(json.loads(again), merged)
        bad = dict(source, netbased_code_list={'KOO': ['KOO']})
        with self.assertRaises(ValueError):
            omc.merge_omc_data(json.dumps(target), json.dumps(bad))

    def test_sw_configuration_adds_customer_and_omc_entries(self):
        merged = omc.merge_sw_configuration(TARGET_SW, SOURCE_SW)
        root = ET.fromstring(merged)
        customers = root.find('CustomerDataSet')
        omc_info = root.find('OmcInfo')
        self.assertEqual(customers.findtext('NbCustomer'), '5')
        sources = [item.get('src') for item in customers.findall('CustomerData')]
        self.assertEqual(sources, [
            '/Customer/EUX/customer.xml',
            '/Customer/SKC/customer.xml',
            '/Customer/KTC/customer.xml',
            '/Customer/LUC/customer.xml',
            '/Customer/KOO/customer.xml',
        ])
        codes = [item.findtext('CustomerCode') for item in omc_info.findall('OmcCode')]
        self.assertEqual(codes, ['EUX', 'SKC', 'KTC', 'LUC', 'KOO'])
        luc = next(item for item in omc_info.findall('OmcCode')
                   if item.findtext('CustomerCode') == 'LUC')
        self.assertEqual(luc.findtext('Version'), 'SAOMC_SM-S942N_OKR_LUC_17_0010')
        package = luc.find('Packages/package')
        self.assertIsNotNone(package)
        self.assertEqual(package.get('name'), 'lgt.call')
        self.assertEqual(omc.merge_sw_configuration(merged, SOURCE_SW), merged)

    def test_korean_lte_apn_replacement_replaces_5g_apns_idempotently(self):
        sample = (
            '<?xml version="1.0" encoding="UTF-8"?>\n'
            '<CustomerData><Settings><Connections>'
            '<Profile><APN>5g.sktelecom.com</APN></Profile>'
            '</Connections></Settings></CustomerData>\n'
        )
        with tempfile.TemporaryDirectory() as tmp:
            stage = Path(tmp)
            for code in ('KTC', 'LUC', 'SKC'):
                p = stage / 'configs/carriers' / code / 'conf/customer.xml'
                p.parent.mkdir(parents=True, exist_ok=True)
                p.write_text(sample, encoding='utf-8')
            koo = stage / 'configs/carriers/single/KOO/conf/customer.xml'
            koo.parent.mkdir(parents=True, exist_ok=True)
            koo.write_text(sample, encoding='utf-8')
            self.assertEqual(omc.apply_korean_lte_apns(stage, repo=ROOT), 4)
            for path in (
                stage / 'configs/carriers/KTC/conf/customer.xml',
                stage / 'configs/carriers/LUC/conf/customer.xml',
                stage / 'configs/carriers/SKC/conf/customer.xml',
                koo,
            ):
                text = path.read_text(encoding='utf-8')
                self.assertNotIn('5g.sktelecom.com', text)
                self.assertIn('<APN>lte.sktelecom.com</APN>', text)
                self.assertIn('<APN>lte.ktfwing.com</APN>', text)
                self.assertIn('<APN>internet.lguplus.co.kr</APN>', text)
            first_bytes = koo.read_bytes()
            self.assertEqual(omc.apply_korean_lte_apns(stage, repo=ROOT), 4)
            self.assertEqual(koo.read_bytes(), first_bytes)

    def test_label_rules(self):
        self.assertEqual(omc.label_for('prism', '/'), omc.SYSTEM_FILE)
        self.assertEqual(omc.label_for('prism', '/etc/init/init.rc'), omc.SYSTEM_FILE)
        self.assertEqual(omc.label_for('prism', '/etc/carriers'), omc.VENDOR_CONFIGS)
        self.assertEqual(omc.label_for('prism', '/etc/carriers/LUC/sales_code.dat'), omc.VENDOR_CONFIGS)
        self.assertEqual(omc.label_for('optics', '/'), omc.VENDOR_FILE)
        self.assertEqual(omc.label_for('optics', '/lost+found'), omc.VENDOR_FILE)
        self.assertEqual(omc.label_for('optics', '/configs'), omc.VENDOR_CONFIGS)
        self.assertEqual(omc.label_for('optics', '/configs/carriers/single/KOO/conf/customer.xml'),
                         omc.VENDOR_CONFIGS)

    def test_tar_source_accepts_zip_or_tar_with_pinned_hash(self):
        with tempfile.TemporaryDirectory() as tmp:
            root = Path(tmp)
            tar_bytes = b'fixture tar payload'
            tar_path = root / 'CSC_OKR_fixture.tar.md5'
            tar_path.write_bytes(tar_bytes)
            zip_path = root / 'fixture.zip'
            with zipfile.ZipFile(zip_path, 'w') as archive:
                archive.writestr(tar_path.name, tar_bytes)
            manifest = {'korean_csc': {
                'source': {'sha256': hashlib.sha256(zip_path.read_bytes()).hexdigest()},
                'csc_tar': {'name': tar_path.name,
                            'sha256': hashlib.sha256(tar_bytes).hexdigest()},
            }}
            work = root / 'work'; work.mkdir()
            from_zip = omc._tar_path(zip_path, manifest, work)
            self.assertEqual(from_zip.read_bytes(), tar_bytes)
            self.assertEqual(omc._tar_path(tar_path, manifest, work), tar_path)
            bad = root / 'bad.tar.md5'; bad.write_bytes(b'bad')
            with self.assertRaises(ValueError):
                omc._tar_path(bad, manifest, work)


@unittest.skipUnless(
    all((ROOT / 'out/tools/bin' / name).is_file()
        for name in ('mke2fs.android', 'mke2fs.conf'))
    and shutil.which('debugfs') and shutil.which('e2fsck'),
    'S10 ext4 build tools required',
)
class ImageBuildTest(unittest.TestCase):
    def _write(self, path, data, mode=0o644):
        path.parent.mkdir(parents=True, exist_ok=True)
        if isinstance(data, str):
            data = data.encode('utf-8')
        path.write_bytes(data)
        os.chmod(path, mode)

    def _debugfs(self, image, command):
        result = subprocess.run([omc._debugfs(), '-R', command, str(image)],
                                capture_output=True, text=True)
        self.assertEqual(result.returncode, 0, result.stdout + result.stderr)
        return result.stdout

    def test_stage_partition_and_deterministic_ext4_build(self):
        with tempfile.TemporaryDirectory() as tmp:
            root = Path(tmp)
            base_stage = root / 'base-stage'
            self._write(base_stage / 'etc/sales_code_list.dat', 'single/EUX\nXID\n')
            self._write(base_stage / 'etc/omc_data.json', json.dumps({
                'sales_code_list': {'normal': ['XID'], 'single': ['EUX']},
            }))
            self._write(base_stage / 'etc/SW_Configuration.xml', TARGET_SW)
            self._write(base_stage / 'etc/init/init.rc', 'on post-fs\n')
            self._write(base_stage / 'etc/carriers/single/EUX/contents.db', b'EUXDB')
            base_image = root / 'base.img'
            omc.build_ext4(base_stage, base_image, 'prism', 16 * 1024 * 1024, ROOT)

            source = root / 'source'
            for code in ('KTC', 'LUC', 'SKC'):
                self._write(source / 'etc/carriers' / code / 'sales_code.dat', code + '\n')
                self._write(source / 'media/carriers' / code / 'media/bootsamsung.qmg', b'QMG')
            self._write(source / 'etc/carriers/single/KOO/sales_code.dat', 'KOO\n')
            self._write(source / 'etc/carriers/LUC/marker.bin', b'LUC-marker', 0o640)
            self._write(source / 'media/carriers/single/KOO/media/video/shutdown/loop.qmg', b'LOOP')
            self._write(source / 'sipdb/SwiftKey/ko/ko_KR.vf', b'KO-DB')
            self._write(source / 'etc/sales_code_list.dat', 'SKC\nKTC\nLUC\nsingle/KOO\n')
            self._write(source / 'etc/omc_data.json', json.dumps({
                'sales_code_list': {'normal': ['SKC', 'KTC', 'LUC'], 'single': ['KOO']},
                'netbased_code_list': {'KOO': ['SKC', 'KTC', 'LUC', 'KOO']},
            }))
            self._write(source / 'etc/SW_Configuration.xml', SOURCE_SW)

            staging = omc.stage_partition(base_image, 'prism', source, root / 'staging')
            self.assertTrue((staging / 'etc/carriers/LUC/marker.bin').is_file())
            self.assertTrue((staging / 'etc/carriers/single/KOO/sales_code.dat').is_file())
            self.assertTrue((staging / 'media/carriers/LUC/media/bootsamsung.qmg').is_file())
            self.assertTrue((staging / 'media/carriers/single/KOO/media/video/shutdown/loop.qmg').is_file())
            self.assertEqual((staging / 'sipdb/SwiftKey/ko/ko_KR.vf').read_bytes(), b'KO-DB')
            self.assertIn('single/KOO', (staging / 'etc/sales_code_list.dat').read_text())
            self.assertIn('KOO', json.loads((staging / 'etc/omc_data.json').read_text())
                          ['netbased_code_list'])

            first = root / 'first.img'
            second = root / 'second.img'
            omc.build_ext4(staging, first, 'prism', 16 * 1024 * 1024, ROOT)
            omc.build_ext4(staging, second, 'prism', 16 * 1024 * 1024, ROOT)
            self.assertEqual(omc.sha256(first), omc.sha256(second))
            self.assertIn('single/KOO', self._debugfs(first, 'cat /etc/sales_code_list.dat'))
            self.assertIn('vendor_configs_file',
                          self._debugfs(first, 'ea_get /etc/carriers/LUC/marker.bin security.selinux'))
            stat = self._debugfs(first, 'stat /etc/carriers/LUC/marker.bin')
            self.assertIn('Mode:  0640', stat)
            self.assertIn('User:     0', stat)
            self.assertIn('Group:     0', stat)
            self.assertIn('system_file',
                          self._debugfs(first, 'ea_get /etc/sales_code_list.dat security.selinux'))
            self.assertEqual(self._debugfs(first, 'cat /etc/carriers/single/EUX/contents.db'), 'EUXDB')

    def test_ext4_build_rejects_bad_size(self):
        with tempfile.TemporaryDirectory() as tmp:
            staging = Path(tmp) / 'stage'; staging.mkdir()
            with self.assertRaises(ValueError):
                omc.build_ext4(staging, Path(tmp) / 'out.img', 'prism', 4097, ROOT)


if __name__ == '__main__':
    unittest.main()
