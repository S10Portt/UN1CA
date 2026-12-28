#!/usr/bin/env python3
# SPDX-License-Identifier: GPL-3.0-or-later
"""Merge Korean OKR OMC assets into the S10 prism and optics ext4 images."""
from __future__ import annotations

import copy
import hashlib
import json
import os
from pathlib import Path
import re
import shutil
import stat
import subprocess
import tarfile
import tempfile
import zipfile
import xml.etree.ElementTree as ET

KOREAN_NORMAL = ("SKC", "KTC", "LUC")
KOREAN_SINGLE = ("KOO",)
KOREAN_CODES = KOREAN_NORMAL + KOREAN_SINGLE
KOREAN_SALES_PATHS = KOREAN_NORMAL + tuple("single/" + code for code in KOREAN_SINGLE)
EXPECTED_NETBASED_KOO = ("SKC", "KTC", "LUC", "KOO")

FAKE_TIME = "1230735600"
FS_UUIDS = {
    "prism": "0d798691-7992-4be0-9977-203d2e948cc1",
    "optics": "1b148f4f-3538-480a-b784-cafce053661c",
}
FS_INODES = {"prism": 4096, "optics": 1024}
FS_FEATURES = (
    "ext_attr,dir_index,filetype,extent,flex_bg,sparse_super,large_file,"
    "huge_file,uninit_bg,dir_nlink,extra_isize"
)

SYSTEM_FILE = "u:object_r:system_file:s0"
VENDOR_CONFIGS = "u:object_r:vendor_configs_file:s0"
VENDOR_FILE = "u:object_r:vendor_file:s0"


def sha256(path):
    with Path(path).open("rb") as stream:
        return hashlib.file_digest(stream, "sha256").hexdigest()


def _run(command, env=None):
    result = subprocess.run(command, env=env, capture_output=True, text=True)
    if result.returncode:
        output = (result.stdout + result.stderr).strip()
        raise ValueError(f"command failed ({result.returncode}): {' '.join(map(str, command))}: {output}")
    return result


def _tools_bin(repo):
    tools = Path(repo) / "out/tools/bin"
    for name in ("fsck.erofs", "simg2img", "mke2fs.android", "mke2fs.conf"):
        if not (tools / name).is_file():
            raise ValueError(f"missing S10 auxiliary build tool: {tools / name}")
    return tools


def _debugfs():
    for candidate in ("/usr/sbin/debugfs", "/sbin/debugfs", shutil.which("debugfs")):
        if candidate and Path(candidate).is_file():
            return str(candidate)
    raise ValueError("debugfs is required to build the S10 auxiliary images")


def _e2fsck():
    for candidate in ("/usr/sbin/e2fsck", "/sbin/e2fsck", shutil.which("e2fsck")):
        if candidate and Path(candidate).is_file():
            return str(candidate)
    raise ValueError("e2fsck is required to verify the S10 auxiliary images")


def _tar_path(archive, manifest, work):
    spec = manifest["korean_csc"]
    archive = Path(archive)
    work = Path(work)
    expected_tar_sha = spec["csc_tar"]["sha256"]
    with archive.open("rb") as stream:
        zip_header = stream.read(4).startswith(b"PK")
    if zip_header:
        if sha256(archive) != spec["source"]["sha256"]:
            raise ValueError("Korean CSC source ZIP hash mismatch")
        target = work / "csc.tar"
        member = spec["csc_tar"]["name"]
        digest = hashlib.sha256()
        with zipfile.ZipFile(archive) as z:
            if member not in z.namelist():
                raise ValueError("missing Korean CSC tar in source ZIP: " + member)
            with z.open(member) as source, target.open("wb") as output:
                for chunk in iter(lambda: source.read(1024 * 1024), b""):
                    digest.update(chunk)
                    output.write(chunk)
        if digest.hexdigest() != expected_tar_sha:
            raise ValueError("Korean CSC tar hash mismatch")
        return target
    if sha256(archive) != expected_tar_sha:
        raise ValueError("Korean CSC tar hash mismatch")
    return archive


def _extract_tar_member(tar_path, name, destination):
    found = []
    with tarfile.open(tar_path, "r:") as archive:
        for member in archive:
            if Path(member.name).name == name:
                found.append(member)
        if len(found) != 1 or not found[0].isfile():
            raise ValueError("missing/duplicate source image: " + name)
        source = archive.extractfile(found[0])
        if source is None:
            raise ValueError("unreadable source image: " + name)
        with Path(destination).open("wb") as output:
            shutil.copyfileobj(source, output)


