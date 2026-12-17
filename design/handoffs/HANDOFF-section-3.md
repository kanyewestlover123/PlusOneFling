<!-- section: 3 -->
# HANDOFF: section 3 of 6 closed (World and visuals)

Game: `C:\Users\lenovo\Projects\Roblox-Games\PlusOneFling`
Written: 2026-12-15T02:34:16+02:00

A cleared session starts from this file alone. Read it in full, then run:

```bash
python ~/.claude/skills/create-roblox-game/scripts/section.py resume --dir "C:\Users\lenovo\Projects\Roblox-Games\PlusOneFling"
```

## Where things are
- Map: `assets/map/World_baked.rbxmx` -> `Workspace.World` (decks `World.Solid`, 480 dressing MeshParts); prover report `work/map/report.json`, plan `work/map/plan.png`.
- World builder: `src/server/World/WorldBuilder.luau` (replaces `Blockout.luau`, archived at `design/handoffs/Blockout.section2.luau.txt`) -> `Workspace.Lobby` (Spawn, Pads/Pad1-4, VipPad, RebirthAltar, ShopStall) and `Workspace.Course` (Gates/Gate1-21, Rings/1-80). Called from `src/server/Services/CourseService.luau`.
- Meshes: `assets/meshes/manifest.json` (15 assets), `assets/meshes/mesh_ids.json` (mesh/texture ids), `assets/meshes/Props.rbxmx` -> `ServerStorage.Props` (15 templates). Upload pack `work/import/fling_meshes.glb`; palette `assets/upload/FlingPalette.png`.
- UI: `src/gui/*.model.json` (HUD, HoldHint, ZoneToast, ShopScreen, RebirthScreen, StoreScreen -> StarterGui), builders and PNGs in `design/ui/build/`, specs in `design/ui/specs/`, generator `design/ui/gen_ui_spec.py` + `design/ui/build_ui.py`, contract `design/ui_contract.json`, mockup sheet `assets/ui/mockup.png`.
- Icons: `assets/upload/icons.json` (25 Image ids) -> `src/shared/Config/UiIcons.luau`.
- Client: `src/client/Controllers/HUDController.luau` (drives all 6 screens), `src/client/Controllers/SwingController.luau` (hooks also see `World.Solid`).
- Config: `src/shared/Config/GameConfig.luau` (`CourseZonesBuilt = 20`, `Build = "s3-world-3"`). Project: `default.project.json` (World + ServerStorage.Props). `.styluaignore` (Packages, generated UI builders).
- Contract: `design/game.json` stages map/meshes/ui = done with artifacts; asset_plan rope/trail icon rows split per item.
- Skill scripts added: `roblox-3d-model/scripts/pack_for_import.py`, `roblox-map/scripts/bake_mesh_ids.py`, `roblox-ui/scripts/icons_to_glb.py`. Skill scripts edited: `roblox-ui/scripts/verify_labels.py` (path-bound labels), `roblox-ui/scripts/ui_build.py` (text strokes Contextual), `create-roblox-game/scripts/validate.py` (list mesh manifests, uploaded runtime icons).

## Done this section
- Full 20-zone course over 5 biomes plus the Far Side, dressed with real meshes: map prover PASS on every check (`work/map/report.json`); in play `[WorldBuilder] 20 zones, 80 rings, deck check: 0 mismatches` and `[CourseService] world built: 20 zones, landing at x=22833`.
- 15 meshes uploaded via Studio Import 3D: probe found 480 MeshParts with 0 empty MeshIds, 15 templates, every size equal to the manifest's `bounds_studs`.
- 6 ScreenGuis wired by contract path: `verify_ui.py` 12 specs 0 failures, `verify_labels.py` 21/21 referenced, `verify_icon_wiring.py` every ImageLabel resolves; 25 icons PreloadAsync Success.
- Code gates (`roblox-code/scripts/check.py`): rojo build, lune specs, selene and stylua all green at s3-world-3.
- Solo playtest at s3-world-2/3, driven through real input (keyboard Space, mouse clicks on the real buttons): walk to the edge and gate 1 credited (+5 Wins, server log `crossed gate 1 +5 wins`); hold and release on ring 1 flung to x=627 crossing zones 2 and 3, toasts `ZONE 2 REACHED! +8 Wins` and `ZONE 3 REACHED! +12 Wins`; HoldHint shown while hooked and hidden in flight; fall respawns at the lobby (x=-40).
- Shop: walk-up opened it; balance 40, 4 ropes with icons and prices, Basic equipped; clicking Buy on Jungle Vine took the balance to 0 with toast `Bought Jungle Vine!` and the row showed EQUIPPED.
- Rebirth: page read x1 -> x1.5, `Unlocks the x5 training pad!`, cost 500, button `NEED WINS`; with 600 Wins it read `REBIRTH!`; clicking it gave Rebirths 1, Wins 100, power reset, page x1.5 -> x2.25 at 1.2K.
- Store: 6 passes and 2 boosts render with icons and Robux prices; Buy shows toast `<item> is not on sale yet` above the page (screenshot at s3-world-3).
- Text fixed in play: labels render TextScaled (PowerLabel bounds 31 px instead of 8 px).

