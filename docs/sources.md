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
| Wi-Fi | [MarvellW8897 upstream](https://github.com/samjay22/MarvellW8897/tree/18c4ea50b2f759e08668e491bc1dc0b44eb89007), [local patches](../Source/Driver), [firmware notice](../Licenses/Marvell/Marvell-Firmware-LICENCE). Marvell firmware is for Marvell silicon only |

## Surface WiFi

The bundled Intel app was rebuilt with English menu strings. The source project uses Swift, IOKit and Keychain. From [Source/App](../Source/App) on macOS with a Tahoe SDK, run `bash build.sh`. The output is an ad hoc signed x86_64 app in that directory. To install your build, place it in the WiFi folder in place of the packaged app before running the installer. Keep local builds outside commits.

## Experimental Marvell driver

The first build stalled during MLAN initialization. Preferring the PCI messaged interrupt at index 1 when present, with index 0 as fallback, allowed initialization. Version 1.0.2 introduced paged scan results and disconnect support. The current profiles include the 1.0.3 bundle.

For development, check out the pinned upstream revision above and initialize its submodules. Apply [driver.patch](../Source/Driver/driver.patch) at the root and [mlan.patch](../Source/Driver/mlan.patch) inside nxp-mwifiex. The historical driver-1.0.2.patch is an alternative, not a second patch to apply on top. Place build_local.sh under scripts and build-sp6.sh at the root. Run both with Bash in that order from a clean checkout with MacKernelSDK and the referenced toolchain.

These are development scripts from the reference build. The module declaration in build-sp6.sh still says 1.0.2 while the current bundle reports 1.0.3. Check version metadata and the SDK target before packaging. Reproducing the driver binary byte for byte has not been verified. No driver build is required to use the EFI.

## Checking a contribution

Run `python3 Tools/check-templates.py` from the repository root before sharing. It checks all four placeholder identities, enabled file paths and ACPI checksums. Run ocvalidate separately. Review the full diff and regenerate the checksum manifest for a release.
