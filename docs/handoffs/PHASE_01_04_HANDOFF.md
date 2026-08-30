# Task

Brief identifier: `PHASE_01_04_IMPLEMENTATION_BRIEF` — Project skeleton, local host/client networking, shared movement, and Butters/Void profile asymmetry.

# Status

COMPLETE

# Summary

A new Godot 4.7.2 project skeleton now launches a greybox movement room. Two local processes can host/join over ENet, deterministically register Butters for the host and Void for the client, spawn both placeholder players, and clean up either a client disconnect or host loss. ENet admits exactly one remote client. Shared, typed movement supports walk, sprint, jump, one double jump, ground dash, and one air dash. Both characters use the same controller with separate typed `.tres` movement profiles. Each process enables a camera only for its locally owned player.

# Files added

- `project.godot`
- `core/network/network_constants.gd`
- `core/network/network_session.gd`
- `data/characters/character_movement_profile.gd`
- `data/characters/butters_movement_profile.tres`
- `data/characters/void_movement_profile.tres`
- `player/player.tscn`
- `player/player.gd`
- `player/movement/movement_command.gd`
- `player/movement/movement_state.gd`
- `player/movement/player_movement_controller.gd`
- `prototype/rooms/movement_test_room.tscn`
- `prototype/rooms/movement_test_room.gd`
- `tests/test_runner.gd`
- `tests/integration/run_local_session_check.sh`
- `docs/architecture/prototype_001_architecture.md`
- `docs/handoffs/PHASE_01_04_HANDOFF.md`
- Godot-generated `.uid` sidecars for the new GDScript files.

# Files modified

- `core/network/network_constants.gd`
- `core/network/network_session.gd`
- `prototype/rooms/movement_test_room.gd`
- `tests/test_runner.gd`
- `tests/integration/run_local_session_check.sh`
- `docs/architecture/prototype_001_architecture.md`
- `docs/handoffs/PHASE_01_04_HANDOFF.md`

# Architecture decisions made

Only decisions required by this brief:

- Use Godot high-level ENet multiplayer, with `NetworkSession` limited to lifecycle and identity registration.
- Treat host world/spawning as authoritative while each player's peer remains authoritative for local input and simple transform replication.
- Use a shared pure controller and typed `CharacterMovementProfile` resources for ordinary movement tuning.
- Use a native Godot headless test runner because no installed GdUnit4/approved test add-on was present.

# Tests

- `TEST-001`, `TEST-010`–`TEST-014`, `TEST-020`–`TEST-028`, `TEST-030`–`TEST-033`
  - Command: `godot --headless --path . --script res://tests/test_runner.gd`
  - Result: PASS — 27 passed, 0 failed.
  - Notes: The runner directly verifies controller state/velocity behaviour, sprint and jump-to-dash chains, data-driven profile differences, capacity/identity contract, ENet host initialization, and failed-join cleanup. It requires permission to open a localhost ENet socket.

- `TEST-011`, `TEST-012`, `TEST-013`, `TEST-014`, integration player-spawn/input-ownership architecture
  - Command: `GODOT_BIN=godot tests/integration/run_local_session_check.sh`
  - Result: PASS.
  - Notes: The harness uses OS-assigned ports, readiness polling, bounded waits, explicit extra-client non-connection, and isolated process sessions so cleanup terminates timeout and Godot together while retaining diagnostics on failure. It verifies the one-remote-client cap, two player spawns in each connected process, deterministic character identities, controlled client disconnect, host-loss cleanup with two despawns, and no logged Godot errors. Local-input ownership is structurally enforced via per-player multiplayer authority; physical input was not injected by this harness.

# Manual verification

Not run. This execution environment supplied no interactive GUI/player session, so the acceptance checklist (feel, visible cameras, and keyboard control) remains for a human with two desktop windows. Run:

```bash
godot --path . -- --host
godot --path . -- --join=127.0.0.1
```

Then verify the Phase 1–4 manual acceptance items from the implementation brief. Use A/D or arrow keys to move, Shift to sprint, Space/W to jump, and Ctrl/K to dash.

# Known issues

- Current remote movement is simple transform/velocity replication with interpolation. It is suitable for the localhost prototype only and has no reconciliation or rollback.
- ENet assigns client peer IDs dynamically; only the character assignment (host = Butters, client = Void) is deterministic.
- Native tests replace the expected GdUnit4 runner because no compatible installed framework was present.
- Git status could not be inspected: the supplied `.git` directory is empty and is not a Git worktree.

# Deferred by design

Combat, attacks, health/damage, hitboxes/hurtboxes, enemies, bosses, revive, all stamina/Qi/momentum/posture/poise/parry systems, wall jumping, mobile controls, final art, matchmaking, relay/NAT, host migration, rollback, and all Phase 5+ work.

# Technical debt

- Replace or supplement the native runner with the project-approved framework if GdUnit4 is later installed and approved.
- Use an input-injection integration test when the chosen test framework supports it; current two-process verification confirms ownership architecture but not physical-device input events.

# Canon/decision-register changes proposed

None. No canon, locked decision, decision-register entry, or open question was changed or silently resolved.

# Recommended next task

Phase 5 only: establish hitbox/hurtbox combat foundation, preserving the existing player ownership and data-driven movement boundaries.

# Stop condition

Confirmed: no work outside Phases 1–4 was intentionally implemented.