def extract_source_trees(csc_source, manifest, work, repo):
    """Return extracted prism/optics EROFS roots from the pinned Korean CSC source."""
    tools = _tools_bin(repo)
    lz4 = shutil.which("lz4")
    if not lz4:
        raise ValueError("lz4 is required to extract the Korean CSC source images")
    work = Path(work)
    work.mkdir(parents=True, exist_ok=True)
    tar_path = _tar_path(csc_source, manifest, work)
    trees = {}
    for part in ("prism", "optics"):
        compressed = work / f"{part}.img.lz4"
        sparse = work / f"{part}.sparse"
        raw = work / f"{part}.erofs"
        extracted = work / f"{part}_root"
        _extract_tar_member(tar_path, f"{part}.img.lz4", compressed)
        with sparse.open("wb") as output:
            result = subprocess.run([lz4, "-dc", str(compressed)], stdout=output, stderr=subprocess.PIPE)
        if result.returncode:
            raise ValueError("lz4 decompression failed for " + part)
        compressed.unlink()
        _run([str(tools / "simg2img"), str(sparse), str(raw)])
        sparse.unlink()
        result = subprocess.run(
            [str(tools / "fsck.erofs"), f"--extract={extracted}",
             "--preserve-perms", "--no-preserve-owner", str(raw)],
            capture_output=True, text=True,
        )
        if result.returncode or not extracted.is_dir():
            raise ValueError(f"EROFS extraction failed for {part}: {(result.stdout + result.stderr).strip()}")
        raw.unlink()
        trees[part] = extracted
    prism = trees["prism"]
    for path in ("etc/carriers/KTC", "etc/carriers/LUC", "etc/carriers/SKC",
                 "etc/carriers/single/KOO", "media/carriers/KTC",
                 "media/carriers/LUC", "media/carriers/SKC",
                 "media/carriers/single/KOO", "sipdb/SwiftKey/ko",
                 "etc/sales_code_list.dat", "etc/omc_data.json",
                 "etc/SW_Configuration.xml"):
        if not (prism / path).exists():
            raise ValueError("Korean CSC prism source lacks " + path)
    optics = trees["optics"]
    for code in KOREAN_CODES:
        path = ("configs/carriers/single/" if code in KOREAN_SINGLE else "configs/carriers/") + code + "/conf"
        if not (optics / path).is_dir():
            raise ValueError("Korean CSC optics source lacks " + path)
    return trees


def merge_sales_code_list(existing, source):
    source_lines = [line.strip() for line in source.splitlines() if line.strip()]
    wanted = [line for line in source_lines if line in set(KOREAN_SALES_PATHS)]
    if set(wanted) != set(KOREAN_SALES_PATHS):
        raise ValueError("Korean source sales_code_list.dat is incomplete")
    lines = [line.strip() for line in existing.splitlines() if line.strip()]
    for line in wanted:
        if line not in lines:
            lines.append(line)
    return "\n".join(lines) + "\n"


def merge_omc_data(existing, source):
    target = json.loads(existing)
    korean = json.loads(source)
    source_lists = korean.get("sales_code_list", {})
    if not set(KOREAN_NORMAL) <= set(source_lists.get("normal", [])):
        raise ValueError("Korean source omc_data.json lacks normal sales codes")
    if not set(KOREAN_SINGLE) <= set(source_lists.get("single", [])):
        raise ValueError("Korean source omc_data.json lacks single sales code")
    netbased = korean.get("netbased_code_list", {}).get("KOO")
    if list(netbased or []) != list(EXPECTED_NETBASED_KOO):
        raise ValueError("unexpected Korean KOO netbased mapping")

    lists = target.get("sales_code_list")
    if not isinstance(lists, dict):
        raise ValueError("target omc_data.json lacks sales_code_list")
    for key, values in (("normal", KOREAN_NORMAL), ("single", KOREAN_SINGLE)):
        current = lists.get(key)
        if not isinstance(current, list):
            raise ValueError("target omc_data.json lacks sales_code_list." + key)
        lists[key] = sorted(set(current) | set(values))
    target_netbased = target.get("netbased_code_list")
    if not isinstance(target_netbased, dict):
        target_netbased = {}
        target["netbased_code_list"] = target_netbased
    if "KOO" in target_netbased and list(target_netbased["KOO"]) != list(EXPECTED_NETBASED_KOO):
        raise ValueError("target omc_data.json has a conflicting KOO netbased mapping")
    target_netbased["KOO"] = list(EXPECTED_NETBASED_KOO)
    return json.dumps(target, ensure_ascii=False, indent=4) + "\n"


