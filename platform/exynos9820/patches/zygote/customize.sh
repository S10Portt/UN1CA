# shellcheck disable=SC2034
SKIPUNZIP=1

if [ "$SOURCE_PLATFORM_SDK_VERSION" -lt 37 ]; then
    return 0
fi

# Linux 4.14 exposes cap_last_cap=37, while Android 17's libcap_rust.dylib.so
# queries capabilities up to CAP_CHECKPOINT_RESTORE (40). Redirect only
# libcap_rust's cap_get_bound import to libunica_zygote_cap.so.
LOG "- Installing libunica_zygote_cap.so and redirecting libcap_rust.dylib.so"
mkdir -p "$WORK_DIR/system/system/lib64" || return 1
cp "$MODPATH/payload/system/lib64/libunica_zygote_cap.so" \
    "$WORK_DIR/system/system/lib64/libunica_zygote_cap.so" || return 1
chmod 644 "$WORK_DIR/system/system/lib64/libunica_zygote_cap.so" || return 1
SET_METADATA "system" "system/lib64/libunica_zygote_cap.so" 0 0 644 "u:object_r:system_lib_file:s0" || return 1

python3 -B - "$WORK_DIR/system/system/lib64" "$MODPATH" <<'PY'
import hashlib
import json
import os
from pathlib import Path
import shutil
import subprocess
import sys
import tempfile

lib_dir = Path(sys.argv[1])
mod_dir = Path(sys.argv[2])
target = lib_dir / "libcap_rust.dylib.so"
helper = lib_dir / "libunica_zygote_cap.so"

def sha256(p: Path) -> str:
    return hashlib.sha256(p.read_bytes()).hexdigest()

seal = json.loads((mod_dir / "payload/helper.json").read_text())
if sha256(helper) != seal["helper_sha256"] or sha256(mod_dir / "source/zygote-cap-compat.c") != seal["source_sha256"]:
    raise SystemExit("zygote cap helper differs from sealed build")

syms = subprocess.check_output(["readelf", "--dyn-syms", "-W", str(target)], text=True)
if "__unica_zygote_cap_get_bound" in syms:
    print("libcap_rust.dylib.so already redirected")
    sys.exit(0)

expected = "b3b8e91d2b1e8d85e1e1596a7fec81f1f74bffd696fbe5a838dfcfcbc2a62fff"
if sha256(target) != expected:
    raise SystemExit(f"Unexpected libcap_rust.dylib.so SHA-256: {sha256(target)}")

with tempfile.TemporaryDirectory(prefix="unica-cap-", dir=lib_dir) as td:
    td_path = Path(td)
    imp = td_path / "imports"
    imp.write_text("cap_get_bound __unica_zygote_cap_get_bound\n")
    cand = td_path / target.name
    subprocess.run(["patchelf", "--rename-dynamic-symbols", str(imp), "--output", str(cand), str(target)], check=True)
    subprocess.run(["patchelf", "--add-needed", helper.name, "--page-size", "16384", str(cand)], check=True)
    new_syms = subprocess.check_output(["readelf", "--dyn-syms", "-W", str(cand)], text=True)
    if " UND cap_get_bound" in new_syms or "__unica_zygote_cap_get_bound" not in new_syms:
        raise SystemExit("Failed to redirect cap_get_bound in libcap_rust.dylib.so")
    os.chmod(cand, target.stat().st_mode & 0o777)
    os.replace(cand, target)
print("Redirected cap_get_bound -> __unica_zygote_cap_get_bound in libcap_rust.dylib.so")
PY

LOG "- Bounding libzygote.dylib.so capability drop mask to Linux 4.14 (0..37)"
python3 -B - "$WORK_DIR/system/system/lib64/libzygote.dylib.so" <<'PY' || return 1
import hashlib
from pathlib import Path
import sys

path = Path(sys.argv[1])
data = path.read_bytes()
before = bytes.fromhex("e9a340b2")  # mov x9, #0x1ffffffffff ((1 << 41) - 1)
after = bytes.fromhex("e99740b2")   # mov x9, #0x3fffffffff  ((1 << 38) - 1)
expected_sha = "167d6e02c9f6132c86620579c751260968876c6f0fc8f7305ac04e1d146a9b58"

if data.count(after) >= 1 and data.count(before) == 0:
    print("libzygote.dylib.so capability mask already bounded")
    sys.exit(0)

if hashlib.sha256(data).hexdigest() != expected_sha or data.count(before) != 1:
    raise SystemExit(f"Unexpected libzygote.dylib.so ({hashlib.sha256(data).hexdigest()})")

pos = data.index(before)
path.write_bytes(data[:pos] + after + data[pos + 4:])
print(f"Bounded libzygote.dylib.so capability mask at 0x{pos:x} (0..37)")
PY

if [ -f "$MODPATH/framework.jar/0001-Give-up-on-a-dead-native-app-zygote-after-12s.patch" ]; then
    APPLY_PATCH "system" "system/framework/framework.jar" \
        "$MODPATH/framework.jar/0001-Give-up-on-a-dead-native-app-zygote-after-12s.patch"
fi
