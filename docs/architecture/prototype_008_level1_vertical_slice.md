# Prototype 008 — Level 1 Playable Vertical Slice

## Purpose

Phase 14 composes the approved prototype systems into one manually authored,
networked greybox: `prototype/rooms/level1_vertical_slice.tscn`. It is a
playtest slice, not a procedural generator, global encounter director, quest
system, or final Level 1.

## Level flow

`L1_00 START` is safe and calm, followed by the existing Mama Kuo intro and
objective. The route then introduces a single Fast Cat, a three-platform
vertical climb, a single Tank Cat, Fast+Tank and Fast+Ranged encounters, a Ranged Cat
encounter with open sight line, a quiet final approach/checkpoint, Jabba's
existing pre-fight sequence and arena, then a post-Jabba `LEVEL 1 PROTOTYPE
COMPLETE` endpoint. Geometry is deliberately greybox and horizontally
connected so each local device retains its own existing camera.

## Encounters

`EncounterRegion` is a small Level 1-only ownership node. It holds explicit
NodePaths to its authored enemies and replicates only `is_active` and
`is_completed` from host to client. Inactive enemies have their physics
disabled; completion disables them before their ordinary respawn timers can
restart the encounter. The host alone activates, completes, and resets a
region. Cleared ordinary encounters stay cleared for the current run; a wipe
resets only incomplete regions.

This is intentionally narrower than a global encounter-director framework.
Combat continues to route through `CombatResultBridge`; enemy and player
architectures are not level-specific.

## Checkpoints and reset

`Level1VerticalSlice` owns an in-memory replicated checkpoint id. `start` is
the initial spawn; the existing Mama sequence's `level1_intro_complete`
trigger advances to `after_mama`; the quiet approach advances to `pre_jabba`.
When both brothers are DOWNED, the host restores both to the latest checkpoint,
resets incomplete ordinary encounters, and resets a live Jabba encounter.
Completed story sequences remain one-shot through the existing
`NarrativeSequenceRunner`; Jabba's pre-fight therefore does not replay after a
wipe. No save/persistence system exists.

## Narrative and Jabba

The Level 1 scene registers and uses the existing Phase 12 Mama sequence and
Phase 13 Jabba pre/post-fight sequences unchanged. The level reacts only to
their existing gameplay trigger ids. Mama and dialogue presentation remain
data/runner driven. Jabba remains inactive until its pre-fight trigger; defeat
starts the existing aftermath if needed and permits the endpoint.

## Networking

The host owns encounter activation/completion/reset, checkpoint changes,
narrative transitions, Jabba activation/reset/defeat, and slice completion.
Clients receive replicated state and retain their existing local camera/player
control behavior. The `--level1-smoke` two-process test asserts later,
meaningful converged states rather than early `_ready()` logs.

## Deferred by design

Cat Catcher, procedural generation, full environment art, save games, loot,
XP, equipment, new enemy archetypes, touch controls, matchmaking, rollback,
wall jumping, and balance retuning are outside this slice.

## Human playtest questions

Automated tests establish wiring, not feel. Playtest should assess platform
spacing for both characters, readability of Fast/Tank/Ranged pressure, both
mixed-encounter and revive spaces, player separation, Mama interruption,
Jabba duration/readability/revive openings, and whether the greybox pacing
contains enough quiet traversal between fights.
