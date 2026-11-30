# 花花 1.1 素材修改记录

## feeding-sequence-v2.png

内置 imagegen，以原始坐姿与趴键盘姿态为参考，补充 8×2 同尺度俯身和进食姿态。原始图集和第一版进食素材均保留。整段只使用一次坐姿标定变换，不按每帧外接框缩放。新版生成 24 帧进食循环与两段 22 帧俯身/抬头过渡，遵循项目美术 CC BY 4.0 范围。

最终提示词：
```text
Edit/extend the exact cat in image1 (original sitting Huahua). Image2 is the SAME cat in a crouched pose and is a STYLE/IDENTITY reference ONLY; DO NOT include its keyboard. Create a supplementary transparent animation atlas with 8 columns and 2 rows (16 equal cells). Requested 1536x416, each cell192x208. The exact silver tabby face, pale green eyes, silver color, brush texture, body build and head size from image1 must remain identical. It must NOT become a larger, rounder, more photorealistic or differently marked cat. All sixteen cells share the SAME scale, SAME paw/ground baseline, SAME body anchor, SAME cell margins; ears and tail fully visible. Row0 left to right eight sequential poses: exact original upright sitting; head lowers a little; shoulders lean forward; one forepaw reaches forward; elbows bend; chest lowers; muzzle lowers toward a small bowl just in front-right; final comfortable crouched feeding posture. Row1 eight sequential eating cycle poses at that SAME final crouched posture: small nose dip, lick down, chewing, small head lift, lick lips, nose dip, chewing, return to starting feeding posture. Head motions tiny. Keep head diameter constant across sitting and crouching, do not scale the whole cat down. No bowl or food (separate app sprite), no keyboard, no words, no grid lines, NO grey background, NO glow or shadow. Actual alpha-zero transparent background. Keep all original cat identity, color, proportions and anatomical details; visible paw pads black. This is a production sprite sheet so all sprites must crop perfectly within their 8x2 cells.
```

使用内置 imagegen 工具，未使用 API key 或 CLI 回退。原始 `assets/spritesheet.webp` 与 `assets/pet.json` 均未覆盖。以下是实际提交的最终提示词。

## black-pads-v2.png

输入：原始图集第 3 行第 2 列（从 0 开始）192×208 举爪帧，提取文件 `build/paw-reference.png`。生成文件完整保存在本目录；构建时只合入抬起爪子椭圆区域，猫脸、身体、轮廓和其余源像素不从生成图替换。

```text
Use case: precise-object-edit. Edit target is the supplied transparent 192x208 cat sprite, not a reference for a new design. Change ONLY the visible paw pads of the cat's raised waving front paw from pink/brown to near-black charcoal (#171719), with a subtle natural highlight. Keep all fur around the pads unchanged. Preserve EXACTLY the original cat identity, pale green eyes, face, silver tabby markings, every pose detail, entire outline, position, proportions, lighting and transparency. Do not add anything, do not change the background, do not redraw the cat. Output the same single full-body raised-paw sprite, centered in the same composition. All toe pads and the central metacarpal pad must be black.
```

## transitions-v2.png

输入：原图集的规范化透明 PNG `Resources/spritesheet.png`。输出实际为 1704×923；构建工具按实际尺寸划分 8×4 网格，不假设生成尺寸一定等于请求尺寸。规范化绘制清除透明像素隐藏 RGB，按地面和统一尺度对齐；首尾使用原动作的精确端点。

```text
Use case: identity-preserve / sprite animation extension. Input is the EXACT silver tabby cat Huahua's existing sprite atlas: pale green eyes, round silver tabby face, grey ringed tail. Preserve this exact cat and the existing hand-painted realistic sprite style. Create a NEW supplementary animation sprite sheet of natural intermediate body poses ONLY, transparent background, NO text, NO grid lines. Exact regular grid: 8 columns, 4 rows, 32 separate full-body sprites, one cat per cell; every cell same size and margins. Canvas requested 1536x832, each cell192x208. Maintain the SAME head diameter across all 32 poses; crouching lowers the body, it does not shrink the cat. Row0 eight sequential keyframes: facing front sitting like original first tile -> turn head right -> lean shoulders forward -> move one forepaw forward -> uncurl hind legs -> raise hips -> stand facing right -> take first walking step, matching original walking-right row's first pose. Row1 eight sequential keyframes: standing facing right -> decelerate -> plant forepaws -> turn head and shoulders toward viewer -> lower hips -> fold hind legs -> settle seated -> original front sitting pose. Row2 eight sequential keyframes: original front sitting -> lean forward -> flex elbows -> bring paws forward -> lower chest gradually -> place forepaws on a small light-grey computer keyboard -> one paw lifts slightly -> typing pose matching original atlas row7. Keyboard slides into position along the ground, not obscuring body. Row3 eight sequential keyframes: front seated -> head lowers -> forepaw reaches forward -> elbows bend -> hindquarters lower -> tuck paws -> settle into loaf -> relaxed low loaf matching original atlas row5 final pose. Keep all paws anatomically plausible; all VISIBLE underside toe pads and central pads are charcoal-black, never pink. Keep cat face/markings/colors identical to source; do not cartoonify, do not add costume, do not add shadows or background, do not include existing atlas, no overlapping cells. This is a production supplementary atlas that must crop cleanly on an 8x4 regular grid.
```

