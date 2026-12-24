# Component sources and build notes

[Back to setup](../README.md) · [Licenses](../Licenses)

The EFI trees are snapshots with the four machine identity fields replaced. Keep upstream notices with redistributed files. Each component retains its own terms. The repository does not apply a blanket license to third-party binaries.

| Component | Source and release |
| --- | --- |
| Bootloader, drivers, ocvalidate | [OpenCorePkg 1.0.8](https://github.com/acidanthera/OpenCorePkg/releases/tag/1.0.8) |
| Kext framework and SMC | [Lilu 1.7.2](https://github.com/acidanthera/Lilu/releases/tag/1.7.2), [VirtualSMC 1.3.8](https://github.com/acidanthera/VirtualSMC/releases/tag/1.3.8) |
| Graphics, storage, platform | [WhateverGreen 1.7.1](https://github.com/acidanthera/WhateverGreen/releases/tag/1.7.1), [NVMeFix 1.1.3](https://github.com/acidanthera/NVMeFix/releases/tag/1.1.3), [RestrictEvents 1.1.6](https://github.com/acidanthera/RestrictEvents/releases/tag/1.1.6) |
| Audio | [SimpleHDA 1.0.3](https://github.com/laobamac/SimpleHDA/releases/tag/v1.0.3), [AppleALC 1.9.8](https://github.com/acidanthera/AppleALC/releases/tag/1.9.8) inactive |
| Surface hardware | [BigSurface 6.5](https://github.com/Xiashangning/BigSurface/releases/tag/v6.5) reports bundle 1.1.0. [IPTSDaemon 1.4](https://github.com/Xiashangning/IPTSDaemon/releases/tag/v1.4) uses local library paths and an ad hoc signature |
| Bluetooth | [BrcmPatchRAM 2.7.2](https://github.com/acidanthera/BrcmPatchRAM/releases/tag/2.7.2) for BlueToolFixup, [RTLBluetoothFirmware v1.0.0](https://github.com/bennetzakaria/RTLBluetoothFirmware/releases/tag/v1.0.0) reports bundle 1.2.0 |
| Wi-Fi | [MarvellW8897 upstream](https://github.com/samjay22/MarvellW8897/tree/18c4ea50b2f759e08668e491bc1dc0b44eb89007), [driver sources](../Source/Driver), [firmware notice](../Licenses/Marvell/Marvell-Firmware-LICENCE). Marvell firmware is for Marvell silicon only |

## Surface WiFi

The bundled Intel app is version 1.2 with Italian menus. The source project uses Swift, IOKit and Keychain. From [Source/App](../Source/App) on macOS with a Tahoe SDK, run `bash build.sh`. The output is an ad hoc signed app for the build machine’s architecture in that directory. To install your build, place it in the WiFi folder in place of the packaged app before running the installer. Keep local builds outside commits.

## Experimental Marvell driver

The first build stalled during MLAN initialization. Preferring the PCI messaged interrupt at index 1 when present, with index 0 as fallback, allowed initialization. Version 1.0.2 introduced paged scan results and disconnect support. Version 1.0.5 restores the firmware capability mask and dual-band selection. It disables transmit A-MSDU to avoid an allocation under a spinlock that caused a panic in 1.0.4. Receive aggregation and A-MPDU remain enabled.

[Source/Driver](../Source/Driver) includes the modified Marvell driver, [NXP MLAN](https://github.com/nxp-imx/mwifiex/tree/2e481212d262758cbd4d0fc7ea95a2ad5f704bc3), [MacKernelSDK headers](https://github.com/acidanthera/MacKernelSDK/tree/3f750085caa17ec3a7880f11c11bf4f48cd6a164), firmware and notices. The 1.0.2 patch is historical. Build the current version from a clean checkout with macOS Command Line Tools and Python 3.

```sh
cd Source/Driver
export DEVELOPER_DIR="$(xcode-select -p)"
python3 scripts/generate_embedded_firmware.py
bash scripts/build_local_sp6.sh
bash build-sp6.sh
```

The output is `build/sp6/MarvellW8897Kext`. The EFI already includes a prebuilt driver.

## Checking a contribution

Run `python3 Tools/check-templates.py` from the repository root before sharing. It checks all four placeholder identities, enabled file paths and ACPI checksums. Run ocvalidate separately. Review the full diff and regenerate the checksum manifest for a release.
