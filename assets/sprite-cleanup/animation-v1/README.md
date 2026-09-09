# Butters and Void — locomotion animation v1

Created 6 September 2026 from the owner's approved cleanup direction. This is the first animation set, not a replacement for the complete gameplay atlas.

## Review

Open `preview.html` in a browser. Choose **Idle + blink** or **Run**, pause, scrub the 12 frames, change playback speed, zoom or background, and inspect the native-size views. The page needs no external libraries or network connection; keep it beside both PNG sheets.

Godot preview: open `res://tools/sprite_animation/locomotion_preview.tscn` and run that scene with F6. Space switches idle/run; Enter pauses/plays. Do not change the project's main scene to preview these assets.

`idle-preview.png` and `run-preview.png` are static Godot-rendered previews. The HTML page and Godot scene show the actual animation.

## Deliverables

| Character | Sheet | Godot resource | Idle | Run |
|---|---|---|---|---|
| Butters | `butters-locomotion.png` | `butters-locomotion.tres` | 12 frames at 6 FPS | 12 frames at 14 FPS |
| Void | `void-locomotion.png` | `void-locomotion.tres` | 12 frames at 6 FPS | 12 frames at 18 FPS |

Each sheet is **1536×256 RGBA**, with **128×128 cells**, 12 columns and two rows. Row 0 is idle; row 1 is run. Both cycles loop. All 48 frames have transparent padding. Nominal standing paw baseline is y=108 within the cell. Characters face right; left-facing presentation can flip the complete sprite.

Idle has slight breathing, head/tail movement and one closed-eye frame. Run uses a four-leg cutout gait, body movement and tail counter-motion. Butters has a slower cadence; Void has a wider stride and faster cadence. Playback speed is a review default, not gameplay movement tuning.

## Preservation

The original master sprite sheets, approved cleanup sample and current game's sprite references were not replaced. This folder is a separate version. Existing gameplay still loads the original full atlases.

Do **not** rename these two-row sheets to the original ten-row atlas filenames: the remaining actions are not present. They will need an explicit presentation integration once the full required action set and foot anchoring are agreed.

## Production pipeline

1. The approved Butters/Void cleanup image served as the identity reference.
2. The built-in image generation tool created one reusable parts sheet per character: open head, torso, tail, front leg, hind leg, closed head. Exact prompts are preserved under `source/`.
3. `tools/sprite_animation/cat_pose_rig.gd` loads each parts sheet into reusable sprite parts. A rendering material removes the technical magenta matte, including dark edge spill. The raw source PNGs are preserved unchanged.
4. The rig controls breathing, blinking, limb endpoints, body movement and tail rotation with deterministic pose functions.
5. `bake_locomotion.gd` renders each pose through a transparent 128×128 Godot viewport and exports the PNG atlases, `.tres` resources and `manifest.json`.

Frames were **not independently generated**. Every animation frame uses the same underlying character parts. Source-parts generation can introduce contour differences from the approved sample; these are first rigged interpretations, not pixel-exact copies of that sample.

The baker's output is restricted to this version's directory. To make a second version, duplicate the output folder and update the baker's `OUTPUT` constant deliberately; preserve v1 for comparison.

## Reproduce

Run from the project root using the project's Godot version:

```text
godot --path . --script res://tools/sprite_animation/bake_locomotion.gd
godot --headless --path . --editor --quit
godot --headless --path . --script res://tests/animation_asset_check.gd
```

Baking requires a rendering backend: **do not use `--headless` for the first command**. The headless editor command refreshes imports before checking `.tres` resources. The source-image loader is an editor/build utility, not an exported-game dependency.

Optional static captures:

```text
godot --path . --script res://tools/sprite_animation/capture_preview.gd
```

## Validation and limitations

- Baker: all 48 frames nonempty and inside their cell boundaries.
- Asset checks: **20 passed, 0 failed**. Checks dimensions, alpha, source-matte removal, frame variation, loop resources and atlas row/column mapping.
- Godot preview scene loads without script/resource errors. Enlarged idle/run render captures were inspected.
- Original Butters/Void SHA-256 values still match the preservation record in `../preview-v1/original-hashes.json`.
- Browser page JavaScript and local asset responses were checked; browser visual automation was unavailable. Use the independently verified Godot preview if needed.
- This is cutout-based motion. Limb deformation, shoulder/hip overlaps and pixel transitions still benefit from hand polish. A finished run may need additional bent-paw poses rather than only transforming the neutral leg.
- In-game ground speed and animation playback are not coupled yet. Tune that relationship before integrating so feet do not slide.
- No gameplay animation replacement, physics, combat data or network code was changed for this task.

## Next animation batches

1. Jump takeoff, ascent, fall and landing; dash and air dash.
2. Ground attacks and combo transitions with contact poses matched to actual startup/active/recovery timings.
3. Aerial attack, Upperclaw and downward slam.
4. Hurt, downed, lick-revive and victory.

Keep one reusable identity/pose source, add articulated limbs and action-specific poses where required, then bake and review at native size before integrating.
