# BROTHER CHAOS — PHASE 5–7 HANDOFF

## Status

COMPLETE

## Implemented

Typed AttackData/CharacterCombatProfile resources; explicit lifecycle and queued three-hit ground combo; reusable hitbox/hurtbox and one-hit registry; host-authoritative test-dummy resolution; grounded, Upperclaw, aerial, and slam attacks; Butters/Void resource asymmetry; combat room and debug overlays.

## Files Added

`core/combat/`, `data/combat/`, `prototype/combat/combat_test_dummy.*`, `prototype/rooms/combat_test_room.*`, and `docs/architecture/prototype_002_combat_architecture.md`.

## Files Modified

`project.godot`, `player/player.*`, `player/movement/player_movement_controller.gd`, `prototype/rooms/movement_test_room.gd`, `tests/test_runner.gd`, and `tests/integration/run_local_session_check.sh`.

## Combat Architecture / Network Authority Flow

Client intent + grounded state + recent position → host sender/position validation → host lifecycle/ACTIVE hit scan → room resolves dummy hit → dummy combat state and attack presentation replicate. Clients never submit damage. Host world spawning and per-player movement authority remain unchanged.

## Butters / Void Combat V0

Butters is slower/heavier with greater damage, knockback, launch, and broad seismic slam. Void is quicker/lighter with faster combo cadence, a follow Upperclaw impulse, stronger aerial retention, and a smaller faster-recovery slam.

## Upperclaw / Air / Slam

Up+Attack selects resource-driven Upperclaw; Void alone receives follow-up upward motion. Airborne normal uses attack-specific gravity reduction and returns to READY. Down+Attack while airborne starts a finite slam; landing/lifecycle exits safely. Dummy launch count prevents repeated launch resets.

## Automated Tests

`XDG_DATA_HOME=/tmp/brother-chaos-combat-data XDG_CONFIG_HOME=/tmp/brother-chaos-combat-config /home/swarm/bin/godot --headless --path . --script res://tests/test_runner.gd`

Last run: **62 passed, 0 failed** (includes Phase 1–4 regression checks and TEST-100–145 equivalents).

## Network Integration Tests

`XDG_DATA_HOME=/tmp/brother-chaos-combat-data XDG_CONFIG_HOME=/tmp/brother-chaos-combat-config GODOT_BIN=/home/swarm/bin/godot tests/integration/run_local_session_check.sh`

PASS — two-player cap, registration, disconnect/host-loss cleanup, host Butters resolution, client Void request/host resolution, and replicated dummy HP. Requires localhost socket permission.

## Manual Functional Tests / Human Feel Tests Still Required

Not run in an interactive two-window GUI. Launch:

```bash
/home/swarm/bin/godot --path . -- --host
/home/swarm/bin/godot --path . -- --join=127.0.0.1
```

Assess Butters’ weight versus delay, Void’s aerial flow, Up+Attack/Down+Attack reliability, dummy reactions, and simultaneous attacks. J attacks; Up+J Upperclaws; Down+J while airborne slams; F3 toggles combat outlines.

## Known Issues / Technical Debt

Host validation is suitable for localhost/LAN only and has no lag compensation or rollback. Combat smoke mode is harness-only. Hitbox rectangle fallback supplements Area overlap on activation to keep greybox timing deterministic.

## Deferred By Design

Defence, stamina/resources, player HP/downed, revive, enemy AI, bosses, production assets, Internet backend, and all Phase 8+ work.

## Recommendations for Phase 8

Add player damage/knockback/downed state through the existing authoritative hit-result path; do not begin it in this handoff.
