# Prefer TP-Link UB500 on Surface Pro 6

[Back to setup](../README.md) · [Bluetooth EFI settings](../docs/peripherals.md#bluetooth) · [Source](prefer.m) · [LaunchDaemon](local.surface.preferub500.plist)

**Confirmed working on the Surface Pro 6 running macOS Tahoe 26.7.2.** The service captured the internal Marvell device and macOS used the UB500 for Bluetooth. Headphone audio was more stable and the Bluetooth keyboard worked. The trackpad detected during that test used I²C. The original test notes record simulated disconnect, reconnect and shutdown checks.

Use this optional service with the main, USB or DEBUG EFI on the Intel Surface Pro 6 running Tahoe. It runs system-wide as root before login. Every three seconds it checks for a TP-Link UB500 (`2357:0604`) on any USB port. While present, it captures the **entire internal Marvell composite USB device** (`1286:204c` at `0x14300000`) through IOUSBHost. The device remains visible in USB listings but is unavailable to bluetoothd.

Removing the dongle, replacing the Marvell device or stopping the service releases the capture. macOS may need help reconnecting accessories. Keep a wired keyboard or Type Cover available. The scripts leave EFI, NVRAM, USB port mapping and pairings unchanged.

## Check and install

1. From the repository root, verify the download with `shasum -a 256 -c SHA256SUMS.txt`. Review the scripts and source. Plug in the UB500.
2. With macOS Command Line Tools installed, build and check the helper on the Surface. This check only detects devices.

   ```sh
   cd Bluetooth
   bash Compila.command
   bash Installa.command --build --check
   ```

3. Proceed only if the result is `UB500=1 Marvell=1`. Run `bash Installa.command --build` and authorize installation in Terminal. If you prefer the original unsigned Intel binary, omit `--build` from **both** commands that invoke Installa.command. If macOS blocks that binary, use the source build above.

The installer stops if it finds an existing installation. It installs the helper at `/Library/PrivilegedHelperTools/local.surface.preferub500` and its plist at `/Library/LaunchDaemons/local.surface.preferub500.plist`. Launchd keeps the process alive with a 30-second restart throttle. Avoid running another copy manually.

## Verify on the Surface

```sh
launchctl print system/local.surface.preferub500
ioreg -p IOService -w0 | grep -A7 -E 'UB500 Adapter@|Composite Device@14300000'
system_profiler SPBluetoothDataType
hidutil list
```

Look for `state = running`, bluetoothd under the TP-Link radio and `local.surface.preferub500@14300000` under Marvell. Test audio, typing, clicking and scrolling. With alternate input available, unplug the adapter, wait five seconds and check that the capture client disappears. Reconnect and check again. Keep raw device reports private.

## Remove

From this directory, run `bash Rimuovi.command` and authorize the macOS prompt. Confirm that `launchctl print system/local.surface.preferub500` no longer finds the job and that the capture client has disappeared. Removal leaves the EFI drivers installed.
