# Phase 13 Handoff — Jabba the Cat, First Miniboss

## Status

Complete, including sprite presentation integration. Native suite: **351
passed, 0 failed** (338 baseline + 7 new sprite-presentation tests,
TEST-694–700, zero regressions). Two-process integration suite: all
Jabba-specific checks (TEST-N600–N611) pass; the suite's known failures are
pre-existing sandbox flakiness documented in
[PHASE_10_FINAL_CLOSURE.md](PHASE_10_FINAL_CLOSURE.md) — (a) `TEST-N300`
network-init-ordering flakiness in `run_enemy_authority_check`, occurring
before any Jabba check runs, and (b) a client-side peer-disconnect race at
`--quit-after` expiry that emits five `ERROR:` lines (`Node not found`,
RPC/packet errors referencing the departed player node) after the encounter
has already fully resolved and `[ROOM] Session lost` has logged — both
unrelated to Jabba or to this phase's sprite work. See "Automated Tests" and
"Network Integration Tests" below for how this was verified in isolation.

## Jabba Architecture

`JabbaTheCat` extends `StandardEnemy` and reuses every shared foundation
(health, combat lifecycle, hitbox/hurtbox, `EnemyBrain.select_target`, host
authority, `CombatResultBridge`) unmodified. No branch was added to
`EnemyBrain` or `StandardEnemy`. Jabba-specific additions are: `JabbaAttackBrain`
(move selector), `JabbaProfile` (data + `launchable` flag), and
encounter-activation/defeat state. Full detail in
[prototype_007_jabba_miniboss.md](../architecture/prototype_007_jabba_miniboss.md).

## Sprite Integration

A real Jabba sprite sheet is now wired in as presentation only:
`assets/sprites/enemies/jabba_master_spritesheet_128x128.png` (1024×768,
8 cols × 6 rows, 128×128 cells), sourced from the project's own art
generator (`generate_jabba_sub_boss.py`). Rows/frame counts/fps were taken
directly from that generator script, not guessed:

| Row | Anim   | Frames | FPS | Semantic use |
|-----|--------|--------|-----|---------------|
| 0   | idle   | 8      | 8   | IDLE |
| 1   | walk   | 8      | 8   | MOVE, and fallback for SWAT and REPOSITION/turn (no dedicated art for either) |
| 2   | slam   | 7      | 10  | SLAM |
| 3   | roll   | 6      | 12  | CHARGE |
| 4   | hurt   | 4      | 10  | HIT |
| 5   | defeat | 6      | 8   | DEFEATED |

Row/frame numbers are declared on `JabbaProfile`
(`sprite_slam_row/frames`, `sprite_charge_row/frames`; idle/walk/hurt/dead
reuse the base `EnemyProfile` sprite fields) and set on
`data/enemies/jabba_the_cat_profile.tres`. `JabbaTheCat._setup_sprite()`
builds an `AnimatedSprite2D`'s `SpriteFrames` from `AtlasTexture` regions at
runtime (the established project convention, same as `player.gd` and
`mama_kuo_presentation.gd`) — no shared code
(`core/enemy/enemy_sprite_setup.gd`) was touched, since that helper only
supports one generic attack row and Jabba needs two (Slam, Charge).

`_animation_for_presentation()` maps only already-replicated gameplay state
(`state`, combat phase, current attack id, facing) to one of the six
semantic states IDLE/MOVE/SWAT/SLAM/CHARGE/HIT/DEFEATED — gameplay code
never reads sprite frame number or animation completion, and presentation
never writes back into gameplay (proved by TEST-698 and TEST-700).
**Documented fallback**: the sheet has no dedicated Swat or
Reposition/Turn animation, so both map to `walk`, matching the same
"missing attack → fall back to movement" principle used for a missing
Charge animation.

Presentation-only tuning: `AnimatedSprite2D` at local position `(0, -46)`,
scale `(3.0, 3.0)`, `flip_h` driven by `facing_direction` (no duplicated
targeting logic). The original placeholder `BodyVisual` `Polygon2D` is only
hidden after the texture loads and at least one animation registers
successfully, so a missing/broken asset degrades safely back to the
placeholder (same convention as `BasicMeleeEnemy._setup_sprite()`).

