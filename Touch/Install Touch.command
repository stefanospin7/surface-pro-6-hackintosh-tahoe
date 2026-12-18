#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")"
d=/usr/local/iptsd
p=/Library/LaunchDaemons/com.xavier.IPTSDaemon.plist
if [[ -e "$d" || -e "$p" ]]; then echo "Existing touch installation found. Nothing changed."; exit 1; fi
plutil -lint com.xavier.IPTSDaemon.plist
codesign --verify iptsd/IPTSDaemon
echo "Installing the Surface touch service for the next boot."
sudo /bin/mkdir -m 755 "$d" "$d/presets"
sudo /usr/bin/install -o root -g wheel -m 755 iptsd/IPTSDaemon "$d/"
sudo /usr/bin/install -o root -g wheel -m 644 iptsd/lib*.dylib iptsd/iptsd.conf "$d/"
sudo /usr/bin/install -o root -g wheel -m 644 iptsd/presets/*.conf "$d/presets/"
sudo /usr/bin/install -o root -g wheel -m 644 com.xavier.IPTSDaemon.plist "$p"
echo "Installed. Restart with the BigSurface EFI."
