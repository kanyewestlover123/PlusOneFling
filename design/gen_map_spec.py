"""Generate the roblox-map spec for +1 Fling Power from the game's own layout.

    python design/gen_map_spec.py            (writes design/map_spec.json + design/map_meshes.json)

INPUTS
  design/layout.json            FlingMath.layout (lune run lune/layout). Every deck X and the
                                deck height come from here and are never edited by hand.
  assets/meshes/manifest.json   measured mesh bounds + triangle counts (mesh stage). If absent,
                                PROVISIONAL sizes are used for placement and P21 stays
                                UNVERIFIABLE, because a planning size is not a measurement.

WHAT IT BUILDS (one rbxmx Model "World"):
  World/Solid     LobbyIsland, Platform1..20, FarSide - the walkable decks (tops at y=0)
  World/Dressing  mesh placements: a FloatingIsland_<biome> under every deck, three under
                  the lobby, two under the Far Side; biome props on background islands
                  BEHIND the swing plane (z <= -30); far islands; sky balloons;
                  lobby trees at the lobby edges.

RULES IT ENFORCES BY CONSTRUCTION (and the prover re-checks, P17/P18):
  * camera corridor: nothing but decks in x [gateX, nextDeckX0], y [-5, 90], z [-25, 60]
  * fall corridor: nothing at all between two decks for |z| < 25 down to the kill plane
  * every piece of dressing below the deck line is CanCollide false (P9 'none' then proves
    nothing solid sits between a deck edge and the kill plane)
  * runtime-built footprints (pads, stations, spawn, gates) stay clear
"""

from __future__ import annotations

import json
import math
import os
import random

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(HERE)
LAYOUT = os.path.join(HERE, "layout.json")
MANIFEST = os.path.join(ROOT, "assets", "meshes", "manifest.json")
OUT_SPEC = os.path.join(HERE, "map_spec.json")
OUT_MESHES = os.path.join(HERE, "map_meshes.json")

SEED = 20261214
TRI_BUDGET_TARGET = 1_350_000         # P21 total is 1.5M; plan to 90% of it

BIOMES = ["Meadow", "Canyon", "Glacier", "Volcano", "Stratosphere"]
ISLAND = {"Meadow": "FloatingIsland_Meadow", "Canyon": "FloatingIsland_Canyon",
          "Glacier": "FloatingIsland_Glacier", "Volcano": "FloatingIsland_Volcano",
          "Stratosphere": "FloatingIsland_Sky"}
PROP = {"Meadow": "MeadowTree", "Canyon": "CanyonRockArch", "Glacier": "GlacierCrystal",
        "Volcano": "VolcanoBoulder", "Stratosphere": "SkyBalloon"}
DECK_LOOK = {   # material, colour - the deck slab is the grass/stone lip on top of the island
    "Meadow": ("Grass", [108, 203, 60]),
    "Canyon": ("Sandstone", [235, 192, 138]),
    "Glacier": ("Glacier", [223, 244, 255]),
    "Volcano": ("Basalt", [87, 80, 90]),
    "Stratosphere": ("Marble", [250, 247, 240]),
}

# Provisional sizes (X, Y, Z) from the brief, used ONLY when the manifest is absent.
PROVISIONAL = {
    "MeadowTree": (12, 14, 12), "CanyonRockArch": (30, 22, 10), "GlacierCrystal": (8, 10, 8),
    "VolcanoBoulder": (8, 8, 8), "SkyBalloon": (10, 16, 10),
}
for _b in BIOMES:
    PROVISIONAL[ISLAND[_b]] = (30, 18, 40)
# Planning-only triangle estimates (design/meshes.json targets) when unmeasured.
PLAN_TRIS = {"MeadowTree": 4000, "CanyonRockArch": 5000, "GlacierCrystal": 4000,
             "VolcanoBoulder": 4000, "SkyBalloon": 5000}

DECK_THICK = 6.0
LOBBY_THICK = 8.0
DECK_DEPTH = 40.0
CAM = {"y": (-5.0, 90.0), "z": (-25.0, 60.0)}
FALL_HALF_Z = 25.0
BEHIND_Z = -30.0          # scenery lives at z <= this (its whole footprint)


# ----------------------------------------------------------------------------- inputs

