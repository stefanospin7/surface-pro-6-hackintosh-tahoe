# Hardware and test notes

[Back to setup](../README.md) · [Peripheral setup](peripherals.md)

The reference system is a Microsoft Surface Pro 6 (1796) with a Core i5-8250U, 8 GB RAM and a 256 GB Samsung PM971. The internal SSD was used for Tahoe 26.7.2. The SMBIOS model is MacBookPro16,2. The original profiles use the Italian keyboard preference `it:4`. Adjust `prev-lang:kbd` for your layout.

## Graphics

Intel UHD 620, PCI ID `8086:5917`, internal eDP. The following values are **Data bytes in plist order** under DeviceProperties → Add → `PciRoot(0x0)/Pci(0x2,0x0)`.

| Property | Hex data | Meaning |
| --- | --- | --- |
| AAPL,ig-platform-id | `00001659` | Kaby Lake mobile framebuffer |
| device-id | `16590000` | Present device ID 5916 |
| framebuffer-patch-enable | `01000000` | Enable framebuffer patches |
| framebuffer-fbmem | `00009000` | 9 MiB |
| framebuffer-stolenmem | `0000A001` | 26 MiB |
| framebuffer-unifiedmem | `00000080` | 2048 MiB reported shared graphics memory |

The earlier 19 MiB setup produced a black screen when acceleration was enabled. The successful test used 26 MiB and added the unified memory property together. This does not isolate which change mattered. The panel ran at 2736 × 1824 at 60 Hz with IntelAccelerator and Metal 3. The 2048 MiB figure describes shared memory and says nothing about dedicated VRAM or benchmark performance.

## Black screen

1. Keep the last working EFI intact. On a separate USB copy, append `-igfxvesa` to NVRAM → Add → `7C436110-AB2A-4BBB-A880-FE41995C9F82` → boot-args. Keep WhateverGreen enabled. This was enough to reach Setup Assistant in basic graphics mode during installation.
2. If the desktop appears, check the properties above and try removing only `-igfxvesa` on a test copy. Neither `-igfxvesa` nor `-igfxblt` is used in the accelerated configuration.
3. Run `system_profiler SPDisplaysDataType` and check Metal support and resolution. A visible desktop alone does not establish acceleration.

## Diagnostics

Use a spare drive. The DEBUG profile has logging off by default. To make a diagnostic picker, set Misc → Boot → ShowPicker to true and Timeout to 0. Under Misc → Debug, set Target to 67, AppleDebug and ApplePanic to true, and DisplayLevel to 2147483714. Append `-v keepsyms=1 debug=0x100` to the existing boot arguments. Validate the result.

The USB root can then contain `opencore-*.txt` and, when available, `panic-*.txt`. The `MBA:OUT` line shows arguments passed to macOS. A log ending in `EXITBS:START` cannot locate a later kernel failure. Photograph the last lines if the screen goes dark. Verbose output and USB logging can slow boot even with DisplayDelay at zero.

If the picker reports a missing Lilu plist, verify `EFI/OC/Kexts/Lilu.kext/Contents/Info.plist` and the complete copy on disk. Try a direct USB connection and another stick before changing graphics settings.

## Audio and power

The ALC298 controller is at `PciRoot(0x0)/Pci(0x1f,0x3)`. Layout 47 is `2F000000`. SimpleHDA uses Lilu and DisableLinkeditJettison. AppleALC 1.9.8 remains in the source snapshot but is absent from Kernel → Add. Do not load both drivers. Check the selected output and test with headphones unplugged.

The ACPI set includes EC-USBX, PLUG, PNLF and SURFACE. The tested firmware had UEFI Secure Boot disabled. OpenCore SecureBootModel is Disabled and the supplied SIP value is zero (SIP enabled).

Shutdown and restart have stalled even when requested from Terminal. IOHIDFamily appeared in one panic, which is insufficient to identify a specific driver. Save open work before testing. A forced power-off can lose data.
