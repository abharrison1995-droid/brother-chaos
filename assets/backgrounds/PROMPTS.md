# Background Generation Prompt Set

Generation used the built-in image tool. The existing Butters and Void sprite sheets were supplied as style-only references for the four theme composites; no characters were requested in the environment artwork.

## Shared composite specification

```text
Use case: stylized-concept
Asset type: 2D game environment reference composite for a mobile side-scrolling action-platformer
Style/medium: polished crisp pixel art with clean readable silhouettes, restrained high-detail texture, strong value separation behind small bright character sprites, side-on orthographic platform-game view
Composition/framing: very wide 16:9 establishing view designed to decompose into parallax layers; continuous horizontal environment; gameplay band visually uncluttered
Constraints: no characters, enemies, UI, text, logos, watermark, perspective floor, isometric angle, or baked collision-bearing foreground; coherent lighting across depth
```

## Shared production-layer specification

```text
Use case: stylized-concept
Asset type: production parallax background layer for a 2D side-scrolling mobile game
Input images: the theme reference composite is the exact reference for palette, lighting, pixel density, architecture, and scale
Style/medium: crisp polished pixel art matching the reference composite
Composition/framing: very wide 16:9 side-on orthographic layer with horizontally repeatable edge treatment
Constraints: no characters, enemies, UI, readable text, logos, watermark, playable platforms, or perspective floor; preserve a clear central gameplay readability band
```

Transparent layers additionally requested a genuinely transparent background, clean alpha, and no opaque sky/backdrop fill.

## 01 Moonlit Rooftops

- Composite: moonlit old-town rooftop district at cat scale; indigo night, hazy moon, chimneys, tiled roofs, crooked brick walls, aerials, laundry, sparse warm windows.
- Opaque base: night gradient, stars, moon, clouds, and only extreme-distance rooftop haze.
- Distant: low-contrast rooflines, tiny chimneys, and aerial silhouettes.
- Midground: muted tiled roofs, party walls, chimneys, and sparse warm windows.
- Foreground: restrained close chimney edges, aerials, drainpipes, laundry lines, and rooftop plants as framing elements.

## 02 Neon Market

- Composite: rain-soaked neon night market alley at cat scale; dense facades, awnings, balconies, pipes, cables, lantern shapes, and wet reflections.
- Opaque base: navy storm sky, rain haze, and distant cyan-magenta high-rise glow.
- Distant: low-contrast high-rise silhouettes, aerials, and abstract light clusters.
- Midground: dark shopfronts, balconies, awnings, pipes, vents, and restrained cyan-magenta-orange illumination.
- Foreground: gutters, cables, unlettered lanterns, awning edges, plants, and sparse rain streaks.

## 03 Overgrown Canal

- Composite: abandoned industrial canal reclaimed by plants; factory roofs, brick retaining walls, pipes, gantries, warehouses, ivy, reeds, and small trees.
- Opaque base: pale overcast sage-blue sky, clouds, and barely visible distant factories.
- Distant: hazed factory roofs, chimneys, tanks, utility poles, and gantries.
- Midground: weathered brick walls, warehouse backs, pipes, vents, gantries, ivy, and small trees.
- Foreground: reeds, trailing ivy, leafy branches, pipe edges, waterline plants, and sparse reflection glints.

## 04 Ember Catacombs

- Composite: ancient ember-lit underground feline catacombs; masonry vaults, distant arches, reliefs, broken columns, chains, braziers, and deep recesses.
- Opaque base: charcoal-to-teal cavern darkness, faint stone texture, distant mist, and restrained ember haze.
- Distant: receding vaults, arches, broken stairs, and remote pillars softened by teal haze.
- Midground: masonry arches, feline reliefs, broken columns, alcoves, and distant braziers.
- Foreground: chains, arch edges, pillar fragments, stalactites, ember particles, and brazier silhouettes as framing elements.

