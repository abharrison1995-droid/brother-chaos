# Task

Brief identifier: IMPLEMENTATION BRIEF 008 — Phase 14: Level 1 Playable Vertical Slice

# Status

COMPLETE for automated integration. Human design approval remains pending playtest.

# Summary

Added a connected, manually authored Level 1 greybox that composes existing
movement, combat, survival/revive, standard-enemy, narrative, and Jabba
systems. It contains a safe start, Mama Kuo intro, separate Fast/Tank/Ranged
introductions, Fast+Tank and Fast+Ranged mixed encounters, vertical traversal, pre-Jabba
checkpoint, existing Jabba encounter, and a clear prototype endpoint.

# Files added

- `core/encounter/encounter_region.gd`
- `prototype/rooms/level1_vertical_slice.gd`
- `prototype/rooms/level1_vertical_slice.tscn`
- `docs/architecture/prototype_008_level1_vertical_slice.md`
- `docs/handoffs/PHASE_14_HANDOFF.md`

# Files modified

- `tests/test_runner.gd` — TEST-800–806, 810, 820, 830 and 860 structural slice coverage.
- `tests/integration/run_local_session_check.sh` — TEST-N800–810 two-process Level 1 progression smoke.

# Architecture decisions made

One connected scene uses named level sections rather than a new scene-loading
framework. `EncounterRegion` is a narrow owner for explicitly authored enemy
references and host-replicated activation/completion/reset state. Checkpoint
state belongs to the Level 1 scene, never `PrototypePlayer`. Cleared ordinary
encounters stay cleared for the run; incomplete encounters reset on a wipe.

# Level Flow

Start → Mama Kuo intro/objective → movement → Fast Cat → vertical platforms →
Tank Cat → Fast+Tank → Ranged Cat → Fast+Ranged → quiet pre-Jabba checkpoint → Jabba →
prototype-complete endpoint.

# Scene Structure

`level1_vertical_slice.tscn` contains `Players`, `Projectiles`, authored
enemy instances, `Encounters`, `Triggers`, `NarrativeSequenceRunner`, Mama,
Jabba, greybox floor/platforms, and presentation/debug UI.

# Mama Kuo Intro

Uses the approved Phase 12 `level1_intro_sequence` unchanged. Its existing
completion trigger advances the host-owned checkpoint to `after_mama`.

# Fast Cat Encounter

One inactive Fast Cat becomes active only when its authored trigger is
entered; completion marks it cleared for the run.

# Vertical Traversal

Three stepped platforms require existing jump/double-jump/air-control/dash
vocabulary, without wall jumping. Human playtesting must validate exact
spacing for both characters.

# Tank Cat Encounter

One Tank Cat is introduced in its own open greybox space before the mixed
encounter.

# Ranged Cat Encounter

One Ranged Cat is placed after mixed combat with an open, reachable sight line
rather than an unreachable sniper platform.

# Mixed Encounters

The authored mixed encounters are Fast+Tank and Fast+Ranged. They deliberately
avoid large swarms; the Ranged Cat remains a separate readable introduction.

# Checkpoint System

In-memory host-replicated checkpoints: `start`, `after_mama`, and
`pre_jabba`. No persistence across application launches.

# DOWNED / Reset Flow

Both DOWNED restores both brothers at the current checkpoint, resets
incomplete ordinary encounters, and resets live Jabba. One-shot narratives
are not replayed by that reset.

# Jabba Approach

A quiet greybox stretch carries the `pre_jabba` checkpoint before the existing
pre-fight narrative trigger.

# Jabba Encounter

Uses the approved Phase 13 Jabba scene/data/narrative/HUD unchanged. Level 1
only starts it from the existing gameplay trigger and observes defeat.

# Slice Completion

After Jabba is defeated, the endpoint trigger replicates `LEVEL 1 PROTOTYPE
COMPLETE` to both peers.

# Host Authority

Host owns all progression, checkpoint, encounter, enemy, narrative and Jabba
state transitions. Clients consume replicated state; no client declares level
progression.

# Tests

- Native: `XDG_DATA_HOME=/tmp/... XDG_CONFIG_HOME=/tmp/... /home/swarm/bin/godot --headless --path . --script res://tests/test_runner.gd`
  - PASS — **362 passed, 0 failed**.
  - Godot retains pre-existing teardown diagnostics for CanvasItem/ObjectDB/RID/resource cleanup after the passing result.
- Syntax: `bash -n tests/integration/run_local_session_check.sh`
  - PASS.

# Two-Process Tests

- `XDG_DATA_HOME=/tmp/... XDG_CONFIG_HOME=/tmp/... GODOT_BIN=/home/swarm/bin/godot tests/integration/run_local_session_check.sh`
  - PASS.
  - Adds TEST-N800–810: Level 1 load, Mama/checkpoint convergence, first and
    mixed encounter completion, pre-Jabba checkpoint, Jabba replication and
    defeat, and slice-completion convergence.

# Manual verification

Not run: this environment is headless. The scene is ready for designer host +
client playtesting; this is a required Phase 14 deliverable before design
approval.

# Known issues

- Greybox dimensions and encounter pacing have not been human tested.
- Existing Godot teardown diagnostics remain after the native runner passes.
- The wider harness's previously documented sandbox timing/teardown caveats
  remain external to Level 1; this run completed successfully.

# Deferred by design

Cat Catcher, procedural generation, final environment art, persistence,
loot/XP/equipment, touch controls, new enemy types, matchmaking/relay/NAT,
rollback, wall jumping, and proactive combat balance retuning.

# Technical debt

The phase's structural native test reads the scene text instead of instancing
it because the lightweight headless runner does not compile autoload-dependent
room scripts when they are preloaded before project initialization. The actual
scene is parsed by the headless editor and exercised by the real two-process
smoke.

# Canon/decision-register changes proposed

None.

# Recommended next task

Human playtest and Phase 15 touch-control work, using playtest observations to
drive later tuning rather than speculative retuning now.

# Stop condition

Confirmed: no Cat Catcher, procedural generation, save system, final art,
touch controls, or other Phase 15+ system was intentionally implemented.
