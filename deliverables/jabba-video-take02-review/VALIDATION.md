# Take 02 validation — 11 September 2026

Luna implementer extracted and repaired the candidates. Two Luna reviewers
independently checked dimensions, timing, margins, visual edges and provenance.
The visual reviewer passed the cleaned candidate stage. The technical reviewer
requested a relative-source-path fix and explicit effective key settings;
coordinator verified these after repair. Its last follow-up was unavailable due
to usage limits, so that last bookkeeping check is coordinator-verified.

- Both Godot preview checks pass: 33 frames and 1.360 seconds.
- 128px atlas: 1024×640, 8×5 layout; last frame at (0,512), 128×128.
- 512px atlas: 4096×2560, 8×5 layout; last frame at (0,2048), 512×512.
- Final process logs equal adjacent metadata; source hashes match the preserved original.
- Six shared pipeline regression tests passed.
- Minimum horizontal alpha margins measured by reviewers: 4px at 128, 26px at 512.
- Reviewer measured residual near-magenta at roughly 0.071% / 0.024% of nontransparent pixels (128 / 512), alpha at most 8 under that scan's predicate.
- Small foot-height variation remains for owner/in-game confirmation; no per-pose alignment hides it.
- Final previews rebuilt directly from final atlases; no audio, three cycles with pauses.

This is a processed candidate, not proof of final gameplay feel, avoidance fairness,
network timing or target-device performance. It remains left-facing and unpromoted.
