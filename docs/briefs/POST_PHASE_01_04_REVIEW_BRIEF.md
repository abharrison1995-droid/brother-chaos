# BROTHER CHAOS — POST PHASE 1–4 REVIEW BRIEF

Use this only after the implementation agent completes Phases 1–4.

Run up to four reviewers independently.

## Reviewer model budget

Use budget-oriented review models for this review harness, such as Luna or Haiku where available. Escalate to a higher-capability model only when a reviewer identifies a concrete blocker that needs deeper follow-up.

Do not ask reviewers to rewrite code unless specifically assigned a repair pass.

## Reviewer 1 — Architecture

Inspect:

- file responsibilities;
- component boundaries;
- typed GDScript quality;
- global-state usage;
- movement data separation;
- hard-coded character branches;
- future maintainability.

Report:

- PASS;
- CONCERNS;
- BLOCKERS;
- recommended repairs.

## Reviewer 2 — Networking/authority

Inspect:

- peer lifecycle;
- authority ownership;
- spawn registration;
- local input ownership;
- remote replication;
- disconnect cleanup;
- duplicate nodes;
- assumptions that will make later combat networking unsafe.

Specifically look for:

- both players consuming the same local input;
- clients deciding world truth;
- authority tied accidentally to scene-tree naming;
- per-frame reliable RPC spam;
- networking buried inside movement code.

## Reviewer 3 — Movement correctness

Inspect:

- sprint vs dash separation;
- jump;
- double jump;
- landing reset;
- air dash;
- collision handling;
- dash exit;
- state transitions;
- profile tuning;
- obvious causes of frame-rate-dependent behaviour.

Do not judge final feel from code alone.

## Reviewer 4 — Tests and agent maintainability

Inspect:

- whether tests actually run;
- whether tests are meaningful;
- headless workflow;
- two-instance harness;
- documentation;
- handoff accuracy;
- misleading claims;
- hidden failures;
- ease for the next coding agent to understand the repository.

## Cross-review rules

Reviewers must identify:

- violations of project canon;
- accidental combat implementation;
- accidental stamina/parry/poise design;
- character-specific branch creep;
- overengineering;
- dead abstractions;
- unsupported complexity.

## Final synthesis

Produce:

### 1. Status
APPROVE FOR PHASE 5 / APPROVE WITH REPAIRS / BLOCK

### 2. Critical blockers

### 3. High-priority repairs

### 4. Medium/low improvements

### 5. Tests requiring rerun

### 6. Architecture decisions that should be preserved

### 7. Recommendations for Phase 5

Do not authorize Phase 5 automatically if a networking or movement blocker remains.
