# Writes design/mesh_build.json for procedural_props.py (roblox-3d-model skill).
# CUTE RESTYLE 2026-12-17 ("Candy Sky", design/art_direction.md, vault note 03 Art Direction):
# smooth shading, rounded bevels, pastel palette from the Cloud Fishing ART_BRIEF, cf_lib-style
# faces (tall black eyes + white glint, pink blush, small smile) looking at the camera.
# Camera sits on Roblox +Z = Blender +Y, so faces point +Y.
# Asset names, origins and footprints match the section 3 set so every placement still fits.
import json, math, sys

P = [
 # row 0 neutrals
 ("ink","#1E2A4A"),("eye","#16131F"),("white","#FFFFFF"),("cream","#FFF8EC"),
 ("paper","#F3EAD8"),("cloud_shade","#DCEBFA"),("sky_pastel","#BFE6FF"),("sky","#4FB6FF"),
 # row 1 blues / greens
 ("sky_deep","#2C7FD8"),("lagoon","#27C4B4"),("mint","#A8EBC0"),("mint_deep","#5FD3B0"),
 ("grass","#8ED16B"),("grass_mid","#6DBE5A"),("grass_dark","#4FA64A"),("leaf_light","#B4E68A"),
 # row 2 pinks / lilacs
 ("bubblegum","#FF9EC7"),("pink_light","#FFD1E6"),("berry","#FF5D7D"),("berry_dark","#E0436A"),
 ("blush","#FF8FB0"),("lilac","#C9A8FF"),("lilac_light","#E6D9FF"),("lilac_deep","#9A74F0"),
 # row 3 warm
 ("honey","#FFC53D"),("honey_dark","#E8A21E"),("butter","#FFE680"),("lemon","#FFF3B0"),
 ("sunset","#FF8A5B"),("apricot","#FFB38A"),("apricot_dark","#F29470"),("peach_deep","#E0705A"),
 # row 4 bakery
 ("cookie","#E0A96D"),("cookie_dark","#B87A45"),("caramel","#C98A50"),("choco","#8A5634"),
 ("choco_dark","#6A3E24"),("sand","#FFE0B0"),("coral","#F07B5B"),("teal","#3BB5A6"),
 # row 5 ice / plum
 ("ice","#E4F7FF"),("ice_light","#BDEBFF"),("ice_mid","#8FD8FA"),("ice_deep","#5FBDEE"),
 ("snow","#FAFDFF"),("plum","#7A5C8E"),("plum_dark","#574170"),("plum_light","#A68BBE"),
 # row 6 glows
 ("tangerine","#FF9F43"),("lava_yellow","#FFD85C"),("lava_pink","#FF6F91"),("amber_glow","#FFC23A"),
 ("amber_core","#FFE08A"),("glow_cyan","#7FF6FF"),("glow_white","#FFF8D6"),("glow_pink","#FF9ED8"),
 # row 7 candy
 ("gold","#FFCF4A"),("gold_dark","#E6A93A"),("red_candy","#FF6B6B"),("red_dark","#E04B5A"),
 ("blue_candy","#6FA8FF"),("purple","#A97CFF"),("cream_shade","#EADFC8"),("grey_soft","#C9CEDB"),
]
GLOW = {"tangerine","lava_yellow","lava_pink","amber_glow","amber_core","glow_cyan","glow_white","glow_pink"}
pal = {"file":"FlingPalette.png","swatch_px":32,"grid":8,
       "colors":[dict(name=n,hex=h,**({"glow":True} if n in GLOW else {})) for n,h in P]}


def sphere(r, pos, color, subdiv=3, scale=None, rules=None):
    d = {"prim":"ico","r":r,"subdiv":subdiv,"pos":list(pos),"color":color}
    if scale: d["scale"] = list(scale)
    if rules: d["rules"] = rules
    return d


