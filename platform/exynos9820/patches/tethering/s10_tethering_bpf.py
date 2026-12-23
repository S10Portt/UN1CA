#!/usr/bin/env python3
# SPDX-License-Identifier: GPL-3.0-or-later
"""Prepare Android 17 Tethering BPF objects and ringbuf-stubbed APEX for Linux 4.14.

Uses only Python stdlib + host debugfs/e2fsck/avbtool/signapk (no external Python deps).
"""
from __future__ import annotations

from array import array
import hashlib
import os
from pathlib import Path
import re
import shutil
import struct
import subprocess
import sys
import tempfile
import zipfile


MOVX_RET = bytes.fromhex("e0031faac0035fd6")  # mov x0, xzr; ret
MOVW_RET = bytes.fromhex("e0031f2ac0035fd6")  # mov w0, wzr; ret
RET_RET = bytes.fromhex("c0035fd6c0035fd6")   # ret; ret
PACIASP = 0xD503233F
EXPECTED_CAPEX_SHA256 = "540ee27099939f2d1e698228ced265b2505dca1f82af2d785c43b37e0c2b652d"
EM_AARCH64 = 183
EM_BPF = 247


def _sha256_file(path: Path) -> str:
    digest = hashlib.sha256()
    with path.open("rb") as stream:
        for chunk in iter(lambda: stream.read(4 * 1024 * 1024), b""):
            digest.update(chunk)
    return digest.hexdigest()


def _find_tool(name: str, extra_dirs: list[Path]) -> str:
    for d in extra_dirs:
        p = d / name
        if p.is_file() and os.access(p, os.X_OK):
            return str(p)
    found = shutil.which(name)
    if found:
        return found
    for prefix in ("/usr/sbin", "/sbin", "/usr/bin", "/bin"):
        p = Path(prefix) / name
        if p.is_file() and os.access(p, os.X_OK):
            return str(p)
    raise FileNotFoundError(f"Required tool not found: {name}")


def _elf64_sections(data: bytes, machine: int = EM_AARCH64) -> list[dict]:
    if data[:6] != b"\x7fELF\x02\x01" or struct.unpack_from("<H", data, 18)[0] != machine:
        name = {EM_AARCH64: "AArch64", EM_BPF: "eBPF"}.get(machine, str(machine))
        raise ValueError(f"Expected little-endian {name} ELF64")
    shoff = struct.unpack_from("<Q", data, 40)[0]
    shentsize, shnum, shstrndx = struct.unpack_from("<HHH", data, 58)
    raw = []
    for i in range(shnum):
        fields = struct.unpack_from("<IIQQQQIIQQ", data, shoff + i * shentsize)
        raw.append({
            "index": i,
            "sh_name": fields[0],
            "sh_type": fields[1],
            "sh_flags": fields[2],
            "sh_addr": fields[3],
            "sh_offset": fields[4],
            "sh_size": fields[5],
            "sh_link": fields[6],
            "sh_info": fields[7],
            "sh_addralign": fields[8],
            "sh_entsize": fields[9],
        })
    strtab = raw[shstrndx]
    sdata = data[strtab["sh_offset"]:strtab["sh_offset"] + strtab["sh_size"]]
    for sec in raw:
        end = sdata.find(b"\0", sec["sh_name"])
        sec["name"] = sdata[sec["sh_name"]:end].decode("utf-8", "replace")
    return raw


def _elf64_symbols(data: bytes, secs: list[dict], sec_name: str) -> list[dict]:
    sym_sec = next((s for s in secs if s["name"] == sec_name), None)
    if sym_sec is None:
        return []
    str_sec = secs[sym_sec["sh_link"]]
    sdata = data[str_sec["sh_offset"]:str_sec["sh_offset"] + str_sec["sh_size"]]
    entsize = sym_sec["sh_entsize"] or 24
    out = []
    for off in range(sym_sec["sh_offset"], sym_sec["sh_offset"] + sym_sec["sh_size"], entsize):
        st_name, st_info, st_other, st_shndx, st_value, st_size = struct.unpack_from("<IBBHQQ", data, off)
        end = sdata.find(b"\0", st_name)
        name = sdata[st_name:end].decode("utf-8", "replace")
        out.append({"name": name, "shndx": st_shndx, "value": st_value, "size": st_size})
    return out


