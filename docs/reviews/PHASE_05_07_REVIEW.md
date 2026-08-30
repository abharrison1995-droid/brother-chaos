# BROTHER CHAOS — PHASE 5–7 REVIEW

## 1. Verdict

### APPROVE AFTER REPAIRS

The data-driven combat structure and real two-process host-resolution path are suitable foundations. Two Phase 7 behaviours promised by the brief are currently resource-only or timer-only rather than runtime-correct: aerial attack gravity and early slam landing exit.

## 2. Test Evidence

Commands actually run in a localhost-socket-permitted environment:

```bash
XDG_DATA_HOME=/tmp/brother-chaos-review-data XDG_CONFIG_HOME=/tmp/brother-chaos-review-config /home/swarm/bin/godot --headless --path . --script res://tests/test_runner.gd
```

Result: **62 passed, 0 failed**. The runner did emit shutdown cleanup diagnostics for CanvasItem/ObjectDB/Area2D resources.

```bash
bash -n tests/integration/run_local_session_check.sh
XDG_DATA_HOME=/tmp/brother-chaos-review-data XDG_CONFIG_HOME=/tmp/brother-chaos-review-config GODOT_BIN=/home/swarm/bin/godot tests/integration/run_local_session_check.sh
```

Result: PASS. It ran actual host/client ENet processes and verified the prior session cases plus host Butters resolution, client Void intent/host resolution, and replicated dummy HP. The combat smoke deliberately repositions actors, so it proves the network authority path rather than natural-play collision placement.

The supplied `.git` directory is not a Git worktree; Git status/diff could not be inspected.

## 3. Combat Architecture

### Strong

- `AttackData`, `CharacterCombatProfile`, pure `CombatController`, `CombatComponent`, hitbox/hurtbox components, and `HitRegistry` are cleanly separated.
- Butters and Void share one combat algorithm and use distinct typed resources; no character-specific ordinary attack executor exists.
- Tuning is centralized and AttackData contains no speculative stamina, defence, elemental, or progression fields.

### Concerns

- `PrototypePlayer` is now a larger composition root for movement, replication, attack request/replication, combat motion, and debug presentation. It remains manageable but should not absorb target-resolution or further ability logic.
- The rectangle fallback in `HitboxComponent` avoids Area timing races, but must remain one implementation of the same hit path rather than evolve into a divergent collision authority.

### Blockers

None beyond the functional repairs in Section 12.

## 4. Network Combat

### Strong

- Client sends intent/state/position rather than damage; only the host advances combat, scans hits, changes dummy HP/velocity/launch state, and replicates dummy state.
- `_request_attack` validates the sender against the configured owning peer (`player/player.gd:102-109`).
- Player-team filtering prevents player hurtboxes becoming targets; no PvP/health system was introduced.

### Concerns

- The host directly trusts `reported_grounded` when choosing ground, air, and slam attacks (`player/player.gd:102-113`).
- The 100-unit position check compares against a transform that also originated from client replication. This is adequate only as a documented trusted-localhost limitation, not adversarial validation.
- No explicit harness case disconnects a client during an ACTIVE phase and asserts no later dummy hit.

### Blockers

No client-submitted damage or duplicate host resolution was found. Ground-state validation requires repair before treating the stated host-validation model as complete.

## 5. Grounded Combat

### Strong

- The controller has explicit STARTUP → ACTIVE → RECOVERY → READY transitions.
- ACTIVE is the only phase that activates/scans the hitbox; `HitRegistry` blocks repeat hits within one activation.
- Recovery-window queueing produces a bounded three-hit chain, and missing continuation returns to READY.

### Concerns

- Unit checks principally exercise controller/resource contracts; they do not run a physical ACTIVE-overlap fixture.

### Blockers

None.

## 6. Upperclaw

### Strong

- Upperclaw is resource-driven, launches a launchable dummy, and uses shared execution.
- Butters has no upward movement impulse; Void has one, and that impulse is applied in `PrototypePlayer._apply_combat_impulse()`.

### Concerns

- Non-launchable behaviour is only resource/controller-tested, not executed against a non-launchable dummy fixture.

### Blockers

None.

## 7. Aerial Combat

### Strong

- Airborne normal selection, finite lifecycle, and data-driven Butters/Void aerial resources exist.

### Concerns

- `AttackData.gravity_scale_during_attack` is never consumed by runtime movement. `PrototypePlayer` always supplies fixed gravity to the movement controller, which applies the movement-profile gravity. Therefore Void's documented stronger aerial retention and the tests labelled around gravity prove only resource values, not gameplay behaviour.

### Blockers

REPAIR-C001 is required.

## 8. Slam

### Strong

- Slam is airborne-only through resource availability, applies data-driven descent speed, and the lifecycle is finite.
- Butters/Void slam area, force, speed, and recovery values differ through resources.

### Concerns

- Landing does not explicitly terminate slam. `CombatController.advance()` uses grounded state only for combo continuation; a slam landing in STARTUP, ACTIVE, or RECOVERY continues until its nominal timers expire. TEST-143 advances all timings and therefore does not establish early landing exit.

### Blockers

REPAIR-C002 is required.

## 9. Movement / Combat Ownership

`player/movement/player_movement_controller.gd` changed only to add `facing_direction()` at lines 82–83. Combat uses that accessor to mirror offsets/knockback; it adds no attack IDs, character combat branches, lifecycle, or combat data to the shared movement algorithm. Preserve this change.

