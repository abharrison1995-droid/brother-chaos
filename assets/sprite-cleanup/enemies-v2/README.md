# Enemy art v2 — possession and first animations

Review set created 7 September 2026. Nothing is swapped into the live game.

## Visual changes
- Scrapper Noir, Siam Bruiser and Biscuit Spitter: pupil-less cyan eyes and cyan spectral fur markings, preserving their charcoal, Siamese and ginger identities.
- Jabba: narrowed green eyes, hostile brows and a snarling attack face; original pear-shaped white belly, patches and tail retained.

## Files
Each enemy has a transparent 1536 × 640 PNG atlas, a Godot SpriteFrames resource, a 128 × 128 idle image and a 512 × 512 enlarged rig render. Source parts and prompts are in source/.
The enlarged master is an assembled rig render, not a separate hand-painted master.

| Row | Clip | Frames | FPS | Loop |
| --- | --- | --- | --- | --- |
| 0 | idle | 12 | 8 | Yes |
| 1 | walk | 12 | 12 | Yes |
| 2 | attack | 12 | 16 | No |
| 3 | hurt | 12 | 18 | No |
| 4 | dead | 12 | 14 | No |

Total: 240 frames. All cells are 128 × 128, baseline near y=108. Preview labels dead as Defeat; the resource uses dead to match the existing convention.

## Method and scope
Generated reusable body parts are posed deterministically with tools/sprite_animation/enemy_pose_rig.gd. Faces swap to a snarl during attacks and hurt. These are first-pass cutout animations, not individually hand-drawn frames. The source magenta matte is keyed out by the existing Godot rig shader; exported PNGs have actual alpha.

Scrapper swipes, Siam strikes with a heavier stance, Biscuit winds up and spits, Jabba raises his arms and slams. Hurt recoils; defeat settles into a slumped pose. No projectile asset or hitbox/event timing is included. Jabba's roll and any additional boss moves need their own subsequent set. Runtime profiles, collision and gameplay timings remain unchanged.

Open preview.html locally or via the existing port 8796 server. It includes pause, frame scrub, speed, background, native-size inspection and links to previous art. Repeated one-shots are a preview option only.

## Rebuild and validation
Run Godot with a rendering backend:
`Godot --path . --script res://tools/sprite_animation/bake_enemy_animations.gd`
Then import and validate:
`Godot --headless --path . --editor --quit`
`Godot --headless --path . --script res://tests/enemy_animation_check.gd`

preserved-hashes.json records original enemy atlases and approved v1 masters before this work. No old artwork is overwritten.

Validation completed: 76 asset/resource checks passed; all 240 rendered cells are nonempty with edge padding, source hashes unchanged, preview JavaScript syntax valid, and preview HTTP response 200. Masters and atlases were visually inspected. Browser interaction was not automated.
