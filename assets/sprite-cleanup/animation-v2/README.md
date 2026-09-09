# Traversal animation set — v2

Created 7 September 2026 using the same character parts and pose-rig approach as the approved idle/run set. No new character imagery was generated. Original sprites and v1 locomotion sheets remain unchanged; their checksums are recorded in `preserved-hashes.json`.

## Review

Open `preview.html`: it includes all six actions, with the approved idle/run images loaded directly from the neighbouring `animation-v1` folder. Select an action, pause, scrub frames, change speed/zoom/background, or disable **Replay one-shots** to see their proper hold-at-end behaviour. The automatic replay is a review convenience, not a gameplay loop flag.

Godot: run `res://tools/sprite_animation/traversal_preview.tscn` with F6. Keys 1–4 select jump/fall/landing/dash; Space replays; Enter pauses. Static `*-preview.png` files are enlarged Godot captures.

## Delivered clips

Both `butters-traversal.png` and `void-traversal.png` are **1536×512 RGBA** atlases, four rows of twelve **128×128** frames: 48 frames per cat, 96 new frames total. Matching `*-traversal.tres` SpriteFrames resources contain:

| Row | Clip | Frames | FPS | Loop | Treatment |
|---|---|---|---|---|---|
| 0 | jump | 12 | 18 | No | Crouch, extension, then airborne tuck |
| 1 | fall | 12 | 10 | Yes | Paws reaching down, slight body/tail movement |
| 2 | landing | 12 | 20 | No | Ground contact, compression, return to neutral |
| 3 | dash | 12 | 24 | No | Lower, elongated silhouette with limbs swept back; neutral recovery |

Butters compresses more heavily; Void has a lighter crouch, stronger jump tilt and longer dash silhouette. The nominal standing paw baseline remains y=108. Symmetric recovery clips intentionally reuse poses in reverse; twelve frames does not mean twelve unique drawings.

## Technical boundaries

These are **in-place presentation animations**. The actual jump arc, downward velocity and dash travel must come from gameplay physics, not root motion in the atlas. Small pose offsets convey body motion only. Do not delay a physical jump to wait for the anticipation frames. Future integration should select or retime the extension/tuck frames from actual movement state, and interrupt jump with fall/landing when appropriate. Dash timing also needs to follow gameplay rather than the preview FPS.

No gameplay code or sprite references changed. This is not a replacement ten-row gameplay sheet. Double-jump-specific poses, aerial dash variation, combat and survival animations remain future batches. No shadows, smoke or motion trails are baked into the cat frames.

## Reproduce

From the project root, using Godot with a rendering backend for baking:

```text
godot --path . --script res://tools/sprite_animation/bake_traversal.gd
godot --headless --path . --editor --quit
godot --headless --path . --script res://tests/traversal_animation_check.gd
godot --path . --script res://tools/sprite_animation/capture_traversal.gd
```

The traversal rig extends the unchanged v1 rig and reads unchanged parts from `animation-v1/source/`. The baker writes only this v2 directory. The manifest records clip rows, speeds, looping and each frame's visible bounds. These are build/review tools; exported gameplay only needs the PNGs and SpriteFrames once integrated.

## Verification

- Rendered bake: 96 nonempty, unclipped frames.
- Asset/resource checks: **32 passed, 0 failed**; dimensions, alpha, matte removal, pose variation, correct rows and loop/one-shot flags.
- Enlarged jump and dash captures visually inspected; both full atlases inspected.
- Preview JavaScript syntax checked and local page served successfully.
- Original/master and v1 locomotion PNG checksums verified unchanged.

This remains a cutout rig first pass; limb articulation and joins may benefit from hand polish before final integration. Review the actions in motion before extending into attacks.
