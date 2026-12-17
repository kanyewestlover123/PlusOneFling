<!-- section: 4 -->
# HANDOFF: section 4 of 6 closed (Motion and sound)

Game: `C:\Users\lenovo\Projects\Roblox-Games\PlusOneFling`
Written: 2026-12-15T08:45:42+02:00

A cleared session starts from this file alone. Read it in full, then run:

```bash
python ~/.claude/skills/create-roblox-game/scripts/section.py resume --dir "C:\Users\lenovo\Projects\Roblox-Games\PlusOneFling"
```

## Where things are
- Animation: `design/anim/{Hang,FlingTumble,Land,ZoneCheer,TrainIdle}.json` (clip specs with checks), `src/shared/Anim/Clips.luau` (generated), `src/shared/Anim/AnimBuild.luau` (builds and registers KeyframeSequences), `src/shared/Config/AnimIds.luau` (uploaded ids, empty), `work/anim/verify.lua`, `work/anim/r15_pose_strip.luau`, `assets/animations/manifest.json`.
- VFX: `src/shared/Vfx.luau` (every effect), `src/shared/Config/VfxTex.luau` (texture ids + built-in fallbacks), `assets/vfx/tex/*.png` (21 textures), `work/import/vfx/vfx_*.png` + `work/import/fling_vfx.glb` (packed for Import 3D, not yet imported), `assets/vfx/manifest.json`, contact sheets `work/vfx_cosmetic_sheet.png`, `work/vfx_trails.png`.
- SFX: `design/sfx.json`, `work/sfx/` (candidates, probe, report.txt measured, manifest), `src/shared/Config/SoundBank.luau`, `src/shared/Sfx.luau`, `assets/sfx/manifest.json`.
- Wiring: NEW `src/client/Controllers/FeedbackController.luau` (all animation/VFX/SFX triggers). Edited `src/client/Controllers/SwingController.luau` (root tilts along the rope while swinging), `src/client/Controllers/RopeController.luau` (rope from RightGripAttachment, `Vfx.ropeStyle`), `src/server/Services/ShopService.luau` (`Vfx.trail` server-side), `src/server/Services/TrainingService.luau` (VIP pad sets Pad=5 not 0), `src/shared/Config/GameConfig.luau` (Build `s4-motion-1`).
- Studio at runtime: `workspace.BiomeVfx` (lava under zones 13-16, cloud banks for 17-20), `Workspace.FlingRope` beam, `HumanoidRootPart.{SpeedLines,TrainingAura,WinTrailA0/A1,WinTrail}`, one-shot `Terrain.VfxSpot` attachments, Sounds under SoundService / root.
- Skill tools added: `roblox-animation/scripts/r15_clip.py`, `roblox-animation/scripts/luau/{r15_anim_build,r15_pose_strip}.luau`, `roblox-vfx/sim/tex/make_cosmetic_tex.py`, `create-roblox-game/scripts/luau/fx_recorder.luau`; `roblox-sfx/scripts/find_sfx.py` gained multi-query + licensed-creator preference + franchise penalty; the sfx scripts now print UTF-8.

## Done this section
- 5 R15 clips authored as JSON. `r15_clip.py --verify` in edit mode: VERDICT PASS 17/17 checks. Measured lengths FlingTumble 0.60, Hang 2.00, Land 0.45, TrainIdle 1.60, ZoneCheer 0.90. A side-on pose strip was read frame by frame.
- 14/14 sound roles picked from the Creator Store; each measured in Studio (IsLoaded + TimeLength) in `work/sfx/report.txt`.
- 21 VFX textures generated (library + 10 cosmetic: rope/vine/chain/neon cable, 3 trails, confetti, aura wisp, cloud bank); 12 effects in `Vfx.luau`.
- Gates: roblox-code check.py all green (rojo build, 21 lune specs, selene, stylua); `validate.py --stage-gate` green.
- Playtest 2026-12-15 (solo, Studio, build stamp `s4-motion-1` on server and client). A client-side recorder logged each of these firing:
  - hook: Hang + hook_attach + rope_creak loop + HookSpark at the ring (100,38); root tilted toward the ring (up = -0.69, 0.72);
  - release: FlingTumble + release_whoosh + wind_air loop + ReleaseBurst at the hand;
  - flight: SpeedLines on while fast; RingGlow on the HOLD target (ring 1 on the ground, ring 3 in flight);
  - landing at x=308 on the zone-2 deck: Land + land_thud + LandDust (smoke at the feet);
  - fall: fall_whoosh, then music_course crossfades to music_lobby;
  - zone gate: ZoneCheer + zone_cross + wins_gain + confetti at the gate (x=60, x=279);
  - pad 1: TrainIdle + TrainingAura in the tier-1 green; Rebirths 0->1: RebirthNova + rebirth sound;
  - the shop button: ui_click; buying the jungle rope: purchase, and the rope beam goes RightHand -> ring with Style `jungle` in green; buying the flame trail: server WinTrail enabled, replicated to the client;
  - power_tick about once a second in the lobby; BiomeVfx built (12 parts, 16 emitters, 4 lights).
  - No `[Feedback]` warnings in the console.

