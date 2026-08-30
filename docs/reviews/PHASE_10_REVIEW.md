# BROTHER CHAOS — PHASE 10 REVIEW

## 1. Verdict

### APPROVE AFTER REPAIRS

The BasicMeleeEnemy implementation has sound Phase 10 authority, composition, scope, and ordinary gameplay logic. However, the claimed TEST-300–344 coverage is materially overstated: most enemy checks exercise isolated data/components rather than the instantiated enemy’s physics, hitbox, death, respawn, and reset lifecycle. Phase 11–12 should not proceed until the validation repairs below are complete.

## 2. Test Evidence

Commands actually run during this review:

- `XDG_DATA_HOME=/tmp/brother-chaos-p10-review-data XDG_CONFIG_HOME=/tmp/brother-chaos-p10-review-config /home/swarm/bin/godot --headless --path . --script res://tests/test_runner.gd`
  - PASS — **149 passed, 0 failed** with localhost socket permission.
  - Native teardown emitted the known Node/RID/resource diagnostics after successful exit.

- `bash -n tests/integration/run_local_session_check.sh`
  - PASS.

- `XDG_DATA_HOME=/tmp/brother-chaos-p10-review-data XDG_CONFIG_HOME=/tmp/brother-chaos-p10-review-config GODOT_BIN=/home/swarm/bin/godot tests/integration/run_local_session_check.sh`
  - PASS — actual two-process localhost harness, including its current enemy smoke.

Unprivileged reviewer runs can produce `148 passed, 1 failed` because this environment blocks ENet socket creation (`_sock == -1`); this is an environment constraint, not an enemy assertion failure.

## 3. Enemy Architecture

### Strong

- `EnemyBrain` is narrowly limited to valid ACTIVE-target selection, hysteresis, and state intent.
- `EnemyProfile` owns current tuning; attack timings remain in `AttackData`/`CombatController`.
- `EnemyHealthComponent` owns HP and death. The enemy composes existing combat/hitbox/hurtbox components instead of duplicating their lifecycle or one-hit rules.
- `CombatTestRoom` remains an appropriate small Phase 10 hit-result bridge: player hits route to enemy, enemy hits route to `PrototypePlayer.receive_authoritative_damage`.

### Concerns

- A killing hit may leave a nonzero impact velocity in the replicated DEAD payload because the death callback clears combat before `receive_authoritative_hit()` finishes assigning reaction velocity. DEAD simulation does not move or damage, so this is presentation-only.

### Blockers

None in implementation structure.

## 4. Network Authority

### Strong

- Enemy simulation exits immediately on clients; clients do not choose targets, move the enemy, advance attacks, resolve hits, edit HP, die, or reset.
- Host replication includes position, velocity, state, target peer, facing, attack phase, HP/death, and launch count.
- Enemy damage reaches players through the existing host-authoritative player-damage path. Player hits reach enemy health through the existing room combat resolution bridge.
- RPC sender filtering rejects non-host remote enemy-state injection.

### Concerns

- Enemy state is an `any_peer`, unreliable, call-local RPC. A malicious client can only spoof its own presentation via its local sender-0 path; it cannot change host or peer gameplay. This follows the existing localhost prototype posture.
- Direct assignment may visibly snap under poorer LAN conditions; interpolation, rollback, and reconciliation remain deliberately deferred.
- HP/death transition replication is unreliable but periodic state packets provide recovery.

### Blockers

None for the approved localhost/LAN prototype authority model.

## 5. Target Selection

### Strong

- Nearest valid ACTIVE player inside detection range is selected.
- DOWNED and invalid/disconnected players are excluded.
- Current-target hysteresis prevents minor-distance oscillation; a revived player only becomes eligible through the same ordinary selection rule.
- No revive-specific aggro or threat system exists.

### Concerns

- Unit coverage validates selection logic, but no runtime enemy scene test verifies the full down → retarget → revive sequence.

### Blockers

Covered by REPAIR-E001 validation work.

## 6. Movement / Ledge Handling

### Strong

- Host ground pursuit uses collision, attack-range stopping, and a forward/down floor ray before moving toward a target.
- No pathfinding, jump navigation, or Phase 11 aerial behavior leaks into the implementation.

### Concerns

- The labeled TEST-313/314 assertions only inspect resource presence/timing; they do not execute `_has_floor_ahead`, pursuit, a wall, or a ledge.

### Blockers

Covered by REPAIR-E001 validation work.

## 7. Melee Attack

### Strong

