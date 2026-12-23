#!/usr/bin/env python3
# SPDX-License-Identifier: GPL-3.0-or-later
"""Rootless ext4 APEX payload extraction, verification, VaultKeeper swap, and ARM32 compat grafting."""
import argparse
import hashlib
import os
from pathlib import Path
import re
import shutil
import struct
import subprocess
import sys
import tempfile


def sha256(path: Path) -> str:
    h = hashlib.sha256()
    with path.open("rb") as f:
        for chunk in iter(lambda: f.read(1024 * 1024), b""):
            h.update(chunk)
    return h.hexdigest()


def run(cmd, env=None):
    res = subprocess.run(cmd, stdout=subprocess.PIPE, stderr=subprocess.PIPE, env=env)
    if res.returncode != 0:
        raise RuntimeError(
            f"Command failed ({cmd}): {res.stderr.decode(errors='replace')}{res.stdout.decode(errors='replace')}"
        )
    return res.stdout.decode(errors="replace")


def find_debugfs() -> str:
    return (
        shutil.which("debugfs")
        or next((p for p in ("/usr/sbin/debugfs", "/sbin/debugfs") if os.path.isfile(p)), "debugfs")
    )


def debugfs(image: Path, command: str) -> str:
    env = dict(os.environ, LC_ALL="C")
    res = subprocess.run(
        [find_debugfs(), "-R", command, str(image)],
        stdout=subprocess.PIPE,
        stderr=subprocess.PIPE,
        env=env,
    )
    err_lines = [
        line for line in res.stderr.decode(errors="replace").splitlines()
        if not re.match(r"^debugfs [\d.]+ \(.+\)$", line)
    ]
    if res.returncode != 0 or err_lines:
        raise RuntimeError(f"debugfs {command}: {res.stderr.decode(errors='replace')}")
    return res.stdout.decode(errors="replace")


def quote_arg(val: str) -> str:
    if any(c in val for c in ("\n", "\r", "\0")):
        raise ValueError(f"Unsupported debugfs argument: {val!r}")
    return '"' + val.replace("\\", "\\\\").replace('"', '\\"') + '"'


def escape_context_path(path: str) -> str:
    return "/" + re.sub(r"([.^$*+?{}\[\]\\|()#\s-])", r"\\\1", path)


def parse_caps(raw: bytes) -> int:
    words = struct.unpack(f"<{len(raw) // 4}I", raw)
    rev = words[0] >> 24
    sizes = {1: 12, 2: 20, 3: 24}
    if rev not in sizes or len(raw) != sizes[rev] or (words[0] & 0xFFFFFF) != 1:
        raise ValueError("Unsupported capability format")
    if words[2] or (rev >= 2 and words[4]) or (rev == 3 and words[5]):
        raise ValueError("Inheritable/namespaced capabilities unsupported")
    return words[1] | (words[3] << 32 if rev >= 2 else 0)


