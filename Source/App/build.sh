#!/bin/bash
set -eu
cd "$(dirname "$0")"
app="Surface WiFi.app"
mkdir -p "$app/Contents/MacOS"
swiftc -target x86_64-apple-macos26.0 -swift-version 5 Radio.swift main.swift -o "$app/Contents/MacOS/SurfaceWiFi"
cat > "$app/Contents/Info.plist" <<'PLIST'
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
<key>CFBundleExecutable</key><string>SurfaceWiFi</string>
<key>CFBundleName</key><string>Surface WiFi</string>
<key>CFBundleIdentifier</key><string>local.surface.wifi</string>
<key>CFBundlePackageType</key><string>APPL</string>
<key>CFBundleShortVersionString</key><string>1.0</string>
<key>CFBundleVersion</key><string>1</string>
<key>LSUIElement</key><true/>
<key>LSMinimumSystemVersion</key><string>26.0</string>
</dict></plist>
PLIST
plutil -lint "$app/Contents/Info.plist"
codesign --force --sign - "$app"
codesign --verify --strict "$app"