## Decisions and why
- Animations are authored as semantic-angle JSON and turned into KeyframeSequences in engine (AnimBuild), not in Blender: the R15 rig's joints all have identity C0/C1 rotations, so a pose is a rotation in the parent's axes, and the edit-mode verifier can check the real rig with numbers.
- ZoneCheer is Action2 and upper-body only, so it layers over Hang, FlingTumble and Land instead of replacing them. TrainIdle is upper-body only, so lobby walking still uses the default legs.
- FlingTumble speed scales with flight speed (1x to 2.2x): a big throw spins faster, so it reads as bigger.
- The trail is made on the SERVER (ShopService) so every player sees it. Rope, ring glow, speed lines and aura are client-side cosmetics for the local player.
- The rope starts at RightHand.RightGripAttachment, and the root tilts along the rope while swinging, so the Hang pose (arms overhead) actually holds the rope.
- Sounds: licensed library creators (ProSoundEffects, APMOfficial, Roblox) are preferred and franchise names penalised. The first unfiltered picks were wrong by name (whistles, game-franchise clips).
- VFX textures fall back to Roblox built-ins until they are uploaded, so every effect ships and fires today. Flipbook layouts apply only once the real textures are uploaded.
- The VIP pad now sets Pad=5 (not 0), so the tutorial, TrainIdle and the gold aura treat it as a pad.

## Unproven
- Sound is SEEN playing at every trigger, never HEARD: volume balance and mix are UNTESTED.
- Two-player play: UNTESTED. Animations use session-local registered ids, so OTHER players will see default animations (and this player's rope from a hand that is not raised) until the section 6 upload fills `AnimIds.luau`.
- Aura tiers 2-5 (blue, purple, orange, gold VIP): UNTESTED; only pad 1 (green) was stood on.
- Rope styles other than jungle and trails other than flame: UNTESTED in play (same code path, different table row).
- Custom VFX textures in game: UNTESTED; they are not uploaded, so built-in textures show (ropes and trails are plain colour).
- The animation clips were judged as poses in the edit strip, not watched as motion in a frame capture during play: UNTESTED for smoothness.
- Lava and cloud biome effects: built (counts measured) but not looked at in play; zones 13-20 not reached.
- Store screen purchase sound (real Robux purchases need ids from publish): UNTESTED.

## Debts
- #5 fallback (vfx): custom VFX textures not uploaded. Import 3D of `work/import/fling_vfx.glb` needs a full-screen-control grant, and the card went unanswered for 5h21m (the user was asleep). Closed `external`. To heal: Import 3D the GLB, read each `vfx_*` MeshPart TextureID into `VfxTex.uploaded` (like `assets/upload/icons.json`), rebuild. `VfxTex.missing()` lists what is outstanding.
- Stall (vfx): the stage times read about 6h because of that wait; active work was about 1h per stage.
- #1 (code, from section 2): still OPEN, carried over.
- Interventions this section: 0.
- Observed for section 5 (not section 4 scope): CourseService's speed check printed `moved 56 studs in 0.22s (allowed 53); not credited` on legitimate power 31-76 throws, so a fast throw can skip a gate payout. A flat throw that drops below a deck still crosses that gate's X and is paid, which matches the design rule "every gate you fly past pays".
- Minor: `r15_clip.py --data` output is not StyLua-formatted (`check.py --fix` reformats it). Harmless.

## Ledger

Initialised once in section 1. Never run `init` again.

```bash
python ~/.claude/skills/roblox-build-orchestrator/scripts/run_log.py counter --dir "C:\Users\lenovo\Projects\Roblox-Games\PlusOneFling\build-runs" --run "plus-one-fling"
```

## Place
`place/PlusOneFling.rbxl`, rebuilt with `rojo build` from disk and saved through MCP `save_place` on 2026-12-15 about 08:50 (+02:00). No universe or place minted yet (section 6).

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
Section 5: Assembly, playtest and self-correction (9b integration, 10 assembly, 10b wiring, 11 playtest).
Ask for Roblox Studio screen access, run `section.py resume --game "+1 Fling Power"`, then first try to heal debt #5: Import 3D `work/import/fling_vfx.glb` and fill `src/shared/Config/VfxTex.luau` `uploaded`. Then the 9b integration walk: every asset under `assets/` against the shipping tree, `verify_wired.py`, and a two-player playtest using `~/.claude/skills/create-roblox-game/scripts/luau/fx_recorder.luau` to fill the HANDOVER.md matrix. Look at the CourseService speed-check false positives noted under Debts.

## Earlier handoffs

- `C:\Users\lenovo\Projects\Roblox-Games\PlusOneFling\design\handoffs\HANDOFF-section-1.md`
- `C:\Users\lenovo\Projects\Roblox-Games\PlusOneFling\design\handoffs\HANDOFF-section-2.md`
- `C:\Users\lenovo\Projects\Roblox-Games\PlusOneFling\design\handoffs\HANDOFF-section-3.md`
