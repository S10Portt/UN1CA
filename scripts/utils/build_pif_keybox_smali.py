#!/usr/bin/env python3
# SPDX-License-Identifier: GPL-3.0-or-later
"""Compile UN1CA PIF/keybox Java sources to smali and update module patches."""
import argparse
import os
from pathlib import Path
import shutil
import subprocess
import tempfile

ROOT = Path(__file__).resolve().parents[2]

STUBS = {
    "android/os/SemSystemProperties.java": """package android.os;
public final class SemSystemProperties {
    public static String get(String key, String def) { return def; }
    public static boolean getBoolean(String key, boolean def) { return def; }
    public static void set(String key, String val) {}
}
""",
    "android/content/pm/IPackageDataObserver.java": """package android.content.pm;
public interface IPackageDataObserver {}
""",
    "android/app/ActivityManager.java": """package android.app;
import android.content.pm.IPackageDataObserver;
public class ActivityManager {
    public void forceStopPackage(String packageName) {}
    public boolean clearApplicationUserData(String packageName, IPackageDataObserver observer) { return false; }
}
""",
    "android/app/ActivityThread.java": """package android.app;
import android.content.Context;
public final class ActivityThread {
    public static Application currentApplication() { return null; }
    public static ActivityThread currentActivityThread() { return null; }
    public static String currentPackageName() { return null; }
    public Context getSystemContext() { return null; }
}
""",
    "android/app/ITaskStackListener.java": """package android.app;
public interface ITaskStackListener {}
""",
    "android/app/TaskStackListener.java": """package android.app;
public abstract class TaskStackListener implements ITaskStackListener {
    public void onTaskStackChanged() {}
}
""",
    "android/app/IActivityTaskManager.java": """package android.app;
public interface IActivityTaskManager {
    ActivityTaskManager.RootTaskInfo getFocusedRootTaskInfo() throws android.os.RemoteException;
    void registerTaskStackListener(ITaskStackListener listener) throws android.os.RemoteException;
}
""",
    "android/app/ActivityTaskManager.java": """package android.app;
import android.content.ComponentName;
public class ActivityTaskManager {
    public static class RootTaskInfo {
        public ComponentName topActivity;
    }
    public static IActivityTaskManager getService() { return null; }
}
""",
    "android/hardware/security/keymint/KeyParameterValue.java": """package android.hardware.security.keymint;
public final class KeyParameterValue {
    public int getAlgorithm() { return 0; }
    public int getInteger() { return 0; }
    public long getLongInteger() { return 0; }
    public long getDateTime() { return 0; }
    public boolean getBoolValue() { return false; }
    public byte[] getBlob() { return null; }
    public int getKeyPurpose() { return 0; }
    public int getDigest() { return 0; }
    public int getPaddingMode() { return 0; }
    public int getEcCurve() { return 0; }
    public int getSecurityLevel() { return 0; }
    public static KeyParameterValue ecCurve(int v) { return null; }
    public static KeyParameterValue longInteger(long v) { return null; }
}
""",
    "android/hardware/security/keymint/KeyParameter.java": """package android.hardware.security.keymint;
public class KeyParameter {
    public int tag;
    public KeyParameterValue value;
}
""",
    "android/system/keystore2/KeyDescriptor.java": """package android.system.keystore2;
public class KeyDescriptor {
    public int domain;
    public long nspace;
    public String alias;
    public byte[] blob;
}
""",
    "android/system/keystore2/KeyMetadata.java": """package android.system.keystore2;
public class KeyMetadata {
    public KeyDescriptor key;
    public int keySecurityLevel;
    public byte[] certificate;
    public byte[] certificateChain;
}
""",
    "android/system/keystore2/IKeystoreSecurityLevel.java": """package android.system.keystore2;
import android.hardware.security.keymint.KeyParameter;
import android.os.RemoteException;
public interface IKeystoreSecurityLevel {
    KeyMetadata generateKey(KeyDescriptor key, KeyDescriptor attestationKey,
            KeyParameter[] params, int flags, byte[] entropy) throws RemoteException;
    KeyMetadata importKey(KeyDescriptor key, KeyDescriptor attestationKey,
            KeyParameter[] params, int flags, byte[] keyData) throws RemoteException;
}
""",
    "androidx/preference/Preference.java": """package androidx.preference;
public class Preference {
    public void setSummary(CharSequence summary) {}
    public void seslSetSummaryColor(int color) {}
}
""",
    "com/google/common/util/concurrent/ListenableFuture.java": """package com.google.common.util.concurrent;
public interface ListenableFuture<V> {}
""",
    "com/android/settingslib/utils/ThreadUtils.java": """package com.android.settingslib.utils;
import android.os.Handler;
import com.google.common.util.concurrent.ListenableFuture;
public final class ThreadUtils {
    public static Handler getUiThreadHandler() { return null; }
    public static ListenableFuture postOnBackgroundThread(Runnable r) { return null; }
}
""",
    "io/mesalabs/unica/utils/Utils.java": """package io.mesalabs.unica.utils;
public final class Utils {
    public static int getResourceId(String type, String name) { return 0; }
}
""",
}

