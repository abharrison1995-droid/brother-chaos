# BROTHER CHAOS — completion roadmap

Prepared 4 September 2026 from the current repository. Status: proposed implementation roadmap, not new canon or a claim that the game has passed a fresh playtest.

## Recommended destination

Make the existing Level 1 slice a polished, repeatable two-device mobile experience before adding more levels or major systems. A player should be able to launch, host/join, understand their cat, fight, revive their brother, reach Jabba, finish, and replay without editor instructions.

The owner writes dialogue, chooses the final level layout, places bespoke encounters, and approves character identity and feel. Coding work should supply reliable mechanics, presentation, reusable scene components, authoring aids, and builds that make those creative tasks easier.

Full-game completion cannot yet be estimated: campaign size, final boss roster, target devices, Internet scope, and final art workload are unresolved. This roadmap separates a finishable vertical slice from subsequent production and release.

## Evidence and present condition

| Area | Repository evidence | Implication |
|---|---|---|
| Launch | `project.godot` starts `combat_test_room.tscn`; `movement_test_room.gd` starts sessions from arguments or defaults to host | The main player journey is still a developer workflow. |
| Movement | `player/movement/` and character movement resources | Extend and tune the existing system; do not rebuild it. |
| Combat | `core/combat/`, per-character attacks and profiles | Ground combos, aerial normal attacks, Upperclaw and slam already have infrastructure. Correctness does not establish satisfying feel. |
| Survival | Health/revive components, survival resources, authoritative state replication | Keep the fixed 10% revive result; surrounding rules remain experiments. |
| Enemies | Fast, Tank, Ranged and Jabba scenes/profiles | Polish the present roster before multiplying enemy types. |
| Level flow | `level1_vertical_slice.gd/.tscn`, `EncounterRegion` | A connected greybox already supplies encounters, checkpoints and completion. |
| Narrative | Resource-based beats, runner, triggers and dialogue box | Provide a better authoring/preview workflow without replacing the owner's writing. |
| Networking | ENet session lifecycle; local movement ownership and host combat/world authority | LAN exists; that is not evidence of Internet readiness or good latency tolerance. |
| Animation | `player.gd` loads idle/run/attack/jump/dash/hurt/downed/revive/victory frames | `_update_animation()` currently selects attacks and movement, without explicit downed/revive/hurt/victory selection. Wire state presentation before requesting replacement art. |
| Environments | Four layered theme sets in `assets/backgrounds/`; no matching runtime background integration found in searched gameplay files | There is useful art ready for an integration experiment. These files were already untracked when this review began. |
| UI/audio/mobile | Debug labels and keyboard actions; no audio or touch implementation found in inspected gameplay directories | These are substantial completion workstreams, not a last-minute skin. |
| Validation | Phase 14 handoff records 362 passing tests and a two-process smoke; human testing was pending | Historical evidence only. Re-establish a local baseline before changing runtime code. |

Inspection covered source, configuration, current design documents, the environment contact sheet and Butters' sprite sheet. No live game or two-device visual review was performed. Godot was not found on PATH in this session; that does not establish that it is absent from the machine.

## Scope and ownership

| I can implement | Owner supplies/decides | Shared validation |
|---|---|---|
| Input adapters, touch controls, settings and accessibility options | Preferred touch scheme after trying alternatives | Comfort and misinputs on actual phones |
| Animation state mapping, effects, camera behaviour and HUD | Character identity and desired combat feel | Readability, impact, motion comfort |
| Reusable parallax scenes, environment materials and prop placement tools | Final theme choice, routes, platform placement and composition | Sprite/background coherence at gameplay scale |
| Encounter/checkpoint/narrative authoring components and validators | Dialogue, story beats, encounter pacing and specific level design | No softlocks; authoring workflow is understandable |
| Session menus, error handling, persistence and build automation | Release devices, distribution and Internet requirements | Two-device and lifecycle tests |
| Enemy capabilities and future boss implementations from agreed briefs | New enemy/boss identity, moveset intent and final balance | Fairness, co-op opportunities and distinctiveness |

