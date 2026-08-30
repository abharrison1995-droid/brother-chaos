# BROTHER CHAOS — PHASE 8–9 HANDOFF

## Status

COMPLETE

## Implemented

Phase 8 player health, authoritative damage/knockback, player hurtboxes, `DOWNED`, crawl, and both-down encounter reset; Phase 9 host-authoritative held-input Lick Revive.

## Files Added

`core/health/`, `core/revive/`, `data/survival/`, `data/revive/`, `prototype/combat/deterministic_damage_source.gd`, and `docs/architecture/prototype_003_health_revive_architecture.md`.

## Files Modified

`player/player.gd`, `player/player.tscn`, combat hitbox/component/controller files, movement/combat rooms, `project.godot`, the native test runner, and the localhost integration harness.

## Health Architecture

`HealthComponent` owns HP and `ACTIVE`/`DOWNED`; character survival resources provide Butters 140 HP and Void 100 HP. HP is clamped and revived HP uses `ceil(max_hp * 0.10)`, minimum one.

## Damage Authority

Only the host accepts a deterministic source's validated hit result, changes HP, applies knockback, cancels an active attack, and replicates survival state. Clients do not submit damage or HP.

## Downed State

At zero HP a player is downed indefinitely. Attack/revive, jump, dash, and sprint are blocked; crawl remains available. No bleedout timer exists.

## Crawl

Crawl speed is profile data: Butters 72, Void 96. This is an approved prototype experiment, not final canon.

## Both-Down Reset

The host restores both players at their spawns with full HP and cleared combat/revive state, and resets the test dummy. There are no death penalties or progression systems.

## Revive Architecture

`ReviveComponent` tracks the sole teammate target, progress, cancellation, and presentation state. InputMap `interact` is bound to `E` for desktop testing.

## Lick Channel

The survivor holds `E` in 100-unit range for 2.5 seconds. The host validates state, pair, and host-known positions on every advance.

## Cancellation Rules

Release, range loss, a downed reviver, invalid/active/disconnected target, and disconnect reset progress to zero. Ordinary non-downing damage intentionally does not add a new interruption rule.

## 10% HP Restoration

The host restores `max(1, ceil(max_hp * 0.10))`; this implements the locked 10% canon without a hard-coded HP value.

## Network Authority Flow

Local held intent → host validation/advance → host completion → replicated HP/life/knockback and revive state. Client health/revive-complete declarations are not accepted.

## Automated Tests

`XDG_DATA_HOME=/tmp/brother-chaos-p89-data XDG_CONFIG_HOME=/tmp/brother-chaos-p89-config /home/swarm/bin/godot --headless --path . --script res://tests/test_runner.gd`

PASS — **120 passed, 0 failed**. Native teardown continues to emit the pre-existing/general Node/RID cleanup diagnostics after successful completion.

## Network Integration Tests

`XDG_DATA_HOME=/tmp/brother-chaos-p89-data XDG_CONFIG_HOME=/tmp/brother-chaos-p89-config GODOT_BIN=/home/swarm/bin/godot tests/integration/run_local_session_check.sh`

PASS — existing session/combat cases plus host damage, client downed-state replication, host completion at 10%, and forged revive rejection. Deterministic smoke positioning proves authority flow, not feel.

## Manual Functional Tests

Not run in interactive GUI windows. Run host/client locally, press `E` beside a downed teammate, and observe debug label HP/state/progress.

## Human Feel Tests Still Required

Crawl usefulness/readability; 2.5-second lick duration; range readability; cancellation frustration; no-bleedout tension; whether ordinary damage should interrupt; 10% risk; separate-camera discoverability.

## Known Issues

Native headless teardown still emits existing Node/RID cleanup diagnostics. The test runner's expanded temporary player fixtures may add to those diagnostics; gameplay tests and integration processes exit successfully.

## Tunable Prototype Values

Butters/Void HP, crawl speed, knockback-control duration, revive range, and revive duration are not final canon.

## Deferred By Design

Bleedout, post-revive invulnerability, enemies/AI, bosses, defence, poise, stamina, mobile controls, production UI/art, rollback, and Internet services.

## Recommendations for Phase 10

Replace the deterministic source with a basic melee enemy using the same host-owned hit-result path. Do not begin it here.

## Stop Condition

No Phase 10+ work was intentionally implemented.
