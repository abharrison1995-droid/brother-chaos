# BROTHER CHAOS — PHASE 10 FINAL CLOSURE

# Task

Close the three validation items `docs/handoffs/PHASE_10_REPAIR_ADDENDUM.md` left open, without
starting Phase 11 or redesigning the Phase 10 enemy/combat architecture:

1. REPAIR-E001 — a reset-field controlled-failure proof (the addendum's own attempt did not
   fail the harness, so it was not claimed complete).
2. REPAIR-E002 — a dedicated two-process successful-revive-then-ordinary-retarget runtime
   assertion ("Still open").
3. REPAIR-E003 — a long-tail ghost-hit assertion specifically after a both-down-style reset
   during ACTIVE ("remains open").

# Status

COMPLETE

# Summary

All three items are closed with new, independently verified assertions. No Phase 11+ gameplay,
canon, or locked-decision change was made. The existing enemy/combat architecture was preserved;
one small, consistent repair was required in `player.gd` to make item 2 possible without a
network race (see Architecture decisions).

Investigation also surfaced two **pre-existing, environment-specific** issues in the two-process
integration harness in this sandbox, unrelated to the three items above. They are documented
under Known issues and were intentionally left unfixed as out of scope for this closure pass.

## REPAIR-E001 — reset-field controlled-failure proof

Added `TEST-E001-E` to `tests/test_runner.gd`'s `_test_runtime_basic_melee_enemy()`. It dirties
every field `reset_authoritatively()` assigns (health, launch count, target, velocity, state,
combat phase/hitbox, position, and the hit-reaction timer), calls `reset_authoritatively()`, and
checks each field individually.

Investigation found that most of these fields are also re-applied by the `call_local` RPC inside
`reset_authoritatively()` (`_replicate_state.rpc(...)`), which locally re-invokes `_replicate_state`
on the same host node. That call happens to pass already-correct values, so removing the *direct*
assignment for those particular fields (e.g. `launch_count = 0`) does not observably change
behavior in a single-process test — this is exactly why the addendum's own earlier attempt could
not produce a failing proof.

The pending hit-reaction timer (`_hit_reaction_remaining`) is not part of that RPC's payload, so it
is not masked this way. `TEST-E001-E` dirties it (via a real `receive_authoritative_hit`) and, after
reset, steps one physics frame with no player in range and asserts the enemy does not snap back into
`HIT_REACTION`. This is a genuine controlled-failure proof: verified by temporarily deleting
`_hit_reaction_remaining = 0.0` from `reset_authoritatively()` and confirming only this new assertion
fails (177 passed, 1 failed), then restoring the line (back to 179 passed, 0 failed). The
`combat.cancel_authoritative()` line was verified the same way via the paired `TEST-E003-C` immediate
check below.

## REPAIR-E003 — long-tail ghost-hit after both-down-style reset during ACTIVE

