# BROTHER CHAOS — LOCKED DECISIONS

These decisions are currently considered locked unless strong evidence shows a severe technical or production problem.

## LOCK 1 — Engine

**Godot 4.7.2 stable + typed GDScript**

Do not switch to Unity, C#, Unreal, GameMaker, or another engine without explicit approval.

## LOCK 2 — Network-ready architecture

Two-player networked co-op influences the project from the first playable prototype.

Do not recommend:

> build single-player first and add multiplayer later.

Localhost/LAN is sufficient for the earliest prototype.

Internet relay, matchmaking, NAT traversal and host migration are later concerns.

## LOCK 3 — Original BROTHER CHAOS combat

BROTHER CHAOS is inspired by Soulslike and high-quality 2D action games but must retain its own identity.

The following are **not baseline requirements**:

- stamina;
- Qi;
- talismans;
- internal/purple damage;
- posture;
- poise;
- Souls currency loss;
- Estus-style healing;
- bonfire-style systems;
- mandatory parry/deflect.

Parry/deflect and boss stagger/poise remain experiments unless later approved.

## LOCK 4 — Generated → baked → handcrafted levels

Procedural generation is primarily a development/authoring aid.

Preferred pipeline:

1. create modular authored chunks;
2. assemble candidate layouts using design rules;
3. validate traversal/connectivity;
4. playtest;
5. bake useful candidates to editable `.tscn` scenes;
6. refine by hand and/or with coding agents;
7. add bespoke encounters, secrets, story and art;
8. ship authored/refined results.

Do not build hundreds of chunks before the game is proven.

## LOCK 5 — Master reference → rig/pose → baked sprite pipeline

Do not independently generate every sprite frame with diffusion.

Preferred concept:

photos
→ canonical character reference
→ identity-preserving generation
→ rig/pose
→ frame bake
→ cleanup
→ atlas.

Exact tools/models are implementation choices and may change over time.

## Additional current canon

- Separate cameras on separate devices.
- No wall-jump requirement.
- No automatic anti-sandwich boss punishment rule.
- Movement/combat tuning must be data-driven.
- Lick Revive returns the downed player at 10% HP.