def face(c, radii, size=1.0, ydir=1, eye_sep=0.30, eye_z=0.10, smile=True, blush=True):
    """cf_lib face on an ellipsoid (centre c, radii rx, ry, rz) looking along ydir*Y."""
    cx, cy, cz = c
    rx, ry, rz = radii
    s = min(rx, rz) * size

    def surf(dx, dz, push=1.0):
        dy = math.sqrt(max(0.0, 1 - dx * dx - dz * dz))
        return [cx + rx * dx, cy + ydir * ry * dy * push, cz + rz * dz]

    parts = []
    for sx in (-1, 1):
        e = surf(sx * eye_sep, eye_z, 0.985)
        parts.append(sphere(1.0, e, "eye", 2, [0.10 * s, 0.07 * s, 0.155 * s]))
        g = [e[0] - 0.03 * s, e[1] + ydir * 0.06 * s, e[2] + 0.055 * s]
        parts.append(sphere(1.0, g, "white", 1, [0.04 * s, 0.03 * s, 0.045 * s]))
        if blush:
            b = surf(sx * (eye_sep + 0.2), eye_z - 0.16, 0.99)
            parts.append(sphere(1.0, b, "blush", 1, [0.10 * s, 0.035 * s, 0.06 * s]))
    if smile:
        m = surf(0.0, eye_z - 0.15, 1.0)
        path = []
        for i in range(7):
            t = -1 + 2 * i / 6
            path.append([round(0.10 * s * t, 4), round(0.05 * s * t * t, 4)])
        parts.append({"prim":"sweep","path":path,"sides":6,"rx":0.022 * s,"ry":0.03 * s,
                      "pos":[m[0], m[1] - ydir * 0.01 * s, m[2]],"color":"eye"})
    return parts


SMOOTH = {"shading":"smooth","smooth_angle":48}
A = []

# 1 HookRing: a pink frosted donut with a glowing honey pearl ------------------
A.append({"name":"HookRing","kind":"hook_ring","origin":"ring_centre","tri_cap":4000,**SMOOTH,
 "target_studs":[6,6,1.3],"front":{"blender":"hole axis = Blender Y","roblox":"hole axis along Z, symmetric"},
 "collision":"CanCollide=false (rope anchor)","glow_radius":1.5,"glow_max":1,
 "parts":[
  {"prim":"torus","R":2.35,"r":0.65,"seg":40,"seg2":14,"rot":[90,0,0],"color":"bubblegum",
   "rules":[{"type":"random","frac":0.05,"seed":3,"color":"lemon"},{"type":"random","frac":0.05,"seed":7,"color":"sky"},
            {"type":"random","frac":0.05,"seed":11,"color":"mint"},{"type":"random","frac":0.04,"seed":13,"color":"white"}]},
  sphere(0.72, [0,0,0], "amber_core", 3),
 ]})

# 2 ZoneGate: candy-cane pillars, a fluffy cloud bar, a gold medal sign ---------
gate = [
  {"prim":"lathe","profile":[[0,0],[2.5,0],[2.8,0.3],[2.8,1.1],[2.5,1.5],[0,1.5]],"seg":32,"at":[[0,-16,0],[0,16,0]],"color":"berry"},
  {"prim":"lathe","profile":[[0,1.4]]+[[1.6,round(1.4+1.1*k,3)] for k in range(18)]+[[1.6,20.0],[0,20.0]],"seg":24,"at":[[0,-16,0],[0,16,0]],"color":"white",
   "rules":[{"type":"strata","step":2.2,"colors":["white","red_candy"]}]},
  sphere(2.2, [0,-16,21.3], "bubblegum", 3), sphere(2.2, [0,16,21.3], "bubblegum", 3),
]
for i, y in enumerate([-14, -10.5, -7, -3.5, 0, 3.5, 7, 10.5, 14]):
    r = 2.9 if i % 2 == 0 else 2.4
    gate.append(sphere(r, [0, y, 23.4 + (0.3 if i % 2 else 0)], "white", 3))
