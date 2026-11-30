#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
mkdir -p build
SDK="$(xcrun --sdk macosx --show-sdk-path)"
swiftc -sdk "$SDK" -module-cache-path build/ModuleCache Sources/FeedingOcclusion.swift Sources/FeedingLayout.swift Sources/Feeding.swift Sources/FoodBowl.swift Sources/Core.swift Sources/SpriteAnimator.swift Sources/SettingsManager.swift Sources/PetResourcePack.swift Sources/CatBed.swift Sources/PetWindow.swift tests/CoreTests.swift -o build/core-tests -framework AppKit -framework ImageIO
./build/core-tests
codesign --verify --deep --strict dist/Huahua.app
plutil -lint dist/Huahua.app/Contents/Info.plist
