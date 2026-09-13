# Art animation pilot review status

10 September 2026. User requested one Luna Medium implementer followed by two independent Luna Medium reviewers. Runtime baseline changes outside this follow-on task are excluded.

## First review round

Both reviewers inspected the frozen five-file implementation independently. Their findings were consolidated before requesting repairs.

| ID | Finding | Reported by | Status |
| --- | --- | --- | --- |
| AA-01 | 12 frames at 12 fps cannot hold the 1.36 second attack | A, B | Addressed; see final disposition below |
| AA-02 | Declared ground anchor is never applied; full-frame fitting gives framing-dependent scale | A, B | Addressed; see final disposition below |
| AA-03 | PNG/JSON export and copying a PNG do not integrate the Godot swat clip | B | Addressed; see final disposition below |
| AA-04 | Contact metadata falls outside the active interval; source timing is not validated or mapped | A, B | Addressed; see final disposition below |
| AA-05 | Keying lacks required spill/edge cleanup | A | Addressed; see final disposition below |
| AA-06 | Background concept lacks reproducible prompt/provenance record | B | Addressed; see final disposition below |
| AA-07 | New pipeline has no fixture-based regression checks | B | Addressed; see final disposition below |
| AA-08 | Invalid settings and tool failures surface as tracebacks | A | Addressed; see final disposition below |

Coordinator additionally requested completion of independent plan work: full roster inventory, master-image candidate, and isolated preview infrastructure. No owner-provided Gemini video exists yet. Final visual continuity, actual attack feel and mobile/co-op human validation cannot be claimed from synthetic fixtures.

Baseline check: existing `tests/enemy_animation_check.gd` passed 76 checks. This validates existing assets, not the new processing tool.

## Second review round

Both original Luna Medium reviewers independently rechecked the repair. Capacity and contact interval improved, but the gate remains open. Remaining repairs include portable/loadable SpriteFrames texture paths, crop/anchor semantics, too-short footage rejection, empty-frame rejection, generic clip naming, and meaningful synthetic/Godot tests. Coordinator also identified multi-row atlas Y coordinates and required an isolated preview. A reviewer initially overlooked the two-test file; those two tests exist but do not cover the complete pipeline. Exact generation prompts and consistent handoff paths remain required.

Implementation is undergoing a second repair pass. Final review and owner visual validation are not yet passed.

## Final candidate-pipeline verification

Both Luna Medium reviewers independently passed the operational candidate pipeline after repair. Coordinator also reran all six Python tests (6 passed, 2.618 seconds) and the Godot preview check against a fresh 33-frame, multi-row synthetic fixture (exit 0; duration 1.360 seconds; final region x384/y32, 32x32). Existing enemy-animation baseline passed 76 checks. `git diff --check` is clean.

AA-01 through AA-04 and AA-07 are resolved for the uniform, pre-timed candidate workflow. AA-05 is bounded to chroma key/alpha feathering with real-footage fringe cleanup explicitly pending. AA-06 has prompt/provenance records. AA-08 has input validation; coordinator requested two final preview guards for null frame arrays and missing frame-entry keys after the reviewers passed.

No core/player/data/prototype runtime files changed in this follow-on pass. Synthetic import-test assets were moved out of runtime asset folders. Art samples are candidates, not final approvals. The processor and preview operate on uniformly retimed frames; the preview repeats for inspection while the exported attack is non-looping.

The overall art/combat overhaul is not complete: owner-provided Gemini footage, actual continuity/edge cleanup, game integration and contact/avoidability checks, final damage tuning, mobile/co-op validation and roster replacement remain pending. This pass delivers the candidate production tools and art samples, not a completed gameplay overhaul.

## Resumed final checks

At the owner's request, the same Luna Medium implementer and both Luna Medium reviewers resumed. The implementer completed the inventory identifier audit. Both reviewers passed the final candidate workflow; the null-array and missing-frame-key guards reject malformed sidecars cleanly with exit 2, while a valid 33-frame sidecar passes with exit 0. Reviewer A initially reported a valid-input failure, traced it to its own malformed test fixture, and explicitly retracted the finding. Coordinator independently confirmed the valid multi-row fixture succeeds.

Candidate-stage review is complete. Remaining work requires source video and visual/gameplay evaluation as described above; no claim of final art or combat completion is made.
