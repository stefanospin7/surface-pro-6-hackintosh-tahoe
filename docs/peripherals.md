# Wi-Fi, Bluetooth and touch

[Back to setup](../README.md) · [Sources](sources.md)

## Internal Wi-Fi

The experimental driver for the Marvell AVASTAR 88W8897 PCIe (`11ab:2b38`) presents an Ethernet-style interface. Use **Surface WiFi** in the menu bar to choose a network. Keep wired Ethernet available during installation.

1. Boot with a profile containing MarvellW8897Kext 1.0.5. Review [the installer](../WiFi/Install%20WiFi.command) and [Swift sources](../Source/App).
2. As your normal user, run `bash "WiFi/Install WiFi.command"` from the repository root. It installs the app under `~/Applications` and registers `~/Library/LaunchAgents/local.surface.wifi.plist` for that user. The app is ad hoc signed. You can [build it locally](sources.md#surface-wifi) if preferred.
3. Choose **Aggiorna reti** or **Altra rete**. The app supports open networks and WPA2 Personal. Choose **Salva nel Portachiavi** to save a password after association. **Riconnessione automatica** applies to saved protected networks. Open networks require manual selection.
4. Check for an IPv4 address and test internet access with wired Ethernet disconnected. To switch, select **Cambia rete** and confirm the new network. Confirmation disconnects the current one.

Surface WiFi 1.2 shows the active SSID, band and channel. The eye button toggles password visibility. For access points sharing an SSID, the driver gives 5 GHz a 12-point bonus at −67 dBm or stronger unless a BSSID is specified. The strongest 2.4 GHz candidate can still win.

For a shared installation, copy the app to `/Applications` and install the [global login item](../WiFi/local.surface.wifi.plist) with `sudo install -o root -g wheel -m 644 WiFi/local.surface.wifi.plist /Library/LaunchAgents/local.surface.wifi.plist`. Sign out and back in. Choose one installation method to avoid duplicate processes. Each user keeps a separate Keychain.

Switching between two networks still needs hardware testing. WPA3-only and enterprise authentication are outside this configuration. Local foreground processes can access the experimental network controls.

If an installation exists, the installer stops. Quit the old app and replace it in its existing Applications folder to avoid duplicate login items. A changed signature can prompt for Keychain access. Use **Dimentica rete** to delete saved credentials before uninstalling. To undo the per-user installation, quit the app, unload the agent with `launchctl bootout "gui/$(id -u)" "$HOME/Library/LaunchAgents/local.surface.wifi.plist"`, then remove that plist and the user-installed app.

## Bluetooth

The internal Marvell USB controller (`1286:204c`) at location `0x14300000` was unstable during audio playback. The tested adapter was a **TP-Link UB500** with a Realtek RTL8761BU chip and USB ID `2357:0604`. Check the USB ID on other revisions. Insert it before boot.

On the Surface Pro 6, the UB500 service successfully reserved the internal Marvell device. Headphone audio was more stable and the Bluetooth keyboard worked. The detected trackpad used I²C. The current profiles load Lilu before BlueToolFixup 2.7.2 and RTLBluetoothFirmware 1.2.0. They set `-btlfxboardid` and `bt-transport-override=0`. These settings do not reserve the internal controller. The [optional LaunchDaemon](../Bluetooth/README.md) captures the internal USB device only while it detects the UB500. It leaves the PCIe Wi-Fi driver and USB port map unchanged. Avoid disabling HS05 or installing SurfaceUSBMap.kext to suppress the Marvell device. This disabled the external USB port in testing.

To clear stale controller selection, the profiles delete the following NVRAM variables under `7C436110-AB2A-4BBB-A880-FE41995C9F82` at boot.

| Variable | Value added back |
| --- | --- |
| bluetoothExternalDongleFailed | One zero byte |
| bluetoothInternalControllerInfo | Fourteen zero bytes |
| bluetoothHostControllerSwitchBehavior | Left unset |

Run `system_profiler SPBluetoothDataType` locally. Look for an enabled USB controller, THIRD_PARTY_DONGLE and a valid address. Redact that address from reports. AirDrop and Handoff remain unsupported. The historical Pre-Bluetooth profile also changes the Marvell version.

## Type Cover and touchscreen

The Type Cover (`045e:07e8`) uses the EFI drivers. Keep VoodooGPIO, VoodooInput, VoodooSerial, BigSurface and BigSurfaceHIDDriver in their existing order. Avoid duplicate VoodooInput copies.

Touch additionally requires the system-wide IPTSDaemon service. Review [the script](../Touch/Install%20Touch.command) and [launch daemon](../Touch/com.xavier.IPTSDaemon.plist) first. The service runs as root.

1. From the repository root, run `bash "Touch/Install Touch.command"` on the target Surface. The installer asks for administrator privileges and stops if the installation already exists.
2. Restart with BigSurface enabled. Check `sudo launchctl print system/com.xavier.IPTSDaemon` and tap near each corner of the display.
3. If touch is reversed, check [the Surface Pro 6 preset](../Touch/iptsd/presets/surface-pro-6.conf). The reference digitizer is `045e:001f` with both axes inverted and a 25.98 × 17.32 cm active area.

To disable this installation, unload the service with `sudo launchctl bootout system /Library/LaunchDaemons/com.xavier.IPTSDaemon.plist`. Move the installed plist and `/usr/local/iptsd` to a backup location after verifying ownership and contents.
