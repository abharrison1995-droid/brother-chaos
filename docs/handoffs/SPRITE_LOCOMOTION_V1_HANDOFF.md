# Task

Begin animations for Butters and Void using the approved cleanup, preserving original sprites. 6 September 2026.

# Status

COMPLETE for the initial idle/run animation batch; final full animation production remains ongoing.

# Summary

Added separate reusable cutout sources and deterministic Godot rigs, two 24-frame transparent atlases, matching SpriteFrames resources, an interactive browser review page and a standalone Godot preview scene. The existing game continues using its original sprites.

# Files added

- `assets/sprite-cleanup/animation-v1/`: sources, prompts, PNG atlases, `.tres` resources, manifest, preview page, static previews and production notes.
- `tools/sprite_animation/`: reusable pose rig, baker, Godot review scene/script and capture utility.
- `tests/animation_asset_check.gd`: image/resource regression checks.
- This handoff.

# Files modified

No existing gameplay scripts or sprite originals modified for this task. Earlier working-tree changes belong to prior Level 1 work.

# Architecture decisions made

Generate reusable character parts once, then pose and bake deterministically. Render-time chroma masking produces transparent frames without modifying source files. Two-row atlases remain separate from ten-row gameplay atlases. The pose rig is a build/review utility and does not become a new gameplay dependency.

# Tests

- Rendered bake: 48 frames, no empty or cell-edge-clipped frames.
- `godot --headless --path . --script res://tests/animation_asset_check.gd`: 20 passed, 0 failed.
- Headless editor import and standalone Godot preview scene load: no script/resource errors.
- Original source hashes checked against the prior preservation record: unchanged.
- Browser page script syntax and loopback asset responses checked.

# Manual verification

Inspected generated parts, both atlases, and enlarged Godot idle/run captures. Provided a running interactive review page; browser UI automation could not initialize on this device, so no browser screenshot QA is claimed.

# Known issues

First cutout gait rather than final handcrafted deformation. Limb joins and contacts need artistic review; run playback must be matched to actual game speed before integration. Generated source parts approximate the approved cleanup instead of preserving every source pixel.

# Deferred by design

Jump/fall/landing, dash, attacks, damage/downed/revive/victory, final hand cleanup and gameplay replacement.

# Technical debt

Rig dimensions/pose parameters currently live in one small build script. Promote them to per-character resources when additional actions make that useful. Sources are required only for rebaking, not for the exported SpriteFrames resources.

# Canon/decision-register changes proposed

None. The owner's approved style and the existing master-reference → rig/pose → bake pipeline were followed.

# Recommended next task

Review idle/run motion, then add jump/fall/landing and dash poses before combat animation integration.

# Stop condition

The initial two-character locomotion batch is delivered separately; all original sprite assets and current game references remain intact.
