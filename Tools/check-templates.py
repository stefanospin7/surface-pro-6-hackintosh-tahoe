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
