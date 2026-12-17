"""+1 Fling Power props in the Mold Evolution voxel-stud look (art redo, 2026-12-17).

    blender -b --python-exit-code 1 --python design/stud/fling_stud.py -- \
        --out work/stud [--only HookRing ZoneGate] [--preview]

Direction: design/art_direction.md ("Stud Sky"), from the Mold Evolution repo vault
(Roblox/Design/Mold Evolution color theory.md) and Selim's Blender kit:
  - shapes are built with moldkit (assets/mold/_build/moldkit.py),
  - then redrawn by the voxel_stud.py method (stepped voxels, square studs, flat palette
    colours); the voxel pass here is voxel_stud.Geometry plus a colour hook so island tops
    get the 4-stud checker and sides get hue-shifted shade bands (never brown or grey).
One Body mesh per asset, ONE shared palette atlas (FlingStudPalette.png) for every asset, so
the Studio import uploads one image. Names and bounding sizes match the section 3 set (plus
FloatingIsland_Lobby and FloatingIsland_FarSide, which were stretched copies before), so the
baked map, ropes, gates and pads keep fitting. Blender X = Roblox X, Blender Z = Roblox Y (up),
Blender Y = Roblox Z (camera side is +Y).
"""
import argparse
import json
import math
import sys
from pathlib import Path

import bmesh
import bpy
from mathutils import Matrix, Vector
from mathutils.bvhtree import BVHTree

ME = Path(r"C:\Users\lenovo\Downloads\mold-evolution\assets")
sys.path.insert(0, str(ME / "_kit"))
sys.path.insert(0, str(ME / "mold" / "_build"))
import moldkit as K  # noqa: E402
import assetbuild as build  # noqa: E402
import voxel_stud as VS  # noqa: E402

# ------------------------------------------------------------------ palette (sRGB hex) ---
C = dict(
    grass="#5FCB3E", grass_l="#82E05C", grass_cap="#82E25E", stem="#3FCB4A", leaf_sh="#2FA85A",
    cliff="#A3B4F7", cliff_sh="#7E8BE8", cliff_deep="#6672D8",
    sand="#FFD36B", sand_l="#FFC24A", coral="#FF9A5C", coral_sh="#E8607A", path="#FFE6AE",
    snow="#EAF6FF", snow_l="#CFE9FF", ice="#7FD3FF", ice_sh="#4F8DF0", cyan="#7FF6FF", cyan_d="#2FC8F0",
    vrock="#8E5CF5", vrock_l="#7A4CE0", vside="#6A3FD0", vshade="#4B2FB0",
    lava="#FF8A3D", lava_l="#FFC83D",
    cloud="#FFFFFF", cloud_l="#E6F3FF", lilac="#C7A4FF", lilac_sh="#9C7CF0",
    gold="#FFC83D", gold_l="#FFE27A", gold_sh="#F08A00",
    pink="#FF4FA8", pink_sh="#D92E8E", pink_l="#FF8CF7",
    violet="#8E5CF5", violet_l="#C7A4FF", violet_sh="#6A3FD0", violet_d="#4B2FB0",
    aqua="#6FDDEB", aqua_sh="#3FB6D8", white="#FFFFFF", cream="#FFF4CC",
    blue="#4FA3FF", blue_sh="#2F74E0", blue_l="#8FC8FF",
    orange="#FF8A3D", orange_sh="#E8603A", red="#FF4B4B", red_sh="#D8304E", yellow="#FFD147",
    flower="#FF5FB3", trunk="#F0A050", trunk_sh="#D9705A", lime="#3FD10F",
)
RAINBOW = ["#FF2828", "#FF9600", "#FFEB00", "#3CE63C", "#00DCFF", "#465AFF", "#FF28DC"]


def col(name):
    return K.hx(C.get(name, name))


