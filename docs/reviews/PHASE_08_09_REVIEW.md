# BROTHER CHAOS — PHASE 8–9 REVIEW

## 1. Verdict

### APPROVE AFTER REPAIRS

The health and Lick Revive foundations preserve host authority and stay within Phase 8–9 scope. Repair reset-state correctness and prove the critical reset/disconnect paths before Phase 10 introduces recurring hostile hits.

## 2. Test Evidence

Commands run with localhost socket permission:

```bash
XDG_DATA_HOME=/tmp/brother-chaos-p89-review-data XDG_CONFIG_HOME=/tmp/brother-chaos-p89-review-config /home/swarm/bin/godot --headless --path . --script res://tests/test_runner.gd
bash -n tests/integration/run_local_session_check.sh
XDG_DATA_HOME=/tmp/brother-chaos-p89-review-data XDG_CONFIG_HOME=/tmp/brother-chaos-p89-review-config GODOT_BIN=/home/swarm/bin/godot tests/integration/run_local_session_check.sh
```

Native result: **120 passed, 0 failed**. The actual two-process harness exited successfully, covering existing session/combat checks, authoritative damage/downed replication, normal revive completion, and invalid revive rejection.

## 3. Health Architecture

### Strong

- `HealthComponent` solely owns current/max HP and `ACTIVE`/`DOWNED`; data resources create Butters/Void HP asymmetry.
- Player composes health with combat cancellation, movement restriction, replication, and presentation without leaking HP into the shared movement/combat controllers.
- Same-team and self filtering remains intact while player hurtboxes can accept a hostile-team source.

### Concerns

- The deterministic damage fixture is host-only and useful, but does not physically scan player hurtboxes; Phase 10 must use the existing hitbox/hurtbox route rather than bypass it.

### Blockers

None beyond reset-state repairs below.

## 4. Damage Authority

### Strong

- Host-only fixture and `receive_authoritative_damage()` guard all HP/knockback mutation.
- Survival replication rejects non-host RPC senders. Clients have no damage, HP, downed, or knockback-result RPC.

### Concerns

- The public damage method trusts its host-side caller's result values. This is safe for the V0 fixture; future enemies must continue validation at the host result boundary.

### Blockers

None.

## 5. Downed State

### Strong

- HP clamps at zero; repeated damage while downed is ignored.
- Downed input path blocks combat/revive and ordinary movement actions while allowing data-driven horizontal crawl. No bleedout exists.
- Damage cancels authoritative combat and deactivates the hitbox source.

### Concerns

- Presentation tints the existing animation but does not explicitly play the authored `downed` sequence. This is non-blocking placeholder readability debt.

### Blockers

None.

## 6. Crawl

### Strong

- Crawl is data-driven and collision-aware through the player body.

### Concerns

- Automated checks prove eligibility/data but do not drive a physical crawl fixture against collision.

### Blockers

None.

## 7. Both-Down Reset

### Strong

- Host-only room detection avoids duplicate reset while pending and restores HP, combat, revive, position, velocity, and dummy state.

### Concerns

- Reset/replication do not update `_remote_position`; the remote interpolation path can pull a reset player toward their old transform (`player/player.gd:204-206, 319-329, 424-433`).
- Reset does not clear revive-input bookkeeping or reset controller jump/dash/air state.
- TEST-218 only asserts that two test players are downed; it does not execute or verify a complete reset.

### Blockers

REPAIR-HR001 and REPAIR-HR002.

## 8. Lick Revive

### Strong

- `ReviveComponent` owns pairing, progress, cancellation and tunable range/duration.
- Validity requires an active non-self reviver, downed teammate, and host-known distance. Completion uses `max(1, ceil(max_hp * 0.10))`; Butters evaluates to 14 and Void to 10.
- Deliberately absent bleedout, retained progress, ordinary-damage interruption, and post-revive invulnerability were not treated as defects.

### Concerns

- Revive completion clears only the knockback lock, not velocity or the movement-controller state. A downed player can retain an old dash/air state and resume it after becoming active (`player/player.gd:361-363`).

### Blockers

REPAIR-HR001.

## 9. Revive Network Authority

### Strong

