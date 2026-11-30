#!/bin/bash
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
cd "$ROOT"
mkdir -p build dist Resources
APP_VERSION="$(cat VERSION)"
[[ "$APP_VERSION" =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]] || { echo "Invalid VERSION" >&2; exit 1; }
SWIFTC="$(xcrun --find swiftc)"
SDK="$(xcrun --sdk macosx --show-sdk-path)"
command -v codesign >/dev/null
printf 'Swift: %s\nSDK: %s\n架构: %s\n' "$SWIFTC" "$SDK" "$(uname -m)"
"$SWIFTC" -sdk "$SDK" -module-cache-path build/ModuleCache scripts/AssetTool.swift -o build/asset-tool -framework AppKit -framework ImageIO
./build/asset-tool "$ROOT" > build/asset-report.txt
./scripts/build-motion.sh
./scripts/build-feeding.sh
"$SWIFTC" -file-prefix-map "$ROOT"=. -debug-prefix-map "$ROOT"=. -O -swift-version 5 -sdk "$SDK" -target arm64-apple-macosx13.0 -module-cache-path build/ModuleCache Sources/*.swift -o build/Huahua -framework AppKit -framework CoreGraphics -framework ImageIO -framework ServiceManagement
APP="$ROOT/dist/Huahua.app"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"
cp build/Huahua "$APP/Contents/MacOS/Huahua"
cp Resources/bowl-*.png "$APP/Contents/Resources/"
cp assets/edits/cat-bed.png "$APP/Contents/Resources/"
cp Resources/spritesheet.png Resources/Huahua.icns Resources/MenuIcon.png assets/pet.json "$APP/Contents/Resources/"
cp -R Resources/Animations "$APP/Contents/Resources/"
cat > "$APP/Contents/Info.plist" <<PLIST
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
<key>CFBundleExecutable</key><string>Huahua</string>
<key>CFBundleIdentifier</key><string>local.huahua.desktop</string>
<key>CFBundleName</key><string>Huahua</string>
<key>CFBundleDisplayName</key><string>花花</string>
<key>CFBundlePackageType</key><string>APPL</string>
<key>CFBundleShortVersionString</key><string>$APP_VERSION</string>
<key>CFBundleVersion</key><string>2</string>
<key>CFBundleIconFile</key><string>Huahua.icns</string>
<key>LSMinimumSystemVersion</key><string>13.0</string>
<key>LSUIElement</key><true/>
<key>NSHighResolutionCapable</key><true/>
<key>NSHumanReadableCopyright</key><string>Huahua Desktop — 本地桌面陪伴</string>
</dict></plist>
PLIST
cp LICENSE ASSETS_LICENSE.md "$APP/Contents/Resources/"
chmod +x "$APP/Contents/MacOS/Huahua"
plutil -lint "$APP/Contents/Info.plist"
codesign --force --sign - "$APP"
codesign --verify --deep --strict --verbose=2 "$APP"
test -x "$APP/Contents/MacOS/Huahua"
printf '\n构建完成：%s\n' "$APP"
