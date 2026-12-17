# 03 Art Direction: "Candy Sky" (2026-12-17)

> Built from [[Cloud Fishing — Art Direction Brief (2026-11-18)]] (source: `cloud-fishing/docs/art-pass/ART_BRIEF.md`) and the cute Blender kit (`cloud-fishing/islands/_lib/cf_lib.py`). Back to [[00 Roadmap]].

## Why this exists
The section 3 build read as "atrocious": Roblox's realistic Grass/Ice/Basalt materials on cartoon decks, a grey concrete spawn slab, faceted low-poly props in steel greys, and **no lighting setup at all** (Studio defaults). The vault already had an art brief that fixed exactly this for Cloud Fishing and it was not used. Redo, childish, cute and bubbly.

## Direction
A floating sweet-shop sky at golden hour. Every island is a little cake floating on clouds. Everything is round, soft and squishy like a bath toy. No sharp rock, no metal, no realistic texture anywhere.

- **Shape:** spheres, capsules, rounded bevels, puffy cloud bottoms. Smooth shading. Gems may keep facets.
- **Faces:** the cf_lib look: two tall black eyes with a white glint, pink blush, small smile. On trees, clouds, boulders, crystals, balloons and the rebirth star. Faces look at the camera (Roblox +Z = Blender +Y).
- **Materials:** SmoothPlastic only, Neon for glows. Never Grass/Ice/Basalt/Sandstone/Marble textures.
- **Islands:** frosting top, cream drip band, cake body, cloud puffs underneath.

## Palette (from the brief, plus pastels)
| token | hex | use |
|---|---|---|
| Ink | #1E2A4A | text, eye outlines |
| Cream | #FFF8EC | cards, frosting drips, paths |
| Sky | #4FB6FF | accent, headers |
| Lagoon | #27C4B4 | water, mint accents |
| Sunset | #FF8A5B | warm accent |
| Honey | #FFC53D | Wins, gold, glows |
| Leaf | #5CCB6E | buy / confirm |
| Berry | #FF5D7D | close, rebirth |
| Grass | #8ED16B → #6DBE5A | meadow frosting |
| Bubblegum | #FF9EC7 | candy, blush |
| Lilac | #C9A8FF | rebirth, crystals |
| Butter | #FFE680 | sand, highlights |

Biomes: Meadow = mint frosting on cookie cake; Canyon = apricot/peach layered candy; Glacier = snow frosting on sky-blue ice cake; Volcano = plum cake with glowing tangerine and pink lava drips; Stratosphere = white cloud cakes with gold trim.

## Lighting
Golden hour from the brief: ClockTime 17.1, warm sun, cool ambient, Future, ShadowSoftness 0.25, Atmosphere haze 1.6 / density 0.32 warm, Bloom 0.45 threshold 1.8, ColorCorrection +4% contrast, +0.05 saturation, warm tint. Pastel cloud layer under the course.

## UI
Paper-cream cards (#FFF8EC), Ink text, Fredoka One for titles and big numbers, 18 px card corners, 14 px buttons, soft drop shadow and a darker 4 px "lip" under every button. No thick black outlines, no gloss swooshes.
