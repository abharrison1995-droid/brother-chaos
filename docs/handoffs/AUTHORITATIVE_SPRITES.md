# Authoritative sprite sources — 9 September 2026

The owner promoted the approved sprites to the main game versions. core/approved_sprite_library.gd is the source selection point. Older review-only statements in the asset creation notes describe their status before this promotion.

| Character | Main source | Active use |
| --- | --- | --- |
| Butters / Void | animation-v1 locomotion + animation-v2 traversal + action-completion-v1 | All movement, combat, hurt/downed, revive and victory clips |
| Scrapper / Siam / Biscuit | enemies-v2 | All five existing enemy states |
| Jabba | enemies-v2 + action-completion-v1 | Idle, walk, slam, swat, roll, hurt and defeat |
| Biscuit projectile | action-completion-v1 | Cyan spectral spit with animated trail |
| Mama Kuo | mama-kuo-v3 | Full ten-clip resource; idle and telepathy selected by current story presentation |
| Cat Catcher | characters-v2 | Default resource in prototype/narrative/cat_catcher_presentation.tscn; not placed in the town because no encounter exists |

Mama Kuo's authoritative appearance is a younger Chinese adult woman with black hair, glasses and her gold spirit form.

All previously uncovered actions now have replacements. No active character/projectile frame references the original sprite directory. The original sheets are archival only. Hero hurt responds to the existing replicated knockback duration; victory plays briefly when the level completes, without blocking movement or combat. Animation never controls damage, hitboxes, AI or replication timing.

New sprites are aligned to the existing physical floor using their authored y=108 baseline; gameplay collision sizes are unchanged. All original images and earlier versions remain on disk.

Validation: existing gameplay runner, approved_sprite_integration_check.gd and town_playable_check.gd. The integration test instantiates actual actors and checks the underlying atlas paths, frame coverage and narrative playback, not just the registry.
