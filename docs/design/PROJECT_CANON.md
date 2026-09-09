# BROTHER CHAOS — PROJECT CANON

## Game identity

**BROTHER CHAOS** is a 2D mobile co-op action-platformer / Soulslike centred on two playable cats: **Butters** and **Void**.

The game takes inspiration from the combat quality, readability, encounter learning, traversal and atmosphere of games such as:

- Dark Souls / Elden Ring
- Nine Sols
- Blasphemous
- Dead Cells
- other relevant 2D action games

These references describe qualities to study. They do not define mandatory copied mechanics.

## Platform and multiplayer

- Primary target: mobile.
- Two-player networked co-op is a foundational requirement.
- Primary configuration: two separate devices, one player per device.
- Each player has their own camera.
- Networking must influence architecture from the beginning.
- Do not build a fundamentally single-player game and add multiplayer later.

## Playable characters

### Butters

Core identity:

- slower;
- stronger;
- tankier;
- heavier impact;
- more resistant to interruption;
- attacks should feel physically powerful.

Do not assume a specific guard/parry/poise system yet.

### Void

Core identity:

- faster;
- more agile;
- faster attack cadence;
- stronger aerial mobility;
- suited to rapid combinations and juggling;
- suited to precision/evasive defensive play.

Do not assume a specific deflect/parry system yet.

## Required movement/combat vocabulary

The final game must support:

- walk;
- sprint;
- jump;
- double jump;
- dash;
- air dash;
- jump into dash;
- double jump into dash;
- normal aerial attack while remaining airborne sufficiently to continue attacking;
- downward aerial slam;
- Upperclaw launcher;
- grounded melee attacks;
- melee combos.

Exact timings and numerical tuning are not locked.

## Enemies and bosses

The game must contain:

- standard enemies;
- stronger/elite enemies;
- sub-bosses;
- large bosses.

## Story

Grand Master **Mama Kuo** is kidnapped.

She acts as a quest/story guide and can communicate telepathically with Void.

Narrative delivery may include:

- non-intrusive gameplay dialogue;
- dialogue boxes;
- portraits;
- scripted sequences;
- cutscenes;
- rest/checkpoint conversations.

There are currently no branching dialogue choices planned.

## Tutorial

### Level 1 direction (owner confirmed 5 September 2026)

Level 1 begins in a small town. The brothers make their way through possessed cats, controlled by the evil Cat Catcher (a play on the rat catcher), and enter the RSPCA facility toward the end. The owner retains dialogue and final specific level design. See [the editable Level 1 plan](LEVEL_1_TOWN_PLAN.md) for the first implementation; provisional encounter placement is not additional story canon.

The opening must teach the game through integrated level design and concise prompts rather than relying on walls of text.

## Signature revive mechanic

When one cat is downed:

- the surviving cat can approach;
- they revive their brother by licking them for several seconds;
- successful revival restores the downed cat to **10% HP**.

The following are not yet locked:

- bleedout timer;
- crawl speed;
- revive duration;
- interruption rules;
- revive progress persistence;
- post-revive invulnerability.

## Art direction pipeline

Character identity will ultimately come from real photographs of:

- Butters;
- Void;
- later Mama Kuo.

Preferred production concept:

real photos
→ canonical model/reference sheets
→ identity-consistent source art
→ rig/pose system
→ baked animation frames
→ cleanup/polish
→ final sprite atlases.

The rig is primarily a consistency/pose tool. Runtime skeletal animation is not required.