- Shared `CombatComponent` supplies `STARTUP → ACTIVE → RECOVERY → READY`.
- STARTUP has a temporary colour telegraph.
- Shared hit registry prevents repeated hits during one activation; non-ACTIVE hitboxes are disabled.
- A valid player hit interrupts enemy combat before reaction; death and reset cancel combat.

### Concerns

- Current native tests advance an isolated `CombatController`, not the instantiated enemy hitbox. Death during STARTUP/ACTIVE and reset during ACTIVE are unproven runtime cases.

### Blockers

Covered by REPAIR-E003.

## 8. Player vs Enemy Combat

### Strong

- Team filtering preserves player friendly-fire rules and permits player hitboxes to hit the enemy.
- Enemy hit reception applies normal knockback and data-driven launch force; hit reaction explicitly cancels the enemy attack.

### Concerns

- TEST-330 directly damages `EnemyHealthComponent`; TEST-332–335 inspect attack-resource properties. They do not prove ground combo, Upperclaw/follow, aerial, and Slam against an instantiated moving enemy.
- The enemy harness’s player-damage log is produced by a host player. It does not independently demonstrate the required client-player-to-enemy path; the existing client combat smoke only proves that path against the dummy.

### Blockers

Covered by REPAIR-E001 and REPAIR-E002.

## 9. Knockback / Launch

### Strong

- Knockback/launch response, launch cap, landing reset, death reset, and encounter reset are coded in one small enemy implementation and are data-driven.
- The three-launch safeguard is clearly a limited prototype anti-infinite-juggle rule, not poise/posture canon.

### Concerns

- No runtime test proves cap → landing → later fresh launch behaviour.

### Blockers

Covered by REPAIR-E001.

## 10. DOWNED / Lick Revive Interaction

### Strong

- DOWNED players are invalid enemy targets when an ACTIVE survivor exists.
- The enemy does not modify revive logic or add special revive threat.
- Existing player health/revive authority remains intact.

### Concerns

- TEST-341/342 merely constructs a `ReviveComponent` and checks target selection; it does not perform an actual Lick channel while the enemy is active.
- The harness establishes down-and-retarget but not a real enemy pressure/revive/both-down sequence.

### Blockers

Covered by REPAIR-E002.

## 11. Enemy Death / Respawn / Reset

### Strong

- Death clears target, combat, and motion; reset restores profile HP, IDLE, target 0, velocity, launch count, respawn/reaction timers, spawn position, and READY combat.
- The room reuses its one scene instance; no code path creates a second enemy.

### Concerns

- TEST-337 kills isolated health only; TEST-343/344 restores isolated health only.
- Both-down integration checks only player reset logs, not enemy HP/state/target/phase/hitbox/launch/position nor singleton preservation.

### Blockers

Covered by REPAIR-E002 and REPAIR-E003.

## 12. Edge/Race Scenarios

### E1 — Killed during ACTIVE

Code cancels combat on death, so the expected hitbox shutdown is structurally sound. No runtime proof that an ACTIVE hitbox cannot deliver a later ghost hit: **REPAIR-E003**.

### E2 — Downed target, switch, then revive

The hysteresis/eligibility rule makes the revived player ordinarily eligible without an artificial snap. Runtime sequence coverage is absent: **REPAIR-E002**.

### E3 — Launch cap, land, fresh exchange

Code resets `launch_count` when grounded and reset/death clears it. No runtime cap/landing/fresh-launch proof: **REPAIR-E001**.

### E4 — Reviver downed during Lick

Existing player logic cancels revival on down and the room handles both-down reset. The enemy-specific end-to-end sequence is absent: **REPAIR-E002**.

### E5 — Both-down reset during ACTIVE

Room reset calls `basic_enemy.reset_authoritatively()`, which cancels combat. No actual ACTIVE-reset test or hitbox assertion: **REPAIR-E002/E003**.

### E6 — DEAD respawn timer plus both-down reset

Reset clears `_respawn_remaining`, so code does not create a duplicate. The timer/reset race lacks runtime proof: **REPAIR-E003**.

## 13. Testing / Integration Harness

The native suite and real localhost harness pass, and the enemy harness usefully proves spawn/state reception, host player damage, player-to-enemy damage, and post-DOWNED retargeting. Fixture positioning is acceptable for authority checks.

It does not prove the full requested runtime lifecycle. Test names currently imply coverage that is principally resource/component inspection, notably ledge safety, player verbs, death/reset, and revive interaction. The handoff should distinguish unit coverage from runtime-scene coverage after repair.