# ------------------------------------------------------------------------- shapes ---
def loft(bm, rings, seg=64, n=4.0, color="white", amp=0.0, seed=0):
    """Closed superellipse loft through rings [(z, rx, ry)], top to bottom."""
    vr = []
    for (z, rx, ry) in rings:
        ring = []
        for k in range(seg):
            t = 2 * math.pi * k / seg
            c, s = math.cos(t), math.sin(t)
            f = (abs(c) ** n + abs(s) ** n) ** (-1.0 / n)
            j = 1.0
            if amp:
                j += amp * K.fbm(Vector((c * 1.7, s * 1.7, z * 0.11)), 3, seed)
            ring.append(bm.verts.new((rx * f * c * j, ry * f * s * j, z)))
        vr.append(ring)
    for i in range(len(vr) - 1):
        for k in range(seg):
            j = (k + 1) % seg
            bm.faces.new((vr[i][k], vr[i + 1][k], vr[i + 1][j], vr[i][j]))
    bm.faces.new(vr[0])
    bm.faces.new(list(reversed(vr[-1])))
    allv = [v for r in vr for v in r]
    K._paint_verts(bm, allv, col(color))
    return allv


def torus(bm, M, R, r, seg=40, tseg=12, color="white"):
    lay = K.col_layer(bm)
    rings = []
    for i in range(seg):
        a = 2 * math.pi * i / seg
        ring = []
        for k in range(tseg):
            b = 2 * math.pi * k / tseg
            p = Vector(((R + r * math.cos(b)) * math.cos(a), (R + r * math.cos(b)) * math.sin(a), r * math.sin(b)))
            v = bm.verts.new(M @ p)
            c = color(a, b) if callable(color) else col(color)
            v[lay] = (*K.lin(c), 1.0)
            ring.append(v)
        rings.append(ring)
    for i in range(seg):
        n_ = (i + 1) % seg
        for k in range(tseg):
            m = (k + 1) % tseg
            bm.faces.new((rings[i][k], rings[n_][k], rings[n_][m], rings[i][m]))


def box(bm, center, size, color):
    K.add_box(bm, Matrix.Translation(center) @ Matrix.Diagonal((*size, 1)), color=col(color))


def cyl(bm, base, r, h, color, seg=24, r2=None, axis=(0, 0, 1)):
    M = K.frame(Vector(base), Vector(axis))
    K.add_cone(bm, M, r, r if r2 is None else r2, h, seg, color=(col(color) if not callable(color) else color), smooth=False)


def ball(bm, c, r, color, scale=(1, 1, 1), sub=2):
    M = Matrix.Translation(c) @ Matrix.Diagonal((r * scale[0], r * scale[1], r * scale[2], 1))
    K.add_ico(bm, M, sub=sub, r=1.0, color=(col(color) if not callable(color) else color))


class Asset:
    def __init__(self, name, target, pitch, studs=True):
        self.name = name
        self.target = target  # Blender (x, y, z) bounding size in studs
        self.pitch = pitch
        self.studs = studs
        self.bm = K.new_bm()
        self.rules = {}  # source colour name -> fn(center, axis, sign) -> colour name


# ------------------------------------------------------------------ colour helpers ---
def checker(a, b, tile=4.0, ox=0.0, oy=0.0):
    def f(p):
        i = math.floor((p[0] + ox) / tile) + math.floor((p[1] + oy) / tile)
        return a if i % 2 == 0 else b
    return f


def bands(z, z0, z1, names, step=2.0):
    """Stepped gradient of named colours from z0 (top) to z1 (bottom), in step-stud bands."""
    if z1 == z0:
        return names[0]
    t = (z0 - z) / (z0 - z1)
    t = math.floor(t * (z0 - z1) / step) * step / (z0 - z1)
    i = min(len(names) - 1, max(0, int(t * len(names))))
    return names[i]


# ------------------------------------------------------------------------- islands ---
BIOMES = {
    "Meadow": dict(top=("grass", "grass_l"), cap="grass_cap", side=["cliff", "cliff", "cliff_sh", "cliff_deep"]),
    "Canyon": dict(top=("sand", "sand_l"), cap="sand", side=["coral", "coral", "coral_sh", "pink_sh"]),
    "Glacier": dict(top=("snow", "snow_l"), cap="snow", side=["ice", "ice", "ice_sh", "blue_sh"]),
    "Volcano": dict(top=("vrock", "vrock_l"), cap="vrock", side=["vside", "vside", "vshade", "violet_d"], lava=True),
    "Sky": dict(top=("cloud", "cloud_l"), cap="gold", side=["lilac", "lilac", "lilac_sh", "violet_sh"]),
    "Lobby": dict(top=("grass", "grass_l"), cap="grass_cap", side=["cliff", "cliff", "cliff_sh", "cliff_deep"], flowers=True),
    "FarSide": dict(top=("gold", "gold_l"), cap="gold_sh", side=["lilac", "lilac", "lilac_sh", "violet_sh"]),
}


