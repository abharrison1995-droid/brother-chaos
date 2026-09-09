# Task

Create the next approved sprite-animation batch: jump, fall, landing and dash for Butters and Void. 7 September 2026.

# Status

COMPLETE for this separate animation batch; gameplay integration remains deferred.

# Summary

Added four twelve-frame clips per cat (96 frames total), transparent atlases and Godot resources. The review page includes these clips alongside the existing idle/run set. All original/master and v1 locomotion PNGs remain unchanged, verified by hashes.

# Files added

- `assets/sprite-cleanup/animation-v2/`: atlases, SpriteFrames, manifest, preservation hashes, preview HTML/JS, static captures and production notes.
- `tools/sprite_animation/traversal_pose_rig.gd`: subclass of the unchanged v1 rig.
- `tools/sprite_animation/bake_traversal.gd`, `capture_traversal.gd`, `traversal_preview.gd/.tscn`.
- `tests/traversal_animation_check.gd` and this handoff.

# Files modified

No existing gameplay scripts, original sprite PNGs or approved v1 animation assets changed for this task.

# Architecture decisions made

Reuse the same source parts; no independently generated frames. Fall loops; jump, landing and dash stop at their last frame. Review-page replay is separate from resource looping. Actor movement remains a physics responsibility. Anticipation/playback timings are review defaults and must be reconciled with actual gameplay timing during integration.

# Tests

Rendered bake: 96 valid frames, zero clipping/empty-frame errors. `tests/traversal_animation_check.gd`: 32 passed, 0 failed. Godot import and rendered capture completed. Preview JS syntax and HTTP response checked. Preservation hashes match.

# Manual verification

Inspected both full atlases and enlarged Godot jump/dash captures. No gameplay integration or live platforming feel test claimed.

# Known issues

First-pass cutout articulation; final hand polish and motion review are still useful. These are in-place poses and do not implement a jump arc or dash displacement. Not a complete character animation set.

# Deferred by design

Combat/survival actions, specific double-jump/air-dash variations, game integration and final timing polish.

# Technical debt

The traversal baker is deliberately separate from v1 to preserve reproducibility. Consolidate the shared export logic if further batches make duplication costly.

# Canon/decision-register changes proposed

None.

# Recommended next task

Review traversal motion, then author attack anticipation/contact/recovery poses against the existing combat timings.

# Stop condition

The requested four-action batch is delivered independently of original assets and gameplay.
