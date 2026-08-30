# BROTHER CHAOS — PRE-PLANNING PACK

This folder is the authoritative pre-planning package for the first technical prototype of **BROTHER CHAOS**.

## Current purpose

The project is not yet in full production. The current objective is to build the smallest technically sound two-player greybox slice that can prove:

- networked two-player play;
- responsive movement;
- Butters/Void asymmetry;
- basic combat foundations;
- the Upperclaw / aerial / slam vocabulary;
- downed-state co-op;
- the Lick Revive mechanic;
- a basic enemy/elite/boss encounter;
- mobile viability.

## Reading order

1. `00_PROJECT_CANON.md`
2. `01_LOCKED_DECISIONS.md`
3. `02_PROTOTYPE_0_SCOPE.md`
4. `03_ARCHITECTURE_PRINCIPLES.md`
5. `04_PHASE_01_04_IMPLEMENTATION_BRIEF.md`
6. `05_POST_PHASE_01_04_REVIEW_BRIEF.md`
7. `06_DECISION_REGISTER.md`
8. `07_OPEN_QUESTIONS.md`
9. `08_AGENT_HANDOFF_TEMPLATE.md`

## Important rule

Reference games are inspirations, not feature requirements.

No agent may silently convert a mechanic from Dark Souls, Nine Sols, Blasphemous, Dead Cells, Hollow Knight, Sekiro, or any other title into a BROTHER CHAOS requirement.

All new mechanics must be presented as one of:

- **REFERENCE**
- **DESIGN INFERENCE**
- **RECOMMENDATION**
- **OPTIONAL EXPERIMENT**

## Current implementation boundary

The first implementation task is only **Phases 1–4**:

1. project skeleton and testing;
2. local host/client networking;
3. shared movement controller;
4. data-driven Butters/Void movement asymmetry.

Combat begins only after Phase 1–4 review.
