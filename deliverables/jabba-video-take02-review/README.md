# Jabba take 02 review candidate

## Owner decision

Accepted as the benchmark for the whole-creature video-to-sprite workflow. This
establishes the visual/process reference but does not by itself install the
`swat` atlas in `ApprovedSpriteLibrary`.

This package is generated from the preserved Gemini source `source/jabba-take02.mp4`.
The take is left-facing and is a candidate for visual assessment; it is not
registered in `ApprovedSpriteLibrary` and is not a drop-in replacement for the
runtime Jabba overlays.

The fixed source ROI is `[200,60,800,580]`. The shared source ground is
`[610,592]`, calibrated to the foremost planted feet in this camera view. The
512px output uses ground `[256,432]`; the 128px output uses `[64,108]`. Both
outputs contain 33 frames sampled at 24fps, then played at 33 / 1.36 fps for an exact
1.36-second contract:
0.55s startup, 0.16s active, 0.65s recovery, contact at 0.63s.

`preview/jabba-heavy-swat-take02-atlas-darkbg-paused.mp4` is rendered from the
processed 128px atlas on a dark background, repeated three times with a visible
pause between cycles and no audio. The prior source trim preview is retained
separately and is not the atlas review output.

Reproduce both sheets with `./reproduce.sh /path/to/source.mp4` from this
directory. Inspect PNGs at gameplay size and run the Godot candidate check with
the JSON sidecar path and `--check`. Acceptance still requires owner visual
review of continuity, magenta spill, foot anchoring, contact sync, and
avoidability before promotion.


## What to review

Open `preview/jabba-heavy-swat-take02-atlas512-darkbg-paused.mp4` for detail or
`preview/jabba-heavy-swat-take02-atlas-darkbg-paused.mp4` for native gameplay-size
inspection. Both are rendered from the final transparent atlas, with three
1.36-second attacks separated by approximately half-second pauses. The floor
line and heading are preview aids only and are not in the transparent sprites.

The foreground paw strike reads as a forward shove/swat. The full silhouette is
preserved, but the source has a three-quarter view and slightly differing foot
heights. Confirm weight, pose continuity and final contact timing in game before
calling this final. Source faces LEFT; current runtime masters face RIGHT.
Small residual edge colour is low-alpha after cleanup; inspect on the actual
background as well as these dark previews. The 512px cells preserve more of the
source detail; they do not create detail beyond the original video.

## Reproduction and files

Run `./reproduce.sh source/jabba-take02.mp4` from this directory inside the
BROTHER CHAOS repository. It rebuilds both atlases, their metadata/logs and the
inspection videos. Requires Python with Pillow and ffmpeg/ffprobe; the shared
processor lives in `tools/sprite_animation/`. The archive is an asset handoff,
not a standalone game project. The Godot resource paths resolve within this
repository. Retarget them if moving the assets to another project.

The source video remains unchanged. Fixed ROI/scale/anchor transforms preserve
intentional body motion; no limb rigging, image synthesis or per-frame recentering
was used for this take. Despill only replaces contaminated edge RGB, preserving
alpha. Final effective settings are recorded in each `spec.json` and sidecar.

See `VALIDATION.md` for checks and remaining acceptance work. No live registry,
combat damage, hitboxes or enemy AI were changed by this candidate pass.
