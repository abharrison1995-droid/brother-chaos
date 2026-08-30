# BROTHER CHAOS — Prototype 003 Health & Revive Architecture

## Ownership

`HealthComponent` owns max/current HP, clamping, the `ACTIVE`/`DOWNED` life state, full reset, and the canon-locked revival calculation: `max(1, ceil(max_hp * 0.10))`. `PrototypePlayer` only composes that component with movement, combat cancellation, replication, and presentation.

`CharacterSurvivalProfile` resources hold each character's prototype HP, crawl speed, and short knockback-control lock. Butters has 140 HP; Void has 100 HP. These values are tunable prototype data, not final canon.

## Damage and downed state

A deterministic `DeterministicDamageSource` is a Phase 8 test fixture, not an enemy. It emits a host-side hit result which the room resolves through `PrototypePlayer.receive_authoritative_damage`. The host applies HP, knockback, attack cancellation, and replicated survival state. Clients never submit HP or damage results.

Player `HurtboxComponent`s are on the `players` team. Hitbox filtering now blocks same-team and self damage, so Butters and Void still cannot hurt one another, while a future hostile source can target player hurtboxes.

At zero HP a player becomes `DOWNED`: attacks and revive are blocked; jump, dash, and sprint inputs are not processed; horizontal crawl remains available at the profile's data-driven speed. There is deliberately no bleedout timer and no post-revive invulnerability.

If both session players are downed, the host restores both to room spawn positions at full HP, clears combat/revive state, and resets the test dummy. This is a simple Prototype 0 encounter reset, with no economy, lives, or progression penalty.

## Lick Revive

`ReviveComponent` owns the channel target, elapsed progress, cancellation/reset, and replicated debug state. `ReviveTuning` supplies a 100-unit range and 2.5-second channel duration; both are prototype-tunable.

The active survivor holds InputMap `interact` (desktop key `E`). The local player sends only held intent. The host checks the two-player teammate relation, `ACTIVE` reviver, `DOWNED` target, and host-known positions within range; it advances the channel and performs completion. Releasing, leaving range, a downed reviver, an active/invalid target, or a disconnect resets progress to zero. Ordinary non-downing damage does not silently interrupt the channel; that remains open for playtest.

On completion the host restores the target to `ACTIVE` at `ceil(max_hp * 0.10)`, with a minimum of one HP. No self-revive, hard-coded 10 HP, bleedout, or revive i-frames exist.

## Networking and test room

Health, downed state, knockback velocity/lock, and revive channel state are host-replicated. Revive input expires on the host if it is not refreshed, and room despawn cancels any channel targeting the disconnected player. Localhost/LAN transform continuity remains the approved trusted-prototype model; no rollback, lag compensation, relay, or production anti-cheat was added.

`combat_test_room` includes the deterministic source and smoke modes used by the two-process harness. These deterministically place actors to prove authority/state flow, not natural game feel or final encounter design.

## Tunable / undecided by design

- Crawl speed and revive duration/range are prototype tuning.
- Bleedout remains deliberately absent.
- Whether ordinary damage interrupts licking remains open.
- Cancelled progress deliberately resets; persistence remains open.
- Post-revive immunity remains deliberately absent.
