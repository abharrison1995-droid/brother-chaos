# BROTHER CHAOS — PROTOTYPE 0 SCOPE

## Central question

Can two players control Butters and Void over the network, traverse a small 2D level, fight enemies with meaningfully different character styles, reach a boss, experience a downed state, perform the Lick Revive, and enjoy doing it?

## Target structure

BOOT / LOCAL SESSION
↓
SAFE SPAWN
↓
MOVEMENT SECTION
↓
BASIC MELEE ENCOUNTER
↓
VERTICAL TRAVERSAL
↓
MIXED ENEMY ENCOUNTER
↓
ELITE
↓
SAFE STORY MOMENT
↓
BOSS
↓
DOWNED / LICK REVIVE TEST
↓
VICTORY

## Prototype philosophy

- Greybox first.
- Placeholder art is expected.
- No production art dependency.
- No procedural generator yet.
- No final online backend yet.
- No final mobile UX claim until tested on real devices.
- No design mechanic becomes canon merely because it is easy to implement.

## Implementation sequence

### Phase 1
Project skeleton + automated test infrastructure.

### Phase 2
Basic local host/client networking.

### Phase 3
Shared player movement controller.

### Phase 4
Butters/Void data-driven movement asymmetry.

### Phase 5
Hitbox/hurtbox combat foundation.

### Phase 6
Ground melee combo.

### Phase 7
Upperclaw + aerial combat + slam.

### Phase 8
Damage + knockback + downed state.

### Phase 9
Lick Revive.

### Phase 10
Basic melee enemy.

### Phase 11
Aerial/mobile enemy.

### Phase 12
Heavy/elite enemy.

### Phase 13
Boss test encounter.

### Phase 14
Six-room greybox slice.

### Phase 15
Touch controls.

### Phase 16
Physical Android two-device test.

### Phase 17
Defence A/B experiments.

### Phase 18
First tuning pass.

## First greybox room set

Initial manual rooms may be:

- `P00_START`
- `P00_MOVEMENT`
- `P00_COMBAT`
- `P00_VERTICAL`
- `P00_ELITE`
- `P00_BOSS`

These should be designed with future modular-chunk compatibility in mind but manually connected for Prototype 0.

## First enemy archetypes

### Basic melee enemy
Tests:

- spacing;
- combos;
- knockback;
- launch;
- two-player targeting.

### Aerial/mobile enemy
Tests:

- jump attacks;
- air dash;
- vertical interaction;
- aerial positioning.

### Heavy/elite enemy
Tests:

- interruption resistance;
- heavy attacks;
- two-player positioning;
- anti-infinite-juggle rules;
- candidate defensive mechanics.

## Boss 0

Temporary internal name:

`BOSS_TEST_01`

Minimum behavioural targets:

1. basic melee string;
2. long horizontal threat;
3. jump/vertical attack;
4. repositioning move;
5. high-commitment attack with visible recovery.

The fifth behaviour exists partly to test whether natural Lick Revive windows emerge without artificial revive protection.

## Explicitly deferred from Prototype 0 foundation

- polished art;
- full quest system;
- complete procedural generation;
- matchmaking;
- NAT traversal;
- relay service;
- host migration;
- final progression;
- inventory;
- final upgrade economy;
- large bestiary;
- production audio;
- final monetisation/business systems.
