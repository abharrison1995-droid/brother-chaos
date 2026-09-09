# BROTHER CHAOS Documentation

## Completion planning

The [Level 1 town plan](design/LEVEL_1_TOWN_PLAN.md) describes the implemented first playable town-to-RSPCA route. See the [implementation handoff](handoffs/LEVEL_1_TOWN_HANDOFF.md) for launch instructions and verification.

See the [completion roadmap](design/COMPLETION_PLAN.md) for the September 2026 repository assessment, prioritized mechanical and visual milestones, owner/implementation responsibilities, and acceptance criteria. It is a proposal, not a change to locked design decisions.

This directory integrates the supplied pre-planning pack without changing its design substance. It is documentation only; it does not authorize gameplay work beyond a separately assigned implementation phase.

## Reading order

1. [Project canon](design/PROJECT_CANON.md) — authoritative game identity and broad product direction.
2. [Locked decisions](design/LOCKED_DECISIONS.md) — constraints that require explicit approval to change.
3. [Prototype 0 scope](design/PROTOTYPE_0_SCOPE.md) — prototype goals, sequence, and deferrals.
4. [Architecture principles](architecture/ARCHITECTURE_PRINCIPLES.md) — authoritative engineering guidance within the canon and locked decisions.
5. [Phase 1–4 implementation brief](briefs/PHASE_01_04_IMPLEMENTATION_BRIEF.md) — the next implementation scope; do not start a later phase from this document.
6. [Post-Phase 1–4 review brief](briefs/POST_PHASE_01_04_REVIEW_BRIEF.md) — use only after Phases 1–4 are complete.
7. [Decision register](design/DECISION_REGISTER.md) — accepted decisions and explicitly non-final experiments.
8. [Open questions](design/OPEN_QUESTIONS.md) — unresolved questions; do not settle them silently in code.
9. [Agent handoff template](templates/AGENT_HANDOFF_TEMPLATE.md) — required closeout format for implementation or repair work.

## Document status

| Category | Documents | Handling |
|---|---|---|
| Authoritative canon | [Project canon](design/PROJECT_CANON.md), [Architecture principles](architecture/ARCHITECTURE_PRINCIPLES.md) | Follow unless a locked decision or explicit approval says otherwise. |
| Locked decisions | [Locked decisions](design/LOCKED_DECISIONS.md), accepted entries in the [Decision register](design/DECISION_REGISTER.md) | Do not change silently. |
| Implementation brief | [Phase 1–4 implementation brief](briefs/PHASE_01_04_IMPLEMENTATION_BRIEF.md) | Explicitly limited to Phases 1–4. |
| Review brief | [Post-Phase 1–4 review brief](briefs/POST_PHASE_01_04_REVIEW_BRIEF.md) | Use after Phases 1–4 only. |
| Experiments / open questions | experiments and undecided entries in the [Decision register](design/DECISION_REGISTER.md); [Open questions](design/OPEN_QUESTIONS.md) | Not requirements. Propose and record changes before treating them as established design. |
| Template | [Agent handoff template](templates/AGENT_HANDOFF_TEMPLATE.md) | Reuse at the end of implementation or repair passes. |

In particular, stamina, Qi, momentum, posture, poise, parry/deflect, wall jumping, bleedout timing, and post-revive invulnerability are not requirements unless their status is explicitly locked in the linked documents.

## Source preservation and filename mapping

The unmodified supplied material, including the organiser prompt and manifest, is retained in [reference/preplanning-pack](reference/preplanning-pack/). The working copies are mapped below.

| Original filename | Repository location |
|---|---|
| `00_PROJECT_CANON.md` | [design/PROJECT_CANON.md](design/PROJECT_CANON.md) |
| `01_LOCKED_DECISIONS.md` | [design/LOCKED_DECISIONS.md](design/LOCKED_DECISIONS.md) |
| `02_PROTOTYPE_0_SCOPE.md` | [design/PROTOTYPE_0_SCOPE.md](design/PROTOTYPE_0_SCOPE.md) |
| `03_ARCHITECTURE_PRINCIPLES.md` | [architecture/ARCHITECTURE_PRINCIPLES.md](architecture/ARCHITECTURE_PRINCIPLES.md) |
| `04_PHASE_01_04_IMPLEMENTATION_BRIEF.md` | [briefs/PHASE_01_04_IMPLEMENTATION_BRIEF.md](briefs/PHASE_01_04_IMPLEMENTATION_BRIEF.md) |
| `05_POST_PHASE_01_04_REVIEW_BRIEF.md` | [briefs/POST_PHASE_01_04_REVIEW_BRIEF.md](briefs/POST_PHASE_01_04_REVIEW_BRIEF.md) |
| `06_DECISION_REGISTER.md` | [design/DECISION_REGISTER.md](design/DECISION_REGISTER.md) |
| `07_OPEN_QUESTIONS.md` | [design/OPEN_QUESTIONS.md](design/OPEN_QUESTIONS.md) |
| `08_AGENT_HANDOFF_TEMPLATE.md` | [templates/AGENT_HANDOFF_TEMPLATE.md](templates/AGENT_HANDOFF_TEMPLATE.md) |

The original pack `README.md`, `AGENT_ORGANISER_PROMPT.md`, and `MANIFEST.json` are preserved only in the source-reference directory because this README serves as the repository index.
