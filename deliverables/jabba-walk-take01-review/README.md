# Jabba heavy walk — take 01 review candidate

## Owner decision

Approved on 11 September 2026 as the Jabba `walk` replacement candidate. Keep
it separate from the live sprite registry until the owner requests integration.

This package was produced from the preserved source `source/jabba-walk-take01.mp4`.
It is a review-only candidate and is not registered in `ApprovedSpriteLibrary`.

The 1280×720, 24 fps source remains fully framed and left-facing. The cleanest
complete gait cycle spans source time 4.208333–6.333333 seconds. It is sampled
at 12 fps to produce a 26-frame, 2.125-second looping `walk` animation. This is
slower than the prompt's approximate authoring target, but retains a coherent,
heavy step sequence. The fixed crop is `[240,40,800,650]`, source ground is
`[610,650]`, and output ground is `[64,108]` at 128px or `[256,432]` at 512px.

The generated sparkle field was removed alongside the magenta background.
Every frame uses one crop, scale and anchor; the body was not recentered or
rescaled per pose. Gameplay remains responsible for horizontal movement.

## Review

Use `preview/jabba-walk-take01-atlas-512-dark.mp4` for detailed inspection and
`preview/jabba-walk-take01-atlas-128-dark.mp4` at gameplay scale. Light versions
are included for edge review. Each preview repeats the atlas-derived loop three
times.

Review the gait weight, alternating paw movement, planted-foot stability, loop
seam, tail and forelimb continuity, floor alignment, and outline cleanup. The
generated take has modest pose-to-pose variation in paw and tail shapes; owner
approval is required before promotion. No live assets or gameplay values changed.

## Verification

- Source SHA-256: `a841c350d1a1d3578841142fb8c0da0fce2d582992ce4978e21713a633f161c9`
- 128px atlas SHA-256: `7f043f75438640235c4d79bca80bb488b05447581e430d2ca3f48c6f89eacd08`
- 512px atlas SHA-256: `ab45dba9533860ada4ef502ab2b369370681e8e53f2aa42a6edf016136b3094d`
- Both metadata/atlas pairs pass `pilot_candidate_preview.gd --check`.
- Both `SpriteFrames` resources declare looping `walk` at 26 / 2.125 fps.