gate += [
  {"prim":"lathe","profile":[[0,-0.45],[4.3,-0.45],[4.6,-0.15],[4.6,0.15],[4.3,0.45],[0,0.45]],"seg":40,"rot":[90,0,0],"pos":[0,0,29.8],"color":"gold"},
  {"prim":"lathe","profile":[[0,-0.55],[3.9,-0.55],[3.9,0.55],[0,0.55]],"seg":40,"rot":[90,0,0],"pos":[0,0,29.8],"color":"cream","tag":"sign"},
]
A.append({"name":"ZoneGate","kind":"landmark","origin":"base_centre","tri_cap":9000,**SMOOTH,
 "target_studs":[5.6,34.4,37.6],"front":{"blender":"sign plate on both faces (normal +/-Y)","roblox":"sign normal +/-Z; player runs through along +X"},
 "collision":"CanCollide=false (gates are non-colliding; crossing is credited by position)","parts":gate})

# 3 TrainingPad: a squishy round cushion with a candy dumbbell -------------------
A.append({"name":"TrainingPad","kind":"prop","origin":"base_centre","tri_cap":5000,**SMOOTH,
 "target_studs":[10,2.2,10],"front":{"blender":"round; dumbbell along X","roblox":"round; dumbbell along X"},
 "collision":"Box (step-on pad)","glow_radius":6.0,"glow_max":1,
 "parts":[
  {"prim":"lathe","profile":[[0,0],[4.55,0],[4.9,0.15],[5.0,0.45],[4.9,0.75],[4.6,0.92],[0,0.92]],"seg":48,"color":"blue_candy",
   "rules":[{"type":"bands","zmin":0.86,"stops":[[0.86,"cream"]]}]},
  {"prim":"torus","R":4.15,"r":0.2,"seg":48,"seg2":8,"pos":[0,0,0.95],"color":"glow_cyan"},
  {"prim":"lathe","profile":[[0,0.9],[3.55,0.9],[3.55,1.0],[0,1.0]],"seg":48,"color":"amber_glow",
   "rules":[{"type":"stripes","count":12,"colors":["amber_glow","amber_core"]}]},
  {"prim":"rod","a":[-1.9,0,1.55],"b":[1.9,0,1.55],"r":0.26,"seg":12,"color":"cream"},
  sphere(0.75, [-2.0,0,1.55], "berry", 3), sphere(0.75, [2.0,0,1.55], "berry", 3),
 ]})

# 4 RebirthAltar: a two-tier cake, a lilac gem and a happy glowing star ----------
A.append({"name":"RebirthAltar","kind":"landmark","origin":"base_centre","tri_cap":9000,**SMOOTH,
 "target_studs":[8.6,11,8.6],"front":{"blender":"round; star faces +Y","roblox":"star faces +Z (camera)"},
 "collision":"Hull","glow_radius":2.0,"glow_max":3,
 "parts":[
  {"prim":"lathe","profile":[[0,0],[4.0,0],[4.3,0.25],[4.3,1.15],[4.0,1.4],[0,1.4]],"seg":48,"color":"lilac",
   "rules":[{"type":"bands","zmin":1.0,"stops":[[1.0,"cream"]]},
            {"type":"stripes","count":16,"colors":["cream",None],"zmin":0.55,"zmax":1.05}]},
  {"prim":"lathe","profile":[[0,1.4],[2.9,1.4],[3.1,1.6],[3.1,2.5],[2.9,2.7],[0,2.7]],"seg":48,"color":"bubblegum",
   "rules":[{"type":"bands","zmin":2.35,"stops":[[2.35,"cream"]]}]},
  {"prim":"lathe","profile":[[0,2.7],[1.25,2.7],[1.0,3.4],[0.95,4.2],[1.3,4.5],[0,4.5]],"seg":24,"color":"lilac_light"},
  {"prim":"lathe","profile":[[0,4.4],[2.0,4.5],[2.5,4.85],[2.4,5.2],[0,5.2]],"seg":32,"color":"gold"},
  {"prim":"lathe","profile":[[0,4.9],[1.1,5.7],[1.0,7.6],[0,8.6]],"seg":6,"color":"lilac",
   "rules":[{"type":"stripes","count":6,"colors":["lilac","pink_light"]}]},
  {"prim":"star","points":5,"r_out":1.6,"r_in":0.8,"depth":1.1,"rot":[90,0,0],"pos":[0,0,9.75],"color":"amber_glow"},
  sphere(1.0, [-0.3,0.42,9.95], "eye", 2, [0.15,0.08,0.24]), sphere(1.0, [0.3,0.42,9.95], "eye", 2, [0.15,0.08,0.24]),
  sphere(1.0, [-0.34,0.5,10.05], "white", 1, [0.06,0.04,0.07]), sphere(1.0, [0.26,0.5,10.05], "white", 1, [0.06,0.04,0.07]),
  sphere(1.0, [-0.62,0.3,9.6], "blush", 1, [0.16,0.05,0.1]), sphere(1.0, [0.62,0.3,9.6], "blush", 1, [0.16,0.05,0.1]),
 ]})

