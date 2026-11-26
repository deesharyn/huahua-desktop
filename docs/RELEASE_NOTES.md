# Huahua Desktop v0.1.0

A lightweight, customizable macOS desktop pet that types along with you.
首个公开版本；以花花为默认角色，提供原生透明桌面陪伴与键盘同步。

- Native Swift/AppKit, Apple Silicon, macOS 13+.
- Typing activity synchronization without reading typed text or key codes.
- Idle, sleep, greeting, jump, walking and curious animations with posture transitions.
- Menu bar controls, dragging, size/speed, click-through, saved preferences and login-item control.
- A small manifest-based custom pet loading interface (no importer UI yet).

## Install / 安装

Download `Huahua-0.1.0-macOS-arm64.zip`, compare its SHA-256 with `SHA256SUMS.txt`,
unzip, move Huahua.app to Applications, then double-click. The pet is managed from
the menu bar and does not show a Dock icon. To quit, use the pet menu.

**Signing: ad-hoc local signature only. Not Developer ID signed. Not notarized.**
macOS may block downloaded copies. Follow Apple's normal system prompts; if you
choose not to trust this binary, build from source. Never disable Gatekeeper.
Other-Mac download/Gatekeeper behavior has not been tested.

**签名状态：仅本地 Ad-hoc 签名，没有 Developer ID 签名，也未公证。**
下载件可能被系统拦截，请使用系统正常流程或自行从源码构建，不要关闭安全机制。

Code/scripts/docs: MIT. Huahua artwork and derived animations: CC BY 4.0 to the
extent of maintainer-held rights; see the included ASSETS_LICENSE.md and attribution.
Artwork was AI-assisted from photographs of the real pet; original photographs
are not distributed. No network service or AI API is used by the running app.

## Validation / 验证范围

Build, signature, 397 automated core assertions and local typing behavior verified.
Full manual acceptance across displays, fullscreen apps, system lock/wake, actual
login startup and other Macs remains incomplete. See docs/TESTING.md. These are
known validation limits of the first public version, not claimed passing checks.
