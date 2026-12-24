# Surface Pro 6 Hackintosh · macOS Tahoe

**macOS 26.7.2 (25G332) · OpenCore 1.0.8 · Intel Core i5-8250U · model 1796**

This repository documents a Surface Pro 6 running Tahoe with Metal 3 on the built-in display, Type Cover gestures, touch input, audio and experimental Wi-Fi on the original Marvell card. It includes the OpenCore profiles, a menu bar app for Wi-Fi and the driver sources used on the reference machine.

**[Start with the USB profile](Variants/USB/EFI) · [Hardware and test notes](docs/hardware.md) · [Wi-Fi, Bluetooth and touch](docs/peripherals.md) · [Sources and credits](docs/sources.md)**

> [!WARNING]
> All four configurations contain placeholder identities. Personalize a separate copy before booting. Keep a working recovery USB and back up your data. Shutdown and restart can hang on this machine. Save your work first.

## What worked on the reference Surface

| Component | Result | Notes |
| --- | --- | --- |
| Internal display | Metal 3 confirmed | Intel UHD 620, 2736 × 1824 at 60 Hz. [Framebuffer settings](docs/hardware.md#graphics) |
| Internal storage | Boots Tahoe | Samsung PM971 256 GB NVMe, 8 GB system RAM |
| Type Cover | Working | Keyboard, touchpad and gestures with BigSurface |
| Touchscreen | Working with service | Install IPTSDaemon separately after booting with BigSurface |
| Audio | Working | Realtek ALC298, SimpleHDA 1.0.3, layout 47 |
| Internal Wi-Fi | Experimental | Marvell 88W8897 driver 1.0.5. Use Surface WiFi 1.2 for open networks or WPA2 Personal |
| Bluetooth | Working with UB500 | The [UB500 service](Bluetooth/README.md) kept the internal Marvell controller out of use while macOS used the TP-Link adapter (`2357:0604`) |
| AirDrop and Handoff | Unsupported | The Marvell driver presents an Ethernet-style interface |
| Shutdown and restart | Intermittent stalls | A panic included IOHIDFamily in the backtrace. Cause unresolved |

Sleep and wake, cameras, pen input, battery reporting, external displays and Quick Sync remain unverified in this release. Results apply to the i5 configuration above. Other models and OS builds need independent testing.

## Wi-Fi and Bluetooth update

The main, USB and DEBUG profiles include dual-band Wi-Fi with a preference for strong 5 GHz access points. [Surface WiFi 1.2](docs/peripherals.md#internal-wi-fi) shows the active network, band and channel. Update the app and EFI together. The USB picker waits for your selection. Internal boot remains automatic.

For Bluetooth, plug the **TP-Link UB500** in before boot. The internal Marvell controller caused audio dropouts on the reference Surface. We recommend keeping it out of use while the UB500 is connected. The EFI sets USB transport and preserves the BigSurface keyboard and trackpad fix. [Install the optional UB500 service](Bluetooth/README.md) to reserve the internal Marvell USB device while the dongle is connected. The service runs as root and releases the device when you unplug the UB500. EFI alone cannot do this. Keep an alternative input device handy when switching radios.

## First boot

You need a separate macOS installer or an existing installation. This repository contains boot files and optional utilities. No Apple installer or recovery image is included.

1. Download the [current main branch ZIP](https://github.com/stefanospin7/surface-pro-6-hackintosh-tahoe/archive/refs/heads/main.zip) or clone the repository. On macOS, run `shasum -a 256 -c SHA256SUMS.txt` from its root **before editing anything**. Review the scripts before running them.
2. Copy [Variants/USB/EFI](Variants/USB/EFI) to a separate FAT32 USB boot volume. Back up any existing EFI first. The resulting path must be `EFI/BOOT/BOOTx64.efi`. Avoid a nested `EFI/EFI` folder.
3. Edit **the copy on the USB** at `EFI/OC/config.plist` using a plist editor. Follow [Dortania’s SMBIOS guide](https://dortania.github.io/OpenCore-Install-Guide/extras/smbios-support.html) to generate your own MacBookPro16,2 identity. Use the same values across profiles for this machine. Keep them private.

   | PlatformInfo → Generic | Type | Replace with |
   | --- | --- | --- |
   | SystemSerialNumber | String | Generated system serial |
   | MLB | String | Matching board serial |
   | SystemUUID | String | Unique UUID |
   | ROM | Data | Six bytes unique to this machine |

4. Validate the edited copy with OpenCore 1.0.8. Replace `MYUSB` with the actual volume name.

   ```sh
   ./Tools/ocvalidate "/Volumes/MYUSB/EFI/OC/config.plist"
   ```

5. Eject the USB. With the Surface powered off, insert it, hold **Volume Down**, press and release **Power**, then release Volume Down at the Surface logo. The reference Surface had firmware Secure Boot disabled.
6. In the picker, select the installed macOS volume or the installer for the current stage. Keep the USB attached through restarts. If the screen goes black, see [recovery steps](docs/hardware.md#black-screen).
7. Verify display, network, storage and input before changing the internal EFI. For internal boot, back up the entire EFI partition and preserve other bootloaders. Copy the tested BOOT and OC directories into its EFI folder only after checking for conflicts. Keep the USB available for rollback.

## Choose one complete profile

| Directory | Boot behavior | Purpose |
| --- | --- | --- |
| [Variants/USB/EFI](Variants/USB/EFI) | RELEASE, picker waits indefinitely | First test and recovery. Validated offline, USB boot of this exact template remains unverified |
| [EFI](EFI) | RELEASE, picker hidden | Based on the internal configuration used daily |
| [Variants/DEBUG/EFI](Variants/DEBUG/EFI) | DEBUG, direct boot | Debug binaries. [Enable persistent logging separately](docs/hardware.md#diagnostics) |
| [Variants/Pre-Bluetooth/EFI](Variants/Pre-Bluetooth/EFI) | Picker enabled | Historical comparison with Marvell 1.0.2 and no UB500 drivers |

The active profiles use accelerated graphics. The DEBUG build alone does not enable file logging. Avoid mixing components between profiles or refreshing the kext list blindly.

## Reporting problems

Include the Surface model, CPU, OS build, profile and last successful step. Describe whether the panel is lit and whether an external monitor works. Remove serials, UUIDs, addresses, network names and personal paths. Never attach a personalized EFI or an unreviewed log. Use the [issue template](.github/ISSUE_TEMPLATE/boot.md).

This is an independent community project. See [component sources, versions and license notices](docs/sources.md).