## Ordered delivery plan

Size indicates relative effort, not a calendar promise: S is a focused change, M crosses several components, L requires repeated integration/device testing. Each milestone ends in a playable build, recorded checks and a short handoff. Do not run the whole roadmap as one unreviewable change.

### M0 — establish the baseline and a repeatable playtest (S–M)

- Locate and record the actual Godot executable/version; compare with the locked engine requirement without silently changing it.
- Run the native suite and existing two-process integration harness. Provide a Windows launcher or documented compatible shell workflow for the current shell-based harness.
- Separate historical failures, teardown diagnostics and new regressions. Preserve logs and exact launch commands.
- Create a playtest checklist for both character roles: movement vocabulary, every attack, downed/revive, both-down reset, narrative locks, checkpoints, Jabba and completion.
- Record video and observations from host and client. Capture input failures, readability problems and softlocks before changing numerical balance.

Exit: reproducible local checks and one end-to-end human co-op baseline, with defects ranked by severity. Source inspection alone cannot close this milestone.

### M1 — make the game launchable and navigable (M; after M0)

- Add a front end with Host, Join LAN, settings, connection progress, actionable errors and return-to-menu.
- Route normal play into the existing Level 1 slice. Keep test rooms reachable through a developer entry point.
- Separate session startup/spawning responsibilities from test-room inheritance only as needed for this flow. Preserve existing command-line smoke entry points.
- Handle occupied port, invalid address, failed join, duplicate starts and host loss without leaving stale players or a frozen screen.
- State the current host=Butters/client=Void assignment clearly. Character selection requires a deliberate follow-up; do not imply it already exists.
- Define a small lobby readiness transition so neither peer starts important story beats before both are ready.

Exit: two users can reach Level 1 and return to the menu repeatedly without editor or command-line knowledge. Disconnect during loading also recovers cleanly.

### M2 — mobile input and readable core HUD (L; after M1)

- Introduce one local input ownership layer feeding the current movement commands and attack intents. Retain keyboard actions and add controller mappings through the same boundary.
- Prototype left movement pad plus Jump, Dash, Attack and contextual Interact/Revive. Explicitly support sprint and directional Upperclaw/Slam; they must not disappear in the port.
- Compare direction+attack with dedicated special buttons behind a configurable layout. The existing directional scheme is a starting hypothesis, not a locked mobile decision.
- Track touch identifiers correctly, support simultaneous movement/actions, and release held actions on focus loss, cancelled touches, narrative locks and menu transitions.
- Support safe areas, landscape aspect ratios, control scale/opacity and optional left-handed layout. Keep gameplay visible around both thumbs.
- Add local/partner health and downed state, revive progress, clear interaction prompts and restrained checkpoint/objective messages. Move diagnostic text behind a developer toggle.

Exit: both cats can perform the entire required vocabulary and revive on two phones, including move+jump+attack combinations. No stuck movement after interruption; no UI overlap at the selected smallest viewport.

### M3 — animation correctness and combat readability (M–L; after M0, integrate with M2)

- Extract a focused player presentation component rather than continuing to grow `player.gd`.
- Define explicit presentation priorities: downed and revive, damage response where allowed, attack phases, dash/air/ground locomotion, then victory when the run completes. Exact interruption precedence must follow authoritative gameplay state.
- Map all actions to valid frames; distinguish aerial normal, slam, launcher and combo stages where the current atlas permits. Document missing poses instead of silently showing unrelated attacks.
- Synchronize anticipation/contact/recovery presentation with attack timings. Fixed animation FPS must not falsely imply that a hit is active after the hitbox has ended.
- Check frame bounds, foot anchors, facing, sprite scale and loop behaviour across all character/enemy sheets. Review animations at actual phone size.
- Add restrained claw trails, contact flashes, ground dust, slam rings and readable projectile silhouettes. Give heavy and agile attacks different rhythm and sound rather than merely different colours.
- Present effects from confirmed combat events with duplicate suppression. Do not freeze global simulation or networking to produce cosmetic hitstop.
- Offer reduced flash and camera-shake settings. Keep enemy tells visible through player effects.