Combat currently requests impulses/slam speed from `PrototypePlayer`, not the movement controller. That ownership boundary is sound. REPAIR-C001 should apply bounded attack-time gravity through this boundary (or a similarly narrow interface), not inject combat logic into the movement controller.

## 10. Network Authority Flow

Actual flow:

```text
local InputMap attack intent
→ client RPC (intent, grounded flag, reported position)
→ host sender/distance check
→ host CombatController lifecycle and ACTIVE hit scan
→ CombatTestRoom single dummy-resolution path
→ authoritative dummy HP/velocity/launch RPC + combat presentation RPC
```

The hit and damage result are host-owned. The deviation is that host availability selection currently trusts the client grounded flag, and position continuity remains trusted-localhost movement replication.

## 11. Canon / Scope Violations

None found. The temporary `CombatTestDummy.health` is explicitly test-target-only. No player HP/downed, revive, parry, guard, deflect, poise, posture, stamina, momentum, enemy AI, boss system, rollback, or Phase 8+ gameplay was found.

## 12. Required Repairs

### REPAIR-C001

- Severity: P1.
- Problem: `gravity_scale_during_attack` is dead data, so aerial attacks do not produce the promised temporary gravity/retention distinction.
- Evidence: `player/player.gd:65-70` always calls the movement controller with fixed gravity; `player/movement/player_movement_controller.gd:24-25` always uses profile gravity; no combat code consumes `gravity_scale_during_attack`.
- Files: `player/player.gd`, likely `core/combat/combat_component.gd`, and `tests/test_runner.gd`.
- Minimal repair: add a narrow combat-motion gravity multiplier applied only while the current aerial attack is active; restore ordinary movement gravity immediately afterward. Keep the shared movement controller free of attack data.
- Acceptance test: runtime simulation proves Void's configured aerial gravity is lower only during the attack and returns to ordinary gravity/finite fall after it.

### REPAIR-C002

- Severity: P1.
- Problem: a slam does not exit on ground contact before its nominal lifecycle finishes.
- Evidence: `CombatController.advance()` does not terminate an attack from grounded state; `player/player.gd:123-130` only forces descent; current TEST-143 consumes all lifecycle timers.
- Files: `core/combat/combat_controller.gd` or `core/combat/combat_component.gd`, `player/player.gd`, `tests/test_runner.gd`.
- Minimal repair: expose a slam landing transition that deactivates the hitbox and returns the combat controller to READY safely on floor contact.
- Acceptance test: land during STARTUP/ACTIVE/recovery; assert READY, inactive hitbox, ordinary movement, and no later slam hit.

### REPAIR-C003

- Severity: P2.
- Problem: host chooses attack availability from unvalidated `reported_grounded`.
- Evidence: `player/player.gd:102-113` forwards the client boolean to `_combat.request`.
- Files: `player/player.gd`, `tests/test_runner.gd`.
- Minimal repair: derive or compare grounded/air state using the host's known movement state before selecting the attack; reject mismatch.
- Acceptance test: forged airborne-grounded and grounded-airborne requests cannot start invalid ground/aerial/slam attacks.

## 13. Recommended Improvements

- Add an actual physical ACTIVE-overlap fixture, a non-launchable dummy fixture, and an ACTIVE-phase disconnect integration assertion.
- Clean up native-runner instantiated Nodes/resources to remove shutdown RID/ObjectDB diagnostics.
- Document trusted-localhost transform continuity explicitly until later networking work deliberately changes it.
- Expand debug overlay with combo index and explicit network-authority label if it remains useful in manual playtests.

## 14. Architecture Decisions to Preserve

- Resource-driven attack/profile tuning and one shared combat controller.
- Explicit lifecycle and recovery-window queueing.
- Host-owned test-target resolution; no client damage RPC.
- Hitbox/hurtbox plus per-activation registry.
- Narrow combat-motion ownership in player, with a combat-free shared movement controller.
- Localhost/LAN scope; no rollback, production anti-cheat, Internet backend, or defence architecture.

## 15. Human Playtest Questions

- Does Butters feel weighty and forceful rather than delayed?
- Does Void's actual post-repair aerial behaviour feel more mobile but remain finite?
- Does Void's Upperclaw follow naturally, while Butters stays grounded?
- Does Slam reliably terminate on platforms, edges, and floor contact after REPAIR-C002?
- Are directional attack inputs understandable, and do debug hit/hurtbox outlines match visible attacks?
- When both players attack the dummy, do target reactions remain readable on both windows?

## 16. Phase 8–9 Readiness

READY AFTER REPAIRS

## 17. Reviewer Disagreements

- Architecture review classified trusted client ground-state selection as a P1 authority blocker. Network and correctness reviews classified it P2 for the explicitly trusted localhost/LAN prototype, because the host still owns hit acceptance and dummy damage. All agree it requires REPAIR-C003 before the authority documentation can be considered fully accurate.
- Networking review judged the two-process smoke genuine authority validation; testing review agrees, but stresses that its deliberate repositioning means it does not validate natural collision placement or player feel.
- Correctness and testing reviews agree aerial gravity is a P1 functional gap. They also agree Void's Upperclaw impulse itself is real runtime behaviour; the defect is specifically the unused gravity field.
