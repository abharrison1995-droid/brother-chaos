# Jabba idle — take 01 review candidate

## Owner decision

Approved on 11 September 2026 as the Jabba `idle` replacement candidate. Keep
it separate from the live sprite registry until the owner requests integration.

This package was produced from the preserved source `source/jabba-idle-take01.mp4`.
It is a review-only candidate and is not registered in `ApprovedSpriteLibrary`.

The 1280×720, 24 fps source is fully framed and keeps Jabba left-facing. The
selected loop spans source time 1.833333–3.833333 seconds. It is sampled at
12 fps to produce a 24-frame, 2.0-second looping `idle` animation. The fixed
source crop is `[240,40,800,650]`, source ground is `[610,650]`, and output
ground is `[64,108]` at 128px or `[256,432]` at 512px.

The generated video added faint pale sparkles to the magenta field. The clip
spec keys both the dominant magenta and those magenta-field highlights before
atlas creation. The subject uses one fixed crop, scale and ground anchor across
all frames; there is no per-frame recentering or synthesis.

## Review

Open `preview/jabba-idle-take01-atlas-512-dark.mp4` for detailed inspection and
`preview/jabba-idle-take01-atlas-128-dark.mp4` for gameplay-size inspection.
Light-background versions are included to expose dark or magenta edge residue.
Each preview repeats the final atlas loop three times and contains no source
background.

Review the subtle breathing and tail motion, the loop seam, planted feet,
anatomy continuity, floor alignment and edge cleanup. The source introduces a
small amount of shape variation around the tail and fur outline; acceptance is
a visual decision. No live sprites, gameplay timing, damage, hitboxes or AI
were changed.

## Verification

- Source SHA-256: `f9b538c8ad8d0d5a1af878a9a12135f1a2da16abe8f93f4fb96147a19249ad01`
- 128px atlas SHA-256: `41fc0e35b329d7e24b3af4aa992ecda64178ffbea16811924d0b82ec3543023a`
- 512px atlas SHA-256: `15c37585ac768114613d2027d84ff3b43a3a4918554f4f9c953614c6256967dc`
- Both metadata/atlas pairs pass `pilot_candidate_preview.gd --check`.
- Both generated `SpriteFrames` resources declare `idle` as looping at 12 fps.