Exit: both peers can visually distinguish startup, contact, recovery, damage, downed and revival. No repeated effects from replicated events; no gameplay timing changes caused by presentation.

### M4 — one coherent environment and camera treatment (M–L; after M0, integrate with M3)

Recommended first theme: Moonlit Rooftops. Its restrained blue/amber palette gives a useful starting contrast for orange Butters. Verify Void against the darkest areas before committing. This is a visual suggestion, not a prescribed Level 1 location.

- Build a reusable environment scene consuming the existing four runtime layers; keep reference composites/previews out of runtime loads.
- Expose per-layer motion, tint and opacity as theme data. Use the asset README's parallax ranges as initial values, then tune in motion.
- Test whether images actually tile. If not, use authored panels/transitions or corrected assets; never assume an attractive still will scroll seamlessly.
- Add gameplay surface art: roof/stone tops, wall faces, corners, platform undersides and edge treatment. Background art alone cannot make greybox collision look finished.
- Keep decorative foreground separate from collision and out of combat sight lines. Dim or simplify the background immediately behind actors if needed.
- Establish a consistent pixel scale/filtering policy. The detailed backgrounds and simpler, bright cat sprites need an in-engine scale/contrast test before broader asset production.
- Add local camera bounds, restrained horizontal look-ahead and vertical framing suitable for aerial attacks. Blend narrative focus/restoration and reset smoothing after checkpoint teleports.
- Add an offscreen brother direction/downed indicator. Preserve independent cameras; do not invent a shared-camera tether.
- Provide an editable visual demonstration room or duplicate of the greybox for review, leaving final layout/composition to the owner.

Exit: one complete playable stretch, including combat and a revive, has coherent surfaces, parallax and framing at phone resolution. No exposed texture edges, jittering layers, invisible Void or misleading walkable background ledges.

### M5 — sound and feedback mix (M; after M3)

- Add Master, Music, Effects and UI buses with persistent volume controls.
- Connect footsteps, jumps, dash, claw contact, heavy impacts, enemy tells, projectile cues, downed/revive and checkpoints to existing state/events.
- Add restrained ambient loops and boss music transitions; support authored audio resources and documented temporary cues while final assets are sourced.
- Use variation and voice limits so rapid combos and repeated enemies do not produce harsh stacks. Apply local camera/listener relevance to distant sounds.
- Keep telepathic presentation distinct through a subtle cue; recorded dialogue is optional, not a new production requirement.

Exit: audio communicates combat and co-op state without visual dependence, duplicate network playback or clipping. Muting music does not mute important tells.

### M6 — co-op resilience and measured gameplay tuning (L; after M2–M3)

- Test delayed packets, jitter, loss, client exit and host exit during combat, dialogue, downed state and revive.
- Inspect movement/combat authority boundaries before selecting prediction/reconciliation changes. Improve observed discrepancies; do not introduce rollback speculatively.
- Audit remote facing and aerial animation: replicated velocity/state must drive remote presentation, not stale local controller values.
- Make both-down/checkpoint transitions readable and guarantee control/camera restoration after every sequence or reset.
- Define a minimal disconnection policy first: clear session-ended message and safe return to menu. Mid-run reconnect/state restoration is a separate implementation if selected.
- Tune attack commitment, recovery, enemy telegraphs, aerial control and revive opportunities from playtest evidence. Keep profile changes reviewable and compare both characters over the same tasks.
- Run a small test matrix with one variable changed at a time. Record input success, deaths by cause, accidental actions and repeated revive failures alongside subjective comments.

Exit: the complete slice remains coherent for both peers under the agreed LAN conditions; no duplicated damage, divergent completion or stranded narrative locks. Human approval establishes feel separately from automated correctness.

### M7 — owner-facing authoring kit (M; after the above contracts stabilise)

