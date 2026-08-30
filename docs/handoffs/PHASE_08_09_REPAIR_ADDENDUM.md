# BROTHER CHAOS — PHASE 8–9 REPAIR ADDENDUM

## Status

COMPLETE

## Plan Executed

1. Clear stale movement, revive input/channel, velocity, knockback, and remote interpolation state on down/reset/revive.
2. Exercise actual both-down reset and active revive-channel disconnect paths.
3. Re-run native and localhost verification, then a four-perspective repair review.

## REPAIR-HR001

`PlayerMovementController.reset_transient_state()` clears dash/air action state. Damage clears controller transients before applying knockback; encounter reset clears controller, combat, revive input/channel, velocity, knockback, and remote interpolation target. Revive completion also zeroes obsolete target motion and clears transient state.

The reset now replicates terminal revive-channel cancellation, so clients do not retain a channel after both-down reset.

## REPAIR-HR002

The integration harness now runs actual two-process smoke checks for:

- both players downed → one host reset → exactly two restored players → client ACTIVE replication;
- downed target disconnect during active Lick Revive → channel cancellation and no completion;
- host/reviver disconnect during active channel → normal client host-loss cleanup and no completion.

## Verification

Native runner: **122 passed, 0 failed**.

The extended two-process localhost harness passed, including both-down and both active-channel disconnect directions. `bash -n` also passed.

## Final Repair Review

Four perspectives (health architecture, network authority, gameplay/testing, and primary audit) found no remaining REPAIR-HR001/HR002 blocker. The only remaining note is non-authoritative revive-progress presentation uses unreliable replication; HP/life truth and completion remain reliable and host-owned.

## Scope

No Phase 10 or later gameplay was added.
