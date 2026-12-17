<!-- section: 5 -->
# HANDOFF: section 5 of 6 closed (Assembly, playtest and self-correction)

Game: `C:\Users\lenovo\Projects\Roblox-Games\PlusOneFling`
Written: 2026-12-17T04:12:42+02:00

A cleared session starts from this file alone. Read it in full, then run:

```bash
python ~/.claude/skills/create-roblox-game/scripts/section.py resume --dir "C:\Users\lenovo\Projects\Roblox-Games\PlusOneFling"
```

## Art redo: "Stud Sky" (2026-12-17, replaces the Candy Sky restyle)
The Candy Sky pass used the wrong vault (OneDrive vault, Cloud Fishing brief). The user pointed to the Mold Evolution repo vault (`C:\Users\lenovo\Downloads\mold-evolution\Roblox`) and said "Redo the art". Logged as an intervention.
- Art direction: `design/art_direction.md`, from the vault's Mold Evolution style notes, colour theory and Stud UI kit. Voxel stud models, saturated flat palette (60/30/10 split, hierarchy by saturation, shade by shifting hue), no faces on props.
- Meshes: `design/stud/fling_stud.py` (Blender headless, uses `mold-evolution/assets/mold/_build/moldkit.py` and `assets/_kit/voxel_stud.py`). Builds 17 props (one Body mesh each) plus dedicated Lobby and FarSide islands, so the lobby is no longer a stretched 30x40 mesh. All share one palette atlas, `FlingStudPalette.png` (rbxassetid://128521083781873). Packed to `work/import/stud_meshes.glb`, imported with Studio Import 3D. New ids are in `assets/meshes/mesh_ids.json`; the Candy Sky ids are in `work/pre_stud/`.
  `python` cannot run it; use: `blender -b --python-exit-code 1 --python design/stud/fling_stud.py -- --out work/stud --preview`
- Map: `bake_mesh_ids.py`, then `restyle_rbxmx.py --ids assets/meshes/mesh_ids.json` with `design/restyle.json`. New `"mesh"` rule: a rule can swap a placement's MeshId, TextureID and InitialSize. 480 placements and 17 templates.
- Lighting: Mold Evolution hub values in `default.project.json` (Future, ClockTime 10.2, StudSky, StudAtmosphere, StudBloom, StudColor). The Candy* effects and SunRays are gone.
- Lobby (`WorldBuilder.luau`): Press Start 2P labels (white, black stroke, upper case), white rim with an aqua spawn pad, a coloured TierDisc on each training pad (VIP gold), white clouds.
- UI: `design/ui/theme_fling.json` uses Stud UI kit values: black stroke 4, PressStart2P, saturated Lime/Gold/Purple/Magenta plates, dark #2B2B2B screens, and a Magenta close X. HUD counters are Lime (power), Gold (wins) and Purple (rebirths). Plates carry the new roblox-ui `studs` pattern (`pattern_studs`, rbxassetid://113133112142686, uploaded with MCP `upload_image`, in `UiIcons.luau`). HUDController resolves `PatternName` the same way as `IconName`.
  - Patterned faces put their labels under `Face/Content/`. The four HUD label paths in HUDController were updated to match `ui_contract.json`.
  - The HoldHint moved to y=680 because the wider font made it cover the Rebirths pill.
- Skill changes made along the way:
  - roblox-ui: `PressStart2P` font plus TTF, `studs` pattern.
  - roblox-map: `restyle_rbxmx.py` gained the `"mesh"` rule and `--ids`.
  - create-roblox-game: `verify_wired.py` accepts `PatternName` as a runtime pointer.
- Verified 2026-12-17 (played at `stud-sky-2`; `stud-sky-3` only moved the HoldHint and was rebuilt and live-probed, not played):
  - `check.py` 4/4 green, `build_ui.py` 12 specs with 0 failures, `validate.py --stage-gate` green.
  - `verify_wired.py` static and live green: 494 MeshParts, 6 ScreenGuis, 29 ImageLabels, 0 EMPTY.
  - Boot prints `stud-sky-2` on server and client; deck check 0 mismatches. HUD values bound in play.
  - Screenshots of the lobby (play) and of Canyon, Glacier, Volcano and Sky (edit camera).
- Not re-verified after the redo: a swing run through ring and gate, the two-player run, Shop/Rebirth/Store opened through the real buttons in play (mockups and verify_ui pass), and the HoldHint at its new height in play. The grass checker is subtle after quantization; check it on a phone.

## Where things are
- `HANDOVER.md` (NEW): the pre-handover matrix, with every row measured or marked UNTESTED.
- `default.project.json`: `TextChatService.ChatVersion = TextChatService` (was the legacy default).
- `src/client/Controllers/HUDController.luau`: `moveChatOffHud()` puts `ChatWindowConfiguration` at Left/Bottom.
- `src/shared/Vfx.luau`: `Vfx.biomes` lava sheet moved from y −70 to −30; glow LightEmission 0.15, transparency peak 0.35; embers 1.3→0.4 studs, LightEmission 0.3.
- `src/client/Controllers/SwingController.luau` (12-16): root velocity held at zero while swinging or flying (HOLD_STILL); `GetVelocity` returns the internal vx, vy.
- `src/server/Services/CourseService.luau`, `src/shared/Core/FlingMath.luau`, `tests/FlingMath.spec.luau` (12-16): the per-sample speed check is replaced by `FlingMath.travelBudget`.
- `src/shared/Config/VfxTex.luau` + `assets/upload/vfx_tex.json` (12-16): all 21 VFX texture ids filled.
- `src/shared/Config/GameConfig.luau`: `SoundEnabled = false` (12-16), Build `s5-assembly-6`.
- `work/wired_report.txt` (edit-mode probe, re-run 2026-12-17) and `work/wired_report_play.txt` (play-mode probe).
- Skill tools: `roblox-vfx/scripts/serve_for_upload.py` (12-16, upload images through MCP upload_image from localhost); `verify_wired.py` probe now accepts the `IconName` pointer.

## Done this section
- Debt #5 healed (12-16): 21/21 VFX textures uploaded, PreloadAsync `Success` 21/21, re-measured 2026-12-17 in a client.
- Integration walk: every id in `mesh_ids.json` (15 meshes) is referenced by `World_baked.rbxmx` or `Props.rbxmx`, and the 5 template meshes are cloned by name in `WorldBuilder`/`RopeController`. Every id in `icons.json` (25) and `vfx_tex.json` (21) appears in `src`. All 12 manifest effects and 5 clips have call sites.
- `verify_wired.py` static + live (edit and play) green: 495 MeshParts, 6 ScreenGuis, 20 ImageLabels deferred to bank entries that resolve, 0 EMPTY, 0 PENDING.
- Two-player playtest (Server + 2 clients): ropes, clips, trails and leaderstats replicate; simultaneous hooks work. Details in HANDOVER.md.
- Solo playtest on the rebuilt place: Shop, Rebirth and Store opened through the real buttons with live values; aura tiers 1–4 and VIP measured; lava (zone 14) and clouds (zone 18) seen on screen.
- Gates: `check.py` 4/4 green (23 specs), `validate.py --stage-gate` green, `build_ui.py` verify_ui 12 specs 0 failures (the rebuild left `src/gui` byte-identical), `run_log.py debts` OPEN 0.

## Decisions and why
- Chat moved to the bottom-left instead of moving the HUD. One setting, no rebuild of the verified HUD. Bottom-left is empty in this HUD on desktop (the left column ends at y 640 of 1080), and the mobile hold/jump controls are bottom-right.
- TextChatService replaces LegacyChatService, which Roblox has retired and which threw a ChatScript SetCore error on every join.
- Lava values were chosen by measuring the camera frame (`WorldToViewportPoint`: the bottom is about y −27 at the side plane) and looking on screen. Additive light over a daytime sky washes out, so emission is low.
- Sound stays off (the user's decision, 12-16); everything needed to turn it back on stays on disk.
- The VIP pad was tested by setting `PassVIP` on the server: pass ownership needs a published place.

## Unproven
- Sound: muted by request, never heard.
- Robux pass and product purchases: need ids from publish.
- DataStore persistence: Studio uses in-memory profiles on an unpublished place.
- Animation smoothness as motion: judged from poses, not a frame capture.
- Gold rope, cloud trail and the Rainbow Rope pass in play: same code path as the tested rows.
- Mobile and gamepad on a real device.
- Animation ids are session-registered until the section 6 upload. They replicated between Studio test clients, but a live server is unproven.

## Debts
- #5 (vfx fallback): FIXED [code] on 12-16 via MCP upload_image. #6 (stall): resolved.
- #7 (intervention, 12-16): the user asked to remove sound. Done with `SoundEnabled=false`; closed resolved.
- #1 (section 2 ProximityPrompt fallback): FIXED [resolved] on 12-16 with a real E keypress.
- `run_log.py debts`: OPEN 0 of 9. #8 and #9 were the two art interventions on 2026-12-17 (the Candy Sky request, then the wrong-vault correction); both are closed by the Stud Sky redo.
- Full-screen control was granted once this session, to start the multi-client test and dismiss two save prompts, then released.

## Ledger

Initialised once in section 1. Never run `init` again.

```bash
python ~/.claude/skills/roblox-build-orchestrator/scripts/run_log.py counter --dir "C:\Users\lenovo\Projects\Roblox-Games\PlusOneFling\build-runs" --run "plus-one-fling"
```

## Place
`place/PlusOneFling.rbxl`, rebuilt with `rojo build` from disk (build `stud-sky-3`) and saved through MCP `save_place` on 2026-12-17. No universe or place minted yet (section 6).

Note: `close_place` raises a save prompt after a playtest. Rebuild with rojo only AFTER the prompt is answered with Don't Save, or a Save will overwrite the fresh build.

## Playtest findings
- Defect, fixed: legacy chat covered the Fling Power panel when open. The chat input bar measured x 16–428, y 4–41 against PowerPanel x 142–372, y 13–98. Now TextChatService, window Left/Bottom, verified in play.
- Defect, fixed: the lava biome was invisible (sheet at y −70, below the frame; additive orange on a bright sky). Now an orange haze under the volcano islands at zone 14.
- Two players: Player1 saw Player2's rope (from `Player2.RightHand.RightGripAttachment`), Hang len 2.00, FlingTumble 0.60, the arc, the fall and the respawn at x≈−40; leaderstats Wins=5 replicated. Both hooked ring 1 at once. Player2's star trail (`76811387241901`) and neon rope (`88700112540199`) seen by Player1.
- Auras: pad2 (90,170,255), pad3 (190,110,255), pad4 (255,140,50), VIP (255,215,70) with `Pad=5`.
- Console: no game-code errors. Noise from Roblox: CoreGui TopBar/PlayerList errors (unpublished local file) and `203785492` "Pop Close Sound" requested by a core script.

## Rules

1. ONE SECTION PER SESSION. Finish this section's whole scope, then stop. Inside a section the skill's 'the run does not stop' rule applies in full; `section.py close N` passing is the only place you stop. Never start the next section's work, even with budget left.
2. STAY INSIDE CLAUDE CODE AND ROBLOX STUDIO. Work through the skills, MCPs and CLIs. No browser-driving tools (browser pane, Chrome), no web-GUI generators. WebSearch and WebFetch inside Claude Code are fine. Screen access is for Roblox Studio only.
3. NOTHING IN STUDIO BY THE USER'S HAND. Never ask the user to place, type, edit or configure anything in Studio, and never ask them to leave Claude Code or Studio. You may ask for: pressing Play or Stop, clicking Publish, approving a tool call, restarting a stuck MCP, or something purely mechanical no API or screen action of yours can reach.
4. LOG INTERVENTIONS AS THEY HAPPEN (run_log.py event --kind intervention): the user writes or edits code, makes a design or art decision (a genre named in the section 1 prompt is the brief, not an intervention), chooses between options, tells you WHAT is wrong rather than THAT something is wrong, or does something in Studio by hand. So never offer options: decide, and say why.
5. TIER 2 FIRST, fallback pre-authorised: take it without asking and log it as a fallback. 30-minute stall rule: one problem eats 30 minutes, fall back, log it, keep moving.
6. EVERY SESSION: ask for Roblox Studio screen access first (a grant does not survive a cleared session). 'Continue with the development of the <genre> game' means `section.py resume --game "<genre>"`: it finds the game and says which section is next.
7. THE LEDGER IS INITIALISED ONCE, in section 1. Every later call passes the --dir and --run recorded in HANDOFF.md. Bracket each ledger stage with start/end.
8. BEFORE CLOSING: save the place, write HANDOFF.md with `section.py handoff N`, replace every placeholder, run `section.py close N`. Then stop and ask the user to approve. Approval is free. If the user asks for changes, make them, log an intervention if they named what was wrong, update HANDOFF.md and close again. When the user approves ("approved", "yes that's all good"), run `section.py approve N` and say it is safe to clear the chat. Do not start the next section.

## Next section: first step
Section 6: Publish (12 publish).
Ask for Roblox Studio screen access, run `section.py resume --game "+1 Fling Power"`, then publish. Ask the user to mint the universe and place by hand (File > Publish to Roblox, a free intervention). Record `publish.universe_id` / `place_id` in `design/game.json`. Then create the 6 passes and 2 products (ids into GameConfig), upload the 5 animations to fill `src/shared/Config/AnimIds.luau`, and check the live server: DataStore save/load, a pass purchase, and the build stamp in the live console.

## Earlier handoffs

- `C:\Users\lenovo\Projects\Roblox-Games\PlusOneFling\design\handoffs\HANDOFF-section-1.md`
- `C:\Users\lenovo\Projects\Roblox-Games\PlusOneFling\design\handoffs\HANDOFF-section-2.md`
- `C:\Users\lenovo\Projects\Roblox-Games\PlusOneFling\design\handoffs\HANDOFF-section-3.md`
- `C:\Users\lenovo\Projects\Roblox-Games\PlusOneFling\design\handoffs\HANDOFF-section-4.md`
