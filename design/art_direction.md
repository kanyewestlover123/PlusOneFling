# 03 Art Direction: "Stud Sky" (2026-12-17, redo)

> Built from the vault in the Mold Evolution repo (`C:\Users\lenovo\Downloads\mold-evolution`, sub-vault `Roblox\`):
> [[Mold Evolution color theory]], [[Stud UI kit (Mold Evolution)]], [[S10 visual quality direction]],
> [[S11 Blender world and plant models]], and Selim's Blender kit (`assets\_kit\assetbuild.py` + `voxel_stud.py`,
> part contract in the `mold-evolution-world-builder` skill, `references\world1-blueprint.md`).
> It replaces the "Candy Sky" direction, which came from the wrong vault (OneDrive / Cloud Fishing). Back to [[00 Roadmap]].

## Target
The bright, vibrant look of current Roblox simulators: sunny, saturated, toy-like, blocky studs, readable from across
the map on a phone. "Make everything 1000x cooler": rewards and progress feel big, text is chunky and outlined.

## Models: voxel stud
- Every prop is modelled as clean shapes in Blender with the Mold Evolution kit (`moldkit`), then redrawn by
  `voxel_stud.py`: stepped voxel geometry, square studs on large faces, flat colours from a palette atlas.
- One textured `Body` per asset, one shared palette texture (`FlingStudPalette.png`), 1 Blender unit = 1 stud.
  Names, sizes and pivots are unchanged from section 3, so the map, ropes, gates and pads still fit.
- No faces on props (Mold Evolution keeps faces for characters only).
- Large island tops are studded checker grass (or the biome's ground) in two close tones.

## Colour rules (from Mold Evolution color theory)
1. **60 / 30 / 10.** Base (sky, island tops) 60 %, support (island sides, gates) 30 %, accent (things you use: hook rings, pads, shop, rebirth) 10 %.
2. **Hierarchy by saturation and value.** Player > hook rings > interactive props > background. Background islands stay softer.
3. **Cool recedes, warm advances.** Island sides and far scenery are cool (periwinkle, aqua, lilac); hook rings and interactive spots are warm or hot (gold, hot pink, orange).
4. **One accent family per area.** Shop = violet deck + hot-pink trim. Training = aqua deck, white rims, tier colours. Rebirth = deep violet, gold, rainbow ring. Hook rings = hot pink + gold.
5. **Shade by shifting hue, never by adding brown or black.** Shadow side = same hue, more saturated, darker, nudged toward blue.
6. **Highlights go warm and light** (toward warm cream), never pure white.
7. **Pastels die under bloom.** Floors use mid-light, saturated colours, not near-white.
8. **Signs:** white text with a black outline; state in green (available) or red (not). No boxes behind world signs.
9. **Glow is for energy, not surfaces.** Neon on rings, runes, crystals and lava cracks only.
10. **Don't oversaturate everything.** Base slightly calmer than the accents.

## Palette
| Role | Hex |
|---|---|
| Grass / grass light (checker) | `#5FCB3E` / `#74D853` |
| Grass cap edge | `#82E25E` |
| Paths / sand | `#FFE6AE` |
| Cliffs (cool, recede) / shade | `#A3B4F7` / `#7E8BE8` |
| Gate trim | `#4FA3FF` |
| Chevrons / gold | `#FFC83D` |
| Shop deck / plinth / riser | `#C7A4FF` / `#FF4FA8` / `#8E5CF5` |
| Training deck / rims | `#6FDDEB` / `#FFFFFF` |
| Hatch-style warm deck / edging | `#FFD147` / `#FF8A3D` |
| Flowers | `#FF5FB3`, `#FFFFFF`, `#FF9A3D`, stems `#3FCB4A` |
| Sign green / red | `#63FF4F` / `#FF4B4B` |
| Tier ramp (low to high) | `#5FCB3E`, `#4FA3FF`, `#8E5CF5`, `#FF4FA8`, `#FF8A3D` |

Biomes (island top / side / shade / accent):
- **Meadow:** grass checker `#5FCB3E`/`#74D853`, sides periwinkle `#A3B4F7`, shade `#7E8BE8`, flowers.
- **Canyon:** sand checker `#FFD36B`/`#FFC24A`, sides coral `#FF9A5C`, shade `#E8607A` (hue-shifted to pink, not brown).
- **Glacier:** snow checker `#EAF6FF`/`#CFE9FF`, sides ice `#7FD3FF`, shade `#4F8DF0`, cyan crystals.
- **Volcano:** violet rock checker `#8E5CF5`/`#7A4CE0`, sides `#6A3FD0`, shade `#4B2FB0`, glowing orange `#FF8A3D` and gold `#FFC83D` lava cracks.
- **Stratosphere:** cloud checker `#FFFFFF`/`#E6F3FF`, sides lilac `#C7A4FF`, shade `#9C7CF0`, gold `#FFC83D` trim.

## Lighting (Mold Evolution hub values)
Brightness 2.6, ColorCorrection Saturation 0.2 / Contrast 0.1, Bloom 0.35 at threshold 0.95, a thin light-blue
Atmosphere with Haze 0.05 so far things stay crisp. Midday sun (ClockTime 14), cool-neutral ambient, no golden-hour tint.

## UI: Stud UI kit
- Plates: back frame in the lip colour, black outside stroke 4, face inset with a vertical gradient (darker top to lighter
  bottom), a 3 px rim, a 50 % stud grid, two white shine strips at -20 degrees.
- Variants: Lime, Magenta, Red, Blue, Gold, Purple, Disabled, Dark, Rainbow. Fling Power = Lime, Wins = Gold,
  Rebirths = Purple, Shop button = Gold, Rebirth = Purple, Store = Magenta.
- Screens: dark `#2B2B2B` panel, 6 px stroke, Rainbow header plate, Magenta X close button.
- Text: Press Start 2P, white, black stroke.
- Motion: hover 1.08, press 0.9, pop 0.35 s, gleam on buttons.

## Checklist
- Squint: areas tell apart by colour blobs alone.
- The thing to use is the most saturated thing near it (hook rings!).
- No brown or grey shadows anywhere.
- Survives the bloom (not washed to white). Check a phone-sized screenshot too.
