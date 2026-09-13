# Art animation pilot handoff

The first representative pilot is Jabba's heavy swat. Its gameplay contract is
`data/enemies/jabba_swat_attack.tres`: 0.55 s startup, 0.16 s active interval,
and 0.65 s recovery. These values remain the baseline until the owner reviews
the take in game. Animation frames never own damage, AI, replication, or actor
displacement.

## Source request

Supply one locked-camera, side-facing Gemini video with the complete creature
and swat appendage visible throughout anticipation, strike, follow-through and
return to stance. Use a plain magenta background (`#ff00ff`) absent from the
creature palette, constant scale and light, and no loop. Keep the feet at a
stable ground line while preserving the intentional lunge/recoil.

## Reproducible processing

From the repository root, run:

```sh
python3 tools/sprite_animation/process_video_to_sheet.py \
  /path/to/jabba-heavy-swat.mp4 \
  tools/sprite_animation/jabba_heavy_swat_pilot.json \
  /tmp/jabba-heavy-swat-candidate
```

The processor samples at 24 fps, applies conservative magenta keying with a
12-unit colour-distance alpha feather, crops the fixed 1254x1254 source rectangle around
source ground `(627,1100)`, and uniformly maps it to a 128x128 cell with output
ground `(64,108)`. It writes a PNG, SpriteFrames resource, plus JSON sidecar
containing the source SHA-256, frame timestamps, timing and review gates. It rejects
missing sources, empty keyed frames and clips longer than 40 frames. Original
video and prompts stay outside runtime assets; keep candidate files together. A later accepted integration must overlay the exported
`swat` clip in `ApprovedSpriteLibrary.frames("jabba")` after its existing Jabba
overlay, and preserve its floor alignment. Copying a PNG alone does not activate it.

The take must be pre-timed to the 1.36s contract (0.55s startup, 0.16s active,
0.65s recovery). Preview a generated candidate with:

```sh
godot --headless --path . --script tools/sprite_animation/pilot_candidate_preview.gd -- \
  /path/to/candidate/jabba-heavy-swat-sheet.json --check
```

## Concept sample

`assets/backgrounds/05_pilot_concept/00_concept_sample.png` is an imagegen
concept sample for the background direction only. It is not a runtime
background or an approval of final art. The gameplay lane must remain quieter
than the sample's architectural edges, with enemy silhouettes separated from
the background.

The remaining inventory and explicit pending states are in
`docs/plans/ART_ANIMATION_PILOT_INVENTORY.json`.

## Preview and remaining validation

Remove `--headless` and `--check` from the command above for the desktop looping
inspection preview; press Escape to exit. Repetition is for inspection only;
the exported attack is non-looping. Candidate metadata uses uniform retimed
frame spacing across 1.36 seconds. The fixed transform preserves movement in
the take; it does not automatically stabilise camera shake or drifting feet.

The provided crop matches the master concept dimensions. For a differently
sized video, measure and update `crop` and `source_ground` before processing.
The current chroma key is a first cleanup pass; inspect coloured edge fringes
and perform additional cleanup on real footage if needed.

Install Python Pillow and have ffmpeg/ffprobe on PATH. For a Godot `.tres`
import check, generate into a project-local candidate directory and run the
Godot editor import before loading the resource. The PNG/JSON preview can load
directly from a temporary directory without import. Preserve source footage
and the spec used alongside accepted output in the production archive.

No real video has been supplied. No final attack animation, damage rebalance,
mobile/co-op feel validation or live promotion is claimed. The art samples are
candidates for visual assessment. See the [review record](../reviews/art-animation/REVIEW_STATUS.md).

## First source video received

10 September: Gemini take D72F5ED4 was received and retained for motion reference,
but is clipped above the head and below the feet. It cannot supply a complete
creature atlas. See [take assessment and retry](../../deliverables/jabba-video-take01-review/README.md). A usable full-body take remains pending.


## Second source video processed

11 September: take C246E4CF retains the full creature and has been processed into
33-frame, 1.36-second candidates at 128px and 512px cell sizes. Fixed framing,
edge cleanup, Godot checks and atlas-derived previews are in
[the take02 package](../../deliverables/jabba-video-take02-review/README.md).
The earlier missing-usable-video status is superseded. Visual/gameplay acceptance,
facing normalization and live promotion remain pending; no damage tuning changed.
