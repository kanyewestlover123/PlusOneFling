# Research — +1 Fling Power

Measured 2026-12-14 ~14:30 UTC (a Monday school-hours trough, so CCU is low vs evening/weekend peaks).

## What the reference is

The two phone recordings the user supplied (Downloads, 2026-12-14 16:25 and 16:29; the third file was 0 bytes)
show a mobile hyper-casual one-tap rope swinger: hold to latch onto the nearest hook ring, release to fling,
carry momentum through numbered levels (391 → 392). Meta: ropes / skins / trails collection, boost cards,
fortune wheel, lucky drops, modes (Adventure, Challenge, Grapple, Lucky Drop).

**We take the mechanic only.** No character, art, UI, names or level layouts from it. Our game uses the
player's own Roblox avatar, our own world and our own meta (the +1 format).

## Sources opened

- Roblox omni-search API (`apis.roblox.com/search-api/omni-search`) for: swing obby, grapple, rope swing,
  grappling hook, swing, hook obby → ~120 universes.
- Roblox games API (`games.roblox.com/v1/games`, `/votes`) for live CCU, visits, created/updated, like ratio,
  descriptions, favourites.
- Roblox game-passes API (`apis.roblox.com/game-passes/v1/universes/{id}/game-passes`) for 5 competitors.
- Wieldr market radar (free tier): niche "Swing" = established, 2,503 players across tracked games;
  "grapple" 3 moving / 3 rising games.
- Web: bloxodes.com stats for Grappling Hook Obby (140M visits, 57 peak in 24h, Sep 2025);
  sportskeeda "How to play Rope Swing Obby"; DevForum "Rope Swing Tech Demo", "RoHook" feedback thread.

## The niche on Roblox (live numbers)

| Game | CCU | Visits | Like | Since | Format |
|---|---|---|---|---|---|
| Grapple Sniper Arena | 3,400 | 21.9M | 81% | 2026-10 | PvP shooter with grapple movement |
| Swing Tower | 1,335 | 173.7M | 74% | 2025-11 | 3D tower climb, rope skins; 11.9M favourites |
| +1 Tongue Swing | 1,167 | 3.4M | 75% | 2026-10 | **+1** tongue length, swing across islands |
| Grapple Cart Obby | 1,059 | 57.3M | 92% | 2026-08 | 1–2 player co-op obby |
| +1 Spider Arm | 976 | 65.4M | 98% | 2026-10 | **+1** arms, climb/swing escape, 13 stages |
| Webbed! (2P) | 941 | 487M | 87% | 2025-03 | tethered co-op |
| Hooked! | 623 | 175M | 84% | 2026-02 | team PvP hooks |
| Swing Obby for Brainrots | 436 | 403M | 82% | 2026-02 | swing + collect for base (trend-rider) |
| Rope Swing Obby | 353 | 303M | 86% | 2024-03 | plain rope obby, W10 |
| Swing For Eggs | 302 | 49.5M | 84% | 2026-08 | swing + steal eggs |
| Grappler Swing | 109 | 154M | 55% | 2024-08 | plain grapple obby, stale |
| Grappling Hook Obby | 7 | 141.6M | 46% | 2022-11 | plain, dead |

Other +1 swing entries (all < 200 CCU): +1 Speed Grapple Escape 174, +1 Monkey Swing Escape 130,
+1 Grappling Gear 100, +1 Web Swing Escape 53, +1 Spider Swing 38, +1 Gecko Grip 29, +1 Height Swing 1.
About 20 "Swing Obby for <trend>" clones, almost all < 100 CCU.

## What it says

1. **Demand is proven, mid-size.** Several titles have 150–500M visits; today's leaders hold 1–3k CCU each.
2. **No dominant leader.** Players are spread out; Oct-2026 launches reached ~1k CCU within weeks.
3. **Plain swing obbies decay** (34–55% like ratios, single-digit CCU). Survivors add a hook on top:
   tower-fall (Swing Tower), co-op tether, **+1 stat**, PvP, steal/collect.
4. **Nobody does one-tap side-view.** Every Roblox swing game is 3D third-person "double-jump then grapple".
   Rope Swing Obby's own page warns *"Controls may be hard to get used to."* — controls are the known pain.
5. **+1 format timing:** most +1 swing games launched Sep–Nov 2026 → mid/late trend. Ship a tight V1 fast.

## Monetisation evidence (game passes, R$)

- **+1 Tongue Swing (29 passes):** stacked multipliers 2X 29 · 4X 49 · 8X 79 · 16X 129 · 32X 199 · 64X 349 ·
  128X 599 · 256X 999; 2X Wins 99; Faster training 79; trails 99–399; "Premium Bar" cosmetics 79–499;
  Starter Pack 29.
- **+1 Spider Arm (20 passes):** cosmetic rigs 59–2,299; 2x Wins 149; VIP 299; Keep Levels 799;
  Free Revives 999; Lucky Crates 349.
- **Swing For Eggs (15):** speed tiers 19–99, suits 19–499, 2x Money 149.
- **Swing Tower (4):** VIP 79, tools 30–129 — under-monetised for its traffic.

→ The +1 template is: **stacked power multipliers + 2x Wins + VIP + cosmetic trails/ropes.**

## Decision (no options — the call is made)

Build **+1 Fling Power**: +1 format on a **one-tap, side-view** swing. The stat is not a body part that grows;
it is launch power you SEE in every throw — at high power one release clears a whole zone. Zones are gated
**physically**: each zone ends in a gap that only enough fling speed clears. That is the differentiator against
both the 3D swing obbies (controls) and the other +1 swing games (stat you can't feel).
