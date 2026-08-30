# BROTHER CHAOS — IMPLEMENTATION BRIEF 001
## PHASES 1–4

## Mission

Implement only:

1. project skeleton + automated testing;
2. local two-player host/client networking;
3. shared player movement;
4. data-driven Butters/Void movement asymmetry.

At completion, two local game instances must be able to connect and control two distinct placeholder characters in a greybox movement room.

## Non-goals

Do not implement:

- combat;
- attacks;
- combos;
- hitboxes/hurtboxes;
- health/damage;
- poise/stagger;
- parry/block;
- stamina/Qi/momentum;
- enemies;
- bosses;
- revive;
- dialogue;
- quests;
- procedural generation;
- inventory;
- save progression;
- matchmaking/NAT/relay;
- rollback;
- final UI;
- final mobile controls;
- production art.

## First action

Before editing:

1. inspect repository tree;
2. inspect `project.godot`;
3. inspect all agent-governance files;
4. inspect existing tests;
5. confirm Godot/test framework versions;
6. inspect existing network/player architecture;
7. inspect Git status.

Do not rewrite existing `AGENTS.md`, `CLAUDE.md`, `.clinerules`, Codex/Cline rules or equivalent project governance.

## Suggested minimum structure

```text
res://
├── core/
│   └── network/
│       ├── network_session.gd
│       └── network_constants.gd
├── data/
│   └── characters/
│       ├── character_movement_profile.gd
│       ├── butters_movement_profile.tres
│       └── void_movement_profile.tres
├── player/
│   ├── player.tscn
│   ├── player.gd
│   ├── movement/
│   │   ├── player_movement_controller.gd
│   │   └── movement_state.gd
│   └── presentation/
├── prototype/
│   └── rooms/
│       └── movement_test_room.tscn
├── tests/
│   ├── unit/
│   ├── integration/
│   └── fixtures/
└── docs/
    ├── architecture/
    └── handoffs/
```

Adapt if an existing repository already has a better equivalent.

Do not create dozens of empty future directories.

---

# PHASE 1 — Foundation

## Project

- Godot 4.7.2 stable.
- typed GDScript.
- 2D.
- suitable desktop test window.
- headless execution supported.
- two simultaneous processes supported.

## InputMap

Create at minimum:

- `move_left`
- `move_right`
- `jump`
- `sprint`
- `dash`

Optional:

- `move_up`
- `move_down`

No attack/parry/revive actions yet.

Gameplay code must use InputMap abstractions, not hard-coded physical keys.

## Testing

Use the installed approved framework, expected to be GdUnit4 if verified compatible.

Provide a documented headless command that runs all tests.

Add an initial trivial smoke test before gameplay implementation.

---

# PHASE 2 — Local two-player networking

Use Godot high-level multiplayer.

Expected baseline:

- `ENetMultiplayerPeer`;
- RPCs;
- MultiplayerAPI;
- replication helpers where useful.

No external networking framework.

## Session component responsibilities

Handle only:

- host creation;
- join;
- peer connected/disconnected;
- connection success/failure;
- player identity registration;
- shutdown.

Do not place gameplay rules in the session manager.

## Initial topology

- maximum 2 players;
- host = prototype Butters;
- client = prototype Void;
- deterministic assignment is temporary;
- future character selection must be replaceable.

## Local launcher

Support two instances through CLI arguments and/or minimal bootstrap UI.

Preferred automated-style workflow:

- Instance A: host;
- Instance B: join `127.0.0.1`.

Document exact commands.

## Network logging

Use concise structured messages such as:

```text
[NET] Host started
[NET] Peer connected: 2
[NET] Player registered: peer=2 character=void
```

No per-frame spam.

## Explicitly deferred

- Internet relay;
- NAT traversal;
- matchmaking;
- reconnect persistence;
- host migration;
- rollback.

---

# PHASE 3 — Shared movement controller

Use a shared `CharacterBody2D`-style controller unless existing architecture gives a strong reason otherwise.

Implement:

- horizontal movement;
- sprint;
- jump;
- double jump;
- ground dash;
- air dash;
- jump→dash;
- double-jump→dash.

Do not yet implement:

- Upperclaw;
- aerial attack;
- slam;
- combat impulses;
- dash invulnerability.

## Movement states

Minimum equivalent states:

- GROUNDED;
- AIRBORNE;
- DASHING.

Do not build a large generic state-machine framework yet.

## Jump

- one normal jump;
- one double jump;
- landing resets double jump.

Coyote time/input buffering/variable jump may be added only if kept data-driven and simple.

Do not treat reference-game timings as requirements.

## Dash