- Package reusable platform, spawn, encounter region, checkpoint, narrative trigger, camera region and endpoint scenes with clear exported properties.
- Replace hardcoded checkpoint positions with authored markers/resources while preserving current reset semantics.
- Validate missing references, duplicate IDs, unreachable/missing endpoints where detectable, invalid enemy assignments and narrative triggers with no receiver.
- Provide a narrative preview/test scene using the existing beat resources, stable text IDs and placeholder copy. Reserve final dialogue for the owner.
- Provide movement measurement helpers showing approximate reach for both profiles. Flag questionable jumps for playtesting; mathematical reach is not proof of usable traversal.
- Write a concise guide: make a room, place a checkpoint, attach a conversation, configure an encounter, preview, and test with two peers.
- Start with a tiny modular chunk vocabulary. Add candidate assembly, connectivity checks and editable scene baking only once those chunks have proven useful; no large generator project yet.

Exit: the owner can author a small new section and replace its dialogue without modifying player/network code.

### M8 — saves, device builds and polished slice candidate (L; follows M1–M7)

- Persist settings first. Define checkpoint/run persistence separately: who owns the save, whether both brothers are required, and what survives restarting a session.
- Use versioned save data, stable IDs, safe writes and a recoverable default for corrupt/missing data. Save world progression through the host; do not store live node/peer references.
- Add export presets and repeatable development builds for the chosen first mobile platform. Confirm hardware/signing/toolchain availability before promising the second platform.
- Profile on representative devices: frame time, peak memory, texture memory, loading, battery/thermal behaviour and transparent-layer overdraw.
- Load the active theme only, reuse sprite resources where appropriate, and set effects limits based on measured cost.
- Test application background/resume, interruptions and network changes. Show a recoverable session outcome if the OS suspended the connection.
- Add credits, control help, replay/return flow and a concise completion screen using owner-approved copy.

Exit: installable candidate, complete two-phone run, clean restart/return paths, verified settings/save behaviour and no unresolved progression blockers.

## Visual direction details

The existing art has enough character to justify integration before regeneration. Butters is bright and graphic; the environments are detailed and textured. The immediate task is matching their on-screen size, contrast and lighting cues.

| Element | Proposed treatment | Review criterion |
|---|---|---|
| Butters | Warm silhouette, weighty anticipation and grounded dust | Strong and responsive, without making shared traversal tedious |
| Void | Cool accent/rim separation, compact trails and quick recovery presentation | Readable on dark roofs without a constant overpowering glow |
| Standard enemies | Distinct poses, windups and attack silhouettes | Archetype identifiable without reading a label |
| Jabba | Clear body anticipation, slam footprint and charge direction | Tells survive two-player effects and foreground art |
| HUD | Compact portraits/health; partner distress becomes prominent when needed | Health and revive understood at a glance on a phone |
| Narrative | Comfortable text width, speaker identity and tap/advance cue | Owner's words fit without covering the required action area |
| Environment | Quieter far layers; strongest edges on playable surfaces | Players distinguish collision from scenery immediately |
| Checkpoints/revive | Consistent icon, animation and sound cues | State understood without colour alone |

Reserve Neon Market, Overgrown Canal and Ember Catacombs as future palette studies, not a commitment to four shipped biomes. Final character work should retain the photo/reference-to-rig-to-baked-frame pipeline. Do not independently regenerate every frame.

## Mechanics worth testing, not assuming

These remain proposals under the existing open questions/experiment register. Record any new experiment there before implementing it as a mechanic; none becomes canon through this roadmap.

