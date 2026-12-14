# Map references - what each one changed (2026-12-14)

Downloaded with curl from Openverse search results and LOOKED AT before any geometry.
Licences as reported by Openverse; these are internal design references, not shipped art.

| file | source | licence |
|---|---|---|
| meadow_floating_islands_b.jpg | Sketchfab thumbnail "Floating Islands 3ds" (media.sketchfab.com/models/e9972803...) | CC BY |
| meadow_floating_islands.jpg | Sketchfab thumbnail "Floating Islands" (media.sketchfab.com/models/ca31c779...) | CC BY |
| canyon_corona_arch.jpg | Flickr 52482742741 "Corona Arch (west of Moab, Utah)" | CC BY |
| glacier_perito_moreno.jpg | Flickr 6484041807 "Iceberg floating in front of Perito Moreno" | CC BY-SA |
| volcano_lava_field.jpg | Flickr 15179682216 "Lava Field 5" | CC BY |
| strato_balloon_clouds.jpg | Flickr 16258781779 "Hot Air Balloon" (sunset flock) | CC BY |
| strato_cloud_layers.jpg | Flickr 118024748 "Between Cloud Layers" | CC BY-NC |

## Meadow - meadow_floating_islands_b.jpg (low-poly floating islands)
1. **The grass is a thick LIP on top of an inverted rock cone**, not a flat top on a block. So the deck
   slab stays a 6-stud Grass-material part (it IS the lip) and the island mesh hangs under it with its
   top flush against the deck's underside (y = -6), not wrapped around the deck.
2. **The cone is about as deep as the island is wide for small islands (18 deep under 30 wide here),
   shallower for big ones.** Kept the measured 18-stud body under 30-stud decks; the background
   islands scale UNIFORMLY (1.0-2.0x near, 3.0-4.5x far) so big ones stay proportionally shallow.
3. **Trees crowd the BACK of each island in dense rows and leave the front open.** Every background
   prop is placed in the back 70% of its island's top (z toward -Z), and nothing stands on the camera
   side of the swing plane at all (P17 camera_zone*).
4. **Islands float at staggered heights, small ones higher.** Background island tops are drawn from
   y in [-45, +12] near and [-90, +25] far, never a row at one height.
5. **One pale boulder accents the big island among the trees.** Not copied (no meadow rock mesh in the
   set); noted as a want for the mesh stage.
6. meadow_floating_islands.jpg (stylised cube islands): props are SMALL against the island (a tree is
   ~1/6 of the island's width) and loose rock fragments float around islands. Lobby trees are
   0.6-1.0x (6.7-11.2 studs) against a 120-stud lobby; floating debris is left as a want.

## Canyon - canyon_corona_arch.jpg
1. **The arch spans about 2x its height, legs thick, base flared** - matches the measured
   CanyonRockArch (30.5 x 21.6 x 9.9); used at 0.47-1.47x near and 1.4-2.2x on far islands, always uniform.
2. **The opening must be seen THROUGH**, so arches are only placed at yaw 0 or 180 (opening faces the
   +Z camera), never at a random yaw where the span would be edge-on.
3. **The arch stands among rounded slickrock masses, not alone on a plane.** One arch per background
   canyon island, standing on it, with the island body below and other islands beside it.
4. **Colour is orange-red with darker vertical streaks; the ground is pale tan.** Canyon decks are
   Sandstone (235,192,138) = the manifest's canyon_tan, so the deck reads as the pale ground and the
   meshes carry the saturated rock.

## Glacier - glacier_perito_moreno.jpg
1. **An ice front is a long SERRATED wall of spires of varied height (1x-2x), not a row of equal
   crystals.** GlacierCrystal clusters use 3-6 crystals per island at 0.7-1.6x scale.
2. **Floating ice is LOW and WIDE (about 3:1).** The glacier islands' flat tops carry the crystals; no
   tall ice is placed in front of the plane.
3. **Ice is white on top, blue in the cracks.** Glacier decks are Glacier material in near-white
   (223,244,255) so the blue lives in the meshes, not in a blue deck.

## Volcano - volcano_lava_field.jpg
1. **Volcanic ground is near-black, desaturated grey-brown, LOW and ropey - not red.** Volcano decks are
   Basalt (87,80,90); the glow is left to the meshes' small lava_orange areas (3-4% of their surface).
2. **Relief is mostly low with the occasional jagged spire.** Boulders are 0.6-1.5x, 2-4 per island,
   so the silhouette stays low.
3. **Tiny yellow-green sprouts are the only colour accent.** Noted for the mesh stage; not built.

## Stratosphere - strato_balloon_clouds.jpg, strato_cloud_layers.jpg
1. **Balloons come in loose flocks at many distances; their SIZE spread (about 3x) is what reads as
   depth.** SkyBalloon at 0.5-1.6x, 1-3 per stop, z from -35 to -255, y from 15 to 150.
2. **The cloud sea is a flat floor far below, with a single silhouette above it.** Islands get sparser
   and the cloud layer is a lighting item (Clouds under the islands), proposed in design/lighting.json;
   not geometry.
3. **Sunset backlight makes silhouettes, not detail.** Stratosphere lighting proposal is golden_hour.