- Client sends held intent only; host advances time and completes revival. Sender identity is checked and no client-complete RPC exists.
- Disconnect cleanup cancels remaining components targeting the removed peer. Host-loss cleanup remains safe.

### Concerns

- Revive state is replicated unreliably; a dropped terminal reset can leave a stale debug display, though not authoritative gameplay.
- The forged harness attempt is invalid/out-of-range, but does not establish an out-of-range **downed** teammate case in a real process.

### Blockers

No authority blocker. Disconnect-while-channeling requires coverage in REPAIR-HR002.

## 10. Race / Edge Cases

### Scenario A — reviver becomes lethally downed

Both-down reset should clear the channel, but the full sequence is not exercised. Require fixture coverage.

### Scenario B — simultaneous lethal hits

The pending guard suggests one reset, but no complete test establishes full state convergence.

### Scenario C — completion and invalidation same update

Host validates before advance; no concurrency primitive was found. A deterministic regression test should pin the intended valid-or-cancel outcome.

### Scenario D — downed during ACTIVE attack

Combat cancellation/deactivation is correct and replicated; no ghost-hit path was found.

### Scenario E — revived player old motion resumes

Not safe: completion does not reset `velocity` or controller action state. This is REPAIR-HR001.

## 11. Testing / Cleanup Diagnostics

Native tests pass but emit 3 CanvasItem RIDs, 15 ObjectDB instances, 4 resources, and 3 Area2D RIDs at shutdown. They are post-success teardown diagnostics, not proof of gameplay leakage; however the count has increased from earlier runs and should not be allowed to mask future failures. Non-blocking cleanup recommendation.

## 12. Canon / Scope Violations

None found. No bleedout, revive i-frames, enemy AI, defence, poise, stamina, boss, or Phase 10+ logic was added.

## 13. Required Repairs

### REPAIR-HR001

- Severity: P1.
- Problem: reset/revive leave stale transform targets, velocity, revive-input state, and movement-controller action state.
- Evidence: `player/player.gd:319-329`, `361-363`, and remote interpolation at `204-206`.
- Files: `player/player.gd`, `player/movement/player_movement_controller.gd`, `tests/test_runner.gd`.
- Minimal fix: add a narrow movement-state reset; clear velocity/knockback/revive input; synchronize remote interpolation target whenever host sets an authoritative reset/revive position.
- Acceptance: down during dash/air/combat → revive/reset; assert active/full-or-10%-HP state, zeroed obsolete motion, READY/inactive combat, and no resumed dash/air/slam.

### REPAIR-HR002

- Severity: P1.
- Problem: both-down reset and disconnect-during-channel behavior lack an end-to-end state-transition test.
- Evidence: TEST-218 only checks two `is_downed()` values; integration harness has no active-channel disconnect scenario.
- Files: `tests/test_runner.gd`, `tests/integration/run_local_session_check.sh`, narrowly scoped room smoke support if needed.
- Minimal fix: exercise actual reset and both target/reviver disconnect while channeling; assert no stale completion, restored/reset state, no duplicate spawns, and clean session behavior.
- Acceptance: cover Scenarios A/B and both disconnect directions in native/integration fixtures.

## 14. Non-blocking Recommendations

- Send terminal revive state reliably or add periodic authoritative snapshots for debug convergence.
- Add an explicit downed animation selection and physical crawl fixture.
- Reduce native teardown diagnostics.

## 15. Architecture Decisions to Preserve

Dedicated health/revive components; host-owned results; client held-intent only; data-driven survival tuning; shared movement/combat controllers; same-team friendly-fire filter; no bleedout/i-frames.

## 16. Human Playtest Questions

Assess crawl readability/usefulness, revive duration/range, cancellation frustration, no-bleedout tension, ordinary-damage interruption, 10%-HP risk, and separate-camera teammate discovery.

## 17. Phase 10 Readiness

READY AFTER REPAIRS

## 18. Reviewer Disagreements

- Network review classifies unreliable terminal revive presentation and host-side fixture trust as P3/non-blocking because gameplay truth remains host-authoritative. Architecture/correctness review treats stale reset/revive movement as P1 because Phase 10 repeated hits could expose it.
- Reviewers agree the existing integration proves normal authority flow but not active-channel disconnect or complete both-down reset behavior.