def _elf64_segments(data: bytes):
    phoff = struct.unpack_from("<Q", data, 32)[0]
    phentsize, phnum = struct.unpack_from("<HH", data, 54)
    for i in range(phnum):
        p_type, p_flags, p_offset, p_vaddr, _, p_filesz, _, _ = struct.unpack_from(
            "<IIQQQQQQ", data, phoff + i * phentsize
        )
        if p_type == 1:  # PT_LOAD
            yield p_flags, p_offset, p_vaddr, p_filesz


def _va_to_off(data: bytes, va: int) -> int:
    for _, off, vaddr, filesz in _elf64_segments(data):
        if vaddr <= va < vaddr + filesz:
            return off + (va - vaddr)
    raise ValueError(f"Virtual address not in PT_LOAD: {va:#x}")


def _patch_netd_bpf(netd_bytes: bytes) -> bytes:
    """Relax 5.4 25Q2 stats BPF program max_api_level from < 65536 to 65536."""
    P_SZ = 180
    secs = _elf64_sections(netd_bytes, EM_BPF)
    progs = next((s for s in secs if s["name"] == ".android_progs"), None)
    if progs is None:
        raise ValueError("Missing .android_progs in netd.o")
    syms = _elf64_symbols(netd_bytes, secs, ".symtab")
    want = {
        sym["value"]: sym["name"]
        for sym in syms
        if sym["shndx"] == progs["index"]
        and sym["size"] == P_SZ
        and re.fullmatch(r"(in|e)gress_stats_5_4_25q2_def", sym["name"])
    }
    if len(want) != 2:
        raise ValueError(f"Expected 2 5.4 25Q2 stats programs in netd.o, found: {want}")
    out = bytearray(netd_bytes)
    for st_val, name in sorted(want.items()):
        off = progs["sh_offset"] + st_val + 32
        mina, maxa = struct.unpack_from("<2i", out, off - 4)
        if maxa >= 65536:
            raise ValueError(f"Unexpected max_api_level for {name}: {maxa}")
        struct.pack_into("<i", out, off, 65536)
        print(f"netd.o: {name} max_api {maxa} -> 65536 @ {off:#x}")
    return bytes(out)