# 5 ShopStall: a candy shop with a scalloped awning and lollipops ----------------
sx = [-4.375 + 1.25 * i for i in range(8)]
red_x = [x for i, x in enumerate(sx) if i % 2 == 0]; wht_x = [x for i, x in enumerate(sx) if i % 2 == 1]
aw_y, aw_z, aw_ang = -0.35, 8.6, 15.8
shop = [
  {"prim":"box","size":[9.0,1.8,3.4],"bevel":0.4,"bevel_segments":3,"pos":[0,-2.9,1.7],"color":"pink_light"},
  {"prim":"box","size":[9.6,2.4,0.45],"bevel":0.2,"bevel_segments":3,"pos":[0,-2.9,3.55],"color":"cookie"},
  {"prim":"box","size":[9.0,0.6,7.6],"bevel":0.25,"bevel_segments":3,"pos":[0,3.4,3.8],"color":"mint"},
  {"prim":"box","size":[0.5,6.4,3.4],"bevel":0.2,"bevel_segments":2,"at":[[-4.4,0.3,1.7],[4.4,0.3,1.7]],"color":"pink_light"},
  {"prim":"lathe","profile":[[0,0]]+[[0.34,round(0.4*k,2)] for k in range(20)]+[[0,7.6]],"seg":12,"at":[[-4.6,-3.9,0],[4.6,-3.9,0]],"color":"cream",
   "rules":[{"type":"strata","step":0.8,"colors":["cream","bubblegum"]}]},
  {"prim":"lathe","profile":[[0,0]]+[[0.34,round(0.4*k,2)] for k in range(25)]+[[0,9.7]],"seg":12,"at":[[-4.6,3.6,0],[4.6,3.6,0]],"color":"cream",
   "rules":[{"type":"strata","step":0.8,"colors":["cream","bubblegum"]}]},
  {"prim":"box","size":[1.27,8.83,0.32],"bevel":0.1,"bevel_segments":2,"rot":[aw_ang,0,0],"at":[[x,aw_y,aw_z] for x in red_x],"color":"berry"},
  {"prim":"box","size":[1.27,8.83,0.32],"bevel":0.1,"bevel_segments":2,"rot":[aw_ang,0,0],"at":[[x,aw_y,aw_z] for x in wht_x],"color":"white"},
  {"prim":"lathe","profile":[[0,-0.1],[0.62,-0.1],[0.62,0.1],[0,0.1]],"seg":16,"rot":[90,0,0],"at":[[x,-4.62,6.75] for x in red_x],"color":"berry"},
  {"prim":"lathe","profile":[[0,-0.1],[0.62,-0.1],[0.62,0.1],[0,0.1]],"seg":16,"rot":[90,0,0],"at":[[x,-4.62,6.75] for x in wht_x],"color":"white"},
  sphere(0.5, [-4.6,-3.9,7.9], "honey", 2), sphere(0.5, [4.6,-3.9,7.9], "honey", 2),
]
for i, x in enumerate([-3.0, -1.0, 1.0, 3.0]):
    shop.append({"prim":"rod","a":[x,-2.9,3.75],"b":[x,-2.9,5.4],"r":0.1,"seg":8,"color":"white"})
    cols = [["berry","white"],["sky","white"],["honey","white"],["mint_deep","white"]][i]
    shop.append({"prim":"lathe","profile":[[0,-0.22],[0.8,-0.22],[0.92,0],[0.8,0.22],[0,0.22]],"seg":24,"rot":[90,0,0],
                 "pos":[x,-2.9,6.0],"color":cols[0],"rules":[{"type":"stripes","count":8,"colors":cols}]})