## Decisions and why
- Meshes and icons go through Studio Import 3D, not Open Cloud: no API key, and the MCP asset scopes stay locked until the place is published. Same account, same assets (recorded in memory `mesh-route-import-3d`).
- All meshes share one painted palette texture: one Image upload, consistent colour across biomes.
- MeshIds are baked into `.rbxmx` (`bake_mesh_ids.py`) because MeshId cannot be set from a script or synced through `.model.json`.
- `WorldBuilder` clones lobby and course props from `ServerStorage.Props`, and a missing template warns and becomes a magenta box, so a missing mesh shows up loudly.
- Gates are non-colliding meshes: the run passes through them and the server credits the crossing by position.
- `TextScaled` is re-asserted by HUDController at startup, because the flag measured false after `rojo build` despite `true` in the source.
- Text strokes use ApplyStrokeMode Contextual, fixed in the emitter, so every future UI gets it.
- ZoneToast DisplayOrder 20 (above the pages at 10), so purchase feedback shows over an open Shop or Store.
- Pad billboards are sized in studs, not pixels, so distant pads shrink and stop covering the HUD hint.
- Rope and trail icon rows in `asset_plan` name each icon, so the stage gate checks every one.

## Unproven
- Two-player play: UNTESTED (solo only this section).
- Touch and gamepad input on the new screens: UNTESTED.
- Real purchases (passes and boosts have no ids until publish, section 6): UNTESTED.
- DataStore persistence (Studio uses in-memory profiles): UNTESTED.
- Sound: none exists yet (section 4).
- A full run to the Far Side (x=22833) with real power: UNTESTED; only zones 1-3 were reached in play.
- Trails tab rows and the Rainbow Rope pass grant: opened in code, not clicked in play.
- Console line `ContentId rbxassetid://203785492 ... Asset type does not match` appears at client start. The id is not in the project or the game tree; probably a Roblox core or avatar asset. Unexplained.

## Debts
- #2 fallback (3d-meshes): Import 3D instead of Open Cloud upload. Closed `external`, a designed route.
- #3 fallback (ui): icons through Import 3D of a plane GLB. Closed `external`.
- #4 stall (3d-meshes): no-key upload blocker carried over from the earlier session (the ledger shows ~8h55m on map/3d-meshes/ui across both sessions). Closed `resolved`.
- #1 fallback from section 2 (ProximityPrompt not triggerable by injected E; walk-up trigger added) is still OPEN; re-check the prompt in the section 5 two-player playtest.
- Interventions this section: none. The user's only input was approving the start and the Import 3D route; no design or art choices.

## Ledger

Initialised once in section 1. Never run `init` again.

```bash
python ~/.claude/skills/roblox-build-orchestrator/scripts/run_log.py counter --dir "C:\Users\lenovo\Projects\Roblox-Games\PlusOneFling\build-runs" --run "plus-one-fling"
```

## Place
`place/PlusOneFling.rbxl` (local file), rebuilt from Rojo at Build `s3-world-3` and saved through MCP `save_place` on 2026-12-15. Not published; no universe or place ids are minted yet (section 6).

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
Section 4: Motion and sound (7 animation, 8 vfx, 9 sfx).
Ask for Roblox Studio screen access, then run `python ~/.claude/skills/create-roblox-game/scripts/section.py resume --dir "C:\Users\lenovo\Projects\Roblox-Games\PlusOneFling" --expect 4`. Start with `design/animations.json` (planned: Hang, FlingTumble, Land, ZoneCheer, TrainIdle), `design/vfx.json` (ReleaseBurst, SpeedLines, RopeTextures, TrailSet, HookSpark, RingGlow, ZoneCrossConfetti, LavaGlow, CloudDrift, TrainingAura, RebirthNova) and `design/sfx.json` (14 roles, release_whoosh ... purchase). `run_log.py start --stage animation` (also vfx, sfx) before the work. Mesh or image uploads still go through Import 3D (no key).

## Earlier handoffs

- `C:\Users\lenovo\Projects\Roblox-Games\PlusOneFling\design\handoffs\HANDOFF-section-1.md`
- `C:\Users\lenovo\Projects\Roblox-Games\PlusOneFling\design\handoffs\HANDOFF-section-2.md`
