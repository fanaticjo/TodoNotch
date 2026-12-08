#!/bin/sh
# Builds TodoNotch.app so the app can run without a terminal and be added to Login Items.
set -e
cd "$(dirname "$0")"
swift build -c release
APP=TodoNotch.app
mkdir -p "$APP/Contents/MacOS"
cp .build/release/TodoNotch "$APP/Contents/MacOS/TodoNotch"
cat > "$APP/Contents/Info.plist" <<'PLIST'
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>CFBundleExecutable</key><string>TodoNotch</string>
    <key>CFBundleIdentifier</key><string>local.todonotch</string>
    <key>CFBundleName</key><string>TodoNotch</string>
    <key>CFBundlePackageType</key><string>APPL</string>
    <key>CFBundleShortVersionString</key><string>0.1</string>
    <key>LSMinimumSystemVersion</key><string>14.0</string>
    <key>LSUIElement</key><true/>
</dict>
</plist>
PLIST
echo "Built $APP. Move it to /Applications and add it in System Settings > General > Login Items."