def _find_adrp_add_xrefs(data: bytes, target_va: int) -> list[int]:
    target_page = target_va & ~0xFFF
    target_off = target_va & 0xFFF
    hits = []
    for flags, off, va, filesz in _elf64_segments(data):
        if not (flags & 1):
            continue
        words = array("I", data[off:off + (filesz // 4) * 4])
        if sys.byteorder != "little":
            words.byteswap()
        n = len(words)
        for i, insn in enumerate(words):
            if (insn & 0x9F000000) != 0x90000000:
                continue
            rd = insn & 31
            imm = ((insn >> 29) & 3) | (((insn >> 5) & 0x7FFFF) << 2)
            if imm & (1 << 20):
                imm -= 1 << 21
            page = ((va + 4 * i) & ~0xFFF) + (imm << 12)
            if page != target_page:
                continue
            for k in range(i + 1, min(n, i + 32)):
                y = words[k]
                if (y & 0xFFC00000) == 0x91000000 and ((y >> 5) & 31) == rd and ((y >> 10) & 0xFFF) == target_off:
                    hits.append(va + 4 * i)
                    break
                if (y & 0x9F00001F) == (0x90000000 | rd):
                    break
    return hits


def _patch_libservice_connectivity(lsc_bytes: bytes) -> bytes:
    """Stub BPF ringbuf consumers (LocalNetEventHandler / LoopbackEventHandler) for kernels without ringbuf."""
    secs = _elf64_sections(lsc_bytes)
    dynsym = {s["name"]: s["value"] for s in _elf64_symbols(lsc_bytes, secs, ".dynsym") if s["value"]}

    def one(pat: str) -> int:
        matches = sorted({v for k, v in dynsym.items() if re.search(pat, k)})
        if len(matches) != 1:
            raise ValueError(f"Expected 1 symbol matching {pat}, found {matches}")
        return matches[0]

    msg_va = None
    for _, off, va, filesz in _elf64_segments(lsc_bytes):
        idx = lsc_bytes[off:off + filesz].find(b"\0Failed to get local net event ring buffer.\0")
        if idx >= 0:
            msg_va = va + idx + 1
            break
    if msg_va is None:
        raise ValueError("Missing local net ringbuf error string in libservice-connectivity.so")
    refs = _find_adrp_add_xrefs(lsc_bytes, msg_va)
    if len(refs) != 1:
        raise ValueError(f"Expected 1 xref to ringbuf string, found {refs}")
    ref_va = refs[0]
    ref_off = _va_to_off(lsc_bytes, ref_va)
    fn_va = None
    for back in range(4, 0x400, 4):
        w = struct.unpack_from("<I", lsc_bytes, ref_off - back)[0]
        if w == PACIASP:
            fn_va = ref_va - back
            break
    if fn_va is None:
        raise ValueError(f"Failed to locate paciasp entry before {ref_va:#x}")

    targets = [
        (fn_va, MOVX_RET, "nativeGetLocalNetAccessRingbufFd"),
        (one(r"LoopbackEventHandler\w*GetPoller"), MOVX_RET, "LoopbackEventHandler::GetPoller"),
        (one(r"LoopbackEventHandler\d*Start"), MOVW_RET, "LoopbackEventHandler::Start"),
        (one(r"LoopbackEventHandler\d*Stop"), RET_RET, "LoopbackEventHandler::Stop"),
    ]
    out = bytearray(lsc_bytes)
    for va, new_bytes, name in targets:
        off = _va_to_off(lsc_bytes, va)
        out[off:off + 8] = new_bytes
        print(f"libservice-connectivity: {name} @ {va:#x} stubbed")
    return bytes(out)


def main() -> int:
    if len(sys.argv) != 8:
        raise SystemExit(
            "usage: s10_tethering_bpf.py TETHERING_CAPEX OUT_NETD_O OUT_LIBBPF OUT_APEX "
            "PAYLOAD_KEY CONTAINER_CERT CONTAINER_PK8"
        )
    src_capex = Path(sys.argv[1])
    if _sha256_file(src_capex) != EXPECTED_CAPEX_SHA256:
        raise SystemExit(f"unexpected Tethering compressed APEX SHA-256: {src_capex}")
    out_netd = Path(sys.argv[2])
    out_libbpf = Path(sys.argv[3])
    out_apex = Path(sys.argv[4])
    payload_key = Path(sys.argv[5])
    container_cert = Path(sys.argv[6])
    container_pk8 = Path(sys.argv[7])

    tools_dir = Path(os.environ.get("TOOLS_DIR", ""))
    extra = [tools_dir] if tools_dir.is_dir() else []
    debugfs = _find_tool("debugfs", extra)
    e2fsck = _find_tool("e2fsck", extra)
    avbtool = _find_tool("avbtool", extra)
    signapk = _find_tool("signapk", extra)

    with tempfile.TemporaryDirectory(prefix="s10-teth-bpf-") as td:
        td_path = Path(td)
        orig_apex = td_path / "original_apex"
        with zipfile.ZipFile(src_capex) as z1:
            if "original_apex" in z1.namelist():
                with z1.open("original_apex") as s, orig_apex.open("wb") as d:
                    shutil.copyfileobj(s, d, 4 * 1024 * 1024)
            else:
                shutil.copyfile(src_capex, orig_apex)

        payload_img = td_path / "apex_payload.img"
        with zipfile.ZipFile(orig_apex) as z2:
            manifest_bytes = z2.read("apex_manifest.pb")
            with z2.open("apex_payload.img") as s, payload_img.open("wb") as d:
                shutil.copyfileobj(s, d, 4 * 1024 * 1024)

        def dbg(cmd: str) -> str:
            r = subprocess.run([debugfs, "-R", cmd, str(payload_img)], capture_output=True, text=True, check=True)
            return r.stdout

        # 1. Extract and patch netd.o + copy libbpf.so
        netd_raw = td_path / "netd.o"
        libbpf_raw = td_path / "libbpf.so"
        lsc_raw = td_path / "libservice-connectivity.so"
        for src_p, dst_p in (
            ("/etc/bpf/mainline/netd.o", netd_raw),
            ("/lib64/libbpf.so", libbpf_raw),
            ("/lib64/libservice-connectivity.so", lsc_raw),
        ):
            dbg(f"dump {src_p} {dst_p}")

        patched_netd = _patch_netd_bpf(netd_raw.read_bytes())
        out_netd.parent.mkdir(parents=True, exist_ok=True)
        out_netd.write_bytes(patched_netd)
        out_libbpf.parent.mkdir(parents=True, exist_ok=True)
        shutil.copyfile(libbpf_raw, out_libbpf)

        # 2. Patch libservice-connectivity.so and write modified 4 KiB blocks in place into ext4 payload
        old_lsc = lsc_raw.read_bytes()
        new_lsc = _patch_libservice_connectivity(old_lsc)

        subprocess.run([avbtool, "erase_footer", "--image", str(payload_img)], check=True, capture_output=True)

        files: list[str] = []
        owner: dict[int, list[str]] = {}

        def walk(dpath: str) -> None:
            for line in dbg(f"ls -p {dpath}").splitlines():
                parts = line.split("/")
                if len(parts) < 7 or parts[5] in (".", "..", ""):
                    continue
                full = dpath.rstrip("/") + "/" + parts[5]
                if parts[2].startswith("04"):
                    walk(full)
                elif parts[2].startswith("10"):
                    files.append(full)

        walk("/")
        for fp in files:
            for blk in dbg(f"blocks {fp}").split():
                owner.setdefault(int(blk), []).append(fp)

        tgt = "/lib64/libservice-connectivity.so"
        lmap: dict[int, int] = {}
        for m in re.finditer(r"(\d+)\s*-\s*(\d+)\s+(\d+)\s*-\s*(\d+)\s+(\d+)", dbg(f"ex {tgt}")):
            l0, l1, p0 = int(m.group(1)), int(m.group(2)), int(m.group(3))
            for k in range(l1 - l0 + 1):
                lmap[l0 + k] = p0 + k

        with payload_img.open("r+b") as fh:
            for lb in sorted({o // 4096 for o in range(len(old_lsc)) if old_lsc[o] != new_lsc[o]}):
                pb = lmap[lb]
                if owner.get(pb) != [tgt]:
                    raise RuntimeError(f"Block {pb} (logical {lb}) not exclusively owned by {tgt}: {owner.get(pb)}")
                chunk_old = old_lsc[lb * 4096:(lb + 1) * 4096]
                chunk_new = new_lsc[lb * 4096:(lb + 1) * 4096]
                fh.seek(pb * 4096)
                if fh.read(len(chunk_old)) != chunk_old:
                    raise RuntimeError(f"Payload block {pb} readback mismatch before write")
                fh.seek(pb * 4096)
                fh.write(chunk_new)

        chk_lsc = td_path / "chk.so"
        dbg(f"dump {tgt} {chk_lsc}")
        if chk_lsc.read_bytes() != new_lsc:
            raise RuntimeError("Patched libservice-connectivity.so readback verification failed")
        subprocess.run([e2fsck, "-fn", str(payload_img)], check=True, capture_output=True)

        # 3. Re-add AVB hashtree footer and extract apex_pubkey
        salt = hashlib.sha256(manifest_bytes).hexdigest()
        pubkey_path = td_path / "apex_pubkey"
        subprocess.run([
            avbtool, "add_hashtree_footer",
            "--do_not_generate_fec",
            "--algorithm", "SHA256_RSA4096",
            "--hash_algorithm", "sha256",
            "--key", str(payload_key),
            "--prop", "apex.key:com.android.tethering",
            "--salt", salt,
            "--image", str(payload_img),
        ], check=True, capture_output=True)
        subprocess.run([
            avbtool, "verify_image", "--image", str(payload_img),
        ], check=True, capture_output=True)
        subprocess.run([
            avbtool, "extract_public_key", "--key", str(payload_key), "--output", str(pubkey_path),
        ], check=True, capture_output=True)

        # 4. Repack uncompressed APEX container and sign with platform cert (4096-aligned)
        unsigned_apex = td_path / "unsigned.apex"
        payload_bytes = payload_img.read_bytes()
        pubkey_bytes = pubkey_path.read_bytes()
        with zipfile.ZipFile(orig_apex) as zin, zipfile.ZipFile(unsigned_apex, "w") as zout:
            for info in zin.infolist():
                if info.filename.startswith("META-INF/"):
                    continue
                zi = zipfile.ZipInfo(info.filename, date_time=info.date_time)
                zi.compress_type = (
                    zipfile.ZIP_STORED
                    if info.filename in ("apex_payload.img", "apex_pubkey", "apex_manifest.pb")
                    else info.compress_type
                )
                zi.external_attr = info.external_attr
                if info.filename == "apex_payload.img":
                    zout.writestr(zi, payload_bytes)
                elif info.filename == "apex_pubkey":
                    zout.writestr(zi, pubkey_bytes)
                else:
                    zout.writestr(zi, zin.read(info.filename))

        out_apex.parent.mkdir(parents=True, exist_ok=True)
        subprocess.run([
            signapk, "-a", "4096", "--align-file-size",
            str(container_cert), str(container_pk8),
            str(unsigned_apex), str(out_apex),
        ], check=True, capture_output=True)
        print(f"Signed ringbuf-stubbed Tethering APEX: {out_apex.name} ({out_apex.stat().st_size} bytes)")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
