# Prototype 007 — Jabba the Cat, First Miniboss

Phase 13 implements Level 1's first miniboss: Jabba the Cat. This document
covers the architecture. See [PHASE_13_HANDOFF.md](../handoffs/PHASE_13_HANDOFF.md)
for test inventory, manual playtest steps, and open human-feel questions.

## Architecture

`JabbaTheCat` (`prototype/enemies/jabba_the_cat.gd`) extends `StandardEnemy`
and reuses every shared foundation unmodified:

- `EnemyHealthComponent` for HP/defeat (`died` signal, `receive_authoritative_damage`).
- `CombatComponent` / `HitboxComponent` / `HurtboxComponent` for attack
  lifecycle (STARTUP → ACTIVE → RECOVERY) and hit detection.
- `EnemyBrain.select_target` for nearest-valid-ACTIVE targeting, including its
  existing DOWNED-exclusion and sticky-target hysteresis — untouched.
- `CombatResultBridge` for resolving hits into damage/knockback.
- Host-authority conventions (`set_multiplayer_authority`, `multiplayer.is_server()`
  guards, periodic replicated-state RPC) identical to `BasicMeleeEnemy`.

No branch was added to `EnemyBrain` or `StandardEnemy` for Jabba. Jabba is not
a "TankCat HP×5 Scale×2" reskin of `StandardEnemy` — it is a sibling class
that adds only what is genuinely miniboss-specific:

- `JabbaAttackBrain` (`core/enemy/jabba_attack_brain.gd`) — a small, static,
  context-aware move selector (distance + last attack + cooldown → next
  attack), not a behaviour tree or generic combo planner.
- `JabbaProfile` (`core/enemy/jabba_profile.gd`, extends `EnemyProfile`) — the
  data-driven ranges, cooldown, and the `launchable = false` capability flag.
- Encounter-activation/defeat state (`encounter_active`, `EnemyState.Value.DEAD`
  handling) specific to a scripted encounter rather than a respawning enemy.

## Presentation (sprite integration)

`JabbaTheCat` builds its own self-contained `AnimatedSprite2D` setup
(`_setup_sprite()` in `jabba_the_cat.gd`) rather than reusing
`core/enemy/enemy_sprite_setup.gd` — that shared helper only supports a
single generic "attack" row, and Jabba's sprite set
(`assets/sprites/enemies/jabba_master_spritesheet_128x128.png`) has two
distinct attack rows (Slam, Charge). Row/frame/fps values were taken
directly from the art's own generator script, not inferred from the image.
`sprite_slam_row/frames` and `sprite_charge_row/frames` were added to
`JabbaProfile` for this reason; idle/walk/hurt/dead reuse the base
`EnemyProfile` sprite fields unchanged.

`_animation_for_presentation()` is a pure function of already-replicated
gameplay state (movement state, combat phase, current attack id, facing) —
the same "attack overrides movement, else fall back to movement" priority
`player.gd`'s `_update_animation()` uses. It maps to exactly the six
semantic states this prototype supports (IDLE/MOVE/SWAT/SLAM/CHARGE/HIT/
DEFEATED). No dedicated art exists for Swat or for the non-damaging
Reposition/Turn move, so both fall back to the `walk` animation — the same
principle applied to a hypothetical missing Charge animation. Gameplay
never reads sprite frame number or animation-finished state; presentation
never writes back into gameplay or combat state. The original placeholder
`BodyVisual` `Polygon2D` remains as an automatic fallback, hidden only
after the sprite texture loads and at least one animation registers.
Presentation scale/offset (`AnimatedSprite2D` at 3.0× scale) is tuned
independently of collision — `CollisionShape2D`, `HurtboxComponent`, and all
attack ranges/hit shapes are unchanged by the sprite's visual size. Full
row mapping and fallback table: see the "Sprite Integration" section of
[PHASE_13_HANDOFF.md](../handoffs/PHASE_13_HANDOFF.md).

## Moveset selection

`JabbaAttackBrain.select_attack(distance, profile, last_attack, cooldown_remaining)`
is a pure function: range bands pick Heavy Swat / Body Slam / Short Charge,
do-not-repeat-last skips the immediately prior attack, and a nonzero cooldown
forces the non-damaging Reposition/Turn instead. It holds no state of its own
— `JabbaTheCat` owns `last_attack` and `_attack_cooldown_remaining` and calls
the selector each decision tick. This is intentionally not a generic
behaviour-tree/utility-AI framework; it does not generalize beyond Jabba's
four-move vocabulary.

## Attacks

Swat, Slam, and Charge are authored as `AttackData` resources
(`data/enemies/jabba_swat_attack.tres`, `jabba_slam_attack.tres`,
`jabba_charge_attack.tres`) driving the same `CombatComponent`/`HitboxComponent`
pipeline every other attack in the project uses — damage only applies while
`CombatComponent.phase() == ACTIVE`, via `HitboxComponent.scan()`. Reposition/
Turn is non-damaging: it never requests an attack, it only reorients
`facing_direction` and consumes `_reposition_remaining`.

