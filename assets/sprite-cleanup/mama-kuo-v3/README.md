# Mama Kuo v3

Revised at the owner's request: Mama Kuo is a younger Chinese adult woman with long black hair. Glasses, gold accessories, black/gold clothing and floating spirit form retained. All ten existing clips are rebuilt with her revised design: 120 frames, transparent 128px cells, full atlas, individual clip strips and Godot SpriteFrames resource.

The original atlas and characters-v2 are preserved; hashes are recorded in preserved-hashes.json. The Cat Catcher and live game are unchanged. This is a separate review set.

Rebuild: Godot --path . --script res://tools/sprite_animation/bake_mama_kuo_v3.gd

Validate after importing: Godot --headless --path . --script res://tests/mama_kuo_v3_check.gd

The existing deterministic story character rig supplies the same movement and timing as v2. Open preview.html to inspect all clips.
