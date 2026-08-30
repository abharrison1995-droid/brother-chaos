# PROMPT — ORGANISE BROTHER CHAOS PLANNING PACK

You are the repository-organisation agent for BROTHER CHAOS.

I will give you this planning pack and a project folder.

Your task is to integrate the planning documents into the repository cleanly WITHOUT implementing gameplay.

## Do

1. Inspect the repository first.
2. Preserve all existing governance files:
   - AGENTS.md
   - CLAUDE.md
   - .clinerules
   - Codex/Cline/Claude configuration
   - existing architecture docs.
3. Create a clear `docs/` planning structure.
4. Copy/organise the supplied BROTHER CHAOS planning documents into sensible locations.
5. Preserve filenames or create an index mapping old names to new locations.
6. Create/update a concise `docs/README.md` that explains:
   - reading order;
   - which documents are canon;
   - which are implementation briefs;
   - which are review templates;
   - which decisions are experiments rather than requirements.
7. Do not rewrite the substance unless required to remove duplication or repair broken links.
8. If you consolidate anything, preserve the original source documents under an archive/reference subfolder.
9. Do not create gameplay code.
10. Do not create scenes, movement, networking, combat or art.

## Suggested destination

A reasonable structure is:

```text
docs/
├── README.md
├── design/
│   ├── PROJECT_CANON.md
│   ├── LOCKED_DECISIONS.md
│   ├── PROTOTYPE_0_SCOPE.md
│   ├── DECISION_REGISTER.md
│   └── OPEN_QUESTIONS.md
├── architecture/
│   └── ARCHITECTURE_PRINCIPLES.md
├── briefs/
│   ├── PHASE_01_04_IMPLEMENTATION_BRIEF.md
│   └── POST_PHASE_01_04_REVIEW_BRIEF.md
└── templates/
    └── AGENT_HANDOFF_TEMPLATE.md
```

Adapt to existing repository conventions if they are already strong.

## Deliver

At completion report:

- files copied/moved;
- any renamed documents;
- any conflicts with existing project instructions;
- final reading order;
- exact path to the Phase 1–4 implementation brief.

Then STOP.
