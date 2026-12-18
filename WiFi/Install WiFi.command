#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")"
app="$HOME/Applications/Surface WiFi.app"
agent="$HOME/Library/LaunchAgents/local.surface.wifi.plist"
if [[ $EUID == 0 ]]; then echo "Run as your normal user."; exit 1; fi
if [[ -e "/Applications/Surface WiFi.app" || -e "/Library/LaunchAgents/local.surface.wifi.plist" || -e "$app" || -e "$agent" ]]; then echo "Existing app or login item found. Nothing changed. See the guide."; exit 1; fi
codesign --verify --strict 'Surface WiFi.app'
mkdir -p "$HOME/Applications" "$HOME/Library/LaunchAgents"
ditto 'Surface WiFi.app' "$app"
codesign --verify --strict "$app"
plutil -create xml1 "$agent"
plutil -insert Label -string local.surface.wifi "$agent"
plutil -insert ProgramArguments -array "$agent"
plutil -insert ProgramArguments.0 -string "$app/Contents/MacOS/SurfaceWiFi" "$agent"
plutil -insert RunAtLoad -bool true "$agent"
plutil -insert LimitLoadToSessionType -string Aqua "$agent"
plutil -lint "$agent"
launchctl bootstrap "gui/$(id -u)" "$agent"
echo 'Surface WiFi installed. Look for its menu bar icon.'
