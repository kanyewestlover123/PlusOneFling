<!-- section: 1 -->
# HANDOFF: section 1 of 6 closed (Research and design)

Game: `C:\Users\lenovo\Projects\Roblox-Games\PlusOneFling`
Written: 2026-12-14T17:08:04+02:00

A cleared session starts from this file alone. Read it in full, then run:

```bash
python ~/.claude/skills/create-roblox-game/scripts/section.py resume --dir "C:\Users\lenovo\Projects\Roblox-Games\PlusOneFling"
```

## Where things are
- `design/game.json` - the contract (core loop, 11 systems, config tunables, 23-section plan, asset plan of 8 entities / 51 assets)
- `design/research.md` - market research with live Roblox numbers and sources
- `design/map.json`, `meshes.json`, `ui.json`, `animations.json`, `vfx.json`, `sfx.json` - stage specs, no TODO
- `build-runs/plus-one-fling/` - the ledger
- Obsidian vault `C:/Users/lenovo/OneDrive/Documents/Obsidian Vault/+1 Fling Power/`: `00 Roadmap.md` (the six sections in order, with checkboxes - UPDATE IT AT EVERY SECTION CLOSE), `01 Research.md`, `02 Design.md` (regenerated from game.json)
- Scaffold from new_game.py (src/, tests/, lune/, default.project.json, BUILD.md) - untouched, no game code yet
- Studio: nothing (section 1 needs no place)

## Done this section
- preflight.py: every required check passed; degraded = Open Cloud key unset, Kaggle off (by policy)
- Research: ~120 Roblox universes pulled from the omni-search + games + votes APIs on 2026-12-14 ~14:30 UTC; game-pass ladders for 4 competitors
- validate.py: "contract valid", 23 plan sections answered, 0 declined, 0 unaddressed, 0 TODO
- ledger: market-research 2m ok, design-spec 4m ok

## Decisions and why
- Genre = +1 incremental on a one-tap side-view swing (user's brief, from the recordings they supplied). Mechanic only is taken from the reference; no character/art/UI/names.
- Stat = Fling Power (launch multiplier you see in every throw), not a growing body part: differentiates from +1 Tongue Swing / +1 Spider Arm.
- Zones gated PHYSICALLY by end-of-zone gaps sized from each zone's power threshold, not by walls: the stat is felt, and the map prover can check it.
- Progression, shop and datastore are IN scope (skill default lists them out) because a +1 game without saving and rebirths has no loop. Pets, crates, race event, global boards, trading, second world, dailies are OUT (see out_of_scope).
- No paid random items: avoids PolicyService/odds work; every cosmetic is bought directly.
- Player's own R15 avatar, no mascot. Lobby walking with Humanoid; course locked to Z = 0.
- Monetisation prices copied from the competitor ladder in research.md (2x Power 49 ... VIP 199).
- Obsidian notes go to the main vault in a per-game folder, matching how Cloud Fishing / Siege Engine are kept there.

## Unproven
- Every config number is a starting value; nothing is balanced. Zone thresholds 10 x 3^(n-1) look too steep (Zone 20 = 1.16e10 power) - Section 2's FlingMath balance sim must set them.
- That a side-plane pendulum swing feels good on a Roblox Humanoid character - first thing to prove in Section 2.
- Input Action System / Server Authority choices not yet checked against get_best_practices (Studio was not running).
- CCU numbers are one sample at a weekday trough.

## Debts
- Interventions: 0. Fallbacks: 0. Stalls: 0.
- External: ROBLOX_API_KEY unset (needed for publish in section 6, and for Open Cloud uploads in section 3 unless the no-upload route is used). Universe/place not minted.

## Ledger

Initialised once in section 1. Never run `init` again.

```bash
python ~/.claude/skills/roblox-build-orchestrator/scripts/run_log.py counter --dir "C:\Users\lenovo\Projects\Roblox-Games\PlusOneFling\build-runs" --run "plus-one-fling"
```

## Place
No place yet. Section 2 creates it with `rojo build` and saves it to disk in the project folder before any Studio work. Universe/place ids: not minted.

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
Section 2: Code and the playable loop (3 code, 4 map BLOCKOUT only, then play the loop on placeholder art).
1. Ask for Roblox Studio screen access. 2. `section.py resume --game "fling" --expect 2`. 3. Read this file and design/game.json. 4. list_roblox_skills + get_best_practices (input, data, server authority). 5. Load the roblox-code skill and run its gates on the scaffold, then write Shared/Core/FlingMath.luau with lune specs and a balance sim BEFORE any service.
