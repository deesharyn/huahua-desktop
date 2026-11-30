# Huahua Desktop · 花花

**A lightweight, customizable macOS desktop pet that types along with you.**

一款轻量、原生、注重隐私、为自定义角色预留接口的 macOS 桌面陪伴软件。
花花是默认角色，其形象基于真实宠物照片通过 AI 辅助生成；原始生活照片不公开。

## Features / 已实现功能

- Native transparent AppKit pet window, no Dock icon, non-key panel.
- Global typing activity synchronization via Core Graphics counts and recency;
  returns to idle after about 1.5 seconds without typing.
- Idle, sleep, greeting, curious, jumping, walking and waiting; 185 main frames,
  240 transition frames, including rising, sitting back and leaning toward a keyboard.
- A draggable cat bed: drop Huahua onto the cushion to keep sleeping; drag out to restore normal activity.
- Menu bar and pet context menu; dragging, size, animation speed, topmost mode,
  mouse click-through, typing toggle and idle sleep interval.
- UserDefaults preferences and position persistence; native login-item controls.
- Manifest-based resource loading boundary for future custom pets.

已实现透明窗口、全局打字同步、待机与睡眠、举爪与跳跃、左右移动、姿态过渡，
菜单栏控制、拖动、置顶、穿透、大小与速度设置、位置记忆和原生登录项接口。

猫窝可单独拖动。将花花拖到窝垫中央后松手，会对齐到窝里持续睡眠，键盘和点击
均不会唤醒；拖出即恢复正常。也可使用菜单「送花花回猫窝／抱出猫窝」。
鼠标穿透开启时，请先从菜单栏关闭穿透再拖动。猫窝与花花一起隐藏，移动已入住的
猫窝会带着花花移动。

**Custom pet import/picker UI is not implemented.** 花花仍是默认宠物；目前只提供
可复用的资源包加载接口和格式说明，不宣称已提供完整的角色导入功能。

## Install / 安装

Releases: https://github.com/deesharyn/huahua-desktop/releases

Download the macOS arm64 ZIP, verify it against the accompanying `SHA256SUMS.txt`,
unzip and move `Huahua.app` into Applications. Double-click to launch. Manage it
from the cat icon in the menu bar or right-click the pet. Click to greet,
double-click to jump, drag to move. When click-through is enabled, use the
**menu bar** to turn it off. Use the menu to show a hidden pet or quit.

下载 Release 中的 macOS arm64 压缩包，核对 SHA-256，解压后移至「应用程序」并
双击启动。菜单栏管理花花；单击举爪、双击跳跃、拖动移动。隐藏或穿透后请用
菜单栏恢复。正常启动的 App 独立于开发工具运行。

**Signing: ad-hoc only; no Developer ID certificate and no notarization.**
Downloaded builds may be blocked by macOS. Follow normal system prompts or build
from source; never disable Gatekeeper. Download behavior on another Mac is not
yet validated. Apple Silicon / macOS 13+ only; Intel builds are not provided.

**签名：仅 Ad-hoc 本地签名，未使用 Developer ID，也未公证。** 下载件可能被
系统拦截；可按系统正常流程处理或自行构建，不要关闭系统安全保护。

## Build / 开发环境与编译

Requires an Apple Silicon Mac, macOS 13+, Xcode Command Line Tools, Swift,
`xcrun`, `codesign`, bash, and Python 3 for the public-data audit. No full Xcode,
Xcode project, xcodebuild, simulator, paid developer account, third-party package
manager, server or API key is required to build/run the app.

```sh
xcode-select --install  # only if Command Line Tools are missing
 git clone https://github.com/deesharyn/huahua-desktop.git
 cd huahua-desktop
./scripts/build.sh
./scripts/test.sh
open dist/Huahua.app
```

The scripts use `xcrun` to locate swiftc and the macOS SDK, compile directly,
copy resources, create Info.plist and the app bundle, then ad-hoc sign and verify.
`VERSION` controls the packaged version. Output: `dist/Huahua.app`.

Offline animation generation uses Apple's Vision optical flow and may take longer
on the first build. Later builds reuse a hash-checked local cache. If a restricted
execution sandbox cannot create Vision pixel buffers, run the build in a normal
local Terminal. No model inference runs in the desktop app.

## File feeding / 文件投喂

猫窝旁新增小猫碗（144 点角色尺寸下约 71×39 点），初始为空。
进食姿态与原坐姿采用同一尺度基准，包含俯身、咀嚼和完整抬头动作；碗位于口鼻右前方，
猫碗的底层窗口保持在花花下方，前景由同一绘制流程合成：坐姿时整只碗遮在
重叠的爪子前，进食时仅前沿与靠碗前爪区域在前，并保留完整口鼻。**拖入一个普通本机文件并松手，会将这个文件移入
macOS 系统废纸篓**，成功后出现猫粮；不是复制文件，也不会永久删除。
文件可从系统废纸篓恢复。失败会显示中文原因，猫碗保持空，不执行删除回退。