PIF_STOCK_HEADER = """From 0000000000000000000000000000000000000000 Mon Sep 17 00:00:00 2001
From: UN1CA Contributors <noreply@example.invalid>
Date: Mon, 7 Dec 2026 00:00:00 +0000
Subject: [PATCH] Introduce PlayIntegrityHooks

UN1CA: this patch is not complete! Please check unica/mods/pif/customize.sh for more info.
---
diff --git a/smali_classes3/android/security/keystore2/AndroidKeyStoreSpi.smali b/smali_classes3/android/security/keystore2/AndroidKeyStoreSpi.smali
index c724b464..0579bc5c 100644
--- a/smali_classes3/android/security/keystore2/AndroidKeyStoreSpi.smali
+++ b/smali_classes3/android/security/keystore2/AndroidKeyStoreSpi.smali
@@ -3223,6 +3223,8 @@
 .method public whitelist test-api engineGetCertificateChain(Ljava/lang/String;)[Ljava/security/cert/Certificate;
     .locals 4
 
+    invoke-static {}, Lio/mesalabs/unica/PlayIntegrityHooks;->onEngineGetCertificateChain()V
+
     invoke-direct {p0, p1}, Landroid/security/keystore2/AndroidKeyStoreSpi;->getKeyMetadata(Ljava/lang/String;)Landroid/system/keystore2/KeyEntryResponse;
 
     move-result-object p0
"""

KEYBOX_STOCK_HEADER = """From 0000000000000000000000000000000000000000 Mon Sep 17 00:00:00 2001
From: UN1CA Contributors <noreply@example.invalid>
Date: Mon, 7 Dec 2026 00:00:00 +0000
Subject: [PATCH] Introduce KeyboxImitationHooks

---
diff --git a/smali_classes3/android/security/KeyStore2.smali b/smali_classes3/android/security/KeyStore2.smali
index 80753521..217b4e3c 100644
--- a/smali_classes3/android/security/KeyStore2.smali
+++ b/smali_classes3/android/security/KeyStore2.smali
@@ -558,7 +558,7 @@
 .end method
 
 .method static synthetic blacklist lambda$getSecurityLevel$6(ILandroid/system/keystore2/IKeystoreService;)Landroid/security/KeyStoreSecurityLevel;
-    .locals 1
+    .locals 2
     .annotation system Ldalvik/annotation/Throws;
         value = {
             Landroid/os/RemoteException;
@@ -569,9 +569,11 @@
 
     invoke-interface {p1, p0}, Landroid/system/keystore2/IKeystoreService;->getSecurityLevel(I)Landroid/system/keystore2/IKeystoreSecurityLevel;
 
-    move-result-object p0
+    move-result-object v1
+
+    invoke-direct {v0, v1}, Landroid/security/KeyStoreSecurityLevel;-><init>(Landroid/system/keystore2/IKeystoreSecurityLevel;)V
 
-    invoke-direct {v0, p0}, Landroid/security/KeyStoreSecurityLevel;-><init>(Landroid/system/keystore2/IKeystoreSecurityLevel;)V
+    invoke-static {v1, p0}, Lio/mesalabs/unica/KeyboxImitationHooks;->setSecurityLevel(Landroid/system/keystore2/IKeystoreSecurityLevel;I)V
 
     return-object v0
 .end method
diff --git a/smali_classes3/android/system/keystore2/IKeystoreSecurityLevel$Stub$Proxy.smali b/smali_classes3/android/system/keystore2/IKeystoreSecurityLevel$Stub$Proxy.smali
index 3f9a0c3e..09d89d0b 100644
--- a/smali_classes3/android/system/keystore2/IKeystoreSecurityLevel$Stub$Proxy.smali
+++ b/smali_classes3/android/system/keystore2/IKeystoreSecurityLevel$Stub$Proxy.smali
@@ -307,6 +307,15 @@
         }
     .end annotation
 
+    invoke-static/range {p0 .. p5}, Lio/mesalabs/unica/KeyboxImitationHooks;->onGenerateKey(Landroid/system/keystore2/IKeystoreSecurityLevel;Landroid/system/keystore2/KeyDescriptor;Landroid/system/keystore2/KeyDescriptor;[Landroid/hardware/security/keymint/KeyParameter;I[B)Landroid/system/keystore2/KeyMetadata;
+
+    move-result-object v0
+
+    if-eqz v0, :cond_0
+
+    return-object v0
+
+    :cond_0
     invoke-virtual {p0}, Landroid/system/keystore2/IKeystoreSecurityLevel$Stub$Proxy;->asBinder()Landroid/os/IBinder;
 
     move-result-object v0
@@ -348,7 +357,7 @@
 
     move-result p0
 
-    if-eqz p0, :cond_0
+    if-eqz p0, :cond_1
 
     invoke-virtual {v1}, Landroid/os/Parcel;->readException()V
 
@@ -368,7 +377,7 @@
 
     return-object p0
 
-    :cond_0
+    :cond_1
     :try_start_1
     new-instance p0, Landroid/os/RemoteException;
 
"""


