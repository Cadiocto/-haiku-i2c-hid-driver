#!/usr/bin/env python3
"""Create and validate the guarded RenkuOS I2C-HID driver package."""
from __future__ import annotations

import hashlib
from pathlib import Path
from zipfile import ZIP_DEFLATED, ZipFile

ROOT = Path("out")
ARCHIVE = ROOT / "RenkuOS-i2c-hid-PR1019-hrev60072-631-x86_64.zip"
NAMES = ["i2c_hid", "install.sh", "restore.sh", "BUILD_INFO.txt", "SHA256SUMS"]

for name in NAMES:
    path = ROOT / name
    if not path.is_file() or path.stat().st_size == 0:
        raise SystemExit(f"required package file missing or empty: {path}")

expected_sha = (ROOT / "SHA256SUMS").read_text(encoding="utf-8").split()[0]
actual_sha = hashlib.sha256((ROOT / "i2c_hid").read_bytes()).hexdigest()
if expected_sha != actual_sha:
    raise SystemExit(f"driver checksum mismatch: expected={expected_sha}, actual={actual_sha}")

with ZipFile(ARCHIVE, "w", compression=ZIP_DEFLATED, compresslevel=9) as zf:
    for name in NAMES:
        zf.write(ROOT / name, arcname=name)

with ZipFile(ARCHIVE, "r") as zf:
    actual_names = zf.namelist()
    if set(actual_names) != set(NAMES) or len(actual_names) != len(NAMES):
        raise SystemExit(f"ZIP member list mismatch: {actual_names}")
    corrupt_member = zf.testzip()
    if corrupt_member is not None:
        raise SystemExit(f"ZIP CRC check failed for: {corrupt_member}")

print(f"ZIP_PACKAGE_PASS path={ARCHIVE} size={ARCHIVE.stat().st_size}")
for name in NAMES:
    print(name)
