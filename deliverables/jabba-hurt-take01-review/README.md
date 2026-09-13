# Jabba hurt — take 01 review candidate

## Slower v2 review

Owner feedback found the initial 0.22-second candidate readable but too fast.
The recommended review variant is now the eight-frame, 0.32-second export under
`128-v2/` and `512-v2/`, with previews named
`jabba-hurt-take01-v2-atlas*-darkbg-paused.mp4`. This changes presentation only;
Jabba's gameplay `hit_reaction_duration` remains 0.22 seconds pending a separate
integration decision.

The owner approved this slower v2 on 11 September 2026. The original six-frame
version remains archived for comparison; v2 is the selected replacement
candidate. Keep both separate from the live registry until integration is
requested.

- v2 aligned source SHA-256: `242e115953000f4f71c2845b5fa5d9df36e445722bc70b0ce4e315e6b1d0cb07`
- v2 128px atlas SHA-256: `42071da996a9e7aba659f9141020e16bfe35d3e79121a0ae9fe30877dbf5d057`
- v2 512px atlas SHA-256: `66d51b9f051b3ca8d2beb833e764612d7cb3f0cbe8b92ddfc03880f96b2f038e`
- Both v2 metadata/atlas pairs pass the Godot candidate check.

The received 1280×720, 24 fps video is preserved unchanged as
`source/jabba-hurt-take01-original.mp4`. This candidate is not registered in
`ApprovedSpriteLibrary`.

The source contains one complete, fully framed flinch at approximately
0.80–1.90 seconds, followed by a clean return to stance. The preserved
phase-aligned intermediate maps that motion to Jabba's current 0.22-second
`hit_reaction_duration`. The exported non-looping `hurt` animation contains six
frames. It uses the shared fixed crop `[240,40,800,650]`, source ground
`[610,650]`, and output ground `[64,108]` at 128px or `[256,432]` at 512px.

The magenta background and generated sparkle field were removed. Every frame
uses one crop, scale and floor anchor; no per-frame centering or synthesis was
used. Gameplay remains responsible for knockback displacement.

## Review

Open `preview/jabba-hurt-take01-atlas512-darkbg-paused.mp4` for detail or
`preview/jabba-hurt-take01-atlas-darkbg-paused.mp4` at gameplay scale. Each
preview repeats the atlas-derived flinch three times with a half-second pause.

Review whether the reaction reads clearly at its final short duration, whether
the torso/head recoil feels sufficiently forceful, and whether the planted
paws, tail, face, floor anchor and return pose remain stable. No live sprites,
damage, knockback, AI or gameplay timing were changed.

## Verification

- Original source SHA-256: `303abaa367cde254ff943ff8f918aa003af405d61b54298550e46600d2ad96ee`
- Phase-aligned source SHA-256: `9092fd02cacaf799a93b9da5f486c0008972709fc42d22bc0d75e99563792620`
- 128px atlas SHA-256: `69eb3ed10c336c2be2f7c3fa72e24e5a42d696f24ed058bb843f723fbe0080b5`
- 512px atlas SHA-256: `8ddea074b738c05f8a98187ea71e268044fdba4b0a3811e5221fa560b9b7a6f1`
- Both metadata/atlas pairs pass `pilot_candidate_preview.gd --check`.
- Both Godot resources declare a six-frame, non-looping `hurt` animation.