def run(cmd):
    subprocess.run([str(x) for x in cmd], check=True)


def find_sdk(explicit=None):
    candidates = []
    if explicit:
        candidates.append(Path(explicit))
    for env in ("ANDROID_HOME", "ANDROID_SDK_ROOT"):
        val = os.environ.get(env)
        if val:
            candidates.append(Path(val))
    candidates.append(Path.home() / "Android/Sdk")
    for c in candidates:
        if (c / "platforms/android-36/android.jar").is_file() and (c / "build-tools/36.0.0/d8").is_file():
            return c
    raise FileNotFoundError("Android SDK 36 (android.jar + build-tools/36.0.0/d8) not found")


def compile_to_smali(sdk, sources, extra_classpath, output_dir, keep_prefix):
    android_jar = sdk / "platforms/android-36/android.jar"
    d8 = sdk / "build-tools/36.0.0/d8"
    with tempfile.TemporaryDirectory() as tmp:
        tmp = Path(tmp)
        stub_src = tmp / "stubs-src"
        stub_cls = tmp / "stubs-cls"
        app_cls = tmp / "app-cls"
        dex_dir = tmp / "dex"
        smali_dir = tmp / "smali"
        for d in (stub_src, stub_cls, app_cls, dex_dir, smali_dir):
            d.mkdir(parents=True, exist_ok=True)

        for rel, code in STUBS.items():
            p = stub_src / rel
            p.parent.mkdir(parents=True, exist_ok=True)
            p.write_text(code, encoding="utf-8")

        stub_files = sorted(stub_src.rglob("*.java"))
        run(["javac", "-source", "11", "-target", "11",
             "-classpath", str(android_jar),
             "-d", str(stub_cls), *stub_files])

        cp_parts = [str(stub_cls), str(android_jar)]
        for extra in extra_classpath:
            cp_parts.insert(0, str(extra))
        run(["javac", "-source", "11", "-target", "11",
             "-classpath", os.pathsep.join(cp_parts),
             "-d", str(app_cls), *sorted(sources)])

        class_files = sorted(app_cls.rglob("*.class"))
        if not class_files:
            raise RuntimeError("No .class files produced")
        d8_cmd = [str(d8), "--min-api", "36", "--lib", str(android_jar), "--lib", str(stub_cls)]
        for extra in extra_classpath:
            d8_cmd.extend(["--lib", str(extra)])
        d8_cmd.extend(["--output", str(dex_dir), *[str(c) for c in class_files]])
        run(d8_cmd)

        run(["baksmali", "d", "--debug-info", "false", "--use-locals",
             "-o", str(smali_dir), str(dex_dir / "classes.dex")])

        # Round-trip assemble check via smali to catch syntax/register errors.
        run(["smali", "a", "--api", "36", "-o", str(tmp / "check.dex"), str(smali_dir)])

        produced = {}
        for path in sorted(smali_dir.rglob("*.smali")):
            rel = path.relative_to(smali_dir).as_posix()
            if not rel.startswith(keep_prefix):
                raise RuntimeError("Unexpected non-owned class emitted: " + rel)
            produced[rel] = path.read_text(encoding="utf-8")
        if output_dir is not None:
            for rel, content in produced.items():
                dest = output_dir / rel
                dest.parent.mkdir(parents=True, exist_ok=True)
                dest.write_text(content, encoding="utf-8")
        return produced, app_cls


