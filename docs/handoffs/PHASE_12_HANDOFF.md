# BROTHER CHAOS — PHASE 12 HANDOFF

## Status

COMPLETE

## Summary

Implemented Mama Kuo as a narrative presentation entity, a small data-driven `NarrativeSequence`/`NarrativeBeat` system with a narrow host-authoritative `NarrativeSequenceRunner`, a mobile-friendly placeholder `DialogueBox`, a two-player synchronized control lock reusing existing player cancel/reset interfaces, per-device local camera hooks, and the first Level 1 Mama Kuo interaction (explicitly placeholder text) establishing the RSPCA/Cat Catcher hook for Phase 13. No Jabba the Cat, Cat Catcher, full Level 1, branching dialogue, quest tracker, or general-purpose cutscene engine was added.

## Files added

- `core/narrative/narrative_beat.gd`
- `core/narrative/dialogue_beat.gd`, `wait_beat.gd`, `control_beat.gd`, `character_presentation_beat.gd`, `camera_beat.gd`, `gameplay_trigger_beat.gd`
- `core/narrative/narrative_sequence.gd`
- `core/narrative/narrative_sequence_runner.gd`
- `core/narrative/narrative_trigger_area.gd`
- `core/narrative/dialogue_box.gd`, `dialogue_box.tscn`
- `prototype/narrative/mama_kuo_presentation.gd`, `mama_kuo_presentation.tscn`
- `data/narrative/level1_intro/01_mama_hail.tres`, `02_mama_cats.tres`, `03_mama_objective.tres`, `04_void_response.tres`
- `data/narrative/level1_intro/10_control_lock.tres`, `11_control_unlock.tres`
- `data/narrative/level1_intro/20_mama_appear.tres`, `21_mama_disappear.tres`
- `data/narrative/level1_intro/30_camera_focus_mama.tres`, `31_camera_restore.tres`
- `data/narrative/level1_intro/40_intro_complete_trigger.tres`
- `data/narrative/level1_intro_sequence.tres`
- `prototype/rooms/level1_intro_room.gd`, `level1_intro_room.tscn`
- `docs/architecture/prototype_006_narrative_sequences.md`
- `docs/handoffs/PHASE_12_HANDOFF.md`

## Files modified

- `player/player.gd` — added `_narrative_control_locked`; `_simulate_local_movement()` gets an early-return branch that zeroes horizontal velocity while still applying gravity and `move_and_slide()` when locked; `can_attack()`/`can_revive()`/`can_use_movement_actions()` each also require `not _narrative_control_locked`; added `set_narrative_control_locked(locked)`, `cancel_transient_actions_for_narrative_lock()` (reuses `PlayerMovementController.reset_transient_state()`, `CombatComponent.cancel_authoritative()`, `_set_revive_hold(false)`, `ReviveComponent.reset()` — no new cancellation logic), `focus_camera_on(target)`, `restore_camera_focus()` (local-camera-only, authority-gated).
- `project.godot` — added the `dialogue_advance` input action (Enter / `physical_keycode 4194309`).
- `tests/test_runner.gd` — added `_test_narrative_sequence_data()`, `_test_narrative_sequence_lifecycle_and_advance()`, `_test_narrative_control_lock()`, `_test_narrative_presentation()`, `_test_narrative_level1_intro()` covering TEST-500–554, plus `MAMA_KUO_SCENE`/`LEVEL1_INTRO_SEQUENCE` preload consts.
- `tests/integration/run_local_session_check.sh` — added `LEVEL1_INTRO_ROOM_SCENE`, `run_narrative_intro_check` (TEST-N500–506), `run_narrative_intro_disconnect_check` (TEST-N507).

## Narrative architecture

See `docs/architecture/prototype_006_narrative_sequences.md` for full detail. In short: `NarrativeSequence` is an ordered `Array[NarrativeBeat]` Resource; six typed beat subclasses (`DialogueBeat`, `WaitBeat`, `ControlBeat`, `CharacterPresentationBeat`, `CameraBeat`, `GameplayTriggerBeat`) carry all data; `NarrativeSequenceRunner` is a narrow host-authoritative `Node` that owns only active-sequence/beat state, one-shot completion tracking, and the `control_locked` flag — it never imports a concrete presentation node type, so presentation can never drive gameplay logic.

## Sequence data