A.append({"name":"ShopStall","kind":"prop","origin":"base_centre","tri_cap":9000,**SMOOTH,
 "target_studs":[10.2,10,9.3],"front":{"blender":"-Y (counter front)","roblox":"-Z under the importer convention; yaw 180 if Studio shows it at +Z"},
 "collision":"Box","parts":shop})

# 6 MeadowTree: a puffy lollipop tree with a sleepy smile and cherries -----------
leaf = None
tree = [{"prim":"lathe","profile":[[0,0],[1.4,0],[1.1,0.4],[0.8,1.2],[0.7,4.0],[0.68,6.6],[0,6.7]],"seg":16,"color":"caramel"}]
tree.append(sphere(4.2, [0,0,9.0], "grass", 3, rules=leaf))
for (x, y, z, r) in [(3.0,-0.6,7.9,2.7),(-3.0,-0.6,8.1,2.8),(0.3,-2.8,8.6,2.8),(0.2,-0.4,11.7,2.6)]:
    tree.append(sphere(r, [x, y, z], "grass", 2, rules=leaf))
tree += face([0,0,9.0], [4.2,4.2,4.2], size=1.2, eye_z=-0.02)
for (x, z) in [(2.3, 10.8), (-2.5, 11.0), (3.2, 8.2), (-3.4, 8.4)]:
    y = math.sqrt(max(0.0, 4.2 ** 2 - x ** 2 - (z - 9.0) ** 2)) - 0.1
    tree.append(sphere(0.42, [x, y, z], "red_candy", 2))
A.append({"name":"MeadowTree","kind":"tree","origin":"base_centre","tri_cap":6000,**SMOOTH,
 "target_studs":[11,14.3,11],"front":{"blender":"face +Y","roblox":"face +Z (camera)"},
 "collision":"Box is acceptable","parts":tree})

# 7 CanyonRockArch: a candy rainbow standing on two smiling clouds ----------------
bands = ["berry","sunset","butter","grass","sky","lilac"]
arch = []
for k, col in enumerate(bands):
    ax, az = 14.0 - 1.7 * k, 20.0 - 1.7 * k
    path = [[round(ax * math.cos(math.pi * (1 - i / 32)), 3), round(az * math.sin(math.pi * (1 - i / 32)) - 0.8, 3)] for i in range(33)]
    arch.append({"prim":"sweep","path":path,"sides":12,"rx":0.98,"ry":3.4,"color":col})
for sxn in (-1, 1):
    c = [sxn * 9.8, 0.4, 0.6]
    arch.append(sphere(1.0, c, "white", 3, [5.2, 4.4, 3.4]))
    arch.append(sphere(1.0, [sxn * 13.2, -0.6, 0.2], "white", 2, [3.4, 3.6, 2.6]))
    arch.append(sphere(1.0, [sxn * 6.8, -0.4, 0.2], "white", 2, [3.0, 3.4, 2.4]))
    arch += face(c, [5.2, 4.4, 3.4], size=0.8, eye_z=0.22)
A.append({"name":"CanyonRockArch","kind":"landmark","origin":"base_centre","tri_cap":9000,**SMOOTH,
 "target_studs":[31,21,10],"front":{"blender":"opening faces +/-Y; cloud faces +Y","roblox":"opening faces +/-Z"},
 "collision":"PreciseConvexDecomposition if anything passes under the span","clip_below":0.0,"parts":arch})

# 8 GlacierCrystal: pastel gems in a smiling snow mound ----------------------------
gem = [{"type":"stripes","count":6,"colors":["ice_light","ice_mid","lilac_light"]},{"type":"normal","min_nz":0.55,"color":"ice"}]
def xtal(r, h, tip, pos, rot):
    return {"prim":"lathe","profile":[[0,-1.2],[r,-1.2],[r,h],[0,h+tip]],"seg":6,"pos":pos,"rot":rot,"color":"ice_light","cap_color":"ice_deep","rules":gem}
