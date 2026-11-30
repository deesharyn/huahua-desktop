# Pet pack interface / 自定义角色接口

Huahua remains the bundled default. There is no importer or pet picker yet.
The code boundary `PetResourcePack.load(directory:)` reads `pet.json`, then
`SpriteSheet(animationsDirectory:)` loads only the versioned animation manifest;
it no longer requires the original Huahua source atlas to load a pack.

花花仍是默认角色。目前仅提供可复用的目录加载接口，没有导入或切换界面。

A pack directory contains:

```text
pet.json
Animations/
  manifest.json
  idle.png
  typing.png
  ...
```

`pet.json`: `id`, `displayName`, `description`, `animationsDirectory` (one local
folder name; no parent directories, absolute paths, or separators).

Manifest schema: `version: 2`, `width: 256`, `height: 240`, `clips` mapping clip
names to `{file, count, fps, loops, columns}`. Files are local PNG basenames.
Tiles are 256×240, ordered left-to-right, top-to-bottom; all images have alpha.
Atlas size must exactly match columns and required rows. Counts are 1–200,
columns 1–16, fps >0 and ≤120. Keep a consistent head scale and ground baseline
18 pixels from the bottom, with room for ears, paws and tail.

Required state keys: `idle`, `typing`, `sleeping`, `greeting`, `curious`,
`jumping`, `movingLeft`, `movingRight`, `waiting`.
Optional transition keys use `from-to`, e.g. `idle-movingRight` and
`movingRight-idle`. They play once. Sleeping rests on the last frame.

状态使用固定逻辑标识，不依赖猫咪名称。自定义角色需提供全部主状态；缺少的
动作可复用合法的待机帧，而不是填入空白帧。过渡可省略。请自行取得素材授权。
构建时替换默认资源需要适配图标；现有离线原图处理工具仍专用于花花，不是通用导入器。

The optional `eating` loop and `idle-eating` / `eating-idle` transitions support
the food bowl. Legacy packs may omit them; their idle animation is used instead.
The bundled Huahua pack supplies a dedicated eating loop and posture transitions.
