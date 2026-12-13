#!/usr/bin/env python3
"""Backport RenkuOS upstream PR #1019 to the laptop's hrev60072+631 source."""
from pathlib import Path
import shutil
import sys

if len(sys.argv) != 2:
    raise SystemExit("usage: apply_renku_pr1019.py <RenkuOS source directory>")

root = Path(sys.argv[1]).resolve()
patch_dir = Path(__file__).resolve().parent
hid = root / "src/add-ons/kernel/drivers/input/hid_shared"
i2c = root / "src/add-ons/kernel/drivers/input/i2c_hid"

required = [
    hid / "HIDReportItem.h",
    hid / "ProtocolHandler.cpp",
    i2c / "Jamfile",
]
for path in required:
    if not path.is_file():
        raise SystemExit(f"source file missing: {path}")

def replace_once(path: Path, old: str, new: str) -> None:
    text = path.read_text(encoding="utf-8")
    if new in text:
        return
    count = text.count(old)
    if count != 1:
        raise SystemExit(f"expected exactly one patch anchor in {path}, got {count}")
    path.write_text(text.replace(old, new, 1), encoding="utf-8")

# These two files are copied verbatim from RenkuOS PR #1019.
for name in ("TouchpadProtocolHandler.cpp", "TouchpadProtocolHandler.h"):
    source = patch_dir / name
    if not source.is_file():
        raise SystemExit(f"upstream PR source is missing: {source}")
    destination = hid / name
    if destination.exists():
        if destination.read_bytes() != source.read_bytes():
            raise SystemExit(f"refusing to overwrite different file: {destination}")
    else:
        shutil.copy2(source, destination)

replace_once(
    hid / "HIDReportItem.h",
    "\t\tuint32\t\t\t\t\tMinimum() { return fMinimum; }\n",
    "\t\tuint32\t\t\t\t\tMinimum() { return fMinimum; }\n"
    "\t\tuint32\t\t\t\t\tMaximum() { return fMaximum; }\n",
)

replace_once(
    hid / "ProtocolHandler.cpp",
    '#include "TabletProtocolHandler.h"\n',
    '#include "TabletProtocolHandler.h"\n'
    '#ifdef HID_TOUCHPAD_PROTOCOL_HANDLER\n'
    '#\tinclude "TouchpadProtocolHandler.h"\n'
    '#endif\n',
)

replace_once(
    hid / "ProtocolHandler.cpp",
    "\t\tMouseProtocolHandler::AddHandlers(device, *collection, handlerList);\n"
    "\t\tTabletProtocolHandler::AddHandlers(device, *collection, handlerList);",
    "\t\tMouseProtocolHandler::AddHandlers(device, *collection, handlerList);\n"
    "#ifdef HID_TOUCHPAD_PROTOCOL_HANDLER\n"
    "\t\t// A Precision Touchpad is a digitizer, but must be handled as a touchpad.\n"
    "\t\tif (TouchpadProtocolHandler::AddHandlers(device, *collection, handlerList))\n"
    "\t\t\tcontinue;\n"
    "#endif\n"
    "\t\tTabletProtocolHandler::AddHandlers(device, *collection, handlerList);",
)

replace_once(
    i2c / "Jamfile",
    "SubDirC++Flags -fno-rtti ;\n",
    "SubDirC++Flags -fno-rtti ;\n"
    "SubDirC++Flags -DHID_TOUCHPAD_PROTOCOL_HANDLER ;\n",
)

replace_once(
    i2c / "Jamfile",
    "\tTabletProtocolHandler.cpp\n;",
    "\tTabletProtocolHandler.cpp\n"
    "\tTouchpadProtocolHandler.cpp\n;",
)

# Fail closed if any required integration point is absent.
checks = {
    hid / "HIDReportItem.h": "Maximum() { return fMaximum; }",
    hid / "ProtocolHandler.cpp": "TouchpadProtocolHandler::AddHandlers",
    hid / "TouchpadProtocolHandler.cpp": "TouchpadProtocolHandler::AddHandlers",
    hid / "TouchpadProtocolHandler.h": "class TouchpadProtocolHandler",
    i2c / "Jamfile": "TouchpadProtocolHandler.cpp",
}
for path, needle in checks.items():
    if needle not in path.read_text(encoding="utf-8"):
        raise SystemExit(f"backport verification failed: {path}: {needle}")

print("Applied RenkuOS PR #1019 backport to hrev60072+631 source.")