xt = [sphere(1.0, [0,0,0.3], "snow", 3, [3.3,2.8,1.8])]
xt += [xtal(1.3,7.0,2.2,[0,-0.4,0],[0,0,0]), xtal(0.9,4.2,1.5,[1.9,-0.2,0],[0,24,10]),
       xtal(0.95,4.6,1.5,[-1.8,-0.5,0],[0,-22,-8]), xtal(0.7,3.0,1.1,[0.6,-1.9,0],[28,8,0]),
       xtal(0.65,2.6,1.0,[-0.9,-1.6,0],[30,-6,0]), xtal(0.5,1.8,0.8,[2.6,-1.4,0],[15,35,0])]
xt += face([0,0,0.3], [3.3,2.8,1.8], size=1.0, eye_z=0.12)
A.append({"name":"GlacierCrystal","kind":"rock","origin":"base_centre","tri_cap":6000,**SMOOTH,
 "target_studs":[7,10,6],"front":{"blender":"face +Y","roblox":"face +Z"},"collision":"Hull","clip_below":0.0,"parts":xt})

# 9 VolcanoBoulder: a round plum lava-pebble with glowing cracks and a face --------
A.append({"name":"VolcanoBoulder","kind":"rock","origin":"base_centre","tri_cap":7000,**SMOOTH,
 "target_studs":[9.6,8,8.4],"front":{"blender":"face +Y","roblox":"face +Z"},"collision":"Hull","clip_below":0.0,"glow_radius":3.0,"glow_max":4,
 "parts":[
  sphere(0.88, [0,0,3.6], "lava_yellow", 2, [4.8,4.2,4.4]),
  {"prim":"ico","r":1.0,"subdiv":3,"scale":[4.8,4.2,4.4],"pos":[0,0,3.6],"color":"plum_light","cap_color":"tangerine",
   "shatter":{"planes":[[1,0.25,0.1,0.12],[0.25,-0.3,1,0.22]],"gap":0.12,"cut_color":"tangerine"}},
 ] + face([0,0,3.6], [4.8,4.2,4.4], size=0.95, eye_z=0.05)})

# 10 SkyBalloon: a striped pastel balloon with a happy face -------------------------
A.append({"name":"SkyBalloon","kind":"prop","origin":"base_centre","tri_cap":7000,**SMOOTH,
 "target_studs":[10,16.5,10],"front":{"blender":"face +Y","roblox":"face +Z"},"collision":"CanCollide=false (sky decor)",
 "glow_radius":1.5,"glow_max":1,"parts":[
  {"prim":"lathe","profile":[[0.9,6.6],[1.6,7.3],[3.0,8.6],[4.3,10.2],[5.0,12.0],[5.0,13.6],[4.3,15.0],[3.0,15.9],[1.4,16.4],[0,16.5]],
   "seg":32,"color":"bubblegum","rules":[{"type":"stripes","count":16,"colors":["bubblegum","cream","sky_pastel","cream","butter","cream","lilac_light","cream"]}]},
  {"prim":"torus","R":0.95,"r":0.18,"seg":16,"seg2":8,"pos":[0,0,6.6],"color":"cookie_dark"},
  {"prim":"lathe","profile":[[0,0],[0.38,0.35],[0,1.3]],"seg":10,"pos":[0,0,4.6],"color":"tangerine"},
  {"prim":"box","size":[2.4,2.4,2.0],"bevel":0.35,"bevel_segments":3,"pos":[0,0,1.0],"color":"cookie"},
  {"prim":"box","size":[2.7,2.7,0.4],"bevel":0.18,"bevel_segments":2,"pos":[0,0,2.05],"color":"cookie_dark"},
 ] + [{"prim":"rod","a":[sx_ * 1.05, sy_ * 1.05, 2.2],"b":[sx_ * 0.72, sy_ * 0.72, 6.6],"r":0.07,"seg":6,"color":"cookie_dark"}
      for sx_, sy_ in [(1,1),(1,-1),(-1,1),(-1,-1)]]
   + face([0,0,12.4], [5.0,5.0,3.8], size=1.0, eye_z=0.12)})

