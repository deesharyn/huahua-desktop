# Testing and release status / 测试范围

Run `./scripts/build.sh`, `./scripts/test.sh` and `python3 scripts/audit-public.py`.
Run `./scripts/verify-input.sh` in a normal Terminal session and type in another
application during its 45-second observation window. Restricted execution sandboxes
may report zero global counters even when the standalone application works.

Verified during local development on Apple Silicon, macOS 15.6.1, Swift 6.2.4:
direct Command Line Tools build, local signature verification, Finder launch,
transparent/non-key window configuration, original frame mapping and alpha,
Chrome input triggering actual typing artwork and returning to idle, menu/settings
interaction, and native login-item registration followed by unregistration.
The latter does not verify a real logout/login cycle.

Current public baseline: **397 automated assertions passed**, including valid default-pack loading and rejection of parent, absolute, empty and nested resource folder paths.

Tests cover state priorities, 1.5-second typing timeout, simulated idle sleep,
mouse wake, event counter reset, rate smoothing, all cached frame bounds and
alpha, one-shot/looping playback, interruption continuity and UserDefaults.
Custom packs are a loading interface only; there is no import UI.

Before describing a release as fully validated, manually check:

- Real keyboard use in each target app; password/secure-input cases separately.
- Dragging, clicks and actual click-through to the underlying app.
- Position and size after quit/relaunch, multiple displays and Spaces/fullscreen.
- A real idle sleep interval, screen lock, system sleep/wake.
- Continued operation after quitting the development app.
- Login startup after an actual logout or reboot.
- Gatekeeper behavior on a separate Mac receiving the downloaded ZIP.

上述跨屏、锁屏、真实登录及其他电脑下载运行等项目尚未全部现场验收。
Do not mark unperformed tests as passed. Local detailed test reports and machine
paths stay out of Git. No long-duration energy or memory benchmark has been done.

## Local follow-up: paw recovery and cat bed

422 assertions pass, adding four-speed greeting completion and return-to-idle regression coverage,
bed sleep priority over keyboard/clicks, wake/reset residency preservation, release on exit,
and cushion hit geometry across sizes and negative screen coordinates.

Manual acceptance: click and watch the entire paw return; drag the pet onto the cushion,
type and click while inside, then drag out and type again; move an occupied bed,
quit/relaunch, and check placement across displays and size changes.
The native-window integration check `Huahua --smoke-test --bed-check` passed:
placing the pet in the bed, rejecting keyboard/click wake, leaving the bed, and
resuming typing. This drives application methods rather than synthesizing a mouse drag.
Actual drag hit feel, occupied-bed dragging across displays, and real restart persistence
remain manual checks; they are not reported as passed.

### Bed layering regression

426 assertions pass. The pet retains its normal/floating level; the bed uses the
level immediately below it. The native `--smoke-test --bed-check` also raises the
bed repeatedly in both modes and checks the Window Server's front-to-back order
for the two application window IDs. Real drag behavior should also be checked.

### File feeding

492 automated assertions pass, including empty startup, transfer reservation,
failed-transfer rollback, busy rejection, exact 30-second progression, sleep/input
priority, seated recovery and ordinary-file validation. The bundled pack contains
179 main frames plus 222 transition frames. Legacy packs may use an idle fallback.

The explicit native integration mode `Huahua --feeding-check` passed with its
own disposable temporary files: real FileManager Trash operation, verification
that the item existed in Trash, immediate recovery, sleeping-pet wake for eating,
second-file preservation, and a real 30-second timer ending in an empty unlocked
bowl and seated state outside the bed. It does not operate on user files.

Manual acceptance remains: actual Finder drag feedback/drop hit feel, protected
folders/volumes, hide/lock/sleep/resume mid-meal, bowl layout on all displays,
and visual alignment at every size. These are not claimed as passed. File feeding
really moves a dropped file to system Trash; never test with a valuable original.

### Feeding visual continuity and layering correction

530 assertions pass, adding exact pixel endpoint joins for seated/approach/eating/return,
completion of the current chewing cycle before returning, smaller bowl dimensions
at three sizes, right-side placement and strict bowl-below-pet levels in both modes.
The new pack has 185 main frames and 240 transition frames. A fixed seated
registration replaces per-frame bounding-box normalization.

`scripts/preview-feeding.swift` renders the runtime animator using the shared
window geometry and layer order to `build/feeding-layout-preview.gif` and a
contact sheet. These were visually inspected for proportion, clear face/body
visibility, lowered head and seated recovery. It is an offscreen render, not a
claim that Finder drag/drop or all display configurations were manually retested.

The native window check passed after the visual correction: raising the bed and
bowl repeatedly in both normal and floating modes still leaves the pet above
both. The test also passed bed residency, wake and keyboard recovery checks.
Finder file drops through the pet's overlapping transparent window are forwarded
to the bowl with screen-coordinate conversion; that actual Finder gesture remains
a manual acceptance step rather than a claimed automated success.

### Pending feeding occlusion choices

`scripts/preview-feeding-options.swift` renders A/B/C/D comparisons from the exact
runtime eating sprite and bowl. All options use a bowl 10% smaller than the current
runtime size. A/D draw the whole bowl in front; B/C split its rear/food and ceramic
front lip around the pet, with different placement/depth. The renderer compiled
and produced four 800×460 images and one 1600×920 comparison, visually inspected.
These are design proposals awaiting maintainer selection; production layout,
window levels and image assets have not been changed by this preview-only update.

```sh
swiftc -O -module-cache-path build/ModuleCache Sources/Core.swift Sources/SpriteAnimator.swift Sources/FeedingLayout.swift scripts/preview-feeding-options.swift -o build/preview-feeding-options -framework AppKit -framework ImageIO
./build/preview-feeding-options
```

A second preview-only pass adds `--lower`: the previous B height is shown beside
E/F/G, which move the same 10%-smaller bowl down by 5/9/13 logical points at the
144-point pet size. All keep rear/food and front-lip separation. Both preview
modes compiled and rendered successfully; the 1600×1040 lower-position comparison
was visually inspected for exposed nose/mouth and near-paw overlap. Outputs live
under `build/feeding-options-lower/`. Runtime placement remains unchanged pending
maintainer choice.

### Selected E layout and seated-paw foreground

Option E is now applied to the runtime: a 10% smaller bowl (71.28×39.35 points
at the default pet size), at the selected relative (110, -6) placement. The bowl
window remains behind the pet; the pet view repaints the bowl foreground in the
same screen-mapped coordinates. Seated poses repaint the entire bowl in front
of overlapping paws. Feeding/transition poses use a near-paw mask and an explicit
mouth exclusion. No character artwork or file-Trash handling was changed.

533 assertions pass. New raster regressions verify that the seated foreground
is the complete bowl, the feeding paw mask is covered, and the mouth protection
contains no foreground pixels. The shared runtime compositor was used to render
and visually inspect `build/seated-occlusion.png` and the full approach/eating/return
preview GIF. The legacy selection-only preview retains its original comparison
scale instead of shrinking cumulatively. Actual Finder drops and protected-volume
behavior remain subject to the prior manual acceptance limits.
