# Enemy video handoff — BROTHER CHAOS

## Start here

**Start with `sprites/jabba-dark-master-CANDIDATE.png` and `video-prompts/jabba--swat.txt`. Generate one take before spending time on the full roster.** This is the new dark-style candidate. Review its identity and silhouette before treating it as final.

For each video, attach the indicated SINGLE master image and paste the section below “COPY FROM HERE” from its `.txt` file. Generate one action per video; do not upload a sprite sheet or request every action in one clip. Each prompt is self-contained.

Use the same selected master for every animation of a character. Do not let each new video redesign the creature. Generate separate videos with the filenames given in the prompts; use take02, take03 etc. for alternatives. Preserve the original full-resolution video, exact prompt and chosen settings. No need to extract frames yourself.

This handoff is for enemies and their projectile. Hero and narrative-character animation replacement is outside this package.

## Which images are ready?

| Image | Status / purpose |
| --- | --- |
| `sprites/jabba-dark-master-CANDIDATE.png` | 1254×1254 new dark-style concept; first video pilot, not yet final-approved. Faces left. |
| `sprites/scrapper-noir-CURRENT-PLACEHOLDER.png` | 512×512 current identity/appearance reference; needs the new art pass before final production. Faces right. |
| `sprites/siam-bruiser-CURRENT-PLACEHOLDER.png` | 512×512 current identity/appearance reference; needs the new art pass before final production. Faces right. |
| `sprites/biscuit-spitter-CURRENT-PLACEHOLDER.png` | 512×512 current identity/appearance reference; needs the new art pass before final production. Faces right. |
| `sprites/jabba-CURRENT-IDENTITY-REFERENCE.png` | Current Jabba appearance for comparison, not the default source for the new pilot. |
| `sprites/biscuit-projectile-CURRENT-PLACEHOLDER.png` | Single 128×128 cyan spectral projectile reference, not a biscuit or a sheet. |

The images are unchanged copies of the project assets. Resolution alone will not remove existing cutout aesthetics. For final Scrapper/Siam/Biscuit art, use the supplied `redesign-prompts/` first, then choose one consistent new master and substitute it for the placeholder attachment. The six `style-references/` images support that IMAGE-redesign step. For VIDEO creation, the selected master should already contain the desired art style; do not ask the video generator to invent a different style in every clip.

The hopper deliberately shares Scrapper's master. Preserve the facing of whichever master you choose; facing normalization/mirroring belongs to integration, not a camera turn in the generated clip. The new Jabba concept changes aspects of the older appearance, so its identity remains a review decision.

## Required videos

| Character | Required takes | Notes |
| --- | --- | --- |
| Scrapper Noir | idle, walk, attack, hurt, dead | Lean controlled movement; readable tell, fast committed swipe. |
| Siam Bruiser | idle, walk, attack, hurt, dead | Heavy stance, deliberate swat and weighted recovery. |
| Biscuit Spitter | idle, walk, attack, hurt, dead | Single mouth-spit release; projectile supplied separately. |
| Jabba | idle, walk, swat, slam, charge, hurt, dead | Swat first; charge means body-roll. |
| Hopper | pounce | Reuse Scrapper idle/walk/hurt/dead. Provide one whole crouch/pounce/landing reference take. |
| Biscuit projectile | default | Cyan spectral head and short trail; fixed-position flight loop. |

That is **24 core videos**. Four extra prompts in `optional-hopper-split-prompts/` cover crouch/rise/fall/land if the whole pounce proves hard to control. These are proposed split assets, not four additional clip names already selected by runtime code. Start with the complete pounce; generate the split versions only if needed.

Idle/walk/projectile are repeatable cycles. Attack/hurt/dead are single actions; defeat stays down. Repeating a one-shot in a preview does not make it a gameplay loop.

## Attack timing reference

Times below exclude still handles and are CURRENT gameplay baselines, not the promised final damage overhaul. Seconds are startup / active / recovery. Damage values are intentionally omitted from the video prompts because they do not define motion.

| Take | Startup | Active | Recovery | Total |
| --- | ---: | ---: | ---: | ---: |
| Scrapper attack | 0.28 | 0.12 | 0.40 | 0.80 |
| Siam attack | 0.55 | 0.16 | 0.65 | 1.36 |
| Biscuit attack | 0.45 | 0.08 | 0.55 | 1.08 |
| Jabba swat | 0.55 | 0.16 | 0.65 | 1.36 |
| Jabba slam | 0.95 | 0.20 | 0.95 | 2.10 |
| Jabba charge | 0.35 | 0.60 | 0.55 | 1.50 |

Biscuit releases its separately spawned projectile at the start of the active phase. Hopper uses a 0.40s crouch, terrain-dependent flight, a 0.12s descending attack window and 0.60s landing recovery; it has no single fixed flight duration. Suggested idle/hurt/dead/gait durations in prompts are authoring suggestions, not locked balance numbers.

If the video generator offers a longer fixed duration, request one complete action with still holds around it. Exact subsecond timing is a target, not a guarantee. Return the full clip and tell me if the action starts late or moves slowly. I can trim and align the phases before sprite conversion; the current processor expects pre-timed footage and does NOT automatically discover or retime attack phases from an arbitrary long video.

## Keep extraction practical

- Fixed camera, view, lighting and scale; no camera orbit, zoom, cuts or changing perspective.
- Flat magenta backdrop, with no magenta creature paint. Keep the existing cyan spectral markings.
- Full silhouette and motion padding. Do not crop paws, tails or the extended swat.
- In-place root motion: the game handles locomotion, knockback, charge travel and the hopper trajectory. Keep natural local weight shifts; avoid drifting across the canvas.
- Match the master from frame to frame. Reject changing eyes/markings, new ornaments, extra limbs and rubbery paws.
- Return original video files, not a screen recording, GIF or prepacked sprite sheet.

The supplied 1254px Jabba crop is only a starting specification. If the returned video has another resolution, source crop and ground coordinates must be remeasured. Do not force every enemy through the Jabba 1.36s spec: each clip needs its own duration/loop/anchor configuration. The current converter exports non-looping clips; loop resources will need explicit loop configuration during integration. None of these videos automatically changes damage or hitboxes.

## Suggested order

1. Jabba swat pilot.
2. Jabba idle/walk, then slam/charge/hurt/dead after the master and motion approach are accepted.
3. Redesign and select the three other masters, then generate each character's five videos.
4. Hopper pounce and projectile; split hopper phases only if useful.

`ALL_VIDEO_PROMPTS.md` contains every prompt in one document. Individual `.txt` files are easier to paste. `manifest.json` maps each job to its image and records source-image hashes.
