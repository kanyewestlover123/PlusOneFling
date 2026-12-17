# HANDOVER: +1 Fling Power (section 5: assembly, playtest, self-correction)

Build on disk and in `place/PlusOneFling.rbxl`: **`s5-assembly-6`**, rebuilt with `rojo build` and saved 2026-12-17.
Gates at handover: roblox-code `check.py` all four green (23 specs), `validate.py --stage-gate` green, `verify_wired.py` static + live (edit and play reports) green, `build_ui.py` `verify_ui` 12 specs 0 failures, ledger `debts` OPEN 0.

## How it was played
- **Two-player:** Studio Test > Server and Clients, with 2 clients added (build `s5-assembly-4`, 2026-12-17). Each client was driven through the Studio MCP (`character_navigation`, `user_keyboard_input` with a real Space hold/release), and each was read with `execute_luau` in its own Client DataModel. The server was read through `ServerStorage.FlingDev`.
- **Solo:** Studio Play on the rebuilt place (`s5-assembly-6`). The HUD buttons were clicked with `user_mouse_input` on the real button instances. The screen was read off the Studio window.
- **Earlier in section 5 (2026-12-16):** Auto-Swing chains through zones 1–3, the ProximityPrompt E-press, the flight-speed fix, and the travel-budget anti-cheat. All of it is recorded in the ledger.

## Pre-handover matrix

| what | result |
|---|---|
| Boot | Server and client both print `BUILD s5-assembly-6`. `[WorldBuilder] 20 zones, 80 rings, deck check: 0 mismatches`. No game-code errors in the console. |
| Core verb: hook (HOLD) | Space held at the launch edge. Server sets `Character.HookRing=1`; the rope Beam runs from `RightHand.RightGripAttachment` to the ring. Measured on both clients. |
| Core verb: release | Space up. `HookRing` goes to 0, the rope is disabled, and FlingTumble (0.60 s) plays. The arc is sampled every 0.25 s from the other client: x 150→169, y 62→86→−79. |
| Gate payout | `[CourseService] Player2 crossed gate 1 +5 wins`. Leaderstats Wins=5 replicated to the other player. Zone 2/3 payouts were measured 2026-12-16 (landings at x=287/518/766). |
| Fall and respawn | Below the kill plane, the player respawns in the lobby at x≈−40 and keeps their power. Measured. |
| Two players at once | Both players hooked ring 1 together. Server showed `hook=1` for both, with independent swings and no refusal. Power, Wins and Rebirths are separate per player. |
| What others see | Player1 sees Player2's rope, Hang clip (len 2.00), FlingTumble, trail and rope style. The session-registered KeyframeSequences resolved on the other client in this multi-process test. |
| Every animation | Hang, FlingTumble, Land, ZoneCheer and TrainIdle: `[Feedback] clips ready: FlingTumble,Hang,Land,TrainIdle,ZoneCheer`. Hang and FlingTumble were seen playing on a real character (both clients). TrainIdle was seen on the pads (s4). Land and ZoneCheer were logged firing in the s4 recorder. Smoothness was judged from poses, not from a frame capture: **UNTESTED as motion.** |
| Locomotion | Walking in the lobby uses the default legs (TrainIdle is upper-body only). Seen while navigating to the pads and the edge. Jump: **UNTESTED** (the design has no jump verb). |
| Every VFX in the manifest | ReleaseBurst, SpeedLines, HookSpark, RingGlow, ZoneCrossConfetti, LandDust, RebirthNova, TrainingAura and Trails were seen firing in s4/s5. RopeTextures: rope_twist and cable_neon were measured on the Beams. **LavaGlow:** invisible at first, fixed (see below), and seen at zone 14. **CloudDrift:** seen at zone 18. All 21 textures PreloadAsync `Success`. |
| Aura tiers | Measured in play, colour last keypoint: pad1 green (s4), pad2 (90,170,255), pad3 (190,110,255), pad4 (255,140,50), VIP (255,215,70) with `Pad=5`. |
| Ropes | basic and neon measured on Beams in play. jungle (s4) seen. gold: **UNTESTED** (same table row path). Rainbow pass: **UNTESTED** (needs a real pass). |
| Trails | flame (s4) and star (s5, server Trail with uploaded texture, replicated) were seen. cloud: **UNTESTED** (same path). |
| Every UI page (verify_ui) | 12 specs, 0 failures (nothing touching, centred measured, no box round a child). |
| Every UI screen in play | HUD: live power, rate, Wins, Rebirths and zone bar (`Zone 14 → Zone 15`, `6.54K studs`). Shop: live prices and EQUIPPED. Rebirth: x1→x1.5, cost 500, NEED WINS. Store: 6 passes + 2 boosts with prices, VIP OWNED. All three opened through the real HUD buttons, with 0 empty images. HoldHint and ZoneToast seen in s4. |
| Chat vs HUD | **Defect found and fixed** (see below). Chat now opens bottom-left, clear of the HUD. |
| Rebirth | Rebirth 0→1 with RebirthNova (s4). The pad unlocks follow the Rebirths attribute (pads 2–4 unlocked at 10 rebirths). |
| Every sound role | **Muted by the user's decision** (2026-12-16, `SoundEnabled=false`). 0 Sounds in play, as recorded. The 14 roles were picked and measured in s4. **Never heard.** |
| Robux purchases | **UNTESTED.** Passes and products need ids from publish (section 6). The VIP effect was tested by setting the pass attribute on the server. |
| DataStore | **UNTESTED.** Studio has no DataStore on an unpublished place, so it uses in-memory profiles. Profile logic is covered by 6 lune specs. |
| Mobile / gamepad | **UNTESTED** on a device. The Input Action System binds MouseLeft, Space, ButtonA and ButtonR2, plus an on-screen Hold button. |

## Defects found and fixed in section 5
1. **Flights ran at 2x speed** (2026-12-16). The root CFrame was set and velocity was also applied. Fixed in SwingController and verified with landings.
2. **The speed check refused legitimate throws** (2026-12-16). Replaced with `FlingMath.travelBudget`, with 0 refusals since.
3. **Legacy chat covered the Fling Power panel** (2026-12-17). The place now uses TextChatService (`default.project.json`), and `HUDController` puts the chat window bottom-left. Verified from the rebuilt place.
4. **The lava biome was invisible** (2026-12-17). The sheet sat at y −70, below the camera frame, and additive light washed out on the bright sky. `Vfx.biomes` now uses −30 with low emission. Verified on screen.

## Not verified (carried to section 6 or later)
- Sound: muted by request, never heard.
- Robux pass and product purchases, and DataStore persistence: both need a published place.
- Animation smoothness as motion (no frame capture).
- Gold rope, cloud trail and the Rainbow Rope pass in play.
- Mobile and gamepad on a real device.
- Animation ids are session-registered until the section 6 upload fills `AnimIds.luau`. They did replicate between Studio test clients, but a live server is unproven.
- Console noise not from game code: CoreGui TopBar/PlayerList errors (unpublished local file) and `rbxassetid://203785492` "Pop Close Sound", requested by a Roblox core script.
