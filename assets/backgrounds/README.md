# BROTHER CHAOS Background Theme Sets

Each numbered theme folder contains the same production layer contract:

1. `00_reference_composite.png` — visual anchor for palette, lighting, scale, and architecture.
2. `01_sky_far_opaque.png` — full-frame opaque base; render first.
3. `02_distant_silhouettes.png` — transparent far-parallax silhouettes.
4. `03_midground_architecture.png` — transparent middle-distance environment.
5. `04_near_foreground.png` — transparent nearest decorative framing layer.
6. `05_layered_preview.png` — QA composite of layers 01–04; useful for selection, not required at runtime.

## Suggested parallax motion

| Layer | Horizontal motion relative to camera | Vertical motion |
|---|---:|---:|
| `01_sky_far_opaque` | 0.00–0.03 | 0.00 |
| `02_distant_silhouettes` | 0.08–0.15 | 0.01–0.03 |
| `03_midground_architecture` | 0.22–0.35 | 0.03–0.06 |
| `04_near_foreground` | 0.65–0.85 | 0.08–0.15 |

All layers are decorative. Gameplay collision, moving platforms, hazards, and damage windows should remain in separately authored Godot scenes.

## Themes

- `01_moonlit_rooftops` — indigo old-town rooftops with sparse amber windows.
- `02_neon_market` — rain-soaked market facades with cyan, magenta, and lantern-orange accents.
- `03_overgrown_canal` — reclaimed industrial brickwork, factories, ivy, reeds, and pale daylight.
- `04_ember_catacombs` — ancient feline masonry, deep teal recesses, chains, and ember-orange light.

The images were generated using the project's Butters and Void sheets as style-only references. No character art is embedded in the runtime layers.
