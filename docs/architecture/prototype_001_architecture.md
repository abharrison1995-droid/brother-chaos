# Prototype 001 Architecture — Phases 1–4

## Scope

This note documents only the Phase 1–4 foundation: local two-player sessions, shared traversal movement, and data-driven Butters/Void movement profiles. It does not define combat or any later gameplay system.

## Bootstrap and local launch

`project.godot` starts `res://prototype/rooms/movement_test_room.tscn` and autoloads `NetworkSession`.

Use two separate processes:

```bash
godot --path . -- --host
godot --path . -- --join=127.0.0.1
```

Use `--port=<port>` on both commands to select a non-default local port. The room reads these user arguments, starts or joins an ENet session, and creates a small collision test space. `--quit-after=<seconds>` exists solely for deterministic headless integration verification; it is not a gameplay/session feature.

## Network session and authority

`core/network/network_session.gd` owns ENet lifecycle only: host, join, connection signals, deterministic identity registration, and shutdown. It has a maximum of two players and configures ENet for exactly one remote client. The server is peer `1` and receives the temporary Butters identity; the one client receives Void. ENet client peer IDs are engine-assigned and therefore are not assumed to be `2`. Failed joins clear their temporary peer, and a client that loses its server emits a session-loss signal so the room clears stale player nodes.

The host owns world/spawn decisions. It broadcasts spawn and despawn RPCs from `MovementTestRoom`; both peers construct matching player node paths. Each `PrototypePlayer` sets its multiplayer authority to its owning peer. Only that authority reads the Godot InputMap. Its transform/velocity/state is replicated with an unreliable authority RPC; remote instances interpolate the received transform. There is a short startup delay before transform RPCs to avoid racing reliable player-spawn packets.

## Movement and profiles

`PlayerMovementController` is a small pure `RefCounted` controller. It consumes `MovementCommand`, a grounded flag, delta, gravity, and `CharacterMovementProfile`; `PrototypePlayer` supplies collision through `CharacterBody2D` and `move_and_slide()`.

The controller has only three states: `GROUNDED`, `AIRBORNE`, and `DASHING`. It supports walk, sprint, normal jump, one double jump, a finite ground dash, and one finite air dash before landing. It intentionally has no combat impulses, i-frames, wall jump, coyote time, input buffer, or variable jump system.

`butters_movement_profile.tres` and `void_movement_profile.tres` supply all ordinary tuning. Butters is slower, accelerates less in air, falls faster, and has slower/longer dashes. Void is faster, has stronger air acceleration, lower gravity, and faster/shorter dashes. The controller has no character-specific movement-stat branch.

## Presentation and camera

The player scene uses coloured rectangles and debug labels only. The colour branch is presentation-only. `LocalCamera` enables only for the player node whose peer is locally authoritative; each process therefore follows its own player without a shared-camera assumption.

## Tests

The supplied workspace did not contain GdUnit4 or another approved test add-on. Phase 1 therefore uses a native Godot `SceneTree` runner at `tests/test_runner.gd`; it is deterministic and runs headlessly:

```bash
godot --headless --path . --script res://tests/test_runner.gd
```

`tests/integration/run_local_session_check.sh` asks the OS to assign an available local port for each host, extracts that port from structured host logging, and uses bounded log readiness polling. Each timeout/Godot launch owns a separate process session, so failure cleanup terminates the whole session rather than leaving descendant Godot processes behind; logs are retained and printed on failure. It checks deterministic Butters/Void registration, the one-remote-client cap, two player spawns in both processes, clean client disconnect, host-loss cleanup (including both client-side despawns), and absence of Godot errors:

```bash
GODOT_BIN=godot tests/integration/run_local_session_check.sh
```

Both commands require an environment permitted to open localhost ENet sockets.

## Deferred systems

No combat, attacks, hitboxes, damage, health, downed/revive state, enemies, bosses, mobile controls, matchmaking, NAT/relay, rollback, final art, or production UI is present. Later networking work may replace simple transform replication if playtests demonstrate a need; this phase intentionally does not add reconciliation or rollback.
