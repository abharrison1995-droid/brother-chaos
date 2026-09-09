# Task

Implement the owner's Level 1 small-town → possessed cats → RSPCA direction, with a written editable plan. 5 September 2026.

# Status

COMPLETE for the first playable implementation described in [the Level 1 plan](../design/LEVEL_1_TOWN_PLAN.md). Final art, owner-authored dialogue/layout, balance and device validation remain later work.

# Summary

Normal launch now opens a LAN menu. The existing connected Level 1 has town/facility scenery, signs, encounter barriers, world borders, possession effects, local objectives/health/revive UI, camera framing and hidden debug labels. Downed/revive sprites now match state. Dialogue text anchors were corrected without editing dialogue content. Jabba is provisionally placed inside the facility.

# Files added

- `prototype/rooms/town_menu.gd/.tscn`: host/join launch flow.
- `prototype/rooms/town_scenery.gd`: deterministic decorative town/facility drawing; editor-visible and collision-free.
- `prototype/rooms/town_gate.gd`: barriers bound to replicated encounter/boss state.
- `prototype/rooms/town_level_presentation.gd`: local HUD, signs and presentation wiring.
- `prototype/enemies/possession_visual.gd`: cosmetic possession indicator.
- `tests/town_playable_check.gd`: actual scene regression checks and optional rendered captures.
- `tests/integration/run_town_check.ps1`: Windows two-process progression smoke.
- `docs/design/LEVEL_1_TOWN_PLAN.md`, this handoff, and generated preview images in `docs/previews/`.

# Files modified

- `project.godot`: menu entry and logical viewport dimensions.
- `prototype/rooms/level1_vertical_slice.tscn/.gd`: scenery, gates, borders, tall triggers and camera framing.
- `prototype/rooms/movement_test_room.gd`: consume menu launch choice and acknowledge instantiated remote players.
- `core/network/network_session.gd`: per-session movement receiver readiness, cleared on disconnect/shutdown.
- `player/player.gd`: send movement only to acknowledged receivers; downed/revive animation priority.
- `core/narrative/dialogue_box.tscn`: anchor text to panel width/height.
- `docs/design/PROJECT_CANON.md`, `docs/README.md`: record the owner's direction and link implementation documents.

# Architecture decisions made

No new combat simulation or progression manager. Existing host-authoritative encounter state opens gates independently on each peer; presentation never declares encounter completion. The existing greybox collision layout stays editable. Town scenery is a small code-native art pass, not final asset generation.

Movement readiness is acknowledged through the always-present NetworkSession node, before sending unreliable player-node movement packets. This removes the observed join-time missing-player-node race; it is not a complete late-join/reconnect snapshot protocol.

# Tests

Godot 4.7.2 executable used locally: `C:/Temp/brother-chaos-tools/Godot_v4.7.2-stable_win64_console.exe`.

- Editor headless import: PASS, no script parse errors.
- `godot --headless --path . --script res://tests/test_runner.gd`: **362 passed, 0 failed**. Existing RID/ObjectDB/resource teardown diagnostics remain.
- `godot --headless --path . --script res://tests/town_playable_check.gd -- --host --port=0`: **7 passed, 0 failed**. Checks real scene spawn, closed/open gate, cleared/unfinished reset behaviour, downed animation and revive animation.
- `./tests/integration/run_town_check.ps1 -GodotBin <absolute console executable>`: PASS. Both peers acknowledge movement readiness, converge on all five ordinary encounters, both progression checkpoints, and slice completion; no runtime ERROR entries in the final run.
- Rendered scene check with `--town-capture`: PASS. Captures are written under Godot `user://town-review/`. The test uses an actual rendered viewport; do not pass `--headless` when requesting captures.
- `git diff --check`: PASS.

The full Unix integration harness was not run on this Windows host. The new PowerShell smoke specifically verifies the town slice. It uses the existing scripted progression sequence, not automated combat mastery.

# Manual verification

Inspected actual Godot-rendered town, facility and dialogue images; corrected overlapping boss/debug UI, camera framing and dialogue anchoring. No human keyboard end-to-end playthrough or physical phone test has been claimed.

# Launch

Open `project.godot` in Godot and press F6 on `town_menu.tscn`, or F5 for normal launch. Choose Host for Butters. In a second game window/device choose Join for Void, using the host LAN IP; `127.0.0.1` is only for two windows on one computer. Join before progressing through the level.

Controls: A/D movement; Shift sprint; Space double jump; K dash; J attack; Up+J Upperclaw; Down+J while airborne for slam; E held nearby to revive; Enter/tap to advance dialogue. Controls help is available in the upper-right HUD. Leave level returns to the menu and ends the local session.

# Known issues

- This remains a keyboard/LAN prototype with provisional flat scenery, repeated building forms and unpolished sprite/environment matching.
- Late join/reconnect during an already-progressed run does not restore a complete world/narrative snapshot. Start together; restart the session after a disconnect.
- No final human encounter-spacing or balance approval. The rooftop route is optional, not a mandatory platforming test.
- The existing baseline suite still emits resource teardown diagnostics after passing.
- The previously untracked background asset directory and earlier completion-plan document were preserved. This implementation does not load those backgrounds.

# Deferred by design

Final dialogue, specific final level layout, final artwork/audio, touch controls, mobile exports, save persistence, Internet infrastructure, Cat Catcher moveset and the ending's final story reveal.

# Technical debt

Level1 still inherits session/spawning from MovementTestRoom. Runtime-generated decoration/HUD is less convenient to author than a finished scene/resource kit. The movement acknowledgement addresses the observed startup race only; a full reconnect design remains separate.

# Canon/decision-register changes proposed

The owner's explicit town/possession/RSPCA direction is recorded in project canon. No new defensive, revival, death/rescue or boss-system rule was made canon. Jabba's interior placement remains provisional in the Level 1 plan.

# Recommended next task

Play the route together, revise gate/encounter space and the optional rooftop section, then add touch controls and replace flat environment shapes with approved surface/prop art.

# Stop condition

Delivered the scoped first playable town/facility implementation and validation. No final dialogue, unrelated progression systems or release/deployment was implemented.