花花会从当前状态（包括窝内睡眠）来到碗旁吃约 30 秒，猫粮逐渐减少。进食结束前
拒绝再次投放，第二个文件保持原处。吃完空碗重新解锁，花花留在碗旁坐好，不回窝。
随后恢复正常键盘同步和待机；自动睡眠从吃完后重新等待。隐藏或系统休眠时暂停
进食计时；重启 App 总是空碗。进食过程中暂不允许拖动花花或切换互动。

首版仅支持单个普通文件，不支持文件夹、应用包、链接和多文件投放。猫碗随猫窝
移动与缩放；即使花花开启鼠标穿透，猫碗仍接收文件。只读取拖入文件 URL 与必要
元数据，不读取文件内容、不扫描系统废纸篓、不联网。

An empty bowl next to the bed accepts one local regular file. Dropping a file
moves it to the **real macOS Trash**, then starts a 30-second feeding session.
Busy bowls reject further files. Eating overrides sleep and typing, then ends
seated outside the bed. No permanent-deletion fallback is used.

## Privacy / 隐私

The running app is local-only: no network, AI API, telemetry, server or database.
It polls aggregate keyboard activity and recent-input times at 125 ms intervals.
It does not read characters, key codes, text, clipboard contents or app internals,
and does not save keyboard activity history. Only preferences and pet position
are persisted. Hidden/suspended animation work is stopped.

运行时不联网、不收集遥测、不读取字符、键码、剪贴板或其他应用内部数据。
键盘活动只在内存中用于动画。AI 辅助素材制作发生在开发阶段，不是运行功能。

Polling worked in a normal local desktop session and Chrome during development,
without extra keyboard permissions. Secure-input modes and other system versions
may behave differently. If synchronization fails, check the menu toggle and
「键盘同步检查…」. There is no silent event-tap fallback or privacy bypass.

## Architecture / 技术架构

| Module | Responsibility |
| --- | --- |
| AppDelegate | Lifecycle, timers, sleep/wake integration |
| PetWindow / PetView | Transparent non-key panel, drawing and mouse interaction |
| PetResourcePack | Small metadata/loading interface; Huahua remains default |
| SpriteSheet / SpriteAnimator | Validated manifests, cached frames, transitions |
| PetStateMachine | Typing priority, interactions and idle sleep |
| InputActivityMonitor | Aggregate input activity and smoothed frequency |
| MenuBarController / SettingsManager | Native controls and persisted preferences |
| LoginItemManager | ServiceManagement main-app registration with visible errors |

`Sources/` contains Swift; `scripts/` builds/tests/packages; `tests/` holds
repeatable checks; `assets/` holds source artwork; `Resources/Animations/` contains
bundled frames and manifests. `build/` and `dist/` are ignored. No third-party
runtime code is vendored. See [asset provenance](docs/ASSET_PROVENANCE.md).

## Testing / 验证

```sh
./scripts/build.sh
./scripts/test.sh
./scripts/verify-input.sh  # type in another app, then stop, during the 45s test
python3 scripts/audit-public.py
```

Local verification covers direct CLT build, signature, Finder launch, frame alpha,
state/timeouts and input frequency, actual Chrome typing response, preferences,
and animation continuity. The input test should run outside restricted sandboxes.
Manual checks across displays, secure-input apps, real lock/wake, login startup,
and downloaded builds on other Macs remain incomplete. See [testing scope](docs/TESTING.md).
These unperformed checks are not marked as passing; no long-term power benchmark
is claimed.

## Roadmap / 未来计划（尚未实现）

- A simple custom-pet import/selection UI with format validation.
- More consistent hand-reviewed anatomy, head scale and movement transitions.
- Broader multi-display, fullscreen, secure-input and sleep/wake validation.
- Longer CPU/memory/energy measurements and adaptive timer improvements.
- Developer ID signing/notarization when suitable credentials become available.

## Contributing / 开发与版本管理

See [workflow](docs/WORKFLOW.md), [pack format](docs/CUSTOM_PETS.md), and
[release notes](docs/RELEASE_NOTES.md). Each independent change is tested and
committed separately. The repository includes optional public-data audit hooks:

```sh
git config core.hooksPath .githooks
```

Use a public noreply commit email. Do not commit credentials, raw pet photographs,
private machine paths, local configs, build caches or detailed personal test reports.

## Licenses / 分别授权

- **Code, scripts and documentation: [MIT](LICENSE).**
- **Huahua artwork, icons and derived animations: [CC BY 4.0](ASSETS_LICENSE.md),
  to the extent of rights held by the maintainer.** Give credit, link the license
  and source, and indicate your changes. Original private photos are excluded.

美术基于真实花花照片通过 AI 辅助生成。代码 MIT 不替代美术的署名义务，也不
擅自授权任何第三方权利。素材来源及核查边界见 [记录](docs/ASSET_PROVENANCE.md)。

Suggested credit: “Huahua artwork by deesharyn / Huahua Desktop, AI-assisted,
CC BY 4.0 — https://github.com/deesharyn/huahua-desktop”.
