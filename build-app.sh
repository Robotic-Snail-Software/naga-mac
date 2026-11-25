#!/bin/sh
# Builds "Configurator for the Razer Naga.app" in build/. Ad hoc signed unless SIGN_IDENTITY is set.
set -eu
cd "$(dirname "$0")"
identity="${SIGN_IDENTITY:--}"
swift build -c release --product NagaApp
binary="$(swift build -c release --show-bin-path)/NagaApp"
app="build/Configurator for the Razer Naga.app"
rm -rf "$app"
mkdir -p "$app/Contents/MacOS" "$app/Contents/Resources"
cp "$binary" "$app/Contents/MacOS/NagaApp"
cp LICENSE "$app/Contents/Resources/LICENSE.txt"
cp Icon/AppIcon.icns "$app/Contents/Resources/AppIcon.icns"
cat > "$app/Contents/Info.plist" <<'P'
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
<key>CFBundleExecutable</key><string>NagaApp</string>
<key>CFBundleIconFile</key><string>AppIcon</string>
<key>CFBundleIdentifier</key><string>com.roboticsnailsoftware.naga-mac</string>
<key>CFBundleName</key><string>Configurator</string>
<key>CFBundleDisplayName</key><string>Configurator for the Razer Naga</string>
<key>CFBundlePackageType</key><string>APPL</string>
<key>CFBundleShortVersionString</key><string>0.1</string>
<key>CFBundleVersion</key><string>1</string>
<key>LSMinimumSystemVersion</key><string>14.0</string>
<key>NSHighResolutionCapable</key><true/>
<key>NSHumanReadableCopyright</key><string>Copyright © 2026 Robotic Snail Software LLC. MIT License. Not affiliated with Razer.</string>
</dict></plist>
P
plutil -lint -s "$app/Contents/Info.plist"
codesign --force --options runtime --sign "$identity" "$app"
codesign --verify --strict "$app"
echo "$app"