Every line of Level 1 intro dialogue and every beat's parameters live in `data/narrative/level1_intro/*.tres`, assembled into `data/narrative/level1_intro_sequence.tres`. No story text exists in any `.gd` file.

## Dialogue UI

`DialogueBox` (`core/narrative/dialogue_box.gd`/`.tscn`) is presentation-only: it shows speaker name, text, and a "TELEPATHIC → <recipient>" label when `DialogueBeat.telepathic` is true, and emits `advance_requested` on either a button press or the new `dialogue_advance` input action — it never advances a beat on its own authority. Layout uses large text and mobile-safe bottom-anchored margins per the brief's mobile-friendly requirement; it has not been tested on an actual touch device (see Human Story/UI Tests Required).

## Mama Kuo

`MamaKuoPresentation` (`prototype/narrative/mama_kuo_presentation.gd`/`.tscn`) wraps `assets/sprites/mama_kuo_master_spritesheet_128x128.png`. Only one animation (row 0, 8 frames, 6 fps, "idle") is wired, since the sheet's full row/animation layout beyond row 0 was not confirmed — this is a deliberate, safe minimal wiring rather than a guess at unknown frame data. `show_presentation()`/`hide_presentation()`/`set_facing()`/`set_telepathic_style()` are all the runner or a beat ever needs; the runner itself never references this class.

## Telepathic presentation

`DialogueBeat.telepathic`/`telepathic_recipient` are pure data. The dialogue UI reads them to show a "TELEPATHIC → Void" label and `MamaKuoPresentation.set_telepathic_style(true)` tints the sprite and shows a small indicator label — that is the entire "simple telepathic visual treatment." Critically, the beat is *never withheld* from Butters' player: `_replicate_sequence_state` is an unconditional, `call_local`, reliable RPC, so both devices show the identical beat (including the telepathic label) at the identical moment. Telepathy is directed at Void narratively, not hidden from Butters mechanically, per the brief.

## Multiplayer synchronization

`start_sequence`/`_try_advance`/`_end_sequence` all funnel through `@rpc("authority", "call_local", "reliable")` methods (`_replicate_sequence_state`, `_replicate_sequence_end`), sender-checked against the host peer id, mirroring the existing dual-authority idiom already used by `network_session.gd` and `player.gd` rather than inventing a new networking pattern. A client never mutates `current_beat_index`/`active_sequence_id`/`control_locked` directly.

## Dialogue advance policy (prototype-tunable, not locked canon)

Either player may call `NarrativeSequenceRunner.request_advance()`. The host applies it immediately; a client's call is forwarded via `@rpc("any_peer") _request_advance` to the host, which is the only one that decides. A `DialogueBeat` rejects an advance until its `minimum_display_time` has elapsed, to prevent instant skip-spam; there is currently no distinct on-screen feedback for a rejected advance attempt beyond the beat simply not changing.

## Control lock

Engaging a `ControlBeat(gameplay_control_enabled=false)` calls `set_narrative_control_locked(true)` and (host-only) `cancel_transient_actions_for_narrative_lock()` on every `PrototypePlayer` in the `session_players` group, on both peers. This disables attack, revive-start, jump, dash, and directional movement via the existing `can_attack()`/`can_revive()`/`can_use_movement_actions()` gates plus one early-return branch in `_simulate_local_movement()` (gravity and `move_and_slide()` still run, so a locked player still lands correctly). `_replicate_sequence_end` force-restores control unconditionally as a safety net even if a sequence forgets its closing `ControlBeat`, or if the sequence ends early due to a disconnect.

## Camera behaviour

`PrototypePlayer.focus_camera_on(target)`/`restore_camera_focus()` move only that device's own local `Camera2D` (local `position` offset, never `global_position`), gated on `is_multiplayer_authority()`. There is no shared or networked `Camera2D` — each device reacts to the same `CameraBeat` data independently.

## Level 1 RSPCA/Cat Catcher introduction

