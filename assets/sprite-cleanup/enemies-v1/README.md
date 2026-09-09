# Enemy sprite overhaul — master studies v1

Four separate master-pose studies matching the approved Butters/Void cleanup direction. Existing enemy sprite sheets and game references are untouched.

Open `preview.html` for original-first-frame versus new-art comparisons. Switch between 128px samples and larger master art, and try dark/light backgrounds. These are **single idle-pose studies**, not completed animated atlases.

| Enemy | Preserved identity | New assets |
|---|---|---|
| Scrapper Noir | Charcoal coat, yellow-green eyes, scruffy thin build, long raised narrow tail | `scrapper_noir-master.png`, `scrapper_noir-idle-128.png` |
| Siam Bruiser | Cream coat, chocolate points, blue eyes, red neckerchief, heavy stance | `siam_bruiser-master.png`, `siam_bruiser-idle-128.png` |
| Biscuit Spitter | Light ginger tabby stripes, golden eyes, pale paws/muzzle, narrow striped tail | `biscuit_spitter-master.png`, `biscuit_spitter-idle-128.png` |
| Jabba | Huge white belly, ginger/charcoal patches, green eyes, white-tipped ginger tail | `jabba-master.png`, `jabba-idle-128.png` |

Master PNGs are **512×512 RGBA**. Sprite samples are **128×128 RGBA**, with a provisional paw baseline of y=108. Jabba occupies more of his cell than the ordinary enemies. These dimensions are review choices, not final enemy scale/collision decisions. Do not replace an existing multirow sheet with one of these single images.

## Creation and preservation

The built-in image generation tool created one master per enemy, using that enemy's original atlas as the identity reference and the approved hero cleanup as the style reference. Exact prompts and raw outputs are preserved under `source/`.

Raw outputs use a technical magenta matte. `tools/sprite_animation/bake_enemy_masters.gd` renders them through a Godot masking material to produce genuinely transparent masters and sprite samples. It preserves raw source files and writes only into this version's folder. No Python image editing was used.

The new art improves contours, faces, paws and shading but is an interpretation of each original, not a pixel-exact remaster. Compare markings and proportions before animation production. Possession effects are intentionally kept out of the artwork so their colour/glow can remain an independent gameplay presentation layer.

## Verification

- All eight rendered images checked for nonempty content, cell-edge padding, alpha transparency and remaining technical matte pixels: zero invalid outputs.
- All four transparent masters visually inspected.
- Original four enemy PNGs SHA-256 checked against `preserved-hashes.json`: unchanged.
- Comparison JavaScript syntax and local page response checked.

Reproduce using Godot with a rendering backend (omit `--headless`):

```text
godot --path . --script res://tools/sprite_animation/bake_enemy_masters.gd
```

## Next stage

After master-pose approval, derive reusable parts/poses and bake each enemy's actual animation vocabulary: idle, walk, attack, hurt and defeat; Biscuit needs its spit/projectile presentation and Jabba needs his swat/slam/roll-specific poses. Do not independently generate every animation frame. Integrate only after frame counts, hit-contact timing and presentation scale match the existing enemy profiles.