## 本地加工与复现

`scripts/MotionAssetBuilder.swift` 按动作统一尺度并对齐地面，为相邻姿态生成两张双向光流补间。使用系统 Vision，在构建时离线执行；App 不链接 Vision、不实时推理。最终主动作 161 帧，10 组过渡 196 帧，共 357 帧，运行清单为 `Resources/Animations/manifest.json`。

原素材坐姿基准保持原大小，行走按 1.23 倍校正，跳跃 1.12 倍，休息 1.05 倍，打字 0.95 倍；其余 1 倍。不同姿态的高度会因屈腿、俯身变化，不能把趴卧拉伸到坐姿高度。使用较大的透明画布容纳四肢和尾巴，保持坐姿原来的实际显示大小。

生成缓存：`./scripts/build-motion.sh`。普通终端直接运行即可；Codex 受限沙箱内 Vision 创建缓冲区可能失败，需要在沙箱外运行此本地图像构建程序。缓存由素材及构建源码哈希校验，普通重新编译可复用。不会调用网络。

预览生成：

```sh
swiftc -O -module-cache-path build/ModuleCache Sources/Core.swift Sources/SpriteAnimator.swift scripts/preview-motion.swift -o build/preview-motion -framework AppKit -framework ImageIO
./build/preview-motion
```

预览文件：`build/huahua-v2-preview.gif`；黑肉垫合入预览：`Resources/black-paw-preview.png`。

## cat-bed.png

内置 imagegen，新建透明猫窝素材，不包含猫或原始照片。沿用项目美术 CC BY 4.0 授权范围。最终提示词：

```text
Asset type: transparent desktop pet cat bed sprite. One empty cozy oval cat bed, warm oatmeal beige fabric with very subtle sage-green seam piping, soft padded low bolster, comfortable inner cushion, front-facing slight view from above. Hand-painted soft realistic illustration to match a delicate silver tabby desktop pet sprite. Bed is wide and shallow, a low oval with an unobstructed central sleeping area so a cat sprite can sit inside it. Entire bed visible, generous transparent margins. No cat, no animal, no lettering, no labels, no logos, no floor, no room, no background, no drop shadow outside the bed. Quiet restrained colors, clean alpha edges. Centered horizontally. Composition wide aspect ratio roughly 2.4:1 for the bed itself; inner cushion at center y around 58 percent of the object's bounding box. Preserve actual transparent background.
```

## food-bowls.png / eating.png

内置 imagegen。猫碗为新素材；进食动作以原花花图集为参考，未提供原始生活照片。
最终素材沿用 ASSETS_LICENSE.md 的 CC BY 4.0 授权范围。

猫碗提示词：
```text
Production desktop pet asset, four identical pale sage-green ceramic cat food bowls, four frames in an exact 2 columns x 2 rows grid. Each cell is same size and object exactly same scale and location, full bowl visible with transparent margins. Front-facing slightly top down view, wide low oval bowl, cream inner glaze, subtle realistic hand-painted texture matching a silver tabby pet illustration. Top-left bowl completely EMPTY; top-right bowl FULL of small brown dry cat kibble; bottom-left bowl HALF full; bottom-right bowl one QUARTER full. No cat, no lettering or labels or grid lines, no room or floor or exterior shadow. Actual transparent background. The only difference between frames is amount of kibble. Sprite sheet square canvas, each bowl uses its cell's lower middle and approximately 80 percent cell width.
```

进食动作提示词：
```text
Extend the supplied Huahua silver tabby sprite atlas with ONE new EATING animation strip, keeping exactly the same cat identity, pale green eyes, markings, ringed tail, painterly realistic sprite style and proportions. Transparent background. Exact regular grid 3 columns x 2 rows with SIX sequential full-body poses of the same cat. Front view slightly facing right; cat crouches with folded hindlegs, forepaws on the ground, muzzle lowered toward food directly in front of its chest. Show small natural head dipping and jaw/licking motions: frame0 head approaching low, frame1 nose dips down, frame2 mouth at food height, frame3 subtle chewing, frame4 tiny head lift licking lips, frame5 head returns toward frame0. Consistent head size, full body and tail within each cell; no blinking into a different cat. NO BOWL and NO FOOD in the image: those are separate app sprites, leave space immediately under the muzzle. No keyboard, no text, no background, no grid lines, no cast shadow. Keep Huahua's original face and fur unchanged in design. All visible underside paw pads charcoal black. Every cell same dimensions, same bottom baseline, same framing; 3x2 exact crop-friendly sheet.
```

最终透明背景编辑提示词：
```text
Background extraction edit ONLY. Keep all six cat sprites pixel-faithful in their current 3-column x 2-row grid and identical positions. REMOVE ALL grey/brown/black background and ALL glows and shadows around the cats. Make the entire space outside each cat genuinely transparent with alpha zero, including corners, between cells, under whiskers and under the tail. Preserve the actual cat fur, face, paws, whiskers, stripes, tail, proportions, colors and all poses exactly. Do not redraw or add anything. Output a transparent PNG sprite sheet, not a grey or checkerboard background.
```

构建时用系统图像框架规范化 alpha、统一基线，生成 18 帧进食循环与两组 13 帧俯身/起身过渡。猫碗四个余量阶段通过渐变混合连续显示，不在运行时调用 AI。
