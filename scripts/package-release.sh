#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
if [ -n "$(git status --porcelain)" ]; then
    echo 'Commit or resolve working tree changes before release packaging.' >&2
    exit 1
fi
./scripts/build.sh
./scripts/test.sh
git diff --exit-code -- Resources assets
python3 scripts/audit-public.py
VERSION="$(cat VERSION)"
PACKAGE="Huahua-${VERSION}-macOS-arm64.zip"
# ZIP preserves app bundle and executable attributes. Source is tagged separately.
ditto -c -k --norsrc --noextattr --noqtn --keepParent dist/Huahua.app "dist/$PACKAGE"
python3 scripts/audit-public.py --release "dist/$PACKAGE"
(cd dist && shasum -a 256 "$PACKAGE" > SHA256SUMS.txt)
printf 'Release package: dist/%s\n' "$PACKAGE"
