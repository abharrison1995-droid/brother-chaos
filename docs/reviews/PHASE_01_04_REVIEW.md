# BROTHER CHAOS — PHASE 1–4 REVIEW

## 1. Verdict

### APPROVE AFTER REPAIRS

The Phase 1–4 foundation is structurally suitable for Phase 5. The required repairs are limited to test-harness failure diagnostics and one regression assertion; they do not require a rewrite of movement, networking, authority, or presentation ownership.

## 2. Test Evidence

Commands actually run during this review:

- `bash -n tests/integration/run_local_session_check.sh`
  - PASS.

- `godot --headless --path . --script res://tests/test_runner.gd`
  - Environment-blocked: 26 passed, 1 failed.
  - `TEST-010 host ENet initializes` could not bind a localhost socket (`_sock == -1`). This sandbox limitation also prevented the unprivileged integration run.

- `XDG_DATA_HOME=/tmp/brother-chaos-review-data XDG_CONFIG_HOME=/tmp/brother-chaos-review-config godot --headless --path . --script res://tests/test_runner.gd`
  - PASS: 27 passed, 0 failed, when run with localhost socket permission.

- `XDG_DATA_HOME=/tmp/brother-chaos-review-data XDG_CONFIG_HOME=/tmp/brother-chaos-review-config GODOT_BIN=godot tests/integration/run_local_session_check.sh`
  - PASS: actual two-process localhost host/client workflow.
  - Verified deterministic registration, one-remote-client capacity, two spawned players on both peers, client-disconnect cleanup, host-loss cleanup, and no logged Godot errors.

No interactive GUI/manual feel playtest was run in this review environment.

Git status/diff could not be inspected: the supplied `.git` directory is empty and is not a Git worktree.

## 3. Architecture Findings

### Strong

- Typed GDScript is consistently used for the phase systems.
- `LocalNetworkSession` owns local ENet lifecycle and identity registration; `MovementTestRoom` owns world spawning; `PrototypePlayer` owns collision integration, local authority gating, placeholder presentation, camera, and transform replication.
- `PlayerMovementController` is shared by both characters. `CharacterMovementProfile` resources hold ordinary movement tuning; there is no character-specific movement-stat branch.
- Gameplay input goes through `MovementCommand` and InputMap actions. Remote player nodes do not poll the local InputMap.
- The project remains small, with no global event bus, giant game manager, combat placeholder architecture, or Phase 5+ system.
- Placeholder rectangles/labels are separate enough for later presentation replacement, and local cameras are authority-gated.

### Concerns

- `PrototypePlayer` spans movement invocation, replication, and placeholder presentation. It is appropriately small now, but Phase 5 should add combat as a separate component rather than extending it into a catch-all.
- `_profile_for()` defaults unknown character IDs to Void. Authority prevents this from being exploitable in the two-player prototype, but an unknown identity would fail silently.

### Blockers

None.

## 4. Networking Findings

### Strong

- ENet host creation uses `MAX_REMOTE_CLIENTS = MAX_PLAYERS - 1`, enforcing host plus one client.
- Host assignment is Butters; the one client assignment is Void. Client peer IDs are not treated as fixed player slots.
- Player authority is assigned to the owning peer. Only authority reads local input; remote nodes interpolate state received through unreliable, authority-restricted RPCs with sender validation.
- The host owns spawning/despawning. Clients mirror pre-existing registrations and safely clear both individual disconnects and server-loss state.
- The two-process harness passed in a socket-permitted environment.

### Concerns

- Transform replication is intentionally simple localhost/LAN replication: no reconciliation, rollback, or anti-cheat validation. That is appropriate for the assigned phase.
- The spawn path trusts the host-provided character ID. Future character selection needs server-side roster validation, but the temporary fixed two-character assignment is safe in the present topology.

### Blockers

None.

## 5. Movement Findings

### Correctness