def _customer_code(element):
    match = re.fullmatch(r"/Customer/([A-Z0-9]+)/customer\.xml", element.get("src", ""))
    if not match:
        raise ValueError("unexpected CustomerData src: " + str(element.get("src")))
    return match.group(1)


def merge_sw_configuration(existing, source):
    target = ET.fromstring(existing)
    korean = ET.fromstring(source)
    target_customers = target.find("CustomerDataSet")
    korean_customers = korean.find("CustomerDataSet")
    target_omc = target.find("OmcInfo")
    korean_omc = korean.find("OmcInfo")
    if target_customers is None or korean_customers is None or target_omc is None or korean_omc is None:
        raise ValueError("SW_Configuration.xml lacks CustomerDataSet or OmcInfo")

    source_customer = {_customer_code(item): item for item in korean_customers.findall("CustomerData")}
    source_omc = {}
    for item in korean_omc.findall("OmcCode"):
        code = item.findtext("CustomerCode")
        if code:
            source_omc[code] = item
    if not set(KOREAN_CODES) <= set(source_customer) or not set(KOREAN_CODES) <= set(source_omc):
        raise ValueError("Korean source SW_Configuration.xml is incomplete")

    existing_customers = {_customer_code(item) for item in target_customers.findall("CustomerData")}
    for code in KOREAN_CODES:
        if code not in existing_customers:
            target_customers.append(copy.deepcopy(source_customer[code]))
    existing_omc = {item.findtext("CustomerCode") for item in target_omc.findall("OmcCode")}
    for code in KOREAN_CODES:
        if code not in existing_omc:
            target_omc.append(copy.deepcopy(source_omc[code]))

    count = target_customers.find("NbCustomer")
    if count is None:
        raise ValueError("SW_Configuration.xml lacks NbCustomer")
    count.text = str(len(target_customers.findall("CustomerData")))

    ET.indent(target, space="    ")
    return ET.tostring(target, encoding="utf-8", xml_declaration=True) + b"\n"


def label_for(partition, path):
    relative = path.strip("/")
    absolute = "/" + relative if relative else "/"
    if partition == "prism":
        if absolute == "/etc/carriers" or absolute.startswith("/etc/carriers/"):
            return VENDOR_CONFIGS
        return SYSTEM_FILE
    if partition == "optics":
        if absolute == "/configs" or absolute.startswith("/configs/"):
            return VENDOR_CONFIGS
        return VENDOR_FILE
    raise ValueError("unsupported auxiliary partition: " + partition)


def _write_preserve_mode(path, data):
    path = Path(path)
    mode = stat.S_IMODE(path.stat().st_mode)
    path.write_bytes(data)
    os.chmod(path, mode)


def _copy_korean_tree(source_root, partition, staging):
    if partition == "prism":
        base = Path("etc/carriers")
        origins = [(code, base / code) for code in KOREAN_NORMAL]
        origins.append(("KOO", base / "single" / "KOO"))
        media = Path("media/carriers")
        origins.extend((code, media / code) for code in KOREAN_NORMAL)
        origins.append(("KOO", media / "single" / "KOO"))
        origins.append(("ko", Path("sipdb/SwiftKey/ko")))
    elif partition == "optics":
        base = Path("configs/carriers")
        origins = [(code, base / code) for code in KOREAN_NORMAL]
        origins.append(("KOO", base / "single" / "KOO"))
    else:
        raise ValueError("unsupported auxiliary partition: " + partition)
    for code, relative in origins:
        source = Path(source_root) / relative
        destination = Path(staging) / relative
        if not source.is_dir():
            raise ValueError(f"missing Korean OMC directory for {code}: {source}")
        if destination.exists():
            raise ValueError(f"Korean OMC path already exists in base image: /{relative}")
        destination.parent.mkdir(parents=True, exist_ok=True)
        shutil.copytree(source, destination, copy_function=shutil.copy2, symlinks=True)


