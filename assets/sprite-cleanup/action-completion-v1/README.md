# Action completion — main game assets

15 replacement clips, 12 frames each: 180 transparent frames in 128px cells.

- Butters: attack, belly_bash, hurt, downed, lick_revive, victory.
- Void: attack, upperclaw, hurt, downed, lick_revive, victory.
- Jabba: swat and charge (tucked roll).
- Biscuit projectile: default (cyan possession orb and trail).

These clips are installed through core/approved_sprite_library.gd. Hero attacks, special moves, downed and revive use the existing gameplay state selection. Hurt uses the existing replicated knockback duration. Victory is a brief presentation on level completion and does not lock controls. Jabba selects swat and charge from his existing attack IDs. The projectile's collision, speed, damage and lifespan are unchanged.

The character animations use the approved cutout rigs and existing source artwork in animation-v1/source and enemies-v2/source. The projectile reuses the approved cyan orb from characters-v2/source/cat_catcher-parts.png with a code-drawn pixel trail. Tongue and claw accents are drawn by the pose rig. These are deterministic rig animations, not individually hand-drawn frames.

Original artwork remains archived; no active player, enemy, NPC or projectile frame references assets/sprites/. preserved-hashes.json records the untouched original PNGs.

Rebuild with a rendering backend: Godot --path . --script res://tools/sprite_animation/bake_action_completion.gd

Import in Godot, then run tests/action_completion_check.gd and tests/approved_sprite_integration_check.gd. Validation: 95 asset checks, 36 runtime integration checks and 362 gameplay checks passed. The integration audit visits every frame of each active character set and the projectile. Native town checks also cover the live scene.

Open preview.html to inspect the replacements. Clip strips and full atlases are provided alongside the Godot SpriteFrames resources. The Cat Catcher still requires an encounter design; this action-completion task adds no new boss encounter.