- finite duration;
- exits correctly;
- no infinite chaining;
- one air dash before landing reset for prototype unless existing architecture strongly suggests otherwise;
- no i-frames yet.

Sprint and dash must remain separate verbs.

---

# PHASE 4 — Butters/Void data asymmetry

Create a typed resource such as `CharacterMovementProfile`.

Possible fields:

```gdscript
class_name CharacterMovementProfile
extends Resource

@export var walk_speed: float
@export var sprint_speed: float
@export var ground_acceleration: float
@export var ground_deceleration: float
@export var air_acceleration: float
@export var jump_velocity: float
@export var gravity_scale: float
@export var double_jump_velocity: float
@export var dash_speed: float
@export var dash_duration: float
@export var air_dash_speed: float
```

This is illustrative, not mandatory naming.

## Butters v0 intent

Relative to Void:

- heavier;
- slower;
- more grounded;
- lower aerial control;
- possibly faster fall;
- still responsive.

## Void v0 intent

Relative to Butters:

- quicker;
- more agile;
- better air control;
- faster-feeling movement;
- still controllable.

All values are prototype tuning only.

No character-specific movement branches such as:

```gdscript
if character == BUTTERS:
```

for ordinary shared movement stats.

---

# Placeholder presentation

Use simple distinct placeholder visuals.

Debug labels may show:

- character;
- peer ID;
- local/remote.

No art pass.

# Camera

Each instance follows its locally controlled player.

No shared camera.

# Local input ownership

Only the local player consumes local input.

Remote player nodes must not react directly to the local keyboard/controller.

# Movement networking philosophy

Prioritise:

- responsive local movement;
- clear remote replication;
- maintainable architecture.

Do not build rollback.

Simple interpolation is acceptable if required.

---

# Required automated tests

## Phase 1

- TEST-001: headless test runner works.

## Phase 2

- TEST-010: host initializes.
- TEST-011: client connects to localhost.
- TEST-012: exactly two players register.
- TEST-013: host gets Butters and client gets Void in prototype configuration.
- TEST-014: client disconnect does not crash host.

## Phase 3

- TEST-020: ground movement changes horizontal velocity.
- TEST-021: jump works grounded.
- TEST-022: normal jump cannot repeat infinitely.
- TEST-023: exactly one double jump before landing.
- TEST-024: landing resets double jump.
- TEST-025: ground dash begins/ends.
- TEST-026: air dash begins/ends.
- TEST-027: landing resets air dash.
- TEST-028: DASHING cannot become permanent.

## Phase 4

- TEST-030: Butters/Void load different profiles.
- TEST-031: both use the same controller implementation.
- TEST-032: profiles produce measurable differences.
- TEST-033: changing profile data changes behaviour without algorithm edits.

## Integration

Where feasible verify:

- host + client connect;
- both player nodes exist;
- local input ownership is correct;
- remote movement replicates;
- disconnect cleans up safely.

If two-process automation is not practical inside the framework, provide a shell/PowerShell harness and document that fact honestly.

---

# Manual acceptance test

Launch two instances.

### A
Butters / Host

### B
Void / Client

Verify:

1. both connect;
2. each camera follows local player;
3. each input controls only its own character;
4. both see remote movement;
5. walk;
6. sprint;
7. jump;
8. double jump;
9. ground dash;
10. air dash;
11. collisions remain sane;
12. Butters feels observably heavier/slower;
13. Void feels observably quicker/agile;
14. client disconnect does not crash host.

Subjective feel is not final.

---

# Documentation required

Create:

`res://docs/architecture/prototype_001_architecture.md`

Explain:

- bootstrap;
- network session;
- authority;
- spawn flow;
- input ownership;
- movement controller;
- movement profiles;
- tests;
- deferred systems.

Create:

`res://docs/handoffs/PHASE_01_04_HANDOFF.md`

Include:

- COMPLETE / PARTIAL / BLOCKED;
- systems implemented;
- files added/modified;
- tests and commands;
- integration result;
- manual test result;
- Butters/Void current tuning summary;
- known issues;
- deferred-by-design;
- technical debt;
- recommendations for Phase 5.

Do not begin Phase 5.

---

# Definition of Done

Done only when:

- project launches;
- headless tests run;
- host starts;
- client connects;
- exactly two players exist;
- local input ownership is correct;
- remote movement is visible;
- shared movement architecture exists;
- walk/sprint/jump/double-jump/ground-dash/air-dash work;
- Butters/Void use separate movement resources;
- character movement differs without duplicated controller logic;
- separate cameras work;
- movement test room exists;
- tests pass or failures are documented honestly;
- architecture doc exists;
- phase handoff exists;
- no Phase 5+ gameplay systems were implemented.

Then STOP.