| Question | Small experiment | Decision evidence |
|---|---|---|
| Missed jumps | Optional short coyote time, variable jump height and jump buffering, tested separately | Fewer unintended falls without trivialising authored obstacles |
| Combo responsiveness | A bounded queued-input window | Fewer dropped intended actions without accidental extra commitments |
| Mobile special attacks | Direction+attack versus explicit buttons | Misinput rate, screen coverage and thumb comfort |
| Defence identity | Existing dodge approach, then shared-input asymmetric defence only if needed | Clear defensive response with acceptable button count |
| Revive fairness | Compare existing timings/interruption/progress rules one at a time | Rescue is possible through positioning and enemy recovery windows |
| Post-revive survival | Evaluate immediate danger before trying invulnerability | Fewer unavoidable repeat knockdowns without removing tension |
| Boss stagger | Only trial if existing Jabba openings fail to support co-op rescue | Solves a measured encounter problem rather than adds another meter |

Do not add stamina, XP, loot, equipment, currencies, wall jumping or universal boss poise as completion requirements. Distinct movement, readable attacks and the brother-revive mechanic already provide a meaningful foundation.

## Beyond the slice: production and release

1. Lock campaign scope with the owner: level count/length, reuse across themes, standard/elite/sub-boss/large-boss roster, and ending. Jabba alone does not satisfy the final game's entire roster requirement.
2. Use the authoring kit to implement owner-designed levels and narrative. Produce missing enemy/boss capabilities from individual briefs; preserve shared damage/network contracts.
3. Batch final art by a proven reference/atlas contract. Track every animation, terrain piece, prop, effect, portrait and sound as provisional/approved/integrated/verified.
4. Decide whether the first release requires Internet co-op. If yes, select and validate session discovery/invites, relay or connectivity approach, version compatibility and reconnect policy before calling the game release-ready. LAN completion is a distinct milestone.
5. Run campaign progression/save migration tests, longer co-op sessions, device compatibility checks and a complete credits/asset-provenance review.
6. Prepare store assets, signing, packaging and platform-specific requirements against current official documentation at release time. Publish only as a separate authorized release action.

## Acceptance matrix

| Area | Automated/instrumented checks | Human/device checks |
|---|---|---|
| Input | Touch ownership/cancellation, action mapping, held-state release | Both cats' full vocabulary with simultaneous touches |
| Presentation | Atlas bounds, state priority, event deduplication | Contact timing, silhouettes and downed/revive clarity |
| Combat | Existing damage/attack tests plus targeted regressions | Butters weight, Void agility, fair enemy tells |
| Sessions | Host/join/failure/cleanup and two-process convergence | Two-phone launch, interrupted Wi-Fi and re-entry flow |
| Progression | Checkpoint reset, cleared encounters, narrative locks, endpoint | Full run, wipe at each checkpoint, return/replay |
| Visuals/UI | Resource validity and layout coverage where practical | Safe areas, dark scenes, text size and camera transitions |
| Persistence | Round trip, missing/corrupt data, schema version handling | Resume produces an understandable state |
| Performance | Frame-time/memory captures, effect counts and loading | Sustained play on lowest agreed device tier |

Proposed performance target: stable 60 FPS on the agreed baseline device; explicitly select a lower-tier fallback only after measurement. This is a target, not an achieved result. Track frame-time spikes as well as average FPS. Do not substitute a desktop headless test for mobile profiling.

## First implementation package

Start with M0, then deliver M1 and a narrow M3 presentation pass: reproducible launch, Level 1 access, clean session return, correct downed/lick-revive animation and development-only debug text. This creates the fastest useful review build without changing the owner's writing or level design.

Follow immediately with M2 touch controls and the M4 Moonlit Rooftops visual demonstration. Together they answer the key question: does the existing game feel and look convincing on its intended devices?

Defer final balance until that build can be played comfortably. Defer additional biomes, enemies and generator work until its lessons are incorporated.

## Decisions to collect at the relevant milestone

- Before M2/device exports: first mobile platform and available test devices; controller priority.
- During M2: preferred control layout after comparison, including sprint and special attacks.
- During M4: approve a first visual theme and actual gameplay-scale character treatment.
- Before M8 run persistence: restart/resume semantics and save ownership.
- Before campaign production: content budget, boss roster and Internet release scope.

These decisions do not block baseline work or a reviewable first implementation package. Dialogue and specific level layouts remain the owner's creative responsibility throughout.
