# Jabba charge/body roll — take 01 review candidate

## Owner decision

Provisionally approved on 11 September 2026 so production can continue, but the
owner considers this take imperfect and intends to regenerate and replace it.
Do not treat this approval as final visual acceptance or promote it to the live
sprite library without a separate integration decision. Preserve this package
as the current fallback/reference candidate for comparison with the future
replacement.

The received 1280×720, 24 fps video is preserved unchanged as
`source/jabba-charge-take01-original.mp4`. This candidate is not registered in
`ApprovedSpriteLibrary`.

The source contains one complete, fully framed, left-facing roll at
approximately 4.45–6.35 seconds. A phase-aligned intermediate is preserved at
`phase-aligned/jabba-charge-take01-aligned.mp4`:

- source 4.45–4.95 s maps to 0.35 s preparation;
- source 4.95–5.75 s maps to 0.60 s active rolling movement;
- source 5.75–6.35 s maps to 0.55 s recovery.

The final non-looping `charge` contains 36 frames over the 1.50-second gameplay
baseline, with representative active contact marked at 0.65 seconds. The fixed
crop is `[240,40,800,650]`, source ground is `[610,650]`, and output ground is
`[64,108]` at 128px or `[256,432]` at 512px. The game remains responsible for
horizontal travel; the atlas preserves the source's local pose motion only.

## Review

Open `preview/jabba-charge-take01-atlas512-darkbg-paused.mp4` for detail or
`preview/jabba-charge-take01-atlas-darkbg-paused.mp4` at gameplay scale. Each
preview repeats the atlas-derived one-shot three times with a half-second hold.

Review the tuck, readable full-body rotation, identity during inversion,
landing, recovery, fixed screen position, floor relationship and any edge
flicker. The source briefly exposes normally hidden limbs during rotation, but
the anatomy remains connected and the face, belly, cloth and tail stay
recognisable. Generated background sparkles were removed.

No live sprites, gameplay damage, hitboxes, actor travel or AI were changed.

## Verification

- Original source SHA-256: `ae3d800393b577cbf4706191b6259cfad2c2e7b29715ca5d7f01ffbd89254f59`
- Phase-aligned source SHA-256: `25551503c1d6570f6777560c436c3170dfec25dc35055f2d960fe4634150abf7`
- 128px atlas SHA-256: `22236fa60d261919b27c0eaed80ba86e97c024bda9e04c4ab7a52ac29b5b0b34`
- 512px atlas SHA-256: `72efe87df02a9b91865d03fb69dc4bfc77578c8834310e70113774b6954c4993`
- Both metadata/atlas pairs pass `pilot_candidate_preview.gd --check`.
- Both Godot resources declare `charge` as a non-looping 1.50-second animation.
