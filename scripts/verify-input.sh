#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
mkdir -p build
swiftc -module-cache-path build/ModuleCache Sources/Core.swift Sources/InputActivityMonitor.swift tests/LiveActivityTest.swift -o build/live-activity-test -framework AppKit -framework CoreGraphics
printf '接下来的 45 秒内，请切到其他应用连续打字几秒，然后停下至少两秒。\n'
./build/live-activity-test
