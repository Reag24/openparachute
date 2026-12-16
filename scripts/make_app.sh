#!/bin/sh
# Packages build/OpenSkydive into a signed build/OpenSkydive.app bundle.
# Uses swiftc directly (no SwiftPM/Xcode required) via scripts/build.sh.
set -e
cd "$(dirname "$0")/.."

if [ ! -x build/OpenSkydive ]; then
    ./scripts/build.sh
fi

APP="build/OpenSkydive.app"
rm -rf "$APP"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"

cp build/OpenSkydive "$APP/Contents/MacOS/OpenSkydive"
chmod +x "$APP/Contents/MacOS/OpenSkydive"

cat > "$APP/Contents/Info.plist" <<'PLIST'
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>CFBundleDevelopmentRegion</key>
    <string>en</string>
    <key>CFBundleExecutable</key>
    <string>OpenSkydive</string>
    <key>CFBundleIdentifier</key>
    <string>com.openskydive.OpenSkydive</string>
    <key>CFBundleInfoDictionaryVersion</key>
    <string>6.0</string>
    <key>CFBundleName</key>
    <string>OpenSkydive</string>
    <key>CFBundlePackageType</key>
    <string>APPL</string>
    <key>CFBundleShortVersionString</key>
    <string>0.1.0</string>
    <key>CFBundleVersion</key>
    <string>1</string>
    <key>LSMinimumSystemVersion</key>
    <string>14.0</string>
    <key>LSUIElement</key>
    <true/>
    <key>NSHighResolutionCapable</key>
    <true/>
    <key>NSAppleEventsUsageDescription</key>
    <string>OpenSkydive uses AppleEvents to control other applications on your behalf.</string>
    <key>NSScreenCaptureUsageDescription</key>
    <string>OpenSkydive captures your screen while a session is active so the agent can see what you see.</string>
    <key>NSMicrophoneUsageDescription</key>
    <string>OpenSkydive can use the microphone for optional voice input.</string>
</dict>
</plist>
PLIST

codesign --force --sign - "$APP" 2>/dev/null || true

echo "OK: $APP"
