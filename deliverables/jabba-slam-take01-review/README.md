# Jabba body slam — take 01 review candidate

## Owner decision

Approved on 11 September 2026 as the Jabba `slam` replacement candidate,
including the documented small pale contact-effect remnant. Keep it separate
from the live sprite registry until the owner requests integration.

This package preserves the received video unchanged as
`source/jabba-slam-take01-original.mp4`. It is a review-only candidate and is
not registered in `ApprovedSpriteLibrary`.

The source is 1280×720 at 24 fps, fully framed and left-facing. One coherent
slam occupies approximately source time 0.75–4.45 seconds. Because that motion
is much slower than the current game contract, a preserved phase-aligned
intermediate is included at `phase-aligned/jabba-slam-take01-aligned.mp4`:

- source 0.75–2.70 s maps to 0.95 s startup;
- source 2.70–2.95 s maps to the 0.20 s active interval;
- source 2.95–4.45 s maps to 0.95 s recovery;
- the distinct contact target is 1.05 s in the exported animation.

The final non-looping `slam` contains 51 frames over the 2.10-second baseline.
Its fixed crop is `[240,0,800,700]`, expanded upward from the idle/walk crop to
retain both raised paws. Source ground is `[610,650]`; output ground is
`[64,108]` at 128px and `[256,432]` at 512px. No per-frame scale or centering
was used.

## Review

Open `preview/jabba-slam-take01-atlas512-darkbg-paused.mp4` for detail or
`preview/jabba-slam-take01-atlas-darkbg-paused.mp4` at gameplay scale. Both are
rendered from the transparent atlas and show three attacks separated by a
half-second hold.

Review the readable anticipation, raised-paw silhouette, decisive downward
contact, body compression, recovery, floor anchor and phase speed. The source
generator added a pale impact cloud despite the prompt. Disconnected cloud and
sparkle debris were removed, but a small pale remnant overlaps the creature at
the ground-contact pose and cannot be separated automatically without risking
the paws and belly. This overlap is an explicit acceptance point rather than a
claim of perfect particle removal.

No live sprites, gameplay damage, hitboxes or AI were changed.

## Verification

- Original source SHA-256: `ab9ac085a79b079f43307531d15ea5486cf39dae2ee46e76b0e241b2258ce6b6`
- Phase-aligned source SHA-256: `af7af04daef7e599ddebd3cee45474c426c77781e495643032d82d86b679ee9f`
- 128px atlas SHA-256: `c29149719f57e02799b86cc9b7da1b6a4c2731eeaa24f2f9cb4d07ba2e6411a9`
- 512px atlas SHA-256: `e7ef087ceccbcfcc2d92bdcfb6c6e5557ab52ce6a43276163780bca283d6a05a`
- Both metadata/atlas pairs pass `pilot_candidate_preview.gd --check`.
- Both Godot resources declare `slam` as a non-looping 2.10-second animation.