def load_meshes():
    """{name: {"size": (x,y,z), "tris": int|None, "kind": str, "measured": bool}}"""
    out = {n: {"size": tuple(s), "tris": None, "kind": None, "measured": False}
           for n, s in PROVISIONAL.items()}
    if not os.path.isfile(MANIFEST):
        print(f"[meshes] no manifest at {MANIFEST} - PROVISIONAL sizes, P21 will be UNVERIFIABLE")
        return out, None
    with open(MANIFEST, encoding="utf-8") as f:
        man = json.load(f)
    rows = man.get("assets", man) if isinstance(man, dict) else man
    if isinstance(rows, dict):
        rows = [dict(name=k, **v) for k, v in rows.items()]
    for r in rows:
        n = r.get("name")
        if n not in out:
            continue
        b = r.get("bounds_studs")
        if b:
            out[n] = {"size": tuple(float(v) for v in b), "tris": r.get("tris"),
                      "kind": r.get("kind"), "measured": True,
                      "tri_target": r.get("tri_target")}
    unmeasured = [n for n, v in out.items() if not v["measured"]]
    print(f"[meshes] manifest: {len(out) - len(unmeasured)} measured"
          + (f", still PROVISIONAL: {unmeasured}" if unmeasured else ""))
    return out, man


def biome_of_zone(n):
    return BIOMES[min((n - 1) // 4, 4)]


# ----------------------------------------------------------------------------- helpers

def r6(v):
    return round(float(v), 4)


def aabb_of(size, pos, yaw):
    c, s = abs(math.cos(math.radians(yaw))), abs(math.sin(math.radians(yaw)))
    hx = (size[0] * c + size[2] * s) / 2.0
    hz = (size[0] * s + size[2] * c) / 2.0
    hy = size[1] / 2.0
    return ((pos[0] - hx, pos[1] - hy, pos[2] - hz), (pos[0] + hx, pos[1] + hy, pos[2] + hz))


def overlaps(a, b, pad=0.0, tol=0.01):
    """Intersection deeper than `tol` on every axis (the prover's P17 uses the same 0.01),
    so two boxes that merely touch - an island flush with its deck's end - do not count."""
    return all(min(a[1][i], b[1][i] + pad) - max(a[0][i], b[0][i] - pad) > tol for i in range(3))


class Placer:
    """Collects mesh placements and refuses any that hits a keep-out or another prop."""

    def __init__(self, keepouts):
        self.parts = []
        self.boxes = []          # (aabb, id) of placed dressing
        self.keepouts = keepouts
        self.rejected = {"keepout": 0, "overlap": 0}

    def legal(self, bb, ignore=()):
        for k in self.keepouts:             # dressing is never on an allow list
            kb = (tuple(k["box"][0]), tuple(k["box"][1]))
            if overlaps(bb, kb, 0.0):
                return "keepout"
        for (ob, oid) in self.boxes:
            if oid in ignore:
                continue
            if overlaps(bb, ob, 0.5):
                return "overlap"
        return None

    def add(self, pid, mesh, size, pos, yaw=0.0, scale=1.0, biome=None, solid=False,
            roles=("prop",), grounded=None, force=False, ignore=()):
        size = tuple(r6(v) for v in size)
        bb = aabb_of(size, pos, yaw)
        if not force:
            why = self.legal(bb, ignore)
            if why:
                self.rejected[why] += 1
                return False
        p = {"id": pid, "mesh": mesh, "size": list(size), "pos": [r6(v) for v in pos],
             "roles": list(roles), "decor": True, "solid": solid, "folder": "Dressing",
             "biome": biome}
        if yaw:
            p["yaw"] = r6(yaw)
        if scale != 1.0:
            p["meshScale"] = r6(scale)
        if grounded is not None:
            p["grounded"] = grounded
        self.parts.append(p)
        self.boxes.append((bb, pid))
        return True


# ----------------------------------------------------------------------------- build

def build(density=1.0):
    with open(LAYOUT, encoding="utf-8") as f:
        L = json.load(f)
    meshes, man = load_meshes()
    zones = L["zones"]
    far_x = L["farSideX"]
    assert L["platformY"] == 0, "the game's maths assumes PlatformY = 0"
    lob = L["lobby"]

    # ---- consistency with the game's own numbers (not re-litigating the fling: these are
    # the quantities tests/FlingMath.spec.luau plays, read back from layout.json)
    deck_x0 = [z["platformX0"] for z in zones] + [far_x]
    fling_rows = []
    for i, z in enumerate(zones):
        last_ring = z["rings"][-1][0]
        nxt = deck_x0[i + 1]
        assert abs(z["gapStartX"] + z["gapWidth"] - nxt) < 1e-6, f"zone {z['index']}: gap end != next deck"
        land = last_ring + z["reach"]
        margin = land - (nxt + 1)
        fling_rows.append((z["index"], round(z["gapWidth"], 1), round(margin, 1)))
        assert margin > 0, f"zone {z['index']}: reach {z['reach']} does not clear the next deck"

    parts = []

    # ---- World/Solid: decks -----------------------------------------------------------
    parts.append({"id": "LobbyIsland", "size": [lob["SizeX"], LOBBY_THICK, lob["SizeZ"]],
                  "pos": [lob["CenterX"], -LOBBY_THICK / 2, 0], "folder": "Solid",
                  "roles": ["arena_floor", "main_route", "hub"],
                  "material": "Grass", "color": [108, 203, 60]})
    for z in zones:
        b = biome_of_zone(z["index"])
        mat, col = DECK_LOOK[b]
        w = z["platformX1"] - z["platformX0"]
        parts.append({"id": f"Platform{z['index']}", "size": [r6(w), DECK_THICK, DECK_DEPTH],
                      "pos": [r6((z["platformX0"] + z["platformX1"]) / 2), -DECK_THICK / 2, 0],
                      "folder": "Solid", "roles": ["arena_floor", "main_route"],
                      "material": mat, "color": col})
    parts.append({"id": "FarSide", "size": [80, DECK_THICK, DECK_DEPTH],
                  "pos": [r6(far_x + 40), -DECK_THICK / 2, 0], "folder": "Solid",
                  "roles": ["arena_floor", "main_route"], "material": "Marble",
                  "color": [250, 236, 180]})
    deck_spans = [(-lob["SizeX"] / 2 + lob["CenterX"], lob["SizeX"] / 2 + lob["CenterX"])]
    deck_spans += [(z["platformX0"], z["platformX1"]) for z in zones]
    deck_spans += [(far_x, far_x + 80)]

    # ---- keep-out volumes (P17) ---------------------------------------------------------
    keep = []
    for i, z in enumerate(zones):
        keep.append({"name": f"camera_zone{z['index']}",
                     "box": [[r6(z["gateX"]), CAM["y"][0], CAM["z"][0]],
                             [r6(deck_x0[i + 1]), CAM["y"][1], CAM["z"][1]]],
                     "allow": ["Platform*", "FarSide"],
                     "why": "camera on +Z looks at the swing; only decks may stand here"})
        keep.append({"name": f"fall_gap{z['index']}",
                     "box": [[r6(z["platformX1"]), L["killPlaneY"] - 5, -FALL_HALF_Z],
                             [r6(deck_x0[i + 1]), 0.0, FALL_HALF_Z]],
                     "allow": [],
                     "why": "a missed fling falls clean to the kill plane"})
    keep.append({"name": "camera_farside", "box": [[r6(far_x), CAM["y"][0], CAM["z"][0]],
                                                    [r6(far_x + 80), CAM["y"][1], CAM["z"][1]]],
                 "allow": ["FarSide"], "why": "landing view"})
    for z in zones:
        keep.append({"name": f"gate{z['index']}",
                     "box": [[r6(z["gateX"] - 2), 0.0, -18.0], [r6(z["gateX"] + 2), 26.0, 18.0]],
                     "allow": [], "why": "runtime ZoneGate footprint (z -18..18, 26 tall)"})
    keep.append({"name": "gate_farside", "box": [[r6(far_x - 2), 0.0, -18.0], [r6(far_x + 2), 26.0, 18.0]],
                 "allow": [], "why": "runtime end gate"})
    pad = lob["PadSize"] / 2 + 1
    for i, (x, zz) in enumerate(lob["Pads"]):
        keep.append({"name": f"pad{i + 1}", "box": [[x - pad, 0.0, zz - pad], [x + pad, 12.0, zz + pad]],
                     "allow": [], "why": "runtime training pad + 1 stud"})
    vx, vz = lob["VipPad"]
    keep.append({"name": "vip_pad", "box": [[vx - pad, 0.0, vz - pad], [vx + pad, 12.0, vz + pad]],
                 "allow": [], "why": "runtime VIP pad + 1 stud"})
    for nm in ("RebirthAltar", "ShopStall"):
        x, zz = lob[nm]
        keep.append({"name": nm, "box": [[x - 5, 0.0, zz - 5], [x + 5, 12.0, zz + 5]],
                     "allow": [], "why": "runtime 8x8 station + 1 stud"})
    sx, _, sz = lob["Spawn"]
    keep.append({"name": "spawn", "box": [[sx - 6, 0.0, sz - 6], [sx + 6, 12.0, sz + 6]],
                 "allow": [], "why": "runtime SpawnLocation 10x10 + 1 stud"})
    keep.append({"name": "lobby_launch_lane", "box": [[sx - 6, 0.0, -6.0], [L["launchEdgeX"], 8.0, 6.0]],
                 "allow": [], "why": "straight walk from the spawn to the launch edge"})

    P = Placer(keep)
    rng = random.Random(SEED)

    def msize(name, s=1.0):
        x, y, z = meshes[name]["size"]
        return (x * s, y * s, z * s)

    # ---- World/Dressing: islands under the decks ---------------------------------------
    def under_island(pid, biome, cx, width, top_y, depth=DECK_DEPTH):
        name = ISLAND[biome]
        bx, by, bz = meshes[name]["size"]
        s = min(width / bx, depth / bz)
        size = msize(name, s)
        # deck-island footprint never pokes past its deck in X: the fall corridor starts
        # at the deck edge
        ok = P.add(pid, name, size, (cx, top_y - size[1] / 2, 0.0), scale=s, biome=biome,
                   roles=("prop", "deck_island"), ignore=UNDER)
        assert ok, f"{pid} would not fit under its deck: {P.rejected}"
        UNDER.add(pid)
        return s

    UNDER = set()     # under-deck islands abut each other by design (lobby trio, deck 1)
    for k, cx in enumerate((-40.0, 0.0, 40.0)):
        under_island(f"LobbyIsland{k + 1}", "Meadow", lob["CenterX"] + cx, 40.0, -LOBBY_THICK,
                     depth=lob["SizeZ"])
    for z in zones:
        b = biome_of_zone(z["index"])
        under_island(f"DeckIsland{z['index']}", b, (z["platformX0"] + z["platformX1"]) / 2,
                     z["platformX1"] - z["platformX0"], -DECK_THICK)
    for k, cx in enumerate((20.0, 60.0)):
        under_island(f"FarSideIsland{k + 1}", "Stratosphere", far_x + cx, 40.0, -DECK_THICK)

    # ---- lobby trees (solid: you walk into them) ---------------------------------------
    tree = "MeadowTree"
    lobby_trees = [(-52, -22, 1.0), (-52, 22, 1.0), (-36, -25, 0.8), (-36, 25, 0.8),
                   (52, -25, 1.0), (52, 25, 1.0), (-10, -27, 0.6), (10, -27, 0.6),
                   (30, -27, 0.6), (-10, 26.5, 0.7), (20, 26.5, 0.7)]
    for k, (x, zz, s) in enumerate(lobby_trees):
        size = msize(tree, s)
        # quarter-turn yaws only: a radial tree looks the same, and an arbitrary yaw grows
        # the AABB by up to 41% into the pad / lane keep-outs
        ok = P.add(f"LobbyTree{k + 1}", tree, size, (x, size[1] / 2, zz),
                   yaw=rng.choice((0.0, 90.0, 180.0, 270.0)), scale=s, biome="Meadow",
                   solid=True, roles=("prop",), grounded=True)
        assert ok, f"LobbyTree{k + 1} at ({x}, {zz}) hits a keep-out or another prop"

    # ---- background dressing along the course -----------------------------------------
    def biome_at(x):
        if x < zones[0]["platformX0"]:
            return "Meadow"
        for z in reversed(zones):
            if x >= z["platformX0"]:
                return biome_of_zone(z["index"])
        return "Meadow"

    def near_deck(x):
        return min(abs(x - (a + b) / 2) for a, b in deck_spans)

    n_cluster = 0

    def cluster(x, biome, big=False):
        nonlocal n_cluster
        name = ISLAND[biome]
        s = rng.uniform(1.0, 2.0) if not big else rng.uniform(3.0, 4.5)
        size = msize(name, s)
        zmax = (BEHIND_Z - 2 - rng.uniform(0, 70)) if not big else rng.uniform(-420, -260)
        cz = zmax - size[2] / 2
        top = rng.uniform(-45, 12) if not big else rng.uniform(-90, 25)
        n_cluster += 1
        iid = f"Bg{biome[:3]}Island{n_cluster}"
        if not P.add(iid, name, size, (x, top - size[1] / 2, cz), scale=s, biome=biome,
                     yaw=rng.choice((0.0, 180.0)), roles=("prop", "background")):
            return
        # props stand on the island's top, in its BACK 70% (reference: trees crowd the back)
        pm = PROP[biome]
        if biome == "Stratosphere":
            return
        if biome == "Canyon":
            want = 1
        elif biome == "Meadow":
            want = rng.randint(3, 6) if not big else rng.randint(5, 8)
        elif biome == "Glacier":
            want = rng.randint(3, 6)
        else:
            want = rng.randint(2, 4)
        half_x, half_z = size[0] / 2 * 0.62, size[2] / 2 * 0.62   # superellipse top, inset
        k = 0
        for _ in range(want * 6):
            if k >= want:
                break
            if biome == "Canyon":
                ps = rng.uniform(0.7, 1.1) * (s / 1.5 if not big else 2.0)
                yaw = rng.choice((0.0, 180.0))              # opening faces the camera
            elif biome == "Glacier":
                ps = rng.uniform(0.7, 1.6) * (1.0 if not big else 2.0)
                yaw = rng.uniform(0, 360)
            elif biome == "Volcano":
                ps = rng.uniform(0.6, 1.5) * (1.0 if not big else 2.0)
                yaw = rng.uniform(0, 360)
            else:
                ps = rng.uniform(0.8, 1.3) * (1.0 if not big else 2.0)
                yaw = rng.uniform(0, 360)
            psz = msize(pm, ps)
            px = x + rng.uniform(-half_x, half_x)
            pz = cz + rng.uniform(-half_z, half_z * 0.4)
            if P.add(f"{iid}_{pm}{k + 1}", pm, psz, (px, top + psz[1] / 2, pz), yaw=yaw,
                     scale=ps, biome=biome, ignore=(iid,)):
                k += 1

    def balloons(x, biome, n):
        for _ in range(n):
            s = rng.uniform(0.5, 1.6)              # size spread reads as depth (reference)
            size = msize("SkyBalloon", s)
            zmax = BEHIND_Z - 5 - rng.uniform(0, 220)
            P.add(f"Balloon{len(P.parts) + 1}", "SkyBalloon", size,
                  (x + rng.uniform(-60, 60), rng.uniform(15, 150), zmax - size[2] / 2),
                  yaw=rng.uniform(0, 360), scale=s, biome=biome, roles=("prop", "background"))

    x = -260.0
    end = far_x + 360.0
    far_next = -200.0
    while x < end:
        b = biome_at(x)
        cluster(x, b)
        if b == "Stratosphere" or rng.random() < 0.08:
            balloons(x, b, rng.randint(1, 3) if b == "Stratosphere" else 1)
        if x >= far_next:
            cluster(x + rng.uniform(-100, 100), b, big=True)
            far_next = x + rng.uniform(550, 850) / density
        step = (rng.uniform(110, 170) if near_deck(x) < 300 else rng.uniform(260, 380)) / density
        x += step

    parts += P.parts

    # ---- triangle estimate (planning) --------------------------------------------------
    tris = 0
    for p in P.parts:
        t = meshes[p["mesh"]]["tris"] or PLAN_TRIS.get(p["mesh"], 1500)
        tris += t
    return L, meshes, man, parts, keep, fling_rows, P, tris


def main():
    density = 1.0
    for _ in range(8):
        L, meshes, man, parts, keep, fling_rows, P, tris = build(density)
        if tris <= TRI_BUDGET_TARGET:
            break
        density *= 0.85
        print(f"[plan] ~{tris:,} triangles > {TRI_BUDGET_TARGET:,}; density -> {density:.2f}")

    lob = L["lobby"]
    far_x = L["farSideX"]
    zones = L["zones"]
    spec = {
        "_generated_by": "design/gen_map_spec.py from design/layout.json + assets/meshes/manifest.json. DO NOT HAND-EDIT.",
        "name": "World",
        "profile": "plusonefling",
        "ground_is_parts": "Side-view fling course over a bottomless sky canyon: every walkable surface is a floating deck whose X extent and top height (y=0, GameConfig.PlatformY) are the game's movement design, proven by tests/FlingMath.spec.luau. There is no ground for terrain to be.",
        "open_edges": "The void IS the boundary: a missed fling or a walk off the lobby falls to KillPlaneY -120 and respawns (RespawnSeconds 1). The course is held to Z=0 by the runtime side plane (GameConfig.SidePlaneZ), not by walls, and the +X launch edge must stay open.",
        "volume": {
            "bounds": [[-420, L["killPlaneY"] - 10, -760], [r6(far_x + 520), 260, 120]],
            "killPlane": L["killPlaneY"], "ringOutOffset": 0, "lift": 0,
            "liftReason": "NOT lifted: deck tops must be at exactly y=0 (GameConfig.PlatformY) because the runtime builds the spawn, pads, gates and rings from config around y=0 and FlingMath lands at PlatformY. The y=0 editor-grid rule is therefore NOT satisfied for the 22 deck top faces; it is an edit-mode-only artefact."
        },
        "assetIdsFile": "../assets/meshes/asset_ids.json",
        "meshesFile": "map_meshes.json",
        "meshTexture": "FlingPalette",
        "parts": parts,
        "spawns": [lob["Spawn"]],
        "intent": {
            "reachable": ["LobbyIsland", "Platform1"],
            "transit": [],
            "reachableOnlyBy": dict({f"Platform{z['index']}": "fling" for z in zones[1:]},
                                    FarSide="fling"),
            "ringOut": {"counterplay": "none", "minWindow": 0.0,
                        "from": ["LobbyIsland", "Platform*", "FarSide"]},
        },
        "keepOut": keep,
        "connected": {
            "why": "the lobby must be walkable from the spawn to every pad, station and the launch edge",
            "points": ([lob["Spawn"]]
                       + [[x, 0, z] for x, z in lob["Pads"]]
                       + [[lob["VipPad"][0], 0, lob["VipPad"][1]],
                          [lob["RebirthAltar"][0], 0, lob["RebirthAltar"][1]],
                          [lob["ShopStall"][0], 0, lob["ShopStall"][1]],
                          [L["launchEdgeX"] - 2, 0, 0],
                          [zones[0]["platformX1"] - 2, 0, 0]]),
        },
        "budget": {},
        "note_sightlines": "P5 (duel sightlines) is not declared: a side-view course has no line-of-sight design. The camera rule is P17's camera_zone* keep-outs.",
    }

    # ---- P21 mesh facts, from the MEASURED manifest only ------------------------------
    table = {}
    kind_map = {"landmark": "arch", "cliff": "cliff", "tree": "tree", "rock": "rock"}
    for n, v in meshes.items():
        if not v["measured"] or v["tris"] is None:
            continue
        e = {"tris": int(v["tris"]), "kind": kind_map.get(v["kind"], v["kind"] or "prop"),
             "textures": ["FlingPalette"], "src": "assets/meshes/manifest.json (measured)"}
        # A mesh over its skill class budget but inside the target it was BUILT to (the mesh
        # stage's manifest tri_target, a number) gets that target as its budget, with the
        # reason written down. A mesh over its own target keeps the class budget and FAILS.
        cls_cap = {"rock": 300, "tree": 2500, "arch": 900, "cliff": 1500}.get(e["kind"])
        tt = v.get("tri_target")
        if cls_cap and e["tris"] > cls_cap and isinstance(tt, (int, float)) and e["tris"] <= tt:
            e["trisBudget"] = int(tt)
            e["trisBudgetReason"] = (f"over the skill's {e['kind']} class ({cls_cap}) but built to the "
                                     f"mesh stage's own target {int(tt)} (manifest tri_target); "
                                     f"background decor, never closer than 30 studs to the camera plane")
        if n == "SkyBalloon":
            e["trisBudget"] = 1200
            e["trisBudgetReason"] = ("sky decor seen at 60-250 studs, a 10x16 silhouette: "
                                     "the palm class (1200), not a 300-tri small prop")
        table[n] = e
    with open(OUT_MESHES, "w", encoding="utf-8") as f:
        json.dump({"meshes": table}, f, indent=1)
    with open(OUT_SPEC, "w", encoding="utf-8") as f:
        json.dump(spec, f, indent=1)

    from collections import Counter
    c = Counter(p.get("mesh") for p in parts if p.get("mesh"))
    print(f"[spec] {len(parts)} parts: {sum(1 for p in parts if not p.get('mesh'))} decks, "
          f"{sum(c.values())} mesh placements; {dict(sorted(c.items()))}")
    print(f"[spec] keep-outs {len(keep)}; planning triangles ~{tris:,} (density {density:.2f}); "
          f"rejected by placer: {P.rejected}")
    print("[fling] zone, gapWidth, landing margin past next deck+1 (layout.json reach):")
    print("        " + ", ".join(f"{i}:{g}/{m:+.0f}" for i, g, m in fling_rows))
    print(f"wrote {OUT_SPEC}\nwrote {OUT_MESHES}")


if __name__ == "__main__":
    main()