def _lte_connections_dir(repo=None):
    base = Path(repo) if repo is not None else Path(__file__).resolve().parents[2]
    return base / "target/beyond1lte/auxiliary/korean_lte_connections"


def replace_customer_connections(customer_xml, lte_connections_xml):
    matches = list(re.finditer(r"<Connections>.*?</Connections>", customer_xml, re.S))
    if len(matches) != 1:
        raise ValueError(f"Expected 1 <Connections> block in customer.xml, found {len(matches)}")
    replacement = lte_connections_xml.strip()
    if not (replacement.startswith("<Connections>") and replacement.endswith("</Connections>")):
        raise ValueError("Invalid LTE <Connections> template")
    updated = customer_xml[:matches[0].start()] + replacement + customer_xml[matches[0].end():]
    if "5g.sktelecom.com" in updated:
        raise ValueError("5G SKT APN still present after LTE replacement")
    return updated


def apply_korean_lte_apns(staging, repo=None):
    """Replace 5G carrier APNs in Korean customer.xml files with stock S10+ LTE APNs."""
    staging = Path(staging)
    conn_dir = _lte_connections_dir(repo)
    replaced = 0
    for code in KOREAN_CODES:
        rel = (
            Path("configs/carriers/single") / code / "conf/customer.xml"
            if code in KOREAN_SINGLE
            else Path("configs/carriers") / code / "conf/customer.xml"
        )
        customer_path = staging / rel
        if not customer_path.is_file():
            continue
        template_path = conn_dir / f"{code}.xml"
        if not template_path.is_file():
            raise ValueError(f"Missing Korean LTE Connections template: {template_path}")
        original = customer_path.read_text(encoding="utf-8")
        updated = replace_customer_connections(original, template_path.read_text(encoding="utf-8"))
        _write_preserve_mode(customer_path, updated.encode("utf-8"))
        replaced += 1
    return replaced


def stage_partition(base_image, partition, source_root, staging, repo=None):
    staging = Path(staging)
    if staging.exists():
        shutil.rmtree(staging)
    staging.mkdir(parents=True)
    result = subprocess.run(
        [_debugfs(), "-R", f"rdump / {staging}", str(base_image)],
        capture_output=True, text=True,
    )
    if result.returncode or not any(staging.iterdir()):
        raise ValueError(f"failed to unpack {partition} base image: {(result.stdout + result.stderr).strip()}")
    lost_found = staging / "lost+found"
    if lost_found.is_dir():
        shutil.rmtree(lost_found)
    elif lost_found.exists():
        lost_found.unlink()

    _copy_korean_tree(source_root, partition, staging)
    if partition == "optics":
        apply_korean_lte_apns(staging, repo=repo)
    if partition == "prism":
        source = Path(source_root) / "etc"
        target = staging / "etc"
        _write_preserve_mode(
            target / "sales_code_list.dat",
            merge_sales_code_list(
                (target / "sales_code_list.dat").read_text(encoding="utf-8"),
                (source / "sales_code_list.dat").read_text(encoding="utf-8"),
            ).encode("utf-8"),
        )
        _write_preserve_mode(
            target / "omc_data.json",
            merge_omc_data(
                (target / "omc_data.json").read_text(encoding="utf-8"),
                (source / "omc_data.json").read_text(encoding="utf-8"),
            ).encode("utf-8"),
        )
        _write_preserve_mode(
            target / "SW_Configuration.xml",
            merge_sw_configuration(
                (target / "SW_Configuration.xml").read_bytes(),
                (source / "SW_Configuration.xml").read_bytes(),
            ),
        )
    return staging


def _paths_in(staging):
    staging = Path(staging)
    result = ["/", "/lost+found"]
    for base, dirs, files in os.walk(staging):
        dirs.sort()
        files.sort()
        relative = Path(base).relative_to(staging)
        for name in dirs + files:
            result.append("/" + (relative / name).as_posix())
    return sorted(set(result))


