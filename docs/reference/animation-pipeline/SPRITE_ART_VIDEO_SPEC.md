# Sprite, Art & Video Generation Pipeline Specification

## 1. Visual Style & Aesthetic Contract

* **Core Theme**: *Dark medieval nightmare meets underground metal print*.
* **Atmosphere**: Heavy ink line-work, etched cross-hatching, grotesque anatomical features, deep charcoal shadows, bone highlights, and restrained earthy vermilion or muted sulphur accents.
* **Creature Anatomy**: Expressive, weighty silhouettes. One distinctive grotesque feature per creature (e.g. embedded faces, disproportionate limbs, mutated jaws).
* **Negative Constraints**:
  * NO glossy generic fantasy / 3D smooth plastic rendering.
  * NO microscopic detail that turns to visual mush at 128x128 gameplay resolution.
  * Solid chroma magenta background (`#ff00ff`) with zero lighting spill onto character edges.

---

## 2. Character & Boss Overhaul Roster

### Playable Heroes (32x32 to 128x128 canonical cells, ground at y=108)

| Character | Role / Style | Required Animation Clips |
|---|---|---|
| **Butters** | Heavy / brawler cat | `idle`, `walk`, `jump`, `dash`, `ground_attack_1`, `ground_attack_2`, `ground_attack_3`, `aerial_normal`, `slam`, `belly_bash`, `hurt`, `downed`, `lick_revive`, `victory` |
| **Void** | Agile / shadow-claw cat | `idle`, `walk`, `jump`, `dash`, `ground_attack_1`, `ground_attack_2`, `ground_attack_3`, `aerial_normal`, `slam`, `upperclaw`, `hurt`, `downed`, `lick_revive`, `victory` |

### Enemies & Minibosses

| Character | Archetype | Required Animation Clips |
|---|---|---|
| **Jabba the Cat** | Tank / Miniboss | `idle` (loop), `walk` (loop), `swat` (1.36s), `charge` (loop), `slam` (impact), `hurt`, `dead` |
| **Scrapper Noir** | Fast melee street cat | `idle` (loop), `walk` (loop), `attack` (slash), `hurt`, `dead` |
| **Siam Bruiser** | Heavy tank street cat | `idle` (loop), `walk` (loop), `attack` (slam/punch), `hurt`, `dead` |
| **Biscuit Spitter** | Ranged projectile street cat | `idle` (loop), `walk` (loop), `attack` (spit/shoot), `hurt`, `dead` |
| **Hopping Street Cat** | Mobile evasive street cat | `idle` (loop), `walk` (loop), `attack` (pounce), `hurt`, `dead` |
| **Mama Kuo** | NPC / Narrative guide | `idle`, `talk`, `gesture` |
| **Cat Catcher** | Elite / Narrative antagonist | `idle`, `walk`, `net_swing`, `hurt`, `stunned` |

---

## 3. Video Generation & Framing Rules

To ensure clean automated keying and zero drift:
1. **Camera Angle**: Strictly locked side-profile view (orthographic feel), centered on character. Left-facing by default (engine flips right via `flip_h`).
2. **Background**: Pure flat magenta (`#ff00ff`). No ground shadow, no floor gradients, no background motion.
3. **Framing & Padding**: Minimum 15-20% margin around all sides so extended claws, jumping ears, or lunging tails are never clipped by the frame edge.
4. **Foot Anchoring**: Planted paws must remain pinned to a consistent horizontal ground baseline throughout anticipation and recovery.
5. **Framerate & Duration**:
   * Standard attacks: 1.0s to 1.5s total (~24 to 36 frames at 24fps).
   * Locomotion loops: 0.5s to 0.8s seamless loop (~12 to 18 frames).

---

## 4. Master Image Prompt Template

```text
Use case: stylized-concept
Asset type: character master image for game animation source
Primary request: full-body [CHARACTER_NAME] facing left in a planted side pose
Subject: [DETAILED_DESCRIPTION_OF_ANATOMY_AND_POSTURE]
Scene/backdrop: plain solid magenta background #ff00ff, no scenery, no ground texture
Style/medium: dark medieval nightmare meets underground metal print, heavy ink contours, etched hatching
Composition/framing: centered full body, feet on a clear horizontal ground plane, 1024x1024 canvas, ample border padding
Lighting/mood: oppressive charcoal shadows, stark bone highlights, earthy vermilion accents
Constraints: no text, no logos, no watermark, no extra characters, no detached limbs
Avoid: glossy 3D CGI rendering, fine micro-textures, blurred contours, edge clipping
```

---

## 5. Animation Video Generation Prompt Template

```text
Full body animation of [CHARACTER_NAME] performing a [ACTION_NAME].
Facing left throughout. Locked static side camera. 
Plain solid magenta background (#ff00ff) with flat lighting.
Motion Breakdown:
- Startup (first [X]s): [DESCRIPTION_OF_ANTICIPATION_AND_WINDUP]
- Active Strike (at [Y]s): [DESCRIPTION_OF_FAST_DECISIVE_STRIKE]
- Recovery (final [Z]s): [DESCRIPTION_OF_RECOIL_AND_RETURN_TO_STANCE]
The character's grounded paws must remain firmly anchored to the ground line. 
Appendages must not leave the frame. No camera shake, no background changes.
```

---

## 6. Local Pipeline & Inspection Workflow

1. **Extraction**:
   ```sh
   python3 tools/sprite_animation/process_video_to_sheet.py \
     /path/to/source.mp4 \
     tools/sprite_animation/[spec_name].json \
     deliverables/[candidate_folder]/128
   ```
2. **Validation**:
   ```sh
   godot --headless --path . --script tools/sprite_animation/pilot_candidate_preview.gd -- \
     deliverables/[candidate_folder]/128/[sheet_name].json --check
   ```
3. **In-Chat Preview Artifact**:
   * Generate an animated looping GIF on dark neutral background with a pause cycle and embed it directly into the artifact review document for instant visual inspection.
