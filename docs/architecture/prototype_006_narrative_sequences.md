# BROTHER CHAOS — Prototype 006 Narrative Sequences

## Scope

Phase 12 adds Mama Kuo as a narrative presentation entity, a small data-driven sequence/beat system for scripted two-player story moments, a mobile-friendly placeholder dialogue UI, and the first Level 1 Mama Kuo interaction (placeholder text) that establishes the RSPCA/Cat Catcher hook for Phase 13. It is not Jabba the Cat, Cat Catcher, a full Level 1, branching dialogue, a quest journal, or any general-purpose cutscene/scripting engine.

## Sequence data: `NarrativeSequence` and `NarrativeBeat`

`NarrativeSequence` (`core/narrative/narrative_sequence.gd`) is a `Resource` holding a `sequence_id: StringName`, a typed `beats: Array[NarrativeBeat]`, and a `one_shot: bool` flag. `NarrativeBeat` (`core/narrative/narrative_beat.gd`) is the empty common base (just a `debug_label` for authoring/debugging); six concrete subtypes carry all actual data:

- `DialogueBeat` — `speaker_id`, `speaker_name`, `text`, `portrait`, `telepathic`, `telepathic_recipient`, `minimum_display_time`.
- `WaitBeat` — `duration`.
- `ControlBeat` — `gameplay_control_enabled` (false = engage the lock, true = release it).
- `CharacterPresentationBeat` — `character_id`, `visible`, `animation_name`, `facing`, `telepathic_style`.
- `CameraBeat` — `focus_character_id` (semantic id, never a baked coordinate) and `restore_local_player`.
- `GameplayTriggerBeat` — `signal_id`, a generic hook a room can react to.

Every intro line lives in `data/narrative/level1_intro/*.tres` and is assembled into `data/narrative/level1_intro_sequence.tres`. No story text, speaker name, or telepathic flag exists anywhere in a `.gd` file — `NarrativeSequenceRunner` dispatches on `is`/`as` type checks against these subclasses, never on a string tag, so there is no separate generic scripting/interpreter layer to maintain.

## The runner: `NarrativeSequenceRunner`

`core/narrative/narrative_sequence_runner.gd` is a `Node` that owns exactly four things: which sequence/beat is active, host-authoritative advancement, one-shot completion tracking, and the single `control_locked` flag every `PrototypePlayer` checks. It knows nothing about combat, health, quests, or the network session lifecycle, and it never imports a concrete presentation node type (`MamaKuoPresentation`, `DialogueBox`) — rooms translate `beat_changed` + `current_beat()` into presentation calls themselves, so presentation state can never drive gameplay logic.

`start_sequence(sequence_id)` is host-only (self-guarded with `multiplayer.is_server()` even though only a host-side caller like `NarrativeTriggerArea` should ever reach it in practice) and refuses to start if already active, already completed, or unregistered. It replicates beat 0 via `_replicate_sequence_state.rpc(...)`. Non-dialogue, non-wait beats (`ControlBeat`, `CharacterPresentationBeat`, `CameraBeat`, `GameplayTriggerBeat`) carry no player-facing wait condition, so the host chains straight through them in the same tick (`_beat_auto_advances`); a `DialogueBeat` holds until an advance is accepted, and a `WaitBeat` holds until its `duration` elapses in `_physics_process`.

## Dialogue advance policy (prototype-tunable)

`request_advance()` is the one call either player may use: the host runs `_try_advance()` locally, a client routes the identical request through `_request_advance.rpc_id(NetworkConstants.HOST_PEER_ID)`. Only the host ever mutates `current_beat_index` — a client's request is never applied locally, only forwarded. `_try_advance()` rejects the call while the current beat is a `DialogueBeat` whose `minimum_display_time` has not yet elapsed (measured by `_beat_elapsed`, reset on every beat change); this is a deliberate floor to stop instant chat-skipping, not a mechanic to build future gating on. There is no reject/undo feedback to the requesting player beyond the beat simply not changing — acceptable for a placeholder UI, revisit if playtesting calls for it.

## Host authority and synchronization

`_replicate_sequence_state`/`_replicate_sequence_end` are `@rpc("authority", "call_local", "reliable")`: reliable so no beat is ever dropped, `call_local` so the host's own screen updates through the identical code path a client's does, and sender-checked (`multiplayer.get_remote_sender_id()` must be `0` or the host peer id) so a forged non-host sender can never move the story forward. This is the same dual-authority idiom used elsewhere in the codebase (`network_session.gd`'s register-then-replicate pattern, `player.gd`'s authoritative-then-replicate combat/revive calls) rather than a new one invented for narrative. Because state application is unconditional on receipt and not gated by `is_server()`, both devices display the exact same beat at the exact same time — this is what makes the telepathic dialogue "directed at Void" but still visible on Butters' screen: `DialogueBeat.telepathic_recipient` is just data the dialogue UI reads to add a visual "TELEPATHIC → Void" label, it is never used to withhold the beat from the other peer.

## Control lock

A `ControlBeat` with `gameplay_control_enabled = false` calls `_set_control_lock(true)`, which iterates `get_tree().get_nodes_in_group(&"session_players")` and calls two things on every `PrototypePlayer`, on both peers:

- `set_narrative_control_locked(true)` — flips a boolean flag now also checked by `can_attack()`, `can_revive()`, `can_use_movement_actions()`, and a new early-return branch in `_simulate_local_movement()` that zeroes horizontal velocity and still applies gravity/`move_and_slide()` (so a locked player still falls and lands correctly, they just cannot move or act).
- `cancel_transient_actions_for_narrative_lock()` (host-only) — reuses the existing cancel/reset surface rather than duplicating it: `PlayerMovementController.reset_transient_state()`, `CombatComponent.cancel_authoritative()` (plus replicating `READY` phase), `_set_revive_hold(false)`, and `ReviveComponent.reset()`. No new cancellation logic was written for narrative locking.

`_replicate_sequence_end` force-calls `_set_control_lock(false)` unconditionally as a safety net, so control is restored even if a sequence author forgets a closing `ControlBeat`, and a mid-sequence disconnect can never leave the surviving player permanently locked.

## Camera and presentation

Each device only ever moves its own local camera: `PrototypePlayer.focus_camera_on(target)`/`restore_camera_focus()` are two small presentation-only methods that offset the local `Camera2D`'s *local* `position` (never `global_position`, never a shared/networked node), and both early-return unless `is_multiplayer_authority()` — so calling them for the non-local player's instance is a harmless no-op. A room reacts to a `CameraBeat` by calling these on whichever `PrototypePlayer` is local to that device (`_local_player()`), so host and client each pan their own camera independently toward the same semantic target (`focus_character_id`), with no baked coordinates in the beat data.

`CharacterPresentationBeat` is interpreted identically: the room checks `character_id` and calls `show_presentation()`/`hide_presentation()`/`set_facing()`/`set_telepathic_style()` on the matching presentation node. The runner never sees or imports `MamaKuoPresentation`.

## Mama Kuo presentation

`MamaKuoPresentation` (`prototype/narrative/mama_kuo_presentation.gd` + `.tscn`) is a pure presentation `Node2D` wrapping the existing `assets/sprites/mama_kuo_master_spritesheet_128x128.png` sheet. Only one animation is built — an 8-frame "idle" cycle from the sheet's first row at 6 fps — since the sheet's full internal layout for additional animations is not yet known; wiring more animations later is additive and does not require this file's shape to change. `set_telepathic_style(true)` tints the sprite (`Color(0.75, 0.65, 1.0, 1.0)`) and shows a small "telepathic" indicator label; this is the simple telepathic visual treatment the brief asked for, not a shader or particle effect. Nothing in `NarrativeSequenceRunner` or `NarrativeBeat` references this class.

## Level 1 RSPCA/Cat Catcher introduction

`data/narrative/level1_intro_sequence.tres` (`sequence_id = &"level1_intro"`, `one_shot = true`) is 11 beats in order: control-lock → camera-focus-Mama → Mama-appear (telepathic style) → three Mama dialogue lines (hail, cats vanishing, objective — all `telepathic = true`, `telepathic_recipient = &"void"`) → one non-telepathic Void response → Mama-disappear → camera-restore → control-unlock → a `level1_intro_complete` gameplay trigger. Every dialogue line's `debug_label` is explicitly `"PLACEHOLDER TEXT - not final writing"` and the text itself is intentionally rough (see `data/narrative/level1_intro/*.tres`) — this is staging, not final narrative copy.

`Level1IntroRoom` (`prototype/rooms/level1_intro_room.gd` + `.tscn`) is both the human test scene and the reusable staging ground for the real future Level 1 introduction: a `NarrativeTriggerArea` calls `_runner.start_sequence(&"level1_intro")` when either player enters it (host-guarded), and the room translates every `beat_changed` into a `DialogueBox`/`MamaKuoPresentation`/camera call. `Level1IntroRoom` extends `MovementTestRoom` and reuses its existing two-player host/client spawn machinery untouched.

## Network synchronization proof

A scripted, deterministic `--narrative-intro-smoke` mode (`_run_intro_smoke`) drives the whole sequence with a mix of host- and client-issued advance requests on a fixed timeline, then attempts (and expects to fail) an immediate post-completion restart — this is what `tests/integration/run_local_session_check.sh`'s `run_narrative_intro_check`/`run_narrative_intro_disconnect_check` assert against via `print()` log lines on both processes (see Automated Tests in the Phase 12 handoff for the exact TEST-N500–507 mapping).

## Deferred by design

Jabba the Cat, Cat Catcher, a full Level 1, branching dialogue or dialogue choices, morality/relationship systems, a quest journal/tracker, voice acting, localization, a cinematic timeline editor, complex NPC schedules, lip sync, conversation trees, inventory rewards, save/persistence of quest/sequence completion, and any global `Engine.time_scale = 0` pause. None of this is implemented, stubbed, or partially started.

## Prototype-tunable values (not locked canon)

- `DialogueBeat.minimum_display_time` per line (0.5–1.0s in the Level 1 intro data).
- The dialogue advance input binding (`dialogue_advance` → Enter/`physical_keycode 4194309`).
- Mama Kuo's telepathic tint color and indicator label text/style.
- The single-animation (row 0, 8 frames, 6 fps) Mama Kuo sprite setup — later phases may wire additional rows once the sheet's full layout is confirmed.

## Phase 13 readiness

`NarrativeSequence`/`NarrativeBeat` and `NarrativeSequenceRunner` are already fully reusable for Jabba the Cat's introduction: author new `.tres` beat data and a new sequence resource, add a new trigger (or drive `start_sequence` from an existing gameplay event), and optionally add a new presentation node following the `MamaKuoPresentation` pattern — no runner, control-lock, camera, or network-authority code needs to change. `GameplayTriggerBeat.signal_id` exists specifically so Phase 13 can hang new gameplay (e.g. unlocking a path, spawning Jabba) off the end of a sequence without the runner knowing what that gameplay is.