Gameplay collision, hurtbox, and hitbox shapes were **not** touched or
auto-scaled to match the sprite — `CollisionShape2D` body shape stays
`Vector2(110, 96)`, `HurtboxComponent`'s shape stays `Vector2(110, 96)`, and
all attack ranges/timing in `jabba_the_cat_profile.tres` are unchanged.
TEST-699 asserts these shapes are unaffected by the sprite's 3.0× visual
scale.

## Health / Heavy Target Behaviour

`JabbaProfile.max_health` is substantially above a standard enemy's (900 vs.
the low tens/hundreds for `BasicMeleeEnemy`), entirely data-driven via
`data/enemies/jabba_the_cat_profile.tres`. `launchable = false` makes
Upperclaw damage Jabba without launching him — a Jabba-specific capability
flag read by `StandardEnemy`'s existing hit-reaction path, not a new rule
baked into shared code.

## Target Selection

Exclusively `EnemyBrain.select_target` — nearest valid ACTIVE brother, DOWNED
excluded while another ACTIVE player exists, existing switch-hysteresis
respected. No revive-aggro multiplier, no anti-sandwich scripting.

## Swat

`jabba_swat_attack.tres`: damage 18, startup 0.55s, active 0.16s, recovery
0.65s, hitbox `Vector2(150, 74)` offset `(96, -8)` — a short, fast, telegraphed
poke.

## Body Slam

`jabba_slam_attack.tres`: damage 24, startup 0.95s, active 0.20s, recovery
0.95s, hitbox `Vector2(560, 96)` — a wide, heavily-telegraphed AoE. The
hitbox half-width (280) was widened during this phase to actually cover
`JabbaProfile.slam_range` (260); the original authoring (240×96) fell well
short of the range it was selectable at (TEST-641 caught this).

## Charge

Direction locks once committed (no mid-charge re-tracking even if the target
moves), hitbox is only live during ACTIVE, and Jabba always returns cleanly
to READY afterward (TEST-654).

## Attack Selection

`JabbaAttackBrain.select_attack(distance, profile, last_attack, cooldown_remaining)`
is a pure, stateless function: range bands choose Swat/Slam/Charge,
do-not-repeat-last skips the immediately prior attack, and a nonzero cooldown
forces the non-damaging Reposition/Turn. `JabbaTheCat` owns the mutable state
(`last_attack`, `_attack_cooldown_remaining`) and calls the selector once per
decision.

## Narrative Introduction

`data/narrative/jabba_prefight_sequence.tres` (11 beats: `ControlBeat`,
3×`CameraBeat`, 2×`CharacterPresentationBeat`, 2×`DialogueBeat`, `WaitBeat`,
`ControlBeat`, `GameplayTriggerBeat`) runs through the existing, unmodified
`NarrativeSequenceRunner`. Only `DialogueBeat`s require an explicit
`request_advance()` — everything else auto-chains, so the sequence needs
exactly 2 explicit advances to complete.

## Mama Kuo Integration

Mama's dialogue in the pre-fight sequence is authored data (existing
`DialogueBeat` resources), not hard-coded strings in Jabba or room scripts.
`JabbaTheCat` has zero knowledge of Mama, dialogue, or beat sequencing — it
only reacts to the single `encounter_active` boolean the room sets once the
sequence's terminal `GameplayTriggerBeat` fires.

## Miniboss HUD

Reuses `EncounterHealthBar` — presentation-only, reads replicated HP/state,
never mutates it, hides on defeat.

## Arena State

`jabba_test_arena` / `JabbaArenaRoom` is a dedicated greybox room (not Level
1). The arena boundary is a single `CollisionShape2D` gate toggled by
`_lock_arena`, host-owned, locked while `encounter_active` and unlocked on
defeat.

## DOWNED / Lick Revive Interaction

Works with no special-casing: Jabba's committed-attack recovery windows and
cooldown-forced Reposition beats naturally create the openings a survivor
needs to perform a Lick Revive. No guaranteed safety window, no
revive-triggered attack.

## Defeat

`health.is_dead` triggers exactly once (`EnemyHealthComponent`'s existing
dead-guard on `receive_authoritative_damage`), clears Jabba's target/hitbox/
attack-lifecycle state, and unlocks the arena. Unlike `BasicMeleeEnemy`,
there is **no auto-respawn timer** — this is a one-shot encounter victory.