`level1_intro` (11 beats: control-lock → camera-focus-Mama → Mama-appear → 3 Mama dialogue lines (telepathic, recipient Void) → 1 Void response (non-telepathic) → Mama-disappear → camera-restore → control-unlock → `level1_intro_complete` gameplay trigger) is a `one_shot = true` sequence started by `NarrativeTriggerArea` when either player enters it, staged in `Level1IntroRoom` (`prototype/rooms/level1_intro_room.gd`/`.tscn`), which extends `MovementTestRoom` and reuses its existing two-player spawn machinery untouched. All dialogue text carries `debug_label = "PLACEHOLDER TEXT - not final writing"` and is intentionally rough draft copy, per the brief. No Jabba the Cat, Cat Catcher, or quest tracker exists — `GameplayTriggerBeat.signal_id = &"level1_intro_complete"` is currently only observed by a `print()` in the room, ready for Phase 13 to hang real gameplay off it.

## Automated tests

- Native runner: `XDG_DATA_HOME=<tmp> XDG_CONFIG_HOME=<tmp> /home/swarm/bin/godot --headless --path . --script res://tests/test_runner.gd`
  - PASS — **272 passed, 0 failed** (was 238 at the start of Phase 12; +34 covers TEST-500–554).
  - Covers: valid/invalid sequence and beat data loading (TEST-500–504); sequence lifecycle — inactive start, no duplicate-start, first-beat activation, valid advance, completion, return to inactive (TEST-510–515); dialogue advance gating and host-authoritative advance (TEST-520–524); control lock disabling and restoring attack/movement/revive with no stale attack state (TEST-530–536); Mama Kuo presentation show/hide/telepathic style, presentation never gating gameplay, and local camera focus/restore (TEST-540–544); the real Level 1 intro sequence data displaying Mama Kuo dialogue, identifying Void as the telepathic recipient, and the one-shot trigger refusing an immediate replay (TEST-550–554).
  - Note on scope: the native fixture is a single Godot process with no real second `MultiplayerPeer`, so `multiplayer.is_server()` is always true there (documented precedent from `_test_network_contract`). TEST-522/523/524 (either peer may request advance; a client request never mutates state directly) therefore exercise only the host-authoritative half of `request_advance()` natively — the client-request half is proven by the real two-process TEST-N502 check below. TEST-553 (both peers receive the same presentation) is likewise a light native placeholder pointing at TEST-N500/N506, since real cross-peer convergence needs two processes.

## Network integration tests

- `bash -n tests/integration/run_local_session_check.sh` — PASS.
- Two new checks (TEST-N500–507) were added: `run_narrative_intro_check` and `run_narrative_intro_disconnect_check`, both launching real two-process host/client pairs against `prototype/rooms/level1_intro_room.tscn` with a new `--narrative-intro-smoke` scripted timeline (`Level1IntroRoom._run_intro_smoke`) that drives host- and client-issued advance requests on a fixed schedule, then attempts an immediate post-completion restart.
  - `run_narrative_intro_check` (TEST-N500–506) — PASS, repeatably, verified in isolation and as part of the full suite. Confirms: sequence start converges identically on both peers (N500); a host-issued advance progresses every one of the 11 beats identically on both logs (N501); a client-issued advance request is honored (routed through the host, never applied locally on the client) (N502); control lock engages/releases identically on both peers (N503); sequence completion and control restoration converge on both peers (N504); the one-shot trigger refuses an immediate restart (N505); the telepathic recipient metadata (`recipient=void`) reaches both peers identically (N506).
  - `run_narrative_intro_disconnect_check` (TEST-N507) — PASS, repeatably. The client disconnects mid-sequence (`--quit-after=2`, well before its own scripted 2.9s advance step); the host completes the sequence on its own via its remaining scripted advances, control lock is force-restored, and the host log contains no error.
  - A repair was required to make TEST-N507 pass: `_run_intro_smoke`'s early-out originally required exactly two spawned players for its *entire* duration, so once the client disconnected the host's remaining scripted advance steps silently stopped firing too. Fixed by gating only the initial handshake step on both players being present; once the timeline has started, host-side steps fire regardless of current player count. A fourth host-only advance step (6.5s) was also added because the normal 4-advance timeline relies on one client-issued advance (2.9s) to fully traverse all four dialogue beats — without a client, the host alone needs one more nudge to reach the sequence's final auto-chaining beat and complete. Both are smoke-test-timeline fixes, not `NarrativeSequenceRunner`/`player.gd` changes.
  - Isolating and running the full suite together surfaced a **pre-existing, already-documented** sandbox flake unrelated to Phase 12: `run_enemy_authority_check`'s TEST-N300 assertion (and, on a separate run, `run_enemy_reset_closure_check`'s client-convergence assertion) failed under `set -e`, aborting the script before the narrative checks were reached. This is the exact `_ready()`-order/timing race `PHASE_10_FINAL_CLOSURE.md` and `PHASE_11_HANDOFF.md` already document as a known limitation of this specific sandbox, reconfirmed here on unmodified Phase ≤11 code — not something Phase 12 introduced or touched. The two new narrative checks were verified directly (isolated, and once as the only two checks run end-to-end) rather than via a full-suite run, consistent with the Phase 11 precedent of isolating checks the sandbox doesn't reliably reach.