def walk_ext4(image: Path, scratch: Path):
    entries = []
    seen_dirs = set()
    seen_paths = set()
    pending = [("", 2)]
    while pending:
        rel, inode = pending.pop(0)
        st = debugfs(image, f"stat <{inode}>")
        m1 = re.search(r"Inode:\s+(\d+)\s+Type:\s+(\w+)\s+Mode:\s+([0-7]+)", st)
        m2 = re.search(r"User:\s+(\d+)\s+Group:\s+(\d+).*?Size:\s+(\d+)", st, re.S)
        if not m1 or not m2 or int(m1.group(1)) != inode:
            raise RuntimeError(f"Invalid inode stat for {rel} (<{inode}>)")
        kind = m1.group(2)
        mode = int(m1.group(3), 8)
        uid, gid, size = int(m2.group(1)), int(m2.group(2)), int(m2.group(3))
        if kind not in ("directory", "regular", "symlink"):
            raise RuntimeError(f"Unsupported inode kind {kind} at {rel}")

        ea = debugfs(image, f"ea_list <{inode}>")
        ea_names = re.findall(r"^  (\S+) \(\d+\)", ea, re.M)
        m_lbl = re.search(r'  security\.selinux \(\d+\) = "([^"]+)"', ea)
        if not m_lbl:
            raise RuntimeError(f"Missing security.selinux on {rel}")
        label = re.sub(r"\\000$", "", m_lbl.group(1))

        caps = 0
        if "security.capability" in ea_names:
            cap_file = scratch / "cap.bin"
            debugfs(image, f"ea_get -f {quote_arg(str(cap_file))} <{inode}> security.capability")
            caps = parse_caps(cap_file.read_bytes())
            cap_file.unlink()

        entry = {
            "path": rel,
            "inode": inode,
            "kind": kind,
            "mode": mode,
            "uid": uid,
            "gid": gid,
            "size": size,
            "context": label,
            "caps": caps,
        }
        if kind == "symlink":
            m_fast = re.search(r'^Fast link dest: "(.*)"$', st, re.M)
            if m_fast:
                target = m_fast.group(1)
            else:
                lf = scratch / "link.bin"
                debugfs(image, f"dump <{inode}> {quote_arg(str(lf))}")
                target = lf.read_bytes().decode("utf-8", errors="surrogateescape")
                lf.unlink()
            entry["target"] = target

        if rel in seen_paths:
            raise RuntimeError(f"Duplicate path in ext4: {rel}")
        seen_paths.add(rel)
        entries.append(entry)

        if kind == "directory":
            if inode in seen_dirs:
                raise RuntimeError(f"Repeated dir inode {inode}")
            seen_dirs.add(inode)
            for line in debugfs(image, f"ls -p <{inode}>").splitlines():
                if not line:
                    continue
                ml = re.match(r"^/(\d+)/[0-7]+/\d+/\d+/([^/]*)/[^/]*/$", line)
                if not ml:
                    continue
                child_ino, name = int(ml.group(1)), ml.group(2)
                if not child_ino or name in (".", ".."):
                    continue
                child_rel = f"{rel}/{name}" if rel else name
                if child_rel == "lost+found":
                    continue
                pending.append((child_rel, child_ino))
    entries.sort(key=lambda e: e["path"])
    return entries


def extract_ext4(image: Path, tree: Path, fs_path: Path, fc_path: Path):
    if tree.exists():
        shutil.rmtree(tree)
    tree.mkdir(parents=True)
    with tempfile.TemporaryDirectory(prefix="apex-ext4-") as td:
        scratch = Path(td)
        entries = walk_ext4(image, scratch)
        fs_lines = []
        fc_lines = []
        for e in entries:
            fs_lines.append(f"{e['path']} {e['uid']} {e['gid']} {e['mode']:o} capabilities=0x{e['caps']:x}\n")
            fc_lines.append(f"{escape_context_path(e['path'])} {e['context']}\n")
            dest = tree / e["path"] if e["path"] else tree
            if e["kind"] == "directory":
                dest.mkdir(parents=True, exist_ok=True)
            elif e["kind"] == "regular":
                dest.parent.mkdir(parents=True, exist_ok=True)
                debugfs(image, f"dump <{e['inode']}> {quote_arg(str(dest))}")
                os.chmod(dest, 0o644)
        for e in entries:
            if e["kind"] == "symlink":
                dest = tree / e["path"]
                dest.parent.mkdir(parents=True, exist_ok=True)
                os.symlink(e["target"], dest)
        fs_path.write_text("".join(fs_lines))
        fc_path.write_text("".join(fc_lines))


def elf_exports_and_needed(path: Path):
    out = run(["readelf", "--dyn-syms", "-W", str(path)])
    exports = set()
    imports = set()
    for m in re.finditer(r"^\s*\d+:\s+[0-9a-f]+\s+\d+\s+\S+\s+(GLOBAL|WEAK)\s+(DEFAULT|PROTECTED)\s+(\S+)\s+(\S+)", out, re.M):
        bind, ndx, name = m.group(1), m.group(3), m.group(4)
        if ndx == "UND":
            if bind == "GLOBAL":
                imports.add(name)
        else:
            exports.add(name)
            if "@@" in name:
                exports.add(name.split("@@", 1)[0])
    dyn = run(["readelf", "-dW", str(path)])
    needed = re.findall(r"\(NEEDED\).*?\[([^\]]+)\]", dyn)
    return exports, imports, needed


