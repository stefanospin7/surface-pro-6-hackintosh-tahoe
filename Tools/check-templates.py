"""Validate the public EFI templates before sharing. Requires Python 3."""
import plistlib
from pathlib import Path

root = Path(__file__).resolve().parents[1]
templates = [root / "EFI"] + [root / "Variants" / name / "EFI"
                             for name in ("USB", "DEBUG", "Pre-Bluetooth")]
expected = dict(SystemSerialNumber="GENERATE-ME", MLB="GENERATE-ME",
                SystemUUID="00000000-0000-0000-0000-000000000000",
                ROM=bytes(6), SystemProductName="MacBookPro16,2")

for efi in templates:
    oc = efi / "OC"
    cfg = plistlib.loads((oc / "config.plist").read_bytes())
    generic = cfg["PlatformInfo"]["Generic"]
    for key, value in expected.items():
        if generic.get(key) != value:
            raise SystemExit(f"Do not publish {efi.relative_to(root)}. Check {key}.")
    if "Pre-Bluetooth" not in efi.parts:
        boot = cfg["Misc"]["Boot"]
        usb = efi == root / "Variants/USB/EFI"
        if boot["ShowPicker"] != usb or (usb and boot["Timeout"] != 0):
            raise SystemExit(f"Unexpected picker settings in {efi}")
        enabled = [item["BundlePath"] for item in cfg["Kernel"]["Add"] if item["Enabled"]]
        versions = {"MarvellW8897Kext": "1.0.5", "BlueToolFixup": "2.7.2",
                    "RTLBluetoothFirmware": "1.2.0"}
        for name, version in versions.items():
            bundle = name + ".kext"
            info = oc / "Kexts" / bundle / "Contents/Info.plist"
            if (enabled.index("Lilu.kext") >= enabled.index(bundle) or
                    plistlib.loads(info.read_bytes())["CFBundleVersion"] != version):
                raise SystemExit(f"Check {name} in {efi}")
        guid = "7C436110-AB2A-4BBB-A880-FE41995C9F82"
        add = cfg["NVRAM"]["Add"][guid]
        if not {"-btlfxboardid", "bt-transport-override=0"} <= set(add["boot-args"].split()):
            raise SystemExit(f"Check Bluetooth boot arguments in {efi}")
        for key, size in (("bluetoothExternalDongleFailed", 1),
                          ("bluetoothInternalControllerInfo", 14)):
            if key not in cfg["NVRAM"]["Delete"][guid] or add.get(key) != bytes(size):
                raise SystemExit(f"Check {key} in {efi}")
    paths = [efi / "BOOT/BOOTx64.efi", oc / "OpenCore.efi"]
    for section, key, folder in (("ACPI", "Add", "ACPI"),
                                 ("UEFI", "Drivers", "Drivers"),
                                 ("Misc", "Tools", "Tools")):
        paths.extend(oc / folder / entry["Path"] for entry in cfg[section][key]
                     if entry["Enabled"])
    for item in cfg["Kernel"]["Add"]:
        if item["Enabled"]:
            bundle = oc / "Kexts" / item["BundlePath"]
            paths.extend(bundle / item[k] for k in ("PlistPath", "ExecutablePath") if item[k])
    for path in paths:
        if not path.is_file() or path.stat().st_size == 0:
            raise SystemExit(f"Missing component {path.relative_to(root)}")
        if path.suffix == ".plist":
            plistlib.loads(path.read_bytes())
        if path.suffix == ".aml" and sum(path.read_bytes()) % 256:
            raise SystemExit(f"Bad ACPI checksum in {path.name}")
    print(f"{efi.relative_to(root)} OK - template identifiers and {len(paths)} files")