def island(name, biome, w, d, h, pitch, seed):
    a = Asset(name, (w, d, h), pitch)
    b = BIOMES[biome]
    rx, ry = w / 2, d / 2
    rings = [(0.0, rx, ry), (-1.4, rx, ry), (-0.22 * h, rx * 0.97, ry * 0.97), (-0.42 * h, rx * 0.86, ry * 0.88),
             (-0.62 * h, rx * 0.66, ry * 0.68), (-0.8 * h, rx * 0.4, ry * 0.42), (-0.93 * h, rx * 0.16, ry * 0.18),
             (-h, rx * 0.05, ry * 0.05)]
    loft(a.bm, rings, seg=72, n=4.5, color="cliff" if biome != "Sky" else "lilac", amp=0.06, seed=seed)
    body = "cliff" if biome != "Sky" else "lilac"
    top = checker(*b["top"], tile=4.0, ox=rx % 4, oy=ry % 4)
    rnd = K.random.Random(seed)
    lava_cols = [(rnd.uniform(-rx * 0.8, rx * 0.8), rnd.uniform(-ry * 0.8, ry * 0.8)) for _ in range(7)]

    def rule(p, axis, sign):
        if axis == 2 and sign > 0 and p[2] > -0.6:
            return top(p)
        if p[2] > -1.4:
            return b["cap"]
        if b.get("lava"):
            for (lx, ly) in lava_cols:
                if abs(p[0] - lx) < 0.9 * pitch + 0.3 and p[2] < -2.5 and abs(p[1]) > ry * 0.3:
                    return "lava" if (int(-p[2]) // 2) % 2 == 0 else "lava_l"
        return bands(p[2], -1.4, -h, b["side"], step=2.0)
    a.rules[body] = rule
    if b.get("flowers"):
        for _ in range(26):
            x, y = rnd.uniform(-rx * 0.9, rx * 0.9), rnd.uniform(-ry * 0.9, ry * 0.9)
            if abs(y) < ry * 0.45:  # keep the spawn walkway clear
                continue
            box(a.bm, (x, y, 0.35), (0.7, 0.7, 0.7), rnd.choice(["flower", "white", "orange"]))
    return a


# --------------------------------------------------------------------------- props ---
def hook_ring():
    a = Asset("HookRing", (6.0, 1.44, 6.0), 0.2)
    M = Matrix.Rotation(math.radians(90), 4, "X")

    def ringcol(u, v):
        k = int((u / (2 * math.pi)) * 16) % 4
        return col("gold") if k == 0 else col("pink")
    torus(a.bm, M, 2.35, 0.7, seg=48, tseg=14, color=ringcol)
    ball(a.bm, (0, 0, 0), 0.75, "gold", sub=3)
    return a


def zone_gate():
    a = Asset("ZoneGate", (9.2, 37.6, 34.4), 0.5)
    for y in (-16.0, 16.0):
        box(a.bm, (0, y, 0.75), (5.6, 5.6, 1.5), "blue_sh")
        box(a.bm, (0, y, 1.8), (4.6, 4.6, 0.6), "gold")
        for k in range(9):
            z0 = 2.1 + k * 2.2
            cyl(a.bm, (0, y, z0), 1.6, 2.2, "blue" if k % 2 == 0 else "white", seg=20)
        box(a.bm, (0, y, 22.4), (4.4, 4.4, 1.6), "gold")
        ball(a.bm, (0, y, 24.3), 1.5, "pink", sub=2)
    box(a.bm, (0, 0, 23.6), (2.6, 30.0, 2.4), "blue")
    for k in range(7):
        box(a.bm, (0, -12 + k * 4, 25.0), (2.8, 1.4, 0.5), "gold")
    M = Matrix.Translation((0, 0, 29.8)) @ Matrix.Rotation(math.radians(90), 4, "X")
    K.add_cone(a.bm, M @ Matrix.Translation((0, 0, -0.45)), 4.6, 4.6, 0.9, 40, color=col("gold"), smooth=False)
    K.add_cone(a.bm, M @ Matrix.Translation((0, 0, -0.55)), 3.8, 3.8, 1.1, 40, color=col("cream"), smooth=False)
    box(a.bm, (0, 0, 25.6), (1.6, 1.6, 0.6), "gold_sh")
    return a


def training_pad():
    a = Asset("TrainingPad", (10.0, 10.0, 2.3), 0.25)
    cyl(a.bm, (0, 0, 0), 5.0, 0.55, "aqua_sh", seg=48)
    cyl(a.bm, (0, 0, 0.55), 4.85, 0.4, "aqua", seg=48)
    torus(a.bm, Matrix.Translation((0, 0, 0.95)), 4.35, 0.28, seg=48, tseg=8, color="white")
    cyl(a.bm, (0, 0, 0.9), 3.4, 0.12, "lime", seg=40)
    K.add_cone(a.bm, Matrix.Translation((0, 0, 1.5)) @ Matrix.Rotation(math.radians(90), 4, "Y") @ Matrix.Translation((0, 0, -1.9)),
               0.26, 0.26, 3.8, 12, color=col("white"), smooth=False)
    for x in (-2.0, 2.0):
        M = Matrix.Translation((x, 0, 1.5)) @ Matrix.Rotation(math.radians(90), 4, "Y") @ Matrix.Translation((0, 0, -0.35))
        K.add_cone(a.bm, M, 0.8, 0.8, 0.7, 20, color=col("pink"), smooth=False)
    return a


def rebirth_altar():
    a = Asset("RebirthAltar", (8.6, 8.6, 11.35), 0.25)
    cyl(a.bm, (0, 0, 0), 4.3, 0.7, "violet_d", seg=48)
    cyl(a.bm, (0, 0, 0.7), 4.0, 0.5, "violet_sh", seg=48)
    torus(a.bm, Matrix.Translation((0, 0, 1.2)), 3.7, 0.18, seg=48, tseg=8, color="gold")
    cyl(a.bm, (0, 0, 1.2), 3.0, 0.9, "violet", seg=40)
    torus(a.bm, Matrix.Translation((0, 0, 2.1)), 2.75, 0.15, seg=40, tseg=8, color="pink")
    cyl(a.bm, (0, 0, 2.1), 1.3, 2.0, "violet_sh", seg=16, r2=0.9)
    cyl(a.bm, (0, 0, 4.0), 1.5, 0.5, "gold", seg=16)
    M = Matrix.Translation((0, 0, 7.2)) @ Matrix.Rotation(math.radians(90), 4, "X")
    torus(a.bm, M, 2.7, 0.42, seg=48, tseg=10, color="gold")
    for i, rr in enumerate((2.1, 1.65, 1.2)):
        torus(a.bm, M, rr, 0.16, seg=40, tseg=6, color=RAINBOW[i * 2])
    ball(a.bm, (0, 0, 7.2), 0.7, "white", sub=2)
    for k in range(5):
        ang = math.radians(-60 + k * 30)
        x, z = 0.9 * math.sin(ang), 9.9 + 0.9 * math.cos(ang) * 0.6
        cyl(a.bm, (x, 0, 9.85), 0.28, 0.9 + (0.5 if k == 2 else 0.2), "gold", seg=6, r2=0.05)
    box(a.bm, (0, 0, 9.95), (2.4, 0.6, 0.45), "gold")
    return a


def shop_stall():
    a = Asset("ShopStall", (10.15, 8.66, 9.93), 0.3)
    box(a.bm, (0, -2.6, 1.7), (9.0, 2.0, 3.4), "violet_l")
    box(a.bm, (0, -2.6, 3.6), (9.6, 2.5, 0.5), "pink")
    box(a.bm, (0, 3.6, 3.9), (9.0, 0.7, 7.8), "violet")
    box(a.bm, (0, 0.5, 0.25), (9.6, 7.6, 0.5), "violet_sh")
    for x in (-4.6, 4.6):
        for y in (-3.9, 3.6):
            hgt = 7.6 if y < 0 else 9.4
            for k in range(int(hgt / 0.8)):
                box(a.bm, (x, y, 0.4 + 0.8 * k), (0.7, 0.7, 0.8), "pink" if k % 2 else "white")
            ball(a.bm, (x, y, hgt + 0.5), 0.5, "gold", sub=1)
    ang = math.radians(16)
    for i in range(8):
        x = -4.375 + 1.25 * i
        M = Matrix.Translation((x, -0.3, 8.6)) @ Matrix.Rotation(ang, 4, "X") @ Matrix.Diagonal((1.25, 8.8, 0.35, 1))
        K.add_box(a.bm, M, color=col("pink" if i % 2 == 0 else "white"))
        M2 = Matrix.Translation((x, -4.55, 7.3)) @ Matrix.Diagonal((1.25, 0.3, 0.9, 1))
        K.add_box(a.bm, M2, color=col("pink" if i % 2 == 0 else "white"))
    for i, x in enumerate((-3.0, -1.0, 1.0, 3.0)):
        c = ["gold", "aqua", "lime", "orange"][i]
        torus(a.bm, Matrix.Translation((x, -2.6, 4.15)), 0.62, 0.26, seg=20, tseg=8, color=c)
        torus(a.bm, Matrix.Translation((x, -2.6, 4.55)), 0.5, 0.22, seg=20, tseg=8, color=c)
    box(a.bm, (0, 3.2, 7.2), (6.0, 0.3, 1.6), "gold")
    return a


def meadow_tree():
    a = Asset("MeadowTree", (11.23, 9.98, 14.3), 0.45)
    cyl(a.bm, (0, 0, 0), 1.5, 1.0, "trunk_sh", seg=10, r2=1.0)
    cyl(a.bm, (0, 0, 1.0), 0.95, 6.0, "trunk", seg=10, r2=0.8)

    def leaf(co):
        return col("grass_l") if co.z > 10.5 else col("stem") if co.z > 7.6 else col("leaf_sh")
    for (x, y, z, r) in [(0, 0, 9.4, 4.0), (3.0, -0.3, 8.2, 2.6), (-3.0, 0.3, 8.4, 2.7), (0.3, -2.6, 8.8, 2.6),
                         (0.2, 2.4, 8.6, 2.6), (0.4, -0.3, 11.6, 2.6)]:
        ball(a.bm, (x, y, z), r, leaf, sub=3)
    for (x, y, z) in [(2.4, -2.9, 10.4), (-2.6, -2.8, 9.8), (3.8, -1.4, 8.0), (-1.0, -3.9, 8.3), (1.2, -1.6, 13.4)]:
        ball(a.bm, (x, y, z), 0.5, "flower", sub=1)
    return a


def canyon_arch():
    a = Asset("CanyonRockArch", (32.87, 9.04, 20.15), 0.6)
    pts = []
    for i in range(33):
        t = math.pi * (1 - i / 32)
        pts.append(Vector((12.6 * math.cos(t), 0, 17.2 * math.sin(t) - 0.2)))
    K.add_tube(a.bm, pts, [3.0] * len(pts), seg=10, color=col("coral"), smooth=False, cap_start=True, point_end=False)
    for x in (-12.6, 12.6):
        box(a.bm, (x, 0, 1.6), (7.6, 9.0, 3.2), "coral")
    a.rules["coral"] = lambda p, axis, sign: bands(p[2], 20.2, 0.0, ["sand", "sand_l", "coral", "coral_sh", "coral", "sand_l"], step=1.8) \
        if not (axis == 2 and sign > 0 and p[2] > 16) else "grass"
    return a


def glacier_crystal():
    a = Asset("GlacierCrystal", (8.77, 6.68, 9.2), 0.3)
    ball(a.bm, (0, 0, 0.0), 1.0, "snow", scale=(4.2, 3.2, 2.2), sub=3)
    xs = [((0, -0.3, 0.6), (0, 0, 1), 8.4, 1.25, "cyan"), ((2.0, -0.2, 0.5), (0.35, 0, 1), 5.0, 0.9, "ice"),
          ((-1.9, -0.4, 0.5), (-0.33, -0.1, 1), 5.6, 0.95, "cyan_d"), ((0.7, -1.8, 0.4), (0.1, -0.5, 1), 3.6, 0.7, "lilac"),
          ((-1.0, -1.5, 0.4), (-0.1, -0.5, 1), 3.0, 0.62, "ice"), ((2.7, -1.2, 0.3), (0.6, -0.3, 1), 2.4, 0.5, "cyan")]
    for base, d, length, r, c in xs:
        K.crystal(a.bm, Vector(base), Vector(d), length, r, seg=6, color=col(c), tip=0.3)
    a.rules["snow"] = lambda p, axis, sign: ("snow_l" if (int(p[0] / 1.2) + int(p[1] / 1.2)) % 2 else "snow") \
        if axis == 2 and sign > 0 else "snow_l"
    return a


def volcano_boulder():
    a = Asset("VolcanoBoulder", (10.29, 8.66, 8.26), 0.4)
    bm = K.blob(r=1.0, sx=5.1, sy=4.3, sz=4.1, sub=3, amp=0.1, freq=1.3, seed=7)
    for v in bm.verts:
        v.co.z += 4.1
    lay = K.col_layer(bm)
    for v in bm.verts:
        v[lay] = (*K.lin(col("vrock")), 1.0)
    K.merge_into(a.bm, bm)
    bm.free()

    def rule(p, axis, sign):
        d1, d2, _ = K.cells(Vector(p) * 0.22, seed=3)
        if d2 - d1 < 0.05:
            return "lava" if p[2] < 4.5 else "lava_l"
        if axis == 2 and sign > 0:
            return "vrock_l"
        return "vrock" if p[2] > 3.0 else "vside"
    a.rules["vrock"] = rule
    return a


def sky_balloon():
    a = Asset("SkyBalloon", (10.0, 10.07, 16.5), 0.4)

    def stripes(co):
        ang = math.atan2(co.y, co.x)
        k = int(((ang + math.pi) / (2 * math.pi)) * 14) % 7
        return K.hx(RAINBOW[k])
    ball(a.bm, (0, 0, 12.0), 1.0, stripes, scale=(5.0, 5.0, 4.5), sub=3)
    cyl(a.bm, (0, 0, 6.6), 1.4, 1.2, "pink", seg=14, r2=2.6)
    cyl(a.bm, (0, 0, 4.4), 0.45, 1.4, "orange", seg=8, r2=0.1)
    box(a.bm, (0, 0, 1.0), (2.6, 2.6, 2.0), "gold")
    box(a.bm, (0, 0, 2.1), (2.9, 2.9, 0.4), "gold_sh")
    for sx, sy in ((1, 1), (1, -1), (-1, 1), (-1, -1)):
        K.add_tube(a.bm, [Vector((sx * 1.2, sy * 1.2, 2.2)), Vector((sx * 1.0, sy * 1.0, 6.8))], [0.09, 0.09], seg=4,
                   color=col("white"), smooth=False, cap_start=True, point_end=False)
    return a


BUILDERS = [
    hook_ring, zone_gate, training_pad, rebirth_altar, shop_stall, meadow_tree, canyon_arch,
    glacier_crystal, volcano_boulder, sky_balloon,
    lambda: island("FloatingIsland_Meadow", "Meadow", 30.2, 40.1, 18.0, 1.0, 1),
    lambda: island("FloatingIsland_Canyon", "Canyon", 30.2, 40.1, 18.0, 1.0, 2),
    lambda: island("FloatingIsland_Glacier", "Glacier", 30.2, 40.1, 18.0, 1.0, 3),
    lambda: island("FloatingIsland_Volcano", "Volcano", 30.2, 40.1, 18.0, 1.0, 4),
    lambda: island("FloatingIsland_Sky", "Sky", 30.2, 40.1, 18.0, 1.0, 5),
    lambda: island("FloatingIsland_Lobby", "Lobby", 124.0, 64.0, 24.0, 1.0, 6),
    lambda: island("FloatingIsland_FarSide", "FarSide", 84.0, 42.0, 18.0, 1.0, 7),
]


# --------------------------------------------------------------------- voxel pass ---
def rule_for(asset, color_lin):
    for name, fn in asset.rules.items():
        ref = Vector(K.lin(col(name)))
        if (Vector(color_lin) - ref).length < 0.03:
            return fn
    return None


def voxel(geom, asset, points, polygons, colors, pitch, closed, studs):
    """voxel_stud.Geometry.voxel with a colour hook (asset.rules) on each exposed face."""
    tree = BVHTree.FromPolygons(points, polygons)
    lower = [min(p[a] for p in points) for a in range(3)]
    upper = [max(p[a] for p in points) for a in range(3)]
    lo = [math.floor(v / pitch) for v in lower]
    hi = [math.ceil(v / pitch) - 1 for v in upper]
    cells = VS.surface_cells(tree, lo, hi, pitch, closed)
    cells = {c for c in cells if all(lo[a] <= c[a] <= hi[a] for a in range(3))}
    width = [h - l + 1 for l, h in zip(lo, hi)]
    if not cells or (min(width) >= 3 and len(cells) < 0.12 * math.prod(width)):
        geom.planar(points, polygons, colors, None)
        return

    def clamped(v, a):
        return max(lower[a], min(upper[a], v))

    for axis, u, v in VS.AXES:
        for sign in (-1, 1):
            exposed = set()
            for c in cells:
                nb = list(c)
                nb[axis] += sign
                if tuple(nb) not in cells:
                    exposed.add(c)
            planes = {}
            for c in exposed:
                center = [(x + 0.5) * pitch for x in c]
                center[axis] += sign * pitch / 2
                center = [clamped(x, a) for a, x in enumerate(center)]
                nearest, _, index, _ = tree.find_nearest(Vector(center))
                color = VS.sampled_color(nearest, polygons[index], points, colors)
                fn = rule_for(asset, color)
                if fn:
                    color = Vector(K.lin(col(fn(center, axis, sign))))
                plane = c[axis] + (sign > 0)
                planes.setdefault(plane, {})[(c[u], c[v])] = VS.paint(color)
                if not studs or c[u] % 4 or c[v] % 4 or (axis == 2 and sign < 0):
                    continue
                hood = [tuple(c[k] + (du if k == u else dv if k == v else 0) for k in range(3))
                        for du in (-1, 0, 1) for dv in (-1, 0, 1)]
                if all(n in exposed for n in hood):
                    geom.stud(center, axis, u, v, sign, pitch * 1.35, pitch * 0.19, VS.paint(color, 1.12))
            for plane, grid in sorted(planes.items()):
                for i, j in sorted(grid):
                    color = grid.pop((i, j), None)
                    if color is None:
                        continue
                    w = 1
                    while grid.get((i + w, j)) == color:
                        w += 1
                    h = 1
                    while all(grid.get((x, j + h)) == color for x in range(i, i + w)):
                        h += 1
                    for x in range(i, i + w):
                        for y in range(j, j + h):
                            if (x, y) != (i, j):
                                del grid[x, y]
                    corners = []
                    for x, y in ((i, j), (i + w, j), (i + w, j + h), (i, j + h)):
                        cr = [0.0, 0.0, 0.0]
                        cr[axis] = clamped(plane * pitch, axis)
                        cr[u], cr[v] = clamped(x * pitch, u), clamped(y * pitch, v)
                        corners.append(cr)
                    geom.face(corners if sign > 0 else corners[::-1], color)


def redraw(asset):
    bm = asset.bm
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces[:])
    bm.normal_update()
    layer = K.col_layer(bm)
    geom = VS.Geometry()
    for group in VS.components(bm):
        points, polygons, colors = VS.source(group, layer)
        ext = [max(p[a] for p in points) - min(p[a] for p in points) for a in range(3)]
        closed = all(e.is_manifold for f in group for e in f.edges)
        pitch = asset.pitch
        if min(ext) < pitch * 0.63 or max(ext) < pitch * 2:
            geom.planar(points, polygons, colors, None)
        else:
            dp = min(pitch, max(ext) / 8) if max(ext) < pitch * 7 else pitch
            voxel(geom, asset, points, polygons, colors, dp, closed, asset.studs)
    bm.free()
    # exact bounds = target (sizes the baked map and runtime code were measured against)
    vs = geom.vertices
    lo = [min(v[a] for v in vs) for a in range(3)]
    hi = [max(v[a] for v in vs) for a in range(3)]
    s = [asset.target[a] / (hi[a] - lo[a]) for a in range(3)]
    cx, cy = (lo[0] + hi[0]) / 2, (lo[1] + hi[1]) / 2
    geom.vertices = [((v[0] - cx) * s[0], (v[1] - cy) * s[1], (v[2] - lo[2]) * s[2]) for v in vs]
    return geom, s