## Both-Down Reset

`_handle_both_downed_reset` resets both players and Jabba directly via
`reset_authoritatively()`. It never calls `start_sequence(&"jabba_prefight")`
again — the pre-fight story does not replay on a wipe, relying entirely on
`NarrativeSequenceRunner`'s own one-shot completion guard. This is documented
prototype behaviour, not a general "no re-intro ever" system. Story-completion
state and encounter-defeat state are tracked separately and never conflated.

## Host Authority

All Jabba AI/state/HP/combat/defeat/encounter state is host-owned
(`set_multiplayer_authority(NetworkConstants.HOST_PEER_ID)`, `multiplayer.is_server()`
guards on every mutating path, periodic replicated-state RPC). Clients render
only.

## Automated Tests

`tests/test_runner.gd`, TEST-600–693 (10 new test functions, 66 assertions):
construction/reuse, targeting/movement, attack selection, Swat, Slam, Charge,
player-vs-Jabba (grounded/Upperclaw/aerial/Slam, launch immunity,
interruption policy), defeat/reset, narrative integration, and HUD. Run with:

```bash
godot --headless --path . --script res://tests/test_runner.gd
```

Result: **338 passed, 0 failed**.

Sprite presentation integration added `_test_jabba_sprite_presentation()`,
TEST-694–700 (13 assertions): real sprite asset resolves via `load()`,
`AnimatedSprite2D` initializes as the primary visual with the placeholder
`Polygon2D` hidden, IDLE/each confidently-known attack animation
(Slam/Charge/Hurt/Defeat) resolves to the correct semantic `SpriteFrames`
animation, facing changes `flip_h` only (no gameplay side effects), and
gameplay hitbox/hurtbox/collision sizes and attack-lifecycle/damage outcome
are unaffected by sprite scale or animation state. Result after this
addition: **351 passed, 0 failed**.

Notable authoring pitfalls hit and fixed during this phase (all in the test
harness, not production code, except the Slam hitbox noted above): fixture
cross-contamination from `queue_free()` deferring deletion past the
synchronous test run (fixed with `free()`), GDScript lambda closures
capturing locals by value (fixed with single-element `Array` wrappers), and
`EnemyBrain`'s intentional target-switch hysteresis needing a genuinely large
distance gap in test setup.

## Network Integration Tests

`tests/integration/run_local_session_check.sh`, TEST-N600–N611, in two new
check functions: `run_jabba_encounter_check` (spawn/replication, pre-fight
convergence, activation convergence, host-owned combat state visible to
client, Jabba-damages-host, host/client-damage-Jabba, DOWNED-triggered
retarget, defeat/unlock convergence) and `run_jabba_reset_closure_check`
(both-down reset converges to a single clean instance on both peers).

Run the full suite with:

```bash
GODOT_BIN=/path/to/godot bash tests/integration/run_local_session_check.sh
```