Slam's hitbox was authored at `Vector2(560, 96)` specifically so its actual
reach covers `JabbaProfile.slam_range` (`260.0`) — the two must agree, or the
selector can choose an attack that can never connect. This was caught by
TEST-641 during this phase's authoring and is not something future attacks
should assume is automatically consistent from range values alone.

## Large-target reaction and launch immunity

Jabba defines `launchable = false` on his `JabbaProfile`. `StandardEnemy`'s
existing hit-reaction path already asks the profile whether it's launchable
before applying an upward launch impulse — no new branch was added there.
This is a Jabba-specific data flag, not a universal "minibosses can't be
launched" rule baked into shared code.

## Interruption policy (prototype-specific)

Per the brief, an ordinary hit always damages Jabba but does not cancel a
*committed* attack once it has begun (`jabba_the_cat.gd` around line 182). A
hit lands, health drops, and if Jabba is mid-STARTUP/ACTIVE/RECOVERY on a
Heavy Swat/Slam/Charge, that attack keeps running to completion. This is
explicitly a prototype policy documented on `JabbaTheCat`, not a rule
generalized onto `StandardEnemy` or `CombatComponent`.

## Target selection and revive interaction

Jabba retargets exclusively through `EnemyBrain.select_target`, which already
excludes DOWNED players when another ACTIVE player exists and applies a
switch hysteresis to avoid flip-flopping. No revive-specific aggro multiplier,
no guaranteed "safe window" for Lick Revive, and no revive-triggered attack
exist. A counterattack/revive opportunity emerges naturally from Jabba's own
committed-attack recovery windows and cooldown-forced Reposition beats — the
same mechanism any other enemy's recovery phase already provides.

## Encounter authority

`encounter_active` gates all of Jabba's AI/attack logic: while false, Jabba
only applies gravity and movement damping, never selects an attack target,
and exposes no live hitboxes — this is what keeps him silent and harmless
during the pre-fight reveal. The room (`JabbaArenaRoom`) is the sole owner of
when this flag flips, via `activate_encounter()`, called once the pre-fight
narrative sequence's final `GameplayTriggerBeat` fires. Jabba's own code has
zero knowledge of dialogue or beat sequencing.

All Jabba state (HP, `EnemyState.Value`, `encounter_active`, current attack)
is host-owned and pushed to clients on the same periodic replicated-state RPC
pattern used elsewhere; clients render only.

## Narrative integration

The pre-fight sequence (`data/narrative/jabba_prefight_sequence.tres`) and its
11 beats are authored entirely as data and run through the existing,
completely unmodified `NarrativeSequenceRunner`. `JabbaArenaRoom` starts the
sequence from an `Area2D` trigger and reacts to its beats (camera, character
presentation, control lock/unlock) the same way `Level1IntroRoom` already
does — no hard-coded dialogue sequencing lives in Jabba's own script or AI.
The sequence's terminal `GameplayTriggerBeat` is what calls
`activate_encounter()`.

A short `jabba_postfight` sequence plays once defeat is detected
(`_watch_for_defeat`), gated by `NarrativeSequenceRunner.is_sequence_completed`
so it cannot replay.

## Arena, HUD, and defeat

`jabba_test_arena`/`JabbaArenaRoom` is a dedicated greybox room — not Level 1.
A simple `CollisionShape2D` gate (`_lock_arena`) is enabled while the
encounter is active and disabled once Jabba dies; this is a boundary toggle,
not a real door/puzzle system.

The miniboss HUD reuses `EncounterHealthBar`, a presentation-only component
that reads Jabba's replicated HP/state and never mutates it — display logic
never drives combat logic.

Jabba's defeat (`health.is_dead`) has no auto-respawn timer, unlike
`BasicMeleeEnemy`'s 2-second respawn — this is a one-shot encounter victory.
A both-players-DOWNED reset calls `reset_authoritatively()` directly and never
re-invokes `start_sequence(&"jabba_prefight")`; the pre-fight story does not
replay on a wipe, relying entirely on the narrative runner's own one-shot
completion guard rather than any Jabba-specific "already seen this" flag.
Story-completion state (`NarrativeSequenceRunner`'s internal guard) and
encounter-defeat state (`health.is_dead`) are two separate, never-conflated
concerns.

## Explicitly out of scope for this phase

No Cat Catcher, no phase transitions or HP-threshold transformations, no
summoned street cats, no enrage/second health bar, no defense system (parry/
guard/dodge i-frames/stamina/posture), no generic anti-sandwich punishment
logic, and no revive-specific aggro multiplier or guaranteed revive safety.
See [PHASE_13_HANDOFF.md](../handoffs/PHASE_13_HANDOFF.md) for the full
Definition of Done and deferred-by-design list.
