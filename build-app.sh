#!/bin/sh
# Builds "Configurator for the Razer Naga.app". Ad hoc signed unless SIGN_IDENTITY is set.
# Also read: OUT (default build), VERSION, BUILD_NUMBER, UNIVERSAL=1
set -eu
cd "$(dirname "$0")"
out="${OUT:-build}"
version="${VERSION:-0.1}"
number="${BUILD_NUMBER:-1}"
identity="${SIGN_IDENTITY:--}"

set -- -c release --product NagaApp
[ "${UNIVERSAL:-0}" = 1 ] && set -- "$@" --arch arm64 --arch x86_64
swift build "$@"
binary="$(swift build "$@" --show-bin-path)/NagaApp"

app="$out/Configurator for the Razer Naga.app"
rm -rf "$app"
mkdir -p "$app/Contents/MacOS" "$app/Contents/Resources"
cp "$binary" "$app/Contents/MacOS/NagaApp"
cp LICENSE "$app/Contents/Resources/LICENSE.txt"
cp Icon/AppIcon.icns "$app/Contents/Resources/AppIcon.icns"
cat > "$app/Contents/Info.plist" <<P
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
<key>CFBundleExecutable</key><string>NagaApp</string>
<key>CFBundleIconFile</key><string>AppIcon</string>
<key>CFBundleIdentifier</key><string>com.roboticsnailsoftware.naga-mac</string>
<key>CFBundleName</key><string>Configurator</string>
<key>CFBundleDisplayName</key><string>Configurator for the Razer Naga</string>
<key>CFBundlePackageType</key><string>APPL</string>
<key>CFBundleShortVersionString</key><string>$version</string>
<key>CFBundleVersion</key><string>$number</string>
<key>LSMinimumSystemVersion</key><string>14.0</string>
<key>NSHighResolutionCapable</key><true/>
<key>NSHumanReadableCopyright</key><string>Copyright © 2026 Robotic Snail Software LLC. MIT License. Not affiliated with Razer.</string>
</dict></plist>
P
plutil -lint -s "$app/Contents/Info.plist"
case "$identity" in
    "Developer ID"*) codesign --force --options runtime --timestamp --sign "$identity" "$app" ;;
    *) codesign --force --options runtime --sign "$identity" "$app" ;;
esac
codesign --verify --strict "$app"
echo "$app"
