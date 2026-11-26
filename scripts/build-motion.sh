#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
mkdir -p build Resources/Animations
STAMP="$(shasum -a 256 assets/spritesheet.webp assets/edits/*.png scripts/MotionAssetBuilder.swift Sources/Core.swift)"
if [ -f Resources/Animations/manifest.json ] && [ -f build/motion.stamp ] && [ "$STAMP" = "$(cat build/motion.stamp)" ]; then
    echo '复用已生成的动作与光流补间缓存'
    exit 0
fi
swiftc -O -sdk "$(xcrun --sdk macosx --show-sdk-path)" -module-cache-path build/ModuleCache Sources/Core.swift scripts/MotionAssetBuilder.swift -o build/motion-builder -framework AppKit -framework Vision -framework ImageIO
./build/motion-builder . > build/motion-report.txt
printf '%s\n' "$STAMP" > build/motion.stamp