def patch_bt_vaultkeeper(source_fw: Path, target_fw: Path, payload: Path, fs_path: Path, fc_path: Path):
    vk_manifest = target_fw / "vendor/etc/vintf/manifest/vaultkeeper_manifest.xml"
    if not vk_manifest.is_file():
        return
    txt = vk_manifest.read_text()
    if 'format="aidl"' in txt and 'format="hidl"' not in txt:
        return
    if 'vendor.samsung.hardware.security.vaultkeeper' not in txt or 'ISehVaultKeeper' not in txt:
        raise RuntimeError("Unexpected target VaultKeeper VINTF manifest")

    jni = payload / "lib64/libbluetooth_jni.so"
    _, jni_imports, _ = elf_exports_and_needed(jni)
    vk_imports = sorted(s for s in jni_imports if "VaultKeeperManager" in s)
    expected_api = sorted([
        "_ZN18VaultKeeperManager11getInstanceEv",
        "_ZN18VaultKeeperManager12freeInstanceEv",
        "_ZN18VaultKeeperManager4readEiPcPi",
        "_ZN18VaultKeeperManager5writeEiPci",
    ])
    if vk_imports != expected_api:
        raise RuntimeError(f"Unexpected libbluetooth_jni VaultKeeper imports: {vk_imports}")

    hidl_lib = "vendor.samsung.hardware.security.vaultkeeper@2.0.so"
    src_lib64 = source_fw / "system/system/lib64"
    tgt_lib64 = target_fw / "system/system/lib64"
    files = {
        "libvkmanager.so": tgt_lib64 / "libvkmanager.so",
        hidl_lib: tgt_lib64 / hidl_lib,
        "libhidlbase.so": src_lib64 / "libhidlbase.so",
    }
    bridge_exports, _, _ = elf_exports_and_needed(files["libvkmanager.so"])
    missing = [s for s in vk_imports if s not in bridge_exports]
    if missing:
        raise RuntimeError(f"Target libvkmanager.so missing VaultKeeper symbols: {missing}")

    manager = payload / "lib64/libvkmanager.so"
    if not manager.is_symlink():
        raise RuntimeError("Expected lib64/libvkmanager.so symlink in Bluetooth APEX")

    fs_lines = fs_path.read_text().splitlines(keepends=True)
    fc_lines = fc_path.read_text().splitlines(keepends=True)
    model_fs = [l for l in fs_lines if l.startswith("lib64/libvkmanager.so ")]
    model_fc = [l for l in fc_lines if l.startswith(escape_context_path("lib64/libvkmanager.so") + " ")]
    if len(model_fs) != 1 or len(model_fc) != 1:
        raise RuntimeError("Missing libvkmanager.so metadata in Bluetooth APEX")
    perms = model_fs[0].split(" ", 1)[1]
    ctx = model_fc[0].split(" ", 1)[1]

    manager.unlink()
    for name, src in files.items():
        shutil.copyfile(src, payload / "lib64" / name)
        os.chmod(payload / "lib64" / name, 0o644)
        if name != "libvkmanager.so":
            fs_lines.append(f"lib64/{name} {perms}")
            fc_lines.append(f"{escape_context_path('lib64/' + name)} {ctx}")

    fs_path.write_text("".join(sorted(fs_lines)))
    fc_path.write_text("".join(sorted(fc_lines)))
    print("Bluetooth APEX: grafted target HIDL VaultKeeper libs (JNI untouched)")


