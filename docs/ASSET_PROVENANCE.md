# Asset provenance / 素材来源

| Files | Source and processing | License |
| --- | --- | --- |
| `assets/spritesheet.webp` | Maintainer-supplied Hatch-style Huahua sprite sheet; maintainer states it is AI-assisted artwork based on photographs of their real pet | CC BY 4.0 to extent of rights held; maintainer explicitly authorized public repository and binary redistribution |
| `assets/pet.json` | Project pet metadata; includes no photograph or personal path | MIT |
| `assets/edits/black-pads-v2.png` | Built-in image generation edit of the raised-paw sprite | Same artwork license and underlying-rights qualification |
| `assets/edits/transitions-v2.png` | Built-in image generation extension using the original sprite as reference | Same artwork license and underlying-rights qualification |
| `assets/edits/cat-bed.png` | Built-in image generation of a new empty transparent cat bed; no reference photo or third-party asset | CC BY 4.0 under the project artwork scope |
| `Resources/*.png`, `Resources/Huahua.icns` | Native extraction, local paw edit integration and image format conversion | Same artwork license |
| `Resources/Animations/*.png` | Proportion alignment and offline Apple Vision optical-flow interpolation of supplied and edited artwork | Same artwork license |

完整编辑提示词保存在 `assets/edits/PROMPTS.md`。原始生活照片不在公开目录或
Git 历史中。仅包含宠物插画图集、图标和派生动画。

The provenance chain above relies on the maintainer's express statements and
permission. Original-generation service terms and the original photographs were
not independently supplied for verification. Inspection found no separate
third-party art pack, font, audio, or bundled third-party code dependency in the
project. This is a record of review scope, not a guarantee of every underlying
right. Do not infer third-party permissions beyond the maintainer's rights.

## Dependencies

Runtime: Apple AppKit, CoreGraphics, Foundation, ImageIO, ServiceManagement.
Offline asset generation: Apple Vision/CoreVideo. These system frameworks are
linked, not redistributed as framework binaries. No Swift Package Manager,
CocoaPods, npm or vendored third-party source is used. GitHub CLI is a development
tool and is not bundled in the application.

Food feeding assets: `assets/edits/food-bowls.png` is newly generated ceramic bowl
art; `assets/edits/eating.png` is an AI-assisted extension of the existing Huahua
sprite sheet, with an additional transparent-background edit. Runtime bowl stages
and eating/approach/return atlases are local ImageIO/Vision derivatives. These
follow the existing CC BY 4.0 artwork scope, not the source-code MIT license.

`assets/edits/feeding-sequence-v2.png` is a second-generation eating/approach
atlas referenced directly to the original idle and crouched Huahua sprites.
It replaces the runtime use of the first eating atlas, which remains preserved.
All poses share one registered transform calibrated from the sitting pose; runtime
atlases and transitions inherit the existing CC BY 4.0 artwork scope.
