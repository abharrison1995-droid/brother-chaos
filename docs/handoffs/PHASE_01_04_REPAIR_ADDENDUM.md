# Phase 1–4 Targeted Repair Addendum

## Status

COMPLETE

## Scope

Only REPAIR-001 and REPAIR-002 from `docs/reviews/PHASE_01_04_REVIEW.md` were implemented. No Phase 5 work was started.

## Repairs completed

### REPAIR-001 — Integration harness failure diagnostics

`tests/integration/run_local_session_check.sh` now routes every final log/count assertion through explicit helpers that call `fail_with_logs()` before returning failure. Successful behavior is unchanged.

Controlled proof:

- Temporarily changed the final host peer-count expectation from `1` to `99`.
- The harness exited non-zero, printed host and client log tails, retained and reported `/tmp/tmp.0zz0Ez3wpj`, and cleanup left no Godot processes running.
- Restored the real expectation immediately.

### REPAIR-002 — Third-jump regression test

`tests/test_runner.gd` now captures jump count and vertical velocity immediately before the illegal third-jump input. It verifies that jump count stays at `2`, vertical velocity follows ordinary gravity progression, and it is not reset to `double_jump_velocity`.

Controlled proof:

- Temporarily changed the controller guard to allow a third jump attempt.
- `TEST-022 normal jump cannot repeat infinitely` failed (26 passed, 1 failed), proving the test detects the fresh double-jump impulse.
- Restored the production controller guard immediately.

## Files modified

- `tests/integration/run_local_session_check.sh`
- `tests/test_runner.gd`

## Verification

- `bash -n tests/integration/run_local_session_check.sh`
  - PASS.
- `XDG_DATA_HOME=/tmp/brother-chaos-repair-data XDG_CONFIG_HOME=/tmp/brother-chaos-repair-config godot --headless --path . --script res://tests/test_runner.gd`
  - PASS — 27 passed, 0 failed.
- `XDG_DATA_HOME=/tmp/brother-chaos-repair-data XDG_CONFIG_HOME=/tmp/brother-chaos-repair-config GODOT_BIN=godot tests/integration/run_local_session_check.sh`
  - PASS — host/client startup, deterministic Butters/Void assignment, two player spawns, client-disconnect cleanup, host-loss cleanup, and no logged Godot errors.

## Stop condition

All temporary mutations were restored. No movement tuning, architecture, or Phase 5+ gameplay systems were changed.
