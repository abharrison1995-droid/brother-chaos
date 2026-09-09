# Task

Overhaul existing enemy-cat sprites in the approved hero style while keeping new versions separate.

# Status

COMPLETE for the first four master-pose studies; animation sheets and gameplay integration are not included in this art-review batch.

# Summary

Created Scrapper Noir, Siam Bruiser, Biscuit Spitter and Jabba master poses, using original enemy references and the approved hero style. Each has a transparent 512px master and 128px sample, plus an original-versus-new review page.

# Files added

`assets/sprite-cleanup/enemies-v1/` (art, sources, prompts, checksums, manifest, preview and notes), `tools/sprite_animation/bake_enemy_masters.gd`, and this handoff.

# Files modified

No original enemy PNGs or enemy/gameplay references changed.

# Architecture decisions made

Use one master per enemy as the basis for later rig/pose/bake animation. Keep possession effects separate. Source generation uses the built-in image tool; a Godot material renders the technical matte as transparent without modifying source files.

# Tests

Eight rendered outputs checked for alpha, bounds, nonempty art and technical matte: zero invalid outputs. Original hashes match. Comparison-page JS syntax and local HTTP response checked.

# Manual verification

Inspected all original atlases, generated sources and transparent master outputs. No live gameplay integration test claimed.

# Known issues

Generated master interpretations need identity/pose approval. Single images cannot replace the existing multirow atlases. Final animation timings and in-game size remain to be established.

# Deferred by design

Enemy animation cycles, projectile rework, final gameplay integration and balance changes.

# Technical debt

The small rendering utility shares the existing rig's matte/bounds helper; extraction can be consolidated if further art batches justify it.

# Canon/decision-register changes proposed

None.

# Recommended next task

Review the four master poses, then create consistent reusable enemy animation rigs and action-specific poses.

# Stop condition

Separate master studies delivered; original files and game behaviour preserved.
