# Art, animation and punishing combat direction

Approved planning direction — 10 September 2026. This records the owner's discussion and approval to include the direction in the plan. It does not report an implemented art or balance overhaul. Numerical tuning, final artwork and the pilot remain to be developed.

## Visual direction

Medieval nightmare meets underground metal print: grotesque anatomy, heavy ink, unsettling imagery and strong silhouettes. Use [references 1–3](../reference/art-direction/README.md) as the creature-design foundation, 4 and 6 for rendering and energy, and 5 selectively for supernatural colour accents. Darkness is not simply low brightness.

For enemies, prioritise a readable silhouette, one unmistakable grotesque feature, then texture. Carry forward etched contours, faces or mouths in unexpected anatomy, angular wings, distorted proportions, bone highlights, charcoal shadows and earthy vermilion. Translate these traits into the existing roster and preserve recognisable character identities; do not silently replace established characters with unrelated demons. Avoid glossy generic fantasy rendering, visual noise and fine detail that disappears at gameplay scale.

For backgrounds, explore soot-black masses, ruined sacred architecture, bone-like structures, subtly anatomical landscapes and pools of rust-red or sulphur light, subject to the established setting and lore. Use etched, painted or worn-print textures. Keep gameplay space quieter and provide sufficient value separation for enemy silhouettes and attack tells. Fluorescent accents should remain selective.

Current enemy sprites, including Jabba, are provisional visual placeholders pending a new pass using this direction. They remain the active runtime sources until replacements are approved and integrated. Existing source-selection records remain technically valid; previous promotion does not establish final art approval under this new direction.

## Whole-creature animation pipeline

Animate the complete illustrated creature through image-to-video generation, then extract transparent frames into game-ready sheets. The desired result avoids visibly jointed, independently manipulated limbs. High source resolution is useful, but does not by itself ensure fluid or convincing movement.

1. Inventory the required clips from actual enemy states and attacks. Record facing, dimensions, ground anchor, weapon reach, startup, active interval, contact moment, recovery and loop requirements before production.
2. Approve a full-body master image in the new direction. Preserve weapon and anatomy, and leave padding for the complete attack silhouette. Existing sprites may be used for a technical pipeline test, not final style validation.
3. Define gameplay timings before generating final video. Request one complete heavy attack with anticipation, strike, follow-through and return to stance; locked camera, constant scale/light, fixed facing and a plain contrasting background absent from the creature's palette. Keep all appendages in frame. Loop only clips that should loop.
4. The owner initially uses their Gemini video workflow and returns the source video. Codex can create master images and generation briefs, assess footage, and implement processing/integration. There is no directly callable video-generation tool established in this session. A single provider for both stages is optional, not a requirement.
5. Extract frames, remove backgrounds, clean colour spill and edge halos, reject morphing anatomy or changing weapons, and stabilise unintended jitter. Use a consistent ground anchor and canvas across clips without scaling every pose independently or erasing intended lunges and recoil.
6. Pack transparent sprite sheets with frame timing and anchor metadata. Align presentation with authoritative attack timing and damage windows. Animation playback must not become the authority for damage, AI or replication; gameplay movement owns displacement, avoiding double movement from both baked frames and actor motion.
7. Inspect at actual gameplay size and against the intended background. Check frame continuity, planted feet, weapon consistency, impact readability, recovery, atlas dimensions and target-device memory/performance. More frames do not repair a poor source take.

The supplied Reddit screenshots describe background removal, video-to-sheet extraction and scale normalisation. Their linked software has not been evaluated. Investigate it against these requirements before choosing it; an equivalent reproducible local processing workflow is acceptable. Preserve original images, videos, prompts, settings and processing outputs for repeatable iteration.

## Heavy, deliberate and punishing combat

The owner selected heavy and deliberate movement and wants a damage overhaul toward Dark Souls-inspired punishment. This means readable commitment and costly mistakes, with fair opportunities to avoid attacks and punish recovery. It does not approve additional Souls mechanics such as stamina, parry, currency loss or new death penalties.

- Anticipation: planted feet, weight transfer and a recognisable threatening pose.
- Strike: fast, forceful whole-body movement with clear direction and contact.
- Recovery: convincing follow-through and effort to regain balance, providing an exploitable opening.
- Commitment: define tracking/facing cutoff so attacks do not unfairly follow the player throughout the swing. Avoid incidental swaying, sliding and unintended extra strikes.

Tune damage together with startup, active hitboxes, recovery, reach, attack coordination and player escape opportunities. Do not apply a blanket damage multiplier and assume combat is improved. Preserve player character identities and existing authority contracts. Exact damage values, timings, tracking cutoffs and survivability targets are unresolved until the pilot is tested; earlier tuning remains the runtime baseline, not final balance for this overhaul.

## Staged delivery and acceptance

First produce one representative enemy's complete heavy attack and one background sample. Choose an attack with a weapon or appendage that exposes the current jointed-motion problem. Establish the attack timing and damage target, generate the master image and video, process the sheet, then evaluate it in game before expanding to the roster.

The pilot must retain the approved appearance across frames, read clearly at gameplay scale, show credible weight without sliding or morphing, synchronise visible contact with the authoritative active interval, and provide a readable tell and useful recovery opening. Assess avoidability with actual controls, including mobile and co-op where applicable. Record the owner's visual/feel assessment and measured technical constraints before treating the pilot as the production benchmark.

After the pilot, inventory and regenerate the remaining required clips, retune the roster's damage/timing consistently, and validate integration. Keep current assets available until each replacement is accepted. Future enemy sprite and background generation work must read this plan and the reference index, and include the relevant references and direction in its generation brief.

Implementation follow-up: the [pilot handoff](../handoffs/ART_ANIMATION_PILOT.md) records the processing tool, isolated preview and candidate artwork. Read the [review status](../reviews/art-animation/REVIEW_STATUS.md) for verification. Real source footage, in-game feel, final tuning and live promotion remain pending.
