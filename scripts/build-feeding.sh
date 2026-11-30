#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
STAMP="$(shasum -a 256 assets/edits/food-bowls.png assets/edits/feeding-sequence-v2.png scripts/FeedingAssetTool.swift scripts/MotionAssetBuilder.swift)"
if [ -f build/feeding.stamp ] && [ "$STAMP" = "$(cat build/feeding.stamp)" ] && [ -f Resources/Animations/eating.png ] && [ -f Resources/bowl-3.png ] && [ -f Resources/feeding-clips.json ]; then
    python3 - <<'PY'
import json
p='Resources/Animations/manifest.json'
m=json.load(open(p));m['clips'].update(json.load(open('Resources/feeding-clips.json')))
open(p,'w').write(json.dumps(m,indent=2,sort_keys=True,separators=(',', ' : '))+'\n')
PY
    exit 0
fi
swiftc -O -D FEEDING_ASSETS -module-cache-path build/ModuleCache Sources/Core.swift scripts/MotionAssetBuilder.swift scripts/FeedingAssetTool.swift -o build/feeding-assets -framework AppKit -framework ImageIO -framework Vision
./build/feeding-assets .
printf '%s\n' "$STAMP" > build/feeding.stamp