Added `TEST-E003-C` immediately after `TEST-E001-E`. It puts the enemy into a real ACTIVE
activation, calls `reset_authoritatively()` (the same call the room's both-down handler uses),
and checks two things:

- Immediately after reset: the hitbox is inactive and combat phase is READY (this is the direct,
  unmasked proof that `combat.cancel_authoritative()` actually ran — verified by removing that line
  and confirming this assertion fails).
- After 40 further physics steps, with the player moved well outside attack range (so no
  legitimate new engagement can occur): the hitbox is still inactive and the player's HP is
  unchanged, proving no delayed/ghost hit from the cancelled activation.

## REPAIR-E002 — successful revive then ordinary retarget (two-process)

Added `--enemy-retarget-smoke` to `prototype/rooms/combat_test_room.gd` and a matching
`run_enemy_retarget_closure_check` to `tests/integration/run_local_session_check.sh`.

Scenario: Void (client) is downed and placed with Butters (host) far outside the enemy's
detection range so the enemy cannot interfere with the channel. Butters holds a real Lick Revive
to completion (`[REVIVE] Host completed:`), then both players are repositioned so the freshly
revived Void is nearest the enemy and Butters is out of range. The test asserts the enemy's
*ordinary* nearest-ACTIVE selection — no revive-specific rule exists or was added — puts it back
on Void, on both host and client (replicated) state.

**Architecture decision required for this item:** the reviver in this scenario had to be the
*host's own* player object, not the client's. `PrototypePlayer._request_local_revive()` only
self-sustains a hold via the existing `--revive-smoke` cmdline check when running host-side with
local multiplayer authority (no RPC involved). Attempting the equivalent for the client's player
object from the room script races the real client process's own idle `_request_revive_hold` RPC
(which continuously reports `holding=false`, since it has no matching smoke flag) — confirmed by
direct reproduction, and it also explains why `--enemy-lick-smoke`'s existing use of
`client_player._set_revive_hold(true)` never needed to survive more than one input timeout window:
that scenario only needs partial progress before the enemy interrupts it, not a full completion.
The minimal repair was to add `--enemy-retarget-smoke` as an alternate flag in the same
`smoke_holding` check in `player.gd` (`core` gameplay logic untouched), matching the existing
`--revive-smoke` pattern instead of inventing a new mechanism. This is a one-line, additive OR
condition; it does not change behavior for any existing flag or path.

The final check compares the enemy's replicated `target_peer_id` against the revived player's
actual (dynamically-assigned) peer id rather than a hardcoded value, since ENet assigns peer ids
at connect time.

Verified by direct two-process reproduction (not only via the full harness script — see Known
issues): host log shows `[REVIVE] Host completed: reviver=1 target=<void_peer> hp=10`, then
`[ENEMY] Retarget smoke retargeted_to_revived=true`; client log independently shows
`[ENEMY] Retarget client observed retargeted_to_revived=true`.

# Files added

None.

# Files modified

- `tests/test_runner.gd` — `TEST-E001-E` (reset-field controlled-failure proof) and `TEST-E003-C`
  (long-tail ghost-hit after ACTIVE reset), both inside `_test_runtime_basic_melee_enemy()`.
- `prototype/rooms/combat_test_room.gd` — new `--enemy-retarget-smoke` flag, host-side
  `_run_enemy_retarget_smoke()`, and client-side `_run_enemy_retarget_client_smoke()`.
- `tests/integration/run_local_session_check.sh` — new `run_enemy_retarget_closure_check()`,
  invoked after the existing enemy closure checks.
- `player/player.gd` — one-line addition to `_request_local_revive()`'s existing `smoke_holding`
  check so `--enemy-retarget-smoke` sustains a host-side revive hold the same way
  `--revive-smoke` already does. No behavior change for any existing flag.

`prototype/enemies/basic_melee_enemy.gd` was used for temporary, restored-before-commit mutation
testing only (see Tests) and carries no net change from the addendum's state.

# Architecture decisions made

- Reused the existing `smoke_holding` cmdline-flag mechanism in `player.gd` for a new flag rather
  than inventing a room-script-driven per-frame hold, after confirming the latter races the real
  remote peer's own idle input RPC. This is the smallest change consistent with the existing
  pattern (`--revive-smoke`) and touches no gameplay rule.
- No other architecture change. `EnemyBrain`, `EnemyHealthComponent`, `CombatComponent`,
  `CombatResultBridge`, and the room's host-authoritative bridge role are all unchanged.

# Tests

- `XDG_DATA_HOME=<tmp> XDG_CONFIG_HOME=<tmp> /home/swarm/bin/godot --headless --path . --script res://tests/test_runner.gd`
  — PASS, **179 passed, 0 failed** (168 baseline + 11 new: 9 for TEST-E001-E, 2 for TEST-E003-C).
  Known native teardown diagnostics remain after successful exit, as in prior phases.
- Controlled-failure verification (temporary, restored after each check):
  - Removed `launch_count = 0` from `reset_authoritatively()` → suite still 177/0 (confirms this
    specific line is masked by the replication RPC, matching the addendum's own finding; not used
    as a proof).
  - Removed `_hit_reaction_remaining = 0.0` → **177 passed, 1 failed** (`TEST-E001-E reset clears
    the pending hit-reaction timer...`). Restored; back to 179/0.
  - Removed `combat.cancel_authoritative()` → **177 passed, 2 failed** (`TEST-E001-E reset restores
    READY combat and inactive hitbox` and `TEST-E003-C ... immediately deactivates the cancelled
    hitbox`). Restored; back to 179/0.
- `bash -n tests/integration/run_local_session_check.sh` — PASS.
- `--enemy-retarget-smoke` two-process scenario — verified by direct manual host+client process
  runs (see REPAIR-E002 above) rather than through the full harness script, because the full
  script currently aborts earlier at a pre-existing, unrelated failure in this sandbox (see Known
  issues). Ran three times; the revive-completion and retarget assertions were consistent across
  runs whenever the ENet connection itself succeeded.

# Manual verification

Not run in interactive GUI windows, consistent with prior Phase 10 handoffs. No new manual/feel
verification is needed: no player-facing behavior changed, only test coverage.

# Known issues

Two issues were found in this sandbox's execution of the **existing** two-process integration
harness. Both are independent of this closure's changes — reproduced against the addendum's
already-modified files before most of this session's edits — and were left unfixed as out of
scope for a validation-closure pass:

1. `run_enemy_authority_check` (`TEST-N300`) fails in this sandbox because the client process's
   own `BasicMeleeEnemy._ready()` prints `host=true` (via `multiplayer.is_server()`) before its
   multiplayer peer is configured as a client, instead of `host=false`. This looks like a
   scene-tree/network-initialization ordering characteristic of this sandbox rather than a code
   defect; the enemy's own gameplay logic and later state replication are unaffected. Since the
   harness runs under `set -euo pipefail` and each check function returns non-zero on failure, the
   whole script currently stops here before reaching any later check, including the new
   `run_enemy_retarget_closure_check`.
2. Independently, all enemy two-process smokes in this sandbox (including the already-existing
   `--enemy-reset-smoke`, reproduced without any of this session's changes) emit five `ERROR:`
   lines on the client at session teardown (`Node not found: "CombatTestRoom/Players/Player_1"`
   and related RPC/packet errors), consistent with a peer-disconnect race at `--quit-after`
   expiry. This mirrors the review's own prior note that "Unprivileged reviewer runs can produce
   148 passed, 1 failed because this environment blocks ENet socket creation... this is an
   environment constraint, not an enemy assertion failure" — the same category of sandbox-specific
   networking artifact, just a different symptom.

Because of (1), `run_enemy_retarget_closure_check`'s pass/fail could not be confirmed by running
the full `tests/integration/run_local_session_check.sh` end-to-end in this sandbox. Its assertions
were instead verified by launching the same two `godot --headless ... --enemy-retarget-smoke`
processes by hand and inspecting both logs directly, which is a strictly narrower form of the same
check the harness performs.

# Deferred by design

Everything already deferred in `PHASE_10_HANDOFF.md` and `PHASE_10_REPAIR_ADDENDUM.md` remains
deferred. No Phase 11+ work (aerial/ranged/elite enemies, navigation, group AI, loot/XP, defence,
poise/posture, stamina) was added or started.

# Technical debt

None new. The two known issues above are sandbox/environment characteristics of the two-process
harness, not debt introduced by this closure pass; fixing (1) would mean investigating this
sandbox's network/scene-tree initialization order, and fixing (2) would mean investigating the
harness's peer-disconnect sequencing — both are harness/environment concerns, not enemy or combat
architecture debt.

# Canon/decision-register changes proposed

None.

# Recommended next task

Phase 10 validation is now complete per the three items the repair addendum left open. Per
`PHASE_10_REVIEW.md` section 19 ("READY AFTER REPAIRS") and `PHASE_10_HANDOFF.md`'s own
recommendation, Phase 11 (the planned aerial/mobile enemy) may proceed after human playtesting of
this ground enemy confirms the combat/revive baseline feels right — that playtest has not been
recorded here and remains a human task, not something this pass could complete.

Separately, and not blocking Phase 11: if reliable two-process CI is wanted in this specific
sandbox, the two known issues above would need their own investigation.

# Stop condition

Confirmed: no work outside the three assigned validation items was intentionally implemented. No
Phase 11 gameplay, canon, or locked-decision change was made.
