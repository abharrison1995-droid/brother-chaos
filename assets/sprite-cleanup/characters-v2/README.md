# Mama Kuo and the Cat Catcher — v2 frame sets

Created 8 September 2026. Separate review assets, with no changes to the live game, original Mama Kuo atlas, earlier hero/enemy sets or dialogue.

Mama Kuo retains her white hair, glasses, dark gold-trimmed robe and floating gold/sage spirit trail. The Cat Catcher is a new proposed design: a lanky theatrical Victorian villain with a crooked top hat, long coat, hooked nose, catching net and cyan possession magic, drawing on the requested Child Catcher inspiration.

## Included sets

### Mama Kuo
| Row | Clip | Frames | FPS | Loop |
| --- | --- | --- | --- | --- |
| 0 | idle | 12 | 8 | Yes |
| 1 | float | 12 | 12 | Yes |
| 2 | talk | 12 | 12 | Yes |
| 3 | gesture | 12 | 12 | No |
| 4 | telepathy | 12 | 12 | Yes |
| 5 | blessing | 12 | 12 | No |
| 6 | appear | 12 | 14 | No |
| 7 | disappear | 12 | 14 | No |
| 8 | hurt | 12 | 16 | No |
| 9 | concern | 12 | 10 | No |

### The Cat Catcher
| Row | Clip | Frames | FPS | Loop |
| --- | --- | --- | --- | --- |
| 0 | idle | 12 | 8 | Yes |
| 1 | walk | 12 | 12 | Yes |
| 2 | run | 12 | 16 | Yes |
| 3 | taunt | 12 | 12 | No |
| 4 | cast | 12 | 14 | No |
| 5 | net_sweep | 12 | 18 | No |
| 6 | capture | 12 | 16 | No |
| 7 | hurt | 12 | 18 | No |
| 8 | stagger | 12 | 14 | No |
| 9 | dead | 12 | 14 | No |

240 total frames. Every cell is 128 × 128; each combined atlas is 1536 × 1280 RGBA. Each clip also has a 1536 × 128 strip. Matching SpriteFrames .tres resources carry the row regions, speeds and loop flags.

## Preview
Open preview.html locally or on the project's existing localhost:8796 server. Select a character and clip; pause, scrub all twelve frames, adjust speed/background, and inspect actual size. Repeating one-shots is a preview option only. A fade-in starts fully transparent and a fade-out ends fully transparent by design.

## Production notes
These are deterministic cutout animation sets using generated reusable parts, not individually hand-drawn frames. The 512px master images are enlarged idle rig renders. The Cat Catcher's source has real alpha, preserved directly. Mama Kuo's source matte is keyed by the rendering shader. Exact source prompts and the matte correction prompt are stored in source/.

The set covers the ten named actions for each character. It does not implement a complete boss encounter, hitboxes, movement speeds, capture rules, projectile behavior or dialogue. Cast/capture include presentation effects only. The Cat Catcher's net is hidden during defeat. His proposed moves do not establish final story canon. Mama Kuo's appearance and disappearance alpha is baked into the pixels; no runtime fade is required to play these clips.

Rig: tools/sprite_animation/story_character_rig.gd
Baker: tools/sprite_animation/bake_story_characters.gd
Configuration: clips.json (shared by baker; preview embeds the same definitions)
Validation: tests/story_animation_check.gd
Source preservation: preserved-hashes.json

Validation result: 110 checks passed, 0 failed; all 240 rendered cells have valid bounds (with the two intended transparent fade endpoints), Mama Kuo's original hash is unchanged, preview JavaScript syntax passes and preview HTTP returns 200. Masters and representative motion strips were visually inspected. Browser interaction was not automated.

Rebuild with a rendering backend:
`Godot --path . --script res://tools/sprite_animation/bake_story_characters.gd`
Import and check:
`Godot --headless --path . --editor --quit`
`Godot --headless --path . --script res://tests/story_animation_check.gd`