def format_new_file_diff(prefix_dir, rel_path, content):
    lines = content.splitlines()
    full_path = f"{prefix_dir}/{rel_path}"
    header = [
        f"diff --git a/{full_path} b/{full_path}",
        "new file mode 100644",
        "index 00000000..11111111",
        "--- /dev/null",
        f"+++ b/{full_path}",
        f"@@ -0,0 +1,{len(lines)} @@",
    ]
    body = ["+" + line for line in lines]
    return "\n".join(header + body) + "\n"


def build_all(sdk):
    # 1. Keybox framework module
    keybox_sources = sorted((ROOT / "unica/mods/keybox/src").rglob("*.java"))
    keybox_smali, _ = compile_to_smali(sdk, keybox_sources, [], None, "io/mesalabs/unica/")

    keybox_patch = [KEYBOX_STOCK_HEADER]
    for rel, content in sorted(keybox_smali.items()):
        keybox_patch.append(format_new_file_diff("smali_classes6", rel, content))
    keybox_patch.append("-- \n2.56.0\n")
    (ROOT / "unica/mods/keybox/smali/system/framework/framework.jar/0001-Introduce-KeyboxImitationHooks.patch").write_text(
        "".join(keybox_patch), encoding="utf-8"
    )

    # 2. PIF framework module (references KeyProviderManager.isKeyboxAvailable from keybox)
    with tempfile.TemporaryDirectory() as kb_tmp:
        kb_cls = Path(kb_tmp) / "kb-cls"
        kb_cls.mkdir()
        stub_src = Path(kb_tmp) / "stubs"
        stub_cls = Path(kb_tmp) / "stubs-cls"
        stub_src.mkdir()
        stub_cls.mkdir()
        android_jar = sdk / "platforms/android-36/android.jar"
        for rel, code in STUBS.items():
            p = stub_src / rel
            p.parent.mkdir(parents=True, exist_ok=True)
            p.write_text(code, encoding="utf-8")
        run(["javac", "-source", "11", "-target", "11", "-classpath", str(android_jar),
             "-d", str(stub_cls), *sorted(stub_src.rglob("*.java"))])
        run(["javac", "-source", "11", "-target", "11",
             "-classpath", os.pathsep.join([str(stub_cls), str(android_jar)]),
             "-d", str(kb_cls), *keybox_sources])

        pif_sources = sorted((ROOT / "unica/mods/pif/src").rglob("*.java"))
        pif_smali, _ = compile_to_smali(sdk, pif_sources, [kb_cls], None, "io/mesalabs/unica/")

    pif_patch = [PIF_STOCK_HEADER]
    for rel, content in sorted(pif_smali.items()):
        pif_patch.append(format_new_file_diff("smali_classes6", rel, content))
    pif_patch.append("-- \n2.56.0\n")
    (ROOT / "unica/mods/pif/framework.jar/0001-Introduce-PlayIntegrityHooks.patch").write_text(
        "".join(pif_patch), encoding="utf-8"
    )

    # 3. SecSettings PIF & keybox helpers
    settings_sources = sorted((ROOT / "unica/mods/settings/src").rglob("*.java"))
    settings_smali, _ = compile_to_smali(sdk, settings_sources, [], None, "io/mesalabs/unica/settings/")

    smali_root = ROOT / "unica/mods/settings/SecSettings.apk/smali_classes5"
    # Clean previously compiled PIFUtils/KeyboxUtils and helper classes (preserving *PreferenceController.smali).
    managed_prefixes = (
        "io/mesalabs/unica/settings/pif/PIFUtils",
        "io/mesalabs/unica/settings/pif/PixelBetaFetcher",
        "io/mesalabs/unica/settings/pif/PixelProfiles",
        "io/mesalabs/unica/settings/pif/PifImport",
        "io/mesalabs/unica/settings/keybox/KeyboxUtils",
        "io/mesalabs/unica/settings/keybox/KeyboxImport",
        "io/mesalabs/unica/settings/keybox/KeyboxKeyValidation",
    )
    for existing in sorted(smali_root.rglob("*.smali")):
        rel = existing.relative_to(smali_root).as_posix()
        if any(rel.startswith(p) for p in managed_prefixes):
            existing.unlink()

    for rel, content in sorted(settings_smali.items()):
        dest = smali_root / rel
        dest.parent.mkdir(parents=True, exist_ok=True)
        dest.write_text(content, encoding="utf-8")

    print(
        f"Built smali: keybox={len(keybox_smali)} classes, "
        f"pif={len(pif_smali)} classes, settings={len(settings_smali)} classes"
    )


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--sdk", default=None, help="Path to Android SDK root")
    args = parser.parse_args()
    build_all(find_sdk(args.sdk))


if __name__ == "__main__":
    main()