# 11-15 islands: little cakes on clouds -----------------------------------------------
# frosting lip overhangs the cake body (1.0 vs 0.93), so drips hang visibly inside the 30x40 footprint
prof = [[0,0],[0.97,0],[1.0,-0.35],[0.99,-1.0],[0.95,-1.25],[0.93,-1.5],[0.93,-5.5],[0.915,-6.4],[0.86,-7.5],[0.74,-9.1],[0.55,-10.5],[0.32,-11.5],[0,-11.9]]


def _sef(t, n=5):
    c, si = abs(math.cos(t)), abs(math.sin(t))
    return (c ** n + si ** n) ** (-1.0 / n)


def island(name, frost, edge, drip, layers, puff="white", glow=None, puff_face=True):
    rules = [
        {"type":"bands","stops":[[-1.3, edge], [-6.0, layers[0]], [-99, layers[-1]]]},
        {"type":"normal","min_nz":0.9,"color":frost},
    ]
    parts = [{"prim":"lathe","profile":prof,"seg":56,"superellipse":5,"scale":[15,20,1],"color":layers[0],"rules":rules}]
    for k in range(22):  # frosting drips round the rim
        t = 2 * math.pi * (k + 0.5) / 22
        f = _sef(t)
        x, y = 15 * f * math.cos(t) * 0.94, 20 * f * math.sin(t) * 0.95
        long = k % 3 == 1
        parts.append(sphere(1.0, [round(x, 3), round(y, 3), -2.6 if long else -2.0], drip, 2,
                            [1.05, 1.05, 1.9 if long else 1.3]))
    for k in range(8):
        a = math.radians(22.5 + 45 * k)
        parts.append(sphere(1.0, [round(9.6 * math.cos(a), 3), round(12.6 * math.sin(a), 3), -10.2], puff, 3, [4.4, 5.0, 3.6]))
    front = [0, 13.6, -10.2]
    parts.append(sphere(1.0, front, puff, 3, [4.8, 5.2, 3.9]))
    parts.append(sphere(1.0, [0, 0, -13.3], puff, 3, [8.0, 10.5, 4.7]))
    if puff_face:
        parts += face(front, [4.8, 5.2, 3.9], size=1.1, eye_z=0.12)
    d = {"name":name,"kind":"cliff","origin":"top_centre","tri_cap":20000,**SMOOTH,
         "target_studs":[30,18,40],"front":{"blender":"top 30 X by 40 Y; cloud face +Y","roblox":"top 30 X by 40 Z; cloud face +Z (camera)"},
         "collision":"CanCollide=false (the deck part above carries collision)",
         "notes":"cake body (frosting top, drip blobs, layers) on a ring of cloud puffs, one smiling puff toward the camera. Stretch-safe.",
         "parts":parts}
    if glow: d.update(glow)
    return d


A.append(island("FloatingIsland_Meadow", "grass", "grass", "cream", ["cookie", "cookie_dark"]))
A.append(island("FloatingIsland_Canyon", "butter", "butter", "pink_light", ["apricot", "apricot_dark"]))
A.append(island("FloatingIsland_Glacier", "snow", "snow", "snow", ["ice_mid", "ice_deep"]))
A.append(island("FloatingIsland_Volcano", "plum_light", "plum_light", "tangerine", ["plum", "plum_dark"],
                puff="lilac_light", glow={"glow_radius":8.0,"glow_max":40}))
A.append(island("FloatingIsland_Sky", "cream", "cream", "gold", ["white", "sky_pastel"]))

json.dump({"comment":"Cute 'Candy Sky' prop definitions for procedural_props.py (roblox-3d-model). Blender units = studs, Z up. Regenerate: python design/mesh_build_src.py design/mesh_build.json",
           "palette":pal,"assets":A}, open(sys.argv[1], "w"), indent=1)
print(len(A), "assets")
