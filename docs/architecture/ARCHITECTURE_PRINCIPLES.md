# BROTHER CHAOS — ARCHITECTURE PRINCIPLES

## 1. Agent-friendly codebase

Assume future implementation and review may be performed by:

- Codex;
- Claude;
- Gemini;
- open-weight coding models via Cline.

The repository must therefore favour:

- small files;
- explicit responsibilities;
- typed GDScript;
- data-driven configuration;
- deterministic tests;
- clear file ownership;
- readable handoffs;
- low global coupling.

## 2. Composition over giant scripts

Avoid a monolithic `Player.gd`.

Preferred conceptual decomposition:

Player
├── input ownership
├── movement controller
├── character movement data
├── presentation
├── later combat component
├── later health/downed component
└── later network replication component

Only create components when they solve a real current responsibility.

## 3. Character identity through data first

Shared movement logic should consume character-specific profiles.

Bad:

```gdscript
if character_name == "butters":
    velocity.x *= 0.8
```

Preferred:

- shared movement algorithm;
- `ButtersMovementProfile.tres`;
- `VoidMovementProfile.tres`.

Unique later abilities may use dedicated components/abilities.

## 4. Tuning values live outside algorithms

Movement and combat numbers must be exposed via resources or dedicated tuning data.

Examples:

- speed;
- acceleration;
- jump velocity;
- dash speed;
- dash duration;
- air control;
- later attack startup/active/recovery;
- later knockback;
- later hitstop.

Do not scatter tuning constants across functions.

## 5. Networking authority

For the initial prototype:

- one peer hosts;
- one peer joins;
- host controls session/world authority;
- each local player must feel responsive;
- remote movement must replicate clearly;
- perfect anti-cheat is not required;
- rollback is not required.

Do not overengineer production Internet infrastructure during the local prototype.

## 6. Separate cameras

Each client follows its local player.

No shared camera assumptions.

## 7. Input abstraction

Gameplay code uses Godot InputMap actions.

No direct physical key checks in gameplay systems.

This enables:

- keyboard testing;
- controller testing;
- later mobile controls;
- automated input fixtures.

## 8. Testing

Every major system should have:

### Automated correctness tests
Examples:

- double jump only once;
- dash terminates;
- profile switching changes movement;
- client connects;
- remote movement replicates.

### Human feel tests
Examples:

- does Butters feel heavy but responsive?
- does Void feel agile without becoming uncontrollable?
- does traversal feel satisfying?

Agents may verify correctness.

Human playtesting owns feel.

## 9. Placeholder presentation

Gameplay systems must not depend on final art.

An animation call should function whether the current presentation is:

- rectangle;
- temporary sprite;
- final atlas.

## 10. Avoid premature systems

Do not create placeholder architecture for:

- inventory;
- quests;
- crafting;
- currencies;
- extensive progression;
- item databases;
- complex event buses;
- production matchmaking;

unless required by the current implementation milestone.

## 11. Global managers

Use autoloads only where genuinely appropriate.

Avoid turning `GameManager.gd` or `EventBus.gd` into universal dumping grounds.

## 12. Documentation

Each implementation phase should leave:

- architecture note;
- tests;
- handoff;
- known issues;
- deferred-by-design list.

The next agent must not need to reverse-engineer the previous agent's intent from code alone.
