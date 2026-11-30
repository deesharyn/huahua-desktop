#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
STAMP="$(shasum -a 256 assets/edits/food-bowls.png assets/edits/eating.png scripts/FeedingAssetTool.swift scripts/MotionAssetBuilder.swift)"
if [ -f build/feeding.stamp ] && [ "$STAMP" = "$(cat build/feeding.stamp)" ] && [ -f Resources/Animations/eating.png ] && [ -f Resources/bowl-3.png ]; then
    python3 - <<'PY'
import json
p='Resources/Animations/manifest.json'
m=json.load(open(p));m['clips']['eating']={'file':'eating.png','count':18,'columns':6,'fps':18,'loops':True}
for n in ['idle-eating','eating-idle']: m['clips'][n]={'file':n+'.png','count':13,'columns':13,'fps':26,'loops':False}
open(p,'w').write(json.dumps(m,indent=2,sort_keys=True,separators=(',', ' : '))+'\n')
PY
    exit 0
fi
swiftc -O -D FEEDING_ASSETS -module-cache-path build/ModuleCache Sources/Core.swift scripts/MotionAssetBuilder.swift scripts/FeedingAssetTool.swift -o build/feeding-assets -framework AppKit -framework ImageIO -framework Vision
./build/feeding-assets .
printf '%s\n' "$STAMP" > build/feeding.stamp
