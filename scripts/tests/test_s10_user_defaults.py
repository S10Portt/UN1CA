# SPDX-License-Identifier: GPL-3.0-or-later
import json
import os
from pathlib import Path
import subprocess
import tempfile
import unittest

ROOT = Path(__file__).resolve().parents[2]
MODULE = ROOT / 'target/beyond1lte/patches/user_defaults'
SCRIPT = MODULE / 'system/system/etc/s10-user-defaults.sh'
KEYS = ('window_animation_scale', 'transition_animation_scale', 'animator_duration_scale')
MARKER = 'artisanrom_s10_animation_defaults_version'


class UserDefaultsTests(unittest.TestCase):
    def fixture(self, database, fail_key=''):
        temporary = tempfile.TemporaryDirectory()
        self.addCleanup(temporary.cleanup)
        folder = Path(temporary.name)
        db = folder / 'settings.json'
        db.write_text(json.dumps(database))
        settings = folder / 'settings'
        settings.write_text('''#!/usr/bin/env python3
import json, os, sys
from pathlib import Path
path = Path(os.environ['TEST_SETTINGS_DB'])
data = json.loads(path.read_text())
action, namespace, key = sys.argv[1:4]
store = data.setdefault(namespace, {})
if action == 'get':
    print(store.get(key, 'null'))
elif action == 'put':
    if key == os.environ.get('TEST_FAIL_KEY'):
        sys.exit(1)
    store[key] = sys.argv[4]
    path.write_text(json.dumps(data))
else:
    sys.exit(2)
''')
        settings.chmod(0o755)
        sleep_count = folder / 'sleep-count'
        sleep = folder / 'sleep'
        sleep.write_text('''#!/bin/sh
echo x >> "$TEST_SLEEP_COUNT"
exit 0
''')
        sleep.chmod(0o755)
        env = dict(os.environ, PATH=str(folder) + os.pathsep + os.environ['PATH'],
                   TEST_SETTINGS_DB=str(db), TEST_SLEEP_COUNT=str(sleep_count),
                   TEST_FAIL_KEY=fail_key,
                   S10_USER_DEFAULTS_MAX_WAIT='2')
        return folder, db, sleep_count, env

    def run_script(self, env, extra=None):
        run_env = dict(env, **(extra or {}))
        return subprocess.run(['sh', str(SCRIPT)], env=run_env, capture_output=True, text=True)

    def test_migration_from_v1_waits_for_setup_and_preserves_user_override(self):
        database = {
            'global': {key: '1' for key in KEYS} | {
                MARKER: '1', 'device_provisioned': '1',
            },
            'secure': {'user_setup_complete': '1'},
        }
        folder, db, sleep_count, env = self.fixture(database, fail_key=KEYS[1])
        failed = self.run_script(env)
        self.assertNotEqual(failed.returncode, 0)
        saved = json.loads(db.read_text())
        self.assertNotEqual(saved['global'].get(MARKER), '3')
        self.assertEqual(saved['global'][KEYS[1]], '1')

        ok = self.run_script(env, {'TEST_FAIL_KEY': ''})
        self.assertEqual(ok.returncode, 0, ok.stdout + ok.stderr)
        saved = json.loads(db.read_text())
        self.assertEqual([saved['global'][key] for key in KEYS], ['0.5'] * 3)
        self.assertEqual(saved['global'][MARKER], '3')
        self.assertNotIn('development_settings_enabled', saved['global'])
        self.assertGreaterEqual(len(sleep_count.read_text().splitlines()), 1)

        saved['global'][KEYS[0]] = '1.5'
        db.write_text(json.dumps(saved))
        before = sleep_count.read_text()
        rerun = self.run_script(env, {'TEST_FAIL_KEY': ''})
        self.assertEqual(rerun.returncode, 0)
        self.assertEqual(json.loads(db.read_text()), saved)
        self.assertEqual(sleep_count.read_text(), before)

    def test_incomplete_setup_is_not_overwritten_and_marker2_skips(self):
        database = {
            'global': {key: '1' for key in KEYS} | {
                MARKER: '1', 'device_provisioned': '0',
            },
            'secure': {'user_setup_complete': '0'},
        }
        folder, db, sleep_count, env = self.fixture(database)
        result = self.run_script(env)
        self.assertEqual(result.returncode, 0)
        saved = json.loads(db.read_text())
        self.assertEqual([saved['global'][key] for key in KEYS], ['1'] * 3)
        self.assertEqual(saved['global'][MARKER], '1')
        self.assertEqual(len(sleep_count.read_text().splitlines()), 2)

        saved['global']['device_provisioned'] = '1'
        saved['secure']['user_setup_complete'] = '1'
        db.write_text(json.dumps(saved))
        result = self.run_script(env)
        self.assertEqual(result.returncode, 0)
        saved = json.loads(db.read_text())
        self.assertEqual([saved['global'][key] for key in KEYS], ['0.5'] * 3)
        self.assertEqual(saved['global'][MARKER], '3')

        saved['global'][KEYS[0]] = '2.0'
        saved['global']['device_provisioned'] = '0'
        saved['secure']['user_setup_complete'] = '0'
        db.write_text(json.dumps(saved))
        before = sleep_count.read_text()
        result = self.run_script(env)
        self.assertEqual(result.returncode, 0)
        self.assertEqual(json.loads(db.read_text()), saved)
        self.assertEqual(sleep_count.read_text(), before)

    def test_v2_reset_restores_defaults_and_custom_values_are_preserved(self):
        reset_database = {
            'global': {key: '1.0' for key in KEYS} | {
                MARKER: '2', 'device_provisioned': '1',
            },
            'secure': {'user_setup_complete': '1'},
        }
        folder, db, sleep_count, env = self.fixture(reset_database)
        result = self.run_script(env)
        self.assertEqual(result.returncode, 0, result.stdout + result.stderr)
        saved = json.loads(db.read_text())
        self.assertEqual([saved['global'][key] for key in KEYS], ['0.5'] * 3)
        self.assertEqual(saved['global'][MARKER], '3')

        custom_database = {
            'global': {KEYS[0]: '0.5', KEYS[1]: '1.5', KEYS[2]: '0.0'} | {
                MARKER: '2', 'device_provisioned': '1',
            },
            'secure': {'user_setup_complete': '1'},
        }
        folder, db, sleep_count, env = self.fixture(custom_database)
        result = self.run_script(env)
        self.assertEqual(result.returncode, 0, result.stdout + result.stderr)
        saved = json.loads(db.read_text())
        self.assertEqual([saved['global'][key] for key in KEYS], ['0.5', '1.5', '0.0'])
        self.assertEqual(saved['global'][MARKER], '3')

    def test_animation_reset_guards_are_wired(self):
        settings_customize = (ROOT / 'unica/mods/settings/customize.sh').read_text(encoding='utf-8')
        for controller in (
            'WindowAnimationScalePreferenceController',
            'TransitionAnimationScalePreferenceController',
            'AnimatorDurationScalePreferenceController',
        ):
            self.assertIn(controller, settings_customize)
        self.assertIn('onDeveloperOptionsSwitchDisabled()V', settings_customize)
        self.assertIn('invoke-interface {v0, v1, v2}, Landroid/view/IWindowManager;->setAnimationScale(IF)V', settings_customize)
        self.assertIn("'nop'", settings_customize)
        pif_customize = (ROOT / 'unica/mods/pif/customize.sh').read_text(encoding='utf-8')
        self.assertIn('Settings$Global.smali', pif_customize)
        self.assertIn('AnimationScaleGuard;->shouldBlockPutString', pif_customize)
        self.assertIn('putStringForUser(Landroid/content/ContentResolver;Ljava/lang/String;Ljava/lang/String;Ljava/lang/String;ZIZ)Z', pif_customize)
        guard = (ROOT / 'unica/mods/pif/src/io/mesalabs/unica/AnimationScaleGuard.java').read_text(encoding='utf-8')
        self.assertIn('com.samsung.android.lool', guard)
        for key in KEYS:
            self.assertIn(key, guard)

    def test_init_insertion_is_ordered_idempotent_and_guarded(self):
        with tempfile.TemporaryDirectory() as tmp:
            rc = Path(tmp) / 'system/system/etc/init/hw/init.rc'
            rc.parent.mkdir(parents=True)
            rc.write_text('on post-fs-data\n    load_persist_props\n    start apexd\n')
            env = dict(os.environ, WORK_DIR=tmp)
            command = ['bash', '-c', 'SET_METADATA() { return 0; }; source "$1"',
                       'test', str(MODULE / 'customize.sh')]
            for _ in range(2):
                subprocess.run(command, env=env, check=True)
            self.assertEqual(rc.read_text().count('setprop persist.bluetooth'), 1)
            self.assertIn('load_persist_props\n    setprop persist.bluetooth.a2dp_offload.disabled true\n    start apexd', rc.read_text())
            rc.write_text('on boot\n    start apexd\n')
            result = subprocess.run(command, env=env, capture_output=True)
            self.assertNotEqual(result.returncode, 0)
            self.assertEqual(rc.read_text(), 'on boot\n    start apexd\n')


if __name__ == '__main__':
    unittest.main()