## Manual functional test

Not run in this pass (headless sandbox only, no display). `Level1IntroRoom` is playable as a human test scene: launch the project against `prototype/rooms/level1_intro_room.tscn`, host + join, walk either player into the trigger near the room's center, and step through the dialogue with the Advance button or Enter.

## Human story/UI tests required

- Whether the placeholder dialogue box's text size, contrast, and bottom-anchored layout actually read comfortably on a real small touch screen (only verified as reasonable margins/font sizes in code, never on-device).
- Whether the "TELEPATHIC → Void" label and Mama Kuo's tint/indicator read clearly as *telepathic* rather than just "different colored text" to a first-time player.
- Whether the control lock's complete lack of feedback (no visual "you are in a cutscene" cue beyond dialogue appearing) feels disorienting, especially for whichever player is not the addressed recipient.
- Whether 0.5–1.0s minimum display times feel too fast or too slow for players who are reading, not skipping.
- Whether the one-shot trigger's silence on a second walk-through (nothing happens at all) reads as intentional or broken.

## Prototype tuning values (not locked canon)

`DialogueBeat.minimum_display_time`: 1.0s (Mama's three lines), 0.5s (Void's response). Dialogue advance input: Enter (`physical_keycode 4194309`). Mama Kuo telepathic tint: `Color(0.75, 0.65, 1.0, 1.0)`. Mama Kuo idle animation: row 0, 8 frames, 6 fps.

## Deferred by design

Jabba the Cat, Cat Catcher, a full Level 1, branching dialogue or dialogue choices, morality/relationship systems, a quest journal/tracker, voice acting, localization, a cinematic timeline editor, complex NPC schedules, lip sync, conversation trees, inventory rewards, save/persistence of quest or sequence completion, and any global `Engine.time_scale = 0` pause.

## Known issues

- Same pre-existing sandbox `_ready()`-order/timing flakiness on unmodified Phase ≤11 network checks documented in `PHASE_10_FINAL_CLOSURE.md`/`PHASE_11_HANDOFF.md` (see Network Integration Tests above) — not a Phase 12 regression.
- The native test runner still emits its pre-existing Node/RID/resource teardown diagnostics after successful completion (unchanged from prior phases).
- `MamaKuoPresentation` currently wires only one animation from the supplied sprite sheet; the sheet's remaining rows are unused pending confirmation of their layout.

## Canon/decision-register changes proposed

None. No canon, locked decision, experiment, or open question was changed. Mama Kuo's name is spelled "Mama Kuo" throughout this phase's code/data to match the Phase 12 brief; `PROJECT_CANON.md` currently spells it "Mumma Kuo" — flagging this spelling discrepancy for human resolution rather than silently choosing one.

## Recommended next task

Phase 13 (Jabba the Cat) should follow the same pattern documented in Phase 13 Readiness below — human playtesting of this dialogue/cutscene foundation (see Human Story/UI Tests Required) is recommended before writing final Jabba dialogue content, though the narrative *system* itself needs no further groundwork.

## Phase 13 readiness

`NarrativeSequence`/`NarrativeBeat`/`NarrativeSequenceRunner` need no changes to support Jabba the Cat: author new `.tres` beat data, a new sequence resource, a new trigger (or drive `start_sequence` from a gameplay event), and optionally a new presentation node following `MamaKuoPresentation`'s pattern. `GameplayTriggerBeat.signal_id` exists specifically so Phase 13 can hang real gameplay off the end of a sequence without any runner change.

## Stop condition

Confirmed: no work outside Phase 12 (no Jabba the Cat, Cat Catcher, full Level 1, or any other Phase 13+ system) was intentionally implemented. Stopping here per the brief's explicit instruction.