def build_ext4(staging, image_path, partition, size_bytes, repo):
    if size_bytes <= 0 or size_bytes % 4096:
        raise ValueError("invalid ext4 image size")
    tools = _tools_bin(repo)
    image_path = Path(image_path)
    image_path.parent.mkdir(parents=True, exist_ok=True)
    with image_path.open("wb") as output:
        output.truncate(0)
    env = os.environ.copy()
    env.update({
        "E2FSPROGS_FAKE_TIME": FAKE_TIME,
        "MKE2FS_CONFIG": str(tools / "mke2fs.conf"),
        "LC_ALL": "C",
    })
    blocks = size_bytes // 4096
    _run([
        str(tools / "mke2fs.android"), "-q", "-F", "-t", "ext4",
        "-b", "4096", "-I", "256", "-N", str(FS_INODES[partition]),
        "-m", "0", "-L", partition, "-M", "/" + partition,
        "-U", FS_UUIDS[partition],
        "-E", f"hash_seed={FS_UUIDS[partition]},nodiscard,root_owner=0:0",
        "-O", "none," + FS_FEATURES,
        "-d", str(staging), str(image_path), str(blocks),
    ], env=env)

    labels = sorted({label_for(partition, path) for path in _paths_in(staging)})
    label_files = {}
    try:
        for label in labels:
            handle = tempfile.NamedTemporaryFile(dir=str(image_path.parent), prefix=".label-", delete=False)
            handle.write(label.encode("ascii") + b"\0")
            handle.close()
            label_files[label] = handle.name
        commands = []
        for path in _paths_in(staging):
            if '"' in path or "\n" in path:
                raise ValueError("unsupported path character: " + repr(path))
            commands.append(f'sif "{path}" uid 0')
            commands.append(f'sif "{path}" gid 0')
            commands.append(f'ea_set -f "{label_files[label_for(partition, path)]}" "{path}" security.selinux')
            commands.append(f'sif "{path}" atime {FAKE_TIME}')
            commands.append(f'sif "{path}" mtime {FAKE_TIME}')
            commands.append(f'sif "{path}" ctime {FAKE_TIME}')
        with tempfile.NamedTemporaryFile("w", dir=str(image_path.parent), prefix=".debugfs-", delete=False) as handle:
            handle.write("\n".join(commands) + "\n")
            command_file = handle.name
        try:
            _run([_debugfs(), "-w", "-f", command_file, str(image_path)], env=env)
        finally:
            Path(command_file).unlink(missing_ok=True)
    finally:
        for name in label_files.values():
            Path(name).unlink(missing_ok=True)

    check = subprocess.run([_e2fsck(), "-fn", str(image_path)], capture_output=True, text=True)
    if check.returncode:
        raise ValueError(f"e2fsck rejected {partition}: {(check.stdout + check.stderr).strip()}")
    if image_path.stat().st_size != size_bytes:
        raise ValueError(f"{partition} image size mismatch")
    return image_path


def build_images(base_prism, base_optics, csc_source, output_prism, output_optics,
                 manifest, work, repo):
    work = Path(work)
    work.mkdir(parents=True, exist_ok=True)
    trees = extract_source_trees(csc_source, manifest, work / "source", repo)
    for part, base, output in (
        ("prism", base_prism, output_prism),
        ("optics", base_optics, output_optics),
    ):
        staging = stage_partition(base, part, trees[part], work / ("stage-" + part), repo=repo)
        build_ext4(staging, output, part, manifest["partitions"][part]["image_bytes"], repo)


def upgrade_optics_lte_apns(optics_image, output_image, size_bytes, work, repo):
    """Deterministically upgrade an existing merged Korean optics.img with S10+ LTE APNs."""
    staging = Path(work) / "stage-optics-lte"
    if staging.exists():
        shutil.rmtree(staging)
    staging.mkdir(parents=True)
    result = subprocess.run(
        [_debugfs(), "-R", f"rdump / {staging}", str(optics_image)],
        capture_output=True, text=True,
    )
    if result.returncode or not any(staging.iterdir()):
        raise ValueError(f"failed to unpack optics image: {(result.stdout + result.stderr).strip()}")
    lost_found = staging / "lost+found"
    if lost_found.is_dir():
        shutil.rmtree(lost_found)
    elif lost_found.exists():
        lost_found.unlink()
    replaced = apply_korean_lte_apns(staging, repo=repo)
    if replaced != len(KOREAN_CODES):
        raise ValueError(f"Expected {len(KOREAN_CODES)} Korean customer.xml files, replaced {replaced}")
    return build_ext4(staging, output_image, "optics", size_bytes, repo)