**Caveat**: the suite runs under `set -euo pipefail` and stops at the first
failing check in call order. `run_enemy_authority_check` (TEST-N300, a
pre-existing check unrelated to Jabba) runs before the two new Jabba checks
and fails in this sandbox due to a documented network-init-ordering artifact
(a spawned node's `_ready()` observes `multiplayer.is_server()` before the
client's peer role is fully configured — see PHASE_10_FINAL_CLOSURE.md). This
is the same category of flake, now also visible on Jabba's own spawn-log line
for the same reason (`jabba_the_cat.gd`'s spawn print uses the identical,
already-established pattern from `basic_melee_enemy.gd`). To verify the new
checks independently of this pre-existing flake, they were run in isolation
(same function bodies, invoked without the earlier checks) and passed
cleanly, confirming TEST-N600–N611 all hold.

Re-verified after sprite integration by re-running the same isolated checks.
`run_jabba_encounter_check` and `run_jabba_reset_closure_check` both
converge correctly and the client mirrors the same authoritative state as
before (spawn, activation, combat, DOWNED-retarget, defeat, reset) —
presentation changes had no effect on replicated gameplay state. The only
observed anomaly was a second, independent pre-existing sandbox flake: five
`ERROR:` lines (`Node not found: ".../Players/Player_1"`, RPC/packet
errors) on the client log, occurring only *after* `[NET] Peer disconnected`
/ `[NET] Server disconnected` / `[ROOM] Session lost` — i.e. after the
encounter had already fully resolved and converged. This matches the
teardown-race category already documented in PHASE_10_FINAL_CLOSURE.md
("all enemy two-process smokes in this sandbox... emit five ERROR: lines on
the client at session teardown... consistent with a peer-disconnect race at
`--quit-after` expiry") and is unrelated to the sprite/presentation changes.

Two genuine bugs were found and fixed by writing these checks (not by the
flake above):
1. `_run_jabba_smoke`'s melee-attack step positioned the host player on
   Jabba's *facing* side rather than in front of him, so the swing missed —
   fixed the offset sign in `jabba_arena_room.gd`.
2. The retarget check assumed one Heavy Swat would fully DOWN a fresh player
   (140 HP vs. 18 damage — it does not); added an explicit authoritative
   damage step (mirroring the existing lethal-damage-for-defeat pattern
   already used for Jabba himself) so the retarget proof has a genuinely
   DOWNED player to work with.

## Manual Functional Test

1. Enter `jabba_test_arena`, walk into the trigger.
2. Mama Kuo's pre-fight dialogue plays (control locked); Jabba is revealed
   and silent/harmless throughout.
3. Final beat fires, encounter activates; Jabba begins selecting Swat/Slam/
   Charge/Reposition based on range and cooldown.
4. Fight until one brother is DOWNED; Jabba retargets to the other ACTIVE
   brother.
5. Survivor uses a committed-attack recovery window to create an opening and
   perform Lick Revive; fight continues with both brothers ACTIVE.
6. Reduce Jabba's HP to 0; encounter ends (no respawn), arena unlocks, a
   short post-fight beat plays.

## Human Feel Tests Required

These are open questions for human playtesting — no answer has been encoded
in code or tuning:

- Does Swat's 0.55s startup read as a fair, dodgeable telegraph, or too slow/fast?
- Does Slam's wide AoE feel appropriately threatening without feeling unfair
  at its authored range?
- Does Charge's locked-direction commitment feel exploitable (too easy to
  step around) or too punishing (too hard to avoid) at current speed/width?
- Does the interruption policy (hits damage but don't cancel a committed
  attack) read as "big and committed" or as "unresponsive to being hit"?
- Is 900 HP the right encounter length for a *first* miniboss, or does the
  fight drag?
- Does the DOWNED→retarget behavior feel like a real threat shift, or is it
  unnoticeable in the heat of combat?
- Does Lick Revive feel achievable-but-risky against Jabba's actual attack
  cadence, without any authored safety net?

## Prototype Tuning (current, all data-driven and easily revisited)

- HP: 900. Swat: 18 dmg / 0.55+0.16+0.65s. Slam: 24 dmg / 0.95+0.20+0.95s,
  hitbox 560×96. Charge: see `jabba_charge_attack.tres`.
  `detection_range` 520, `target_switch_hysteresis` 60, `slam_range` 260.

## Deferred By Design (not in this phase)

No Cat Catcher, no full Level 1, no phase transitions/HP-threshold
transformations, no summoned street cats, no enrage/second health bar/boss
escalation, no defense system (parry/guard/deflect/dodge i-frames/stamina/
posture/global poise), no generic behaviour-tree/utility-AI framework, no
giant boss HUD framework, no universal poise/posture architecture, no
automatic anti-sandwich punishment logic, no revive-specific aggro
multipliers or guaranteed revive safety or revive-specific attacks, no global
`Engine.time_scale` hitstop, no character-ID branching anywhere in Jabba's
code.

## Cat Catcher Readiness Notes

Nothing in this phase assumes or reserves anything for a Cat Catcher system.
`JabbaAttackBrain` is scoped to exactly Jabba's four-move vocabulary and is
not a generic "boss combo planner" a future Cat Catcher could extend by
branching — a future miniboss should get its own attack-brain script
following the same pattern, not a shared/parameterized one, unless a real
third case justifies extracting common structure at that time.

---

Phase 13 (Jabba the Cat, First Miniboss) is complete per its Definition of
Done. No further phase work (including Cat Catcher) has been started.