- Walk, sprint, jump, one double jump, ground dash, air dash, jump→dash, and double-jump→dash are implemented through one delta-based controller.
- Landing resets jump count and air-dash availability. Dash duration is finite and exits `DASHING`.
- Butters and Void use the same algorithm with separate typed resources. Current profile data makes Butters slower/heavier in air and Void quicker with stronger air control.
- No attacks, aerial attacks, slam, Upperclaw, combat impulses, or dash invulnerability were found.

### Feel observations

- No human interactive feel test was performed. The resource values communicate the intended relative identities, but responsiveness, collision feel, and subjective agility remain human-playtest work.

### Concerns

- Sprint target speed currently applies while airborne. The brief does not require sprint to be ground-only, so this is a tuning policy question, not a defect.
- A player may air dash while airborne before having performed a jump. The brief allows one air dash before landing and does not require a prior jump; preserve this unless a deliberate tuning decision changes it.
- Collision during a dash was exercised by the runtime room/harness only indirectly, not with a dedicated collision assertion.

### Blockers

None.

## 6. Testing & Tooling Findings

- The native dependency-free runner executes named Phase 1–4 checks. The socket-permitted run passed 27/27.
- The integration harness is strong for this prototype: OS-assigned ports, bounded readiness polling, process-session cleanup, retained failure logs, explicit capacity probing, client-disconnect, and host-loss coverage.
- The documented manual commands are clear and do not require editor setup.
- The architecture note and handoff accurately describe the socket-permission limitation and the current local-network scope.
- Final harness `grep`/`test` assertions currently execute directly under `set -e`. If one fails, cleanup retains the log directory but does not call `fail_with_logs()` to print diagnostic tails.

## 7. Canon / Scope Violations

None found.

The repository contains no combat, attacks, health, hitboxes/hurtboxes, enemies, bosses, revive, stamina, Qi, momentum, posture, poise, parry, deflect, wall jump, mobile controls, matchmaking, relay/NAT, rollback, or other Phase 5+ gameplay systems.

## 8. Required Repairs

### REPAIR-001

- Problem: Final integration-harness assertions can exit through `set -e` without `fail_with_logs()`, reducing failure diagnosis.
- Severity: P2.
- Files involved: `tests/integration/run_local_session_check.sh`.
- Expected repair: Wrap final log/count assertions in an explicit assertion helper or `if ! ...; then fail_with_logs ...; return 1; fi` path.
- Acceptance test: Intentionally fail one final assertion in a controlled local run; the harness must print relevant log tails, retain the log directory, terminate all process groups, and exit non-zero.

### REPAIR-002

- Problem: The third-jump test infers rejection from gravity-adjusted velocity rather than directly preserving pre-input state.
- Severity: P2.
- Files involved: `tests/test_runner.gd`.
- Expected repair: Capture jump count and vertical velocity immediately before the rejected third-jump input, then assert count remains `2` and velocity was not reset to `double_jump_velocity`.
- Acceptance test: The amended test passes with the current controller and fails if a third jump resets count or vertical velocity.

## 9. Recommended Improvements

- Explicitly document whether sprint modifies airborne target speed; do not silently convert it into a requirement.
- Add a dedicated dash-versus-wall regression fixture when physics-test fixtures are introduced.
- Declare the shell PID handoff variable explicitly or return it through a deliberate helper interface for readability.
- Make `_profile_for()` log/reject unknown character IDs when future character selection introduces non-fixed IDs.
- Replace or supplement the native runner with the approved framework if GdUnit4 is later installed; do not block Phase 5 on that migration.

## 10. Decisions That Should Be Preserved

- Shared typed movement controller with Butters/Void differences in `.tres` profiles.
- InputMap intent abstraction and local-authority-only input polling.
- Host-owned session/world spawning with per-player authority for responsive prototype movement.
- Separate local cameras per instance.
- Small, phase-scoped session, room, player, movement, and presentation responsibilities.
- Localhost/LAN scope only; no premature rollback, Internet relay, matchmaking, NAT traversal, or host migration.

## 11. Phase 5 Readiness

READY AFTER REPAIRS