## 14. Canon / Scope Violations

No aerial enemy, elite/boss logic, poise, posture, stamina, defence, special revive aggro, group AI, XP, loot, or other Phase 11+ gameplay was found. The three-launch cap remains scoped/documented as a prototype safeguard.

## 15. Required Repairs

### REPAIR-E001

- Severity: P1.
- Problem: TEST-300–344 claims runtime movement, ledge, player-verb, and launch coverage while most checks inspect isolated resources/components.
- Evidence: `tests/test_runner.gd:409-444` does not instantiate `BasicMeleeEnemy`; TEST-313/314 only checks attack resource presence/timing, TEST-332–335 only checks resources.
- Files: `tests/test_runner.gd`; add a minimal fixture only if required.
- Minimal repair: instantiate the BasicMeleeEnemy scene in physics-capable tests and verify actual chase/facing/ledge stop/resume, active hitbox gating, each player attack class affecting enemy, Upperclaw launch cap/landing/new exchange, and death cleanup.
- Acceptance test: each check fails when the corresponding enemy runtime behaviour is disabled or changed, while the existing 149 checks remain intact.

### REPAIR-E002

- Severity: P1.
- Problem: real two-process/reset/revive coverage does not assert enemy state after both-down, actual client player damage to enemy, or ordinary enemy behaviour while a survivor channels Lick Revive.
- Evidence: `tests/integration/run_local_session_check.sh:374-401` logs a host player hit but labels it TEST-N304; `run_both_down_reset_check` asserts only player reset logs; TEST-341/342 is not an actual revive channel.
- Files: `prototype/rooms/combat_test_room.gd`, `tests/integration/run_local_session_check.sh`, and targeted native tests if needed.
- Minimal repair: add deterministic, actual two-process smoke assertions for client-owned player attack → host enemy HP → both peers converge; both-down reset → exactly one enemy with full HP/IDLE/target 0/READY/launch 0/spawn position/inactive hitbox; and a real active revive channel while enemy chooses the survivor.
- Acceptance test: the harness rejects a broken enemy reset, missing client hit resolution, stale target, or altered enemy state.

### REPAIR-E003

- Severity: P1.
- Problem: death/respawn and reset race safety is structurally plausible but unverified during attack states.
- Evidence: no test covers death in STARTUP/ACTIVE, reset in ACTIVE, or dead timer concurrent with both-down reset (E1/E5/E6).
- Files: `tests/test_runner.gd`, and `tests/integration/run_local_session_check.sh` if process-level assertion is used.
- Minimal repair: add deterministic scene/harness cases that kill the enemy in STARTUP and ACTIVE, assert hitbox inactive/no later damage, then exercise both-down reset during ACTIVE and during dead respawn countdown.
- Acceptance test: no stale combat/hitbox, duplicate enemy, second respawn, or non-IDLE residual state is observable after each case.

## 16. Non-blocking Recommendations

- Consider avoiding nonzero post-death reaction velocity if debug presentation makes corpses appear to receive force after death.
- Revisit direct/unreliable enemy presentation replication and interpolation only when latency/device evidence requires it.
- Preserve the room bridge while there is one enemy; avoid premature global combat/event architecture.

## 17. Architecture Decisions to Preserve

- Small `EnemyBrain` target/state intent.
- Separate enemy health, shared combat components, and room result bridge.
- Host-only enemy simulation and local/LAN replication posture.
- Data-driven profile and attack resource.
- Nearest-ACTIVE selection with simple hysteresis; no revive threat system.
- Lightweight, tunable launch safeguard without poise/posture systems.

## 18. Human Playtest Checklist

- Is the STARTUP colour/readable delay, reach, recovery, speed, and pursuit fair?
- Does Butters’ knockback/Upperclaw feel powerful without trivialising the enemy?
- Does Void’s launch → aerial flow work on a moving enemy, and is the launch cap noticeable in a bad way?
- Is target switching understandable; can the survivor make space; does Lick Revive under ordinary pressure feel interesting?
- Do current spacing, jump, and dash options appear sufficient for this enemy? Do not add a defence system in this review.

## 19. Phase 11–12 Readiness

READY AFTER REPAIRS

## 20. Reviewer Disagreements

Architecture and networking reviewers found no implementation blocker and would approve the foundation on code structure/authority. Gameplay/testing review treats the missing runtime lifecycle evidence as P1 because the Phase 10 brief requires those behaviours to be verified before extension. The final verdict follows the latter: repair validation rather than gameplay architecture.
