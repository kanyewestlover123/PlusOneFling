<!-- section: 2 -->
# HANDOFF: section 2 of 6 closed (Code and the playable loop)

Game: `C:\Users\lenovo\Projects\Roblox-Games\PlusOneFling`
Written: 2026-12-14T17:33:15+02:00

A cleared session starts from this file alone. Read it in full, then run:

```bash
python ~/.claude/skills/create-roblox-game/scripts/section.py resume --dir "C:\Users\lenovo\Projects\Roblox-Games\PlusOneFling"
```

## Where things are
- `src/shared/Config/GameConfig.luau` - every tunable (authoritative; `design/game.json` config mirrors it)
- `src/shared/Core/FlingMath.luau` - pure rules: multiplier, swing step, hook/canHook, release, attemptX/reach, gap widths, layout, zones, Wins, rebirth, gain rate, `short()`
- `src/shared/Core/Profile.luau` - save shape + sanitize/migrate + receipts
- `src/shared/Net.luau` - 11 remotes declared (Hook, Release, Fell, Respawn, Rebirth, ShopBuy, ShopEquip, BuyPass, BuyProduct, TutorialFlag, Toast)
- `src/server/Services/` - DataService, PowerService, TrainingService, CourseService, RebirthService, ShopService, MonetizationService, DevService (Studio-only `ServerStorage.FlingDev` BindableFunction)
- `src/server/World/Blockout.luau` - runtime placeholder world: `Workspace.Lobby` (Island, Spawn, Pads/Pad1-4 + VipPad, RebirthAltar, ShopStall) and `Workspace.Course` (Solid/PlatformN, Rings/<index> with RingIndex + RopeAttach, Gates/GateN). Section 3's map must keep these names/attributes
- `src/client/Controllers/` - SwingController, CameraController, RopeController, HUDController (placeholder UI built in code)
- `tests/FlingMath.spec.luau` (17 specs), `tests/Profile.spec.luau` (4) ; `lune/sim.luau` - balance sim (`lune run lune/sim -- Key=value` to sweep)
- `default.project.json` - Workspace.Gravity = 140
- `place/PlusOneFling.rbxl` - the place, rebuilt from disk with `rojo build`
- Skill change: `~/.claude/skills/roblox-code/references/patterns.md` + section on the Studio-only dev hook, attribute motion recorder, character_navigation camera quirk

## Done this section
- All 11 contract systems written. `check.py`: rojo build PASS, 21/21 lune specs PASS, selene PASS, stylua PASS (build s2-loop-5)
- Balance from `lune run lune/sim` (free player, best pad, a run every 45 s, rebirth when affordable): gate 5 at 1 min, gate 8 at 16 min, gate 10 at 26 min, gate 20 at 18 h, Far Side at 29.5 h; 15 rebirths in 60 h; course 22,834 studs to Far Side
- Spec "playing the real swing" runs the client's own hook/swing/release/flight maths at every zone's last ring: lands on the next platform at the threshold, short of it one zone below (all 19 gaps)
- Spec "no hook ever launches backwards" proven RED with the old 150deg cap, GREEN at 88deg
- Studio playtests (solo, 5 rounds) - see Loop playtest

## Decisions and why
- Multiplier is a power law `(1+power)^0.1168`, not the planned log: a log flattens, and the first sim had Zones 19 and 20 with identical gaps. 0.1168 = ln1.25/(2 ln2.6) so every threshold buys the same relative range.
- Thresholds 10 x 2.6^(n-1) (was 3^n: Zone 20 at 1.16e10 never reached in a 60 h sim). Rebirth cost 500 x 2.4^n. Rebirth gain bonus COMPOUNDS (x1.5 each): linear stacking stalled the late game.
- Swing is an ASSISTED pendulum driven by the client (pumps to SwingSpeedCap 72), not Roblox physics: gap widths come from FlingMath, so the motion must be FlingMath's. Hooking clamps speed to the cap so chained releases cannot compound.
- Gaps are sized from `FlingMath.reach` (simulated standard swing), not level-ground range: the release height made Zone-1 power clear Zone 2's gap.
- Meadow gaps (Zones 2-4) separate only 4-5% (rope geometry offset dominates at low speed); accepted as a skill reward in the teaching biome. From Zone 5 the margin is >=5% (spec), settling at 11%. The server also refuses a gate past a gap to a player below half that gap's threshold.
- canHook: ring must be above the character and not behind it; swing angle capped at 88deg - both from a measured backwards fling.
- Server Authority NOT used: needs a manual Studio Workspace setting (rule 3) and conflicts with a client-driven swing. Instead the server owns every consequence: gates/Wins from 0.2 s position samples, teleport check against the player's own max launch speed, hook range validation, falls.
- Input Action System for the one button (MouseLeftButton, Space, ButtonA, ButtonR2, full-screen touch UIButton shown only when PreferredInput is Touch). It worked first time; the UIS fallback in the code never ran.
- Blockout built at runtime by the server from FlingMath.layout (5 zones + landing) so the gaps a player meets are the gaps the specs prove. Section 3 replaces it with the proven map.
- In unpublished Studio the DataStore is unreachable, so DataService uses in-memory profiles there (logged); a live server kicks rather than give a blank profile.
- Lobby stations open their screen on walk-up and close it on walk-away; the ProximityPrompt stays as a second way in.
- Studio sync = `rojo build` + close/reopen the place file through MCP (no Rojo plugin clicking).