def graft_compat32(kind: str, source_apex: Path, arm32_apex: Path, dest_apex: Path):
    src_dir = Path(os.environ["SRC_DIR"])
    out_dir = Path(os.environ["OUT_DIR"])
    tools_dir = Path(os.environ["TOOLS_DIR"])
    cert_prefix = "unica" if os.environ.get("ROM_IS_OFFICIAL") == "true" else "aosp"
    cert_pem = src_dir / f"security/{cert_prefix}_platform.x509.pem"
    cert_pk8 = src_dir / f"security/{cert_prefix}_platform.pk8"
    avb_key = src_dir / "security/avb/testkey_rsa4096.pem"

    cache_key = hashlib.sha256(
        "|".join([
            kind,
            sha256(source_apex),
            sha256(arm32_apex),
            sha256(cert_pem),
            sha256(avb_key),
            sha256(Path(__file__)),
        ]).encode()
    ).hexdigest()[:16]
    cache_dir = out_dir / "compat32-cache"
    cache_dir.mkdir(parents=True, exist_ok=True)
    cached = cache_dir / f"com.android.{kind}-{cache_key}.apex"
    if cached.is_file():
        shutil.copyfile(cached, dest_apex)
        print(f"compat32 ({kind}): reused cached signed APEX {cached.name}")
        return

    with tempfile.TemporaryDirectory(prefix=f"compat32-{kind}-", dir=out_dir) as td:
        tmp = Path(td)
        apex_dir = tmp / "apex"
        run(["apktool", "d", "-j", "4", "-s", "-r", "-p", str(tmp / "fw"), "-o", str(apex_dir), str(source_apex)])
        src_img = apex_dir / "unknown/apex_payload.img"
        arm32_img = tmp / "arm32.img"
        with arm32_img.open("wb") as out_f:
            subprocess.run(["unzip", "-p", str(arm32_apex), "apex_payload.img"], stdout=out_f, check=True)

        src_tree = tmp / "src_tree"
        arm_tree = tmp / "arm_tree"
        extract_ext4(src_img, src_tree, tmp / "src_fs", tmp / "src_fc")
        extract_ext4(arm32_img, arm_tree, tmp / "arm_fs", tmp / "arm_fc")

        arm_fs = {}
        for line in (tmp / "arm_fs").read_text().splitlines():
            if not line.strip():
                continue
            k = "" if line.startswith(" ") else line.split(" ", 1)[0]
            arm_fs[k] = line + "\n"
        arm_fc = {}
        for line in (tmp / "arm_fc").read_text().splitlines():
            if not line.strip():
                continue
            k = line.split(" ", 1)[0]
            arm_fc[k] = line + "\n"

        fs_lines = (tmp / "src_fs").read_text().splitlines(keepends=True)
        fc_lines = (tmp / "src_fc").read_text().splitlines(keepends=True)
        existing_fs = {"" if l.startswith(" ") else l.split(" ", 1)[0] for l in fs_lines if l.strip()}
        existing_fc = {l.split(" ", 1)[0] for l in fc_lines if l.strip()}

        def add_node(rel: str):
            src_node = arm_tree / rel
            dst_node = src_tree / rel
            if dst_node.exists() or dst_node.is_symlink():
                return
            dst_node.parent.mkdir(parents=True, exist_ok=True)
            if src_node.is_symlink():
                os.symlink(os.readlink(src_node), dst_node)
            elif src_node.is_dir():
                dst_node.mkdir(exist_ok=True)
            else:
                shutil.copyfile(src_node, dst_node)
                os.chmod(dst_node, 0o644)
            if rel not in existing_fs and rel in arm_fs:
                fs_lines.append(arm_fs[rel])
                existing_fs.add(rel)
            ek = escape_context_path(rel)
            if ek not in existing_fc and ek in arm_fc:
                fc_lines.append(arm_fc[ek])
                existing_fc.add(ek)

        # Graft ARM32 lib tree
        add_node("lib")
        for base, dirs, files in os.walk(arm_tree / "lib", followlinks=False):
            for name in sorted(dirs + files):
                add_node((Path(base) / name).relative_to(arm_tree).as_posix())

        if kind == "runtime":
            for b in ("bin/linker", "bin/crash_dump32"):
                if (arm_tree / b).exists() or (arm_tree / b).is_symlink():
                    add_node(b)
        elif kind == "i18n":
            icu_dir = arm_tree / "etc/icu"
            if icu_dir.is_dir():
                add_node("etc/icu")
                for base, dirs, files in os.walk(icu_dir, followlinks=False):
                    for name in sorted(dirs + files):
                        add_node((Path(base) / name).relative_to(arm_tree).as_posix())

        merged_fs = tmp / "merged_fs"
        merged_fc = tmp / "merged_fc"
        merged_fs.write_text("".join(sorted(fs_lines)))
        merged_fc.write_text("".join(sorted(fc_lines)))

        src_img.unlink()
        run([
            str(src_dir / "scripts/build_fs_image.sh"),
            "ext4", "--no-avb", "--force", "-p", "system",
            "-o", str(src_img), str(src_tree), str(merged_fc), str(merged_fs),
        ])
        subprocess.run([find_debugfs(), "-w", "-R", "set_inode_field /lost+found uid 0", str(src_img)],
                       stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL, check=True)
        subprocess.run([find_debugfs(), "-w", "-R", "set_inode_field /lost+found gid 0", str(src_img)],
                       stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL, check=True)

        salt = sha256(apex_dir / "unknown/apex_manifest.pb")
        run([
            "avbtool", "add_hashtree_footer", "--do_not_generate_fec",
            "--algorithm", "SHA256_RSA4096", "--hash_algorithm", "sha256",
            "--key", str(avb_key), "--prop", f"apex.key:com.android.{kind}",
            "--salt", salt, "--image", str(src_img),
        ])
        run(["avbtool", "extract_public_key", "--key", str(avb_key), "--output", str(apex_dir / "unknown/apex_pubkey")])
        run(["avbtool", "verify_image", "--image", str(src_img), "--key", str(avb_key)])

        (apex_dir / "build/apk").mkdir(parents=True, exist_ok=True)
        shutil.copytree(apex_dir / "original/META-INF", apex_dir / "build/apk/META-INF", dirs_exist_ok=True)
        run(["apktool", "b", "-j", "4", "-p", str(tmp / "fw"), str(apex_dir)])
        unsigned = apex_dir / f"dist/com.android.{kind}.apex"
        signed = tmp / f"signed-{kind}.apex"
        run(["signapk", "-a", "4096", "--align-file-size", str(cert_pem), str(cert_pk8), str(unsigned), str(signed)])
        run(["zipalign", "-c", "4096", str(signed)])
        shutil.copyfile(signed, cached)
        shutil.copyfile(cached, dest_apex)
        print(f"compat32 ({kind}): built, signed, and cached {cached.name}")


def main():
    p = argparse.ArgumentParser(description=__doc__)
    sub = p.add_subparsers(dest="cmd", required=True)
    e = sub.add_parser("extract")
    for n in ("image", "tree", "fs_config", "file_contexts"):
        e.add_argument(n, type=Path)
    vk = sub.add_parser("vaultkeeper")
    for n in ("source_fw", "target_fw", "payload", "fs_config", "file_contexts"):
        vk.add_argument(n, type=Path)
    g = sub.add_parser("graft-compat32")
    g.add_argument("kind", choices=("runtime", "i18n"))
    for n in ("source_apex", "arm32_apex", "dest_apex"):
        g.add_argument(n, type=Path)

    a = p.parse_args()
    if a.cmd == "extract":
        extract_ext4(a.image, a.tree, a.fs_config, a.file_contexts)
    elif a.cmd == "vaultkeeper":
        patch_bt_vaultkeeper(a.source_fw, a.target_fw, a.payload, a.fs_config, a.file_contexts)
    else:
        graft_compat32(a.kind, a.source_apex, a.arm32_apex, a.dest_apex)


if __name__ == "__main__":
    main()