def palette_image(all_colors, path, tile=8):
    pal = sorted(set(all_colors))
    tiles = math.ceil(math.sqrt(len(pal)))
    width = 1
    while width < tiles * tile:
        width *= 2
    px = [0.0] * (width * width * 4)
    uv = {}
    for i, c in enumerate(pal):
        x, y = (i % tiles) * tile, (i // tiles) * tile
        uv[c] = ((x + tile / 2) / width, (y + tile / 2) / width)
        rgba = [ch / 23 for ch in c] + [1.0]
        for row in range(y, y + tile):
            st = (row * width + x) * 4
            px[st:st + tile * 4] = rgba * tile
    img = bpy.data.images.new(path.stem, width, width, alpha=False)
    img.pixels.foreach_set(px)
    img.filepath_raw = str(path)
    img.file_format = "PNG"
    img.save()
    return img, uv, len(pal), width


def make_object(name, geom, img, uv_by_color):
    if len(geom.faces) and sum(len(f) - 2 for f in geom.faces) > 19500:
        raise ValueError(f"{name}: {sum(len(f) - 2 for f in geom.faces)} tris, over one MeshPart")
    me = bpy.data.meshes.new(name)
    me.from_pydata(geom.vertices, [], geom.faces)
    me.update()
    ob = bpy.data.objects.new(name, me)
    uvl = me.uv_layers.new(name="UVMap")
    for poly, c in zip(me.polygons, geom.colors, strict=True):
        for li in poly.loop_indices:
            uvl.data[li].uv = uv_by_color[c]
    mat = build.new_mat(name)
    nodes = mat.node_tree.nodes
    sh = next(n for n in nodes if n.type == "BSDF_PRINCIPLED")
    tex = nodes.new("ShaderNodeTexImage")
    tex.image = img
    tex.interpolation = "Closest"
    mat.node_tree.links.new(tex.outputs["Color"], sh.inputs["Base Color"])
    sh.inputs["Roughness"].default_value = 0.53
    me.materials.append(mat)
    return ob


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--out", type=Path, required=True)
    ap.add_argument("--only", nargs="+")
    ap.add_argument("--preview", action="store_true")
    opt = ap.parse_args(sys.argv[sys.argv.index("--") + 1:])
    out = opt.out.resolve()
    out.mkdir(parents=True, exist_ok=True)
    build.reset()
    built = []
    for fn in BUILDERS:
        asset = fn()
        if opt.only and asset.name not in opt.only:
            asset.bm.free()
            continue
        geom, s = redraw(asset)
        built.append((asset, geom, s))
        print(f"VOXEL {asset.name} faces={len(geom.faces)} scale_fix={[round(x, 3) for x in s]}", flush=True)
    img, uv, ncol, width = palette_image([c for _, g, _ in built for c in g.colors], out / "FlingStudPalette.png")
    report = {"palette": {"file": "FlingStudPalette.png", "colors": ncol, "px": width}, "assets": {}}
    for asset, geom, s in built:
        scene = bpy.data.scenes.new(asset.name)
        bpy.context.window.scene = scene
        ob = make_object(asset.name, geom, img, uv)
        scene.collection.objects.link(ob)
        bpy.ops.export_scene.gltf(filepath=str(out / f"{asset.name}.glb"), export_format="GLB", use_active_scene=True)
        tris = build.tris(ob)
        report["assets"][asset.name] = {"tris": tris, "bounds_blender": list(asset.target),
                                        "bounds_roblox": [asset.target[0], asset.target[2], asset.target[1]],
                                        "pitch": asset.pitch, "scale_fix": [round(x, 4) for x in s]}
        if opt.preview:
            cam = build.setup_scene(560, (0.62, 0.80, 0.98))
            scene.view_settings.view_transform = "Standard"
            next(o for o in scene.objects if o.name.startswith("sun")).data.energy = 1.6
            next(o for o in scene.objects if o.name.startswith("rim")).data.energy = 0.5
            scene.world.node_tree.nodes.get("Background").inputs["Strength"].default_value = 0.55
            scene.render.threads_mode = "FIXED"
            scene.render.threads = 4
            build.render_views(cam, str(out / asset.name), 1.9,
                               (("front", Vector((0.45, 1.0, 0.5))), ("side", Vector((1.0, 0.25, 0.35)))))
        print(f"BUILT {asset.name} {tris} tris", flush=True)
    (out / "build-report.json").write_text(json.dumps(report, indent=1), encoding="utf-8")
    bpy.context.preferences.filepaths.save_version = 0
    bpy.ops.wm.save_as_mainfile(filepath=str(out / "fling_stud.blend"))


if __name__ == "__main__":
    main()