## Unproven
- Two-player test: rope replication to other clients, player-player non-collision, two players' runs at once - UNTESTED (MCP start_stop_play is solo)
- Touch and gamepad input bindings - UNTESTED (keyboard Space only; mouse click not exercised on the course)
- A perfectly timed human chain through Zone 1 at low power - not achieved by the keyboard bot (it reached x=273, the Zone 2 platform edge, and fell); the gating promise is carried by the real-swing spec, and Zone 2-3 crossings were played at power 2000
- DataStore save/load, session lock, BindToClose - UNTESTED (needs a published place)
- Game passes, ProcessReceipt, Zone Skip, Power Boost - UNTESTED (ids are 0 until section 6); only the "not on sale yet" path was played
- Auto-Swing and Rainbow Rope pass effects - UNTESTED
- Trails on the character - UNTESTED in play (no trail bought)
- ProximityPrompt E key at stations - did not trigger with injected input; unknown whether a real key press does
- Kill-plane fallback (server respawns after 3 s without a client report) - not exercised; client Fell path was
- Swing feel: speed, camera framing and arc look were never judged by a human

## Debts
- Interventions: 0. Stalls: 0.
- Fallback: ProximityPrompt did not appear for injected E -> walk-up station trigger added (prompt kept). Healed in function; the prompt itself is an UNTESTED row above.
- Fallback: Studio sync by rebuild + reopen rather than the Rojo plugin. Works; section 5 assembly may connect `rojo serve` if live sync is needed.
- Known small debt: ProcessReceipt grants then waits for autosave (up to 60 s) before the receipt id is persisted; save immediately after a grant in section 5/6.
- External (from section 1): ROBLOX_API_KEY unset; universe/place not minted.

## Ledger

Initialised once in section 1. Never run `init` again.

```bash
python ~/.claude/skills/roblox-build-orchestrator/scripts/run_log.py counter --dir "C:\Users\lenovo\Projects\Roblox-Games\PlusOneFling\build-runs" --run "plus-one-fling"
```

## Place
`C:\Users\lenovo\Projects\Roblox-Games\PlusOneFling\place\PlusOneFling.rbxl`, saved 2026-12-14 at section close (build s2-loop-5, rebuilt from disk with `rojo build -o place/PlusOneFling.rbxl`). The world is built at runtime, so the place in edit mode holds only scripts. Universe/place ids: not minted.

## Loop playtest
Solo Studio playtests, build stamps s2-loop-1..5 seen in Output each time. Measured through `ServerStorage.FlingDev:Invoke("state")` and client probes:
- Boot: both stamps print; `blockout built: 5 zones`; profile loads (memory mode)
- Power ticks: 22 power after ~22 s at rate 1
- Walk to the edge: gate 1 credited by the server (+5 Wins), side camera switches to Scriptable
- HOLD Space near ring 1: hook accepted by the server (Character.HookRing = 1), rope Beam attached to ring 1, hint "RELEASE to fling!"; holding parks the swing at the 88deg cap (x=139, y=38)
- Early release at ~33 power: launch 84 studs/s (FlingMath predicts 56 x 1.51); fall -> Fell -> respawn at lobby spawn, run reset, best distance 106 recorded
- Chained holds at ~70 power: flew to x=273 (Zone 2 platform edge), fell, respawned
- Power set to 2000: one release from ring 1 flew 503 studs, gates 2 and 3 credited (Wins 5+8+12=25, matches FlingMath.winsForGate)
- Rebirth through HUD buttons with 600 Wins: Wins 100, power 0, rebirths 1; Rebirth screen reads "x1 -> x1.5" (after the short() fix)
- Pad 2 (x5, Rebirth 1): rate 7.5/s, HUD shows "+7.5/s (training pad)" after the fix
- Shop via HUD: bought Jungle Vine 40 Wins -> 60 Wins, equipped, toast "Bought Jungle Vine!"
- Store via HUD: 2x Power -> toast "2x Power is not on sale yet"
- Walk-up Shop stall opens Shop; walking away closes it
- Console clean of game errors on s2-loop-5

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
Section 3: World and visuals (4 map (full), 5 meshes + colour + materials, 6 ui).
1. Ask for Roblox Studio screen access. 2. `python ~/.claude/skills/create-roblox-game/scripts/section.py resume --game "fling" --expect 3`. 3. Read this file, `design/map.json` and `src/server/World/Blockout.luau` (its names/attributes are the contract the real map keeps). 4. `run_log.py start --stage map`, load the roblox-map skill, and make the side-view reference image per biome before any geometry; the map spec's gaps must come from `FlingMath.layout(cfg, 20)` (print it with a lune one-liner), and the prover must use Gravity 140 and the reach numbers from `lune run lune/sim`.

## Earlier handoffs

- `C:\Users\lenovo\Projects\Roblox-Games\PlusOneFling\design\handoffs\HANDOFF-section-1.md`
