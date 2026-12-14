# Writes design/mesh_build.json (kept as a generator so the island variants stay consistent).
import json, sys
P = [
 # row 0 neutrals / metals
 ("white","#F4F4F0"),("steel_light","#C8CCD2"),("steel","#969BA0"),("steel_dark","#5A5F66"),
 ("charcoal","#33363B"),("near_black","#1E1F24"),("gold","#E8B83A"),("gold_dark","#B08020"),
 # row 1 wood / earth
 ("wood_light","#C8915A"),("wood_mid","#A06A3A"),("wood_dark","#6E4424"),("rope","#D9B77A"),
 ("rope_dark","#A8854E"),("earth","#7A5232"),("earth_dark","#4E331F"),("sand","#E6CF94"),
 # row 2 greens
 ("grass","#6CCB3C"),("grass_mid","#4FA82E"),("grass_dark","#357A22"),("leaf_light","#8EDB52"),
 ("leaf_mid","#5DB33A"),("leaf_dark","#3E8A2A"),("moss","#7A9A3A"),("mint","#A6E8B0"),
 # row 3 canyon
 ("sandstone_light","#E39A62"),("sandstone","#D67A45"),("sandstone_dark","#B85C33"),("sandstone_deep","#8E4026"),
 ("canyon_shadow","#6A2E1C"),("canyon_tan","#EBC08A"),("rust","#C2552F"),("clay","#F0B48A"),
 # row 4 glacier
 ("snow","#FFFFFF"),("ice_pale","#DFF4FF"),("ice_light","#B4E6FA"),("ice_mid","#7FCDF0"),
 ("ice_deep","#4AA6DC"),("ice_dark","#2C76B8"),("glacier_rock","#8796A8"),("glacier_rock_dark","#5C6A7E"),
 # row 5 volcano
 ("basalt","#3A3438"),("basalt_dark","#252126"),("basalt_light","#57505A"),("lava_yellow","#FFE45C"),
 ("lava_orange","#FF9A1F"),("lava_red","#F2541B"),("ember","#A8301A"),("ash","#7A7278"),
 # row 6 sky / glows
 ("marble","#FAF7F0"),("marble_shade","#DDD8CC"),("cloud","#EAF2FA"),("sky_blue","#7EC8F5"),
 ("amber_glow","#FFC23A"),("amber_core","#FFD970"),("glow_cyan","#6FF2FF"),("glow_white","#FFF8D6"),
 # row 7 brights
 ("red","#E83A3A"),("red_dark","#B02525"),("blue","#3A7BE8"),("blue_dark","#2452A8"),
 ("yellow","#FFD23A"),("purple","#A060E8"),("purple_light","#D0A8FF"),("pink","#FF7EB8"),
]
GLOW = {"lava_yellow","lava_orange","lava_red","amber_glow","amber_core","glow_cyan","glow_white","purple_light"}
pal = {"file":"FlingPalette.png","swatch_px":32,"grid":8,
       "colors":[dict(name=n,hex=h,**({"glow":True} if n in GLOW else {})) for n,h in P]}

A = []
# 1 HookRing ---------------------------------------------------------------
A.append({"name":"HookRing","kind":"hook_ring","origin":"ring_centre","tri_cap":2500,
 "target_studs":[6,6,1.2],"front":{"blender":"-Y (hole axis = Blender Y)","roblox":"hole axis along Z, symmetric"},
 "collision":"CanCollide=false recommended (rope anchor; a colliding ring snags the flung player)","glow_radius":1.5,"glow_max":1,
 "parts":[
  {"prim":"torus","R":2.4,"r":0.6,"seg":28,"seg2":8,"rot":[90,0,0],"color":"steel",
   "rules":[{"type":"stripes","count":28,"colors":["steel","steel","steel","steel_dark"]},
            {"type":"normal","min_nz":0.75,"color":"steel_light"}]},
  {"prim":"ico","r":1.1,"subdiv":1,"scale":[1,0.52,1],"color":"amber_core",
   "rules":[{"type":"normal","max_nz":-0.3,"color":"amber_glow"}]},
  {"prim":"lathe","profile":[[0,-0.2],[0.8,-0.2],[0.8,0.2],[0,0.2]],"seg":8,"phase":22.5,"rot":[90,0,0],"color":"steel_dark"},
  {"prim":"lathe","profile":[[0,0],[0.22,0],[0.22,1.25],[0,1.25]],"seg":6,"rot":[0,90,0],"pos":[0.9,0,0],
   "radial":{"count":4,"axis":"y","offset":45},"color":"steel_dark"},
 ]})
# 2 ZoneGate --------------------------------------------------------------
pill = [[0,-16,0],[0,16,0]]
def at(z): return [[0,-16,z],[0,16,z]]
A.append({"name":"ZoneGate","kind":"landmark","origin":"base_centre","tri_cap":6000,"tri_target":"3000-8000",
 "target_studs":[5,34,36],"front":{"blender":"symmetric; sign plate blank on both faces (normal +/-Y)","roblox":"sign normal +/-Z; player runs through along +X"},
 "collision":"PreciseConvexDecomposition (Box or Hull fill the opening and block the run), or CanCollide=false plus two invisible pillar boxes",
 "parts":[
  {"prim":"box","size":[5.4,5.4,2.0],"bevel":0.3,"at":at(1.0),"color":"steel_dark","rules":[{"type":"normal","min_nz":0.7,"color":"steel"}]},
  {"prim":"box","size":[4.2,4.2,6.0],"bevel":0.35,"at":at(5.0),"rot":[0,0,4],"color":"steel_light"},
  {"prim":"box","size":[4.2,4.2,6.0],"bevel":0.35,"at":at(11.0),"rot":[0,0,-5],"color":"steel"},
  {"prim":"box","size":[4.2,4.2,6.0],"bevel":0.35,"at":at(17.0),"rot":[0,0,3],"color":"steel_light"},
  {"prim":"box","size":[5.4,5.4,1.6],"bevel":0.3,"at":at(20.8),"color":"steel_dark"},
  {"prim":"box","size":[3.4,36.0,2.8],"bevel":0.25,"pos":[0,0,23.0],"color":"wood_mid","rules":[{"type":"normal","min_nz":0.7,"color":"wood_light"}]},
  {"prim":"box","size":[2.2,28.4,1.2],"bevel":0.15,"pos":[0,0,19.0],"color":"wood_dark"},
  {"prim":"box","size":[3.7,0.7,3.1],"bevel":0.1,"at":[[0,-10,23.0],[0,10,23.0]],"color":"steel_dark"},
  {"prim":"box","size":[2.0,1.6,1.6],"bevel":0.15,"pos":[0,0,25.0],"color":"wood_dark"},
  {"prim":"lathe","profile":[[0,-0.4],[4.4,-0.4],[4.4,0.4],[0,0.4]],"seg":24,"rot":[90,0,0],"pos":[0,0,29.8],"color":"gold",
   "rules":[{"type":"normal","max_nz":-0.5,"color":"gold_dark"}]},
  {"prim":"lathe","profile":[[0,-0.5],[3.9,-0.5],[3.9,0.5],[0,0.5]],"seg":24,"rot":[90,0,0],"pos":[0,0,29.8],"color":"marble","tag":"sign"},
 ]})
# 3 TrainingPad -----------------------------------------------------------
A.append({"name":"TrainingPad","kind":"prop","origin":"base_centre","tri_cap":4000,
 "target_studs":[10,1.2,10],"front":{"blender":"round; dumbbell along X","roblox":"round; dumbbell along X (course axis)"},
 "collision":"Box is fine (it is a step-on pad)","glow_radius":6.0,"glow_max":1,
 "notes":"base disc is 1.05 tall to the glowing top; the raised dumbbell emblem adds ~1 stud, so measured height is the emblem top",
 "parts":[
  {"prim":"lathe","profile":[[0,0],[5.0,0],[5.0,0.65],[4.75,0.9],[0,0.9]],"seg":24,"color":"blue_dark",
   "rules":[{"type":"normal","min_nz":0.9,"color":"steel_light"},{"type":"bands","zmin":0.66,"stops":[[0.66,"blue"]]}]},
  {"prim":"lathe","profile":[[4.5,0.85],[4.5,1.1],[3.9,1.1],[3.9,0.85]],"closed":True,"seg":24,"color":"glow_cyan"},
  {"prim":"lathe","profile":[[0,0.85],[3.6,0.85],[3.6,1.05],[0,1.05]],"seg":24,"color":"amber_glow",
   "rules":[{"type":"stripes","count":8,"colors":["amber_glow","amber_core"],"offset":0}]},
  {"prim":"rod","a":[-2.3,0,1.35],"b":[2.3,0,1.35],"r":0.24,"seg":8,"color":"steel_light"},
  {"prim":"lathe","profile":[[0,-0.25],[0.75,-0.25],[0.75,0.25],[0,0.25]],"seg":10,"rot":[0,90,0],"at":[[-1.55,0,1.35],[1.55,0,1.35]],"color":"charcoal"},
  {"prim":"lathe","profile":[[0,-0.17],[0.55,-0.17],[0.55,0.17],[0,0.17]],"seg":10,"rot":[0,90,0],"at":[[-2.0,0,1.35],[2.0,0,1.35]],"color":"steel_dark"},
 ]})
# 4 RebirthAltar ----------------------------------------------------------
A.append({"name":"RebirthAltar","kind":"landmark","origin":"base_centre","tri_cap":6000,
 "target_studs":[8,10,8],"front":{"blender":"octagonal, star faces +/-Y","roblox":"star faces +/-Z (camera)"},
 "collision":"Hull (the floating star is a disconnected island; Box would make a solid 10-tall block)","glow_radius":2.0,"glow_max":3,
 "parts":[
  {"prim":"lathe","profile":[[0,0],[4.3,0],[4.3,0.9],[3.5,0.9],[3.5,1.8],[2.0,1.8],[1.7,2.4],[1.5,4.0],[2.6,4.7],[2.8,5.2],[0,5.2]],
   "seg":8,"phase":22.5,"color":"marble",
   "rules":[{"type":"bands","stops":[[2.3,"marble_shade"]],"zmin":2.3,"zmax":4.4},
            {"type":"normal","min_nz":0.9,"zmax":2.0,"color":"gold"},
            {"type":"bands","zmin":4.4,"stops":[[4.4,"purple"]]}]},
  {"prim":"lathe","profile":[[0,4.9],[1.0,5.8],[0.9,7.7],[0,8.6]],"seg":6,"color":"purple_light",
   "rules":[{"type":"stripes","count":6,"colors":["purple_light","pink"]}]},
  {"prim":"lathe","profile":[[0,0],[0.45,0.4],[0.4,1.2],[0,1.7]],"seg":6,"pos":[1.3,0.3,4.8],"rot":[0,28,0],"color":"purple_light"},
  {"prim":"lathe","profile":[[0,0],[0.45,0.4],[0.4,1.2],[0,1.7]],"seg":6,"pos":[-1.3,-0.3,4.8],"rot":[0,-28,0],"color":"purple_light"},
  {"prim":"star","points":5,"r_out":1.4,"r_in":0.6,"depth":0.7,"rot":[90,0,0],"pos":[0,0,9.75],"color":"amber_glow",
   "rules":[{"type":"normal","max_nz":-0.2,"color":"amber_core"}]},
 ]})
# 5 ShopStall -------------------------------------------------------------
sx = [-4.375+1.25*i for i in range(8)]
red_x = [x for i,x in enumerate(sx) if i%2==0]; wht_x=[x for i,x in enumerate(sx) if i%2==1]
aw_y, aw_z, aw_ang = -0.35, 8.6, 15.8
A.append({"name":"ShopStall","kind":"prop","origin":"base_centre","tri_cap":6000,
 "target_studs":[10,10,8],"front":{"blender":"-Y (counter front modelled facing Blender -Y)",
   "roblox":"-Z under the measured importer convention (Roblox = (-x, z, y) of Blender). If Studio shows the counter at +Z, yaw the part 180 degrees"},
 "collision":"Box","parts":[
  {"prim":"box","size":[9.0,1.8,3.4],"bevel":0.12,"pos":[0,-2.9,1.7],"color":"wood_mid"},
  {"prim":"box","size":[9.6,2.4,0.35],"bevel":0.08,"pos":[0,-2.9,3.55],"color":"wood_light"},
  {"prim":"box","size":[9.0,0.5,7.6],"bevel":0.1,"pos":[0,3.4,3.8],"color":"wood_dark"},
  {"prim":"box","size":[0.4,6.4,3.4],"bevel":0.08,"at":[[-4.4,0.3,1.7],[4.4,0.3,1.7]],"color":"wood_mid"},
  {"prim":"lathe","profile":[[0,0],[0.3,0],[0.3,7.6],[0,7.6]],"seg":6,"at":[[-4.6,-3.9,0],[4.6,-3.9,0]],"color":"wood_dark"},
  {"prim":"lathe","profile":[[0,0],[0.3,0],[0.3,9.7],[0,9.7]],"seg":6,"at":[[-4.6,3.6,0],[4.6,3.6,0]],"color":"wood_dark"},
  {"prim":"box","size":[1.27,8.83,0.3],"rot":[aw_ang,0,0],"at":[[x,aw_y,aw_z] for x in red_x],"color":"red"},
  {"prim":"box","size":[1.27,8.83,0.3],"rot":[aw_ang,0,0],"at":[[x,aw_y,aw_z] for x in wht_x],"color":"white"},
  {"prim":"box","size":[10.0,0.2,0.7],"pos":[0,-4.62,7.05],"color":"red_dark"},
  {"prim":"lathe","profile":[[0,-0.09],[0.62,-0.09],[0.62,0.09],[0,0.09]],"seg":10,"rot":[90,0,0],"at":[[x,-4.62,6.75] for x in red_x],"color":"red"},
  {"prim":"lathe","profile":[[0,-0.09],[0.62,-0.09],[0.62,0.09],[0,0.09]],"seg":10,"rot":[90,0,0],"at":[[x,-4.62,6.75] for x in wht_x],"color":"white"},
  {"prim":"rod","a":[-4.6,-3.4,6.5],"b":[4.6,-3.4,6.5],"r":0.12,"seg":6,"color":"wood_dark"},
  {"prim":"rod","a":[0,0,0],"b":[0,0,0.55],"r":0.07,"seg":4,"at":[[-2.6,-3.4,5.95],[0,-3.4,5.95],[2.6,-3.4,5.95]],"color":"rope_dark"},
  {"prim":"torus","R":0.6,"r":0.19,"seg":12,"seg2":6,"rot":[90,0,0],"at":[[-2.6,-3.4,5.35],[0,-3.4,5.35],[2.6,-3.4,5.35]],"color":"rope",
   "rules":[{"type":"stripes","count":12,"colors":["rope","rope_dark"]}]},
  {"prim":"torus","R":0.6,"r":0.19,"seg":12,"seg2":6,"rot":[0,90,0],"at":[[-4.95,-3.9,5.0],[4.95,-3.9,5.0]],"color":"rope",
   "rules":[{"type":"stripes","count":12,"colors":["rope","rope_dark"]}]},
  {"prim":"torus","R":0.65,"r":0.2,"seg":12,"seg2":6,"at":[[3.0,-2.9,3.92],[3.0,-2.9,4.3]],"color":"rope",
   "rules":[{"type":"stripes","count":12,"colors":["rope","rope_dark"]}]},
 ]})
# 6 MeadowTree ------------------------------------------------------------
leaf_rules=[{"type":"normal","min_nz":0.45,"color":"leaf_light"},{"type":"normal","max_nz":-0.35,"color":"leaf_dark"}]
blobs=[(0,0,9.0,4.0),(2.9,0.5,7.9,2.7),(-2.8,-0.4,8.1,2.8),(0.4,-2.6,8.4,2.6),(-0.3,2.7,8.6,2.7),(0.2,0.3,11.4,2.6)]
A.append({"name":"MeadowTree","kind":"tree","origin":"base_centre","tri_cap":4000,"tri_target":2500,
 "target_studs":[11,14,11],"front":{"blender":"none (radial)","roblox":"none (radial)"},
 "collision":"Box is acceptable; a trunk-sized invisible box is kinder","parts":[
  {"prim":"lathe","profile":[[0,0],[1.35,0],[0.95,0.6],[0.75,3.5],[0.7,6.5],[0,6.6]],"seg":7,"color":"wood_mid",
   "rules":[{"type":"stripes","count":7,"colors":["wood_mid","wood_dark"]}]}]+
 [{"prim":"ico","r":r,"subdiv":3,"pos":[x,y,z],"color":"leaf_mid","noise":{"amp":0.09*r,"scale":1.6,"seed":i+1},"rules":leaf_rules}
  for i,(x,y,z,r) in enumerate(blobs)]})
# 7 CanyonRockArch --------------------------------------------------------
import math
path=[]
N=26
for i in range(N+1):
    t=math.pi*(1-i/N)
    c=math.cos(t); s=math.sin(t)
    x=10.4*math.copysign(abs(c)**0.75,c); z=19.6*s-0.8
    path.append([round(x,3),round(z,3)])
strata=[{"type":"strata","step":2.3,"colors":["sandstone","sandstone_light","sandstone","sandstone_dark"]},
        {"type":"normal","min_nz":0.75,"color":"canyon_tan"},{"type":"normal","max_nz":-0.6,"color":"sandstone_deep"}]
A.append({"name":"CanyonRockArch","kind":"landmark","origin":"base_centre","tri_cap":5000,"tri_target":"3000-8000",
 "target_studs":[30,22,10],"front":{"blender":"arch opening faces +/-Y","roblox":"opening faces +/-Z (camera sees through it)"},
 "collision":"PreciseConvexDecomposition if anything passes under the span; Box fills the opening","clip_below":0.0,
 "parts":[
  {"prim":"sweep","path":path,"sides":9,"rx":[4.7,3.5,2.9,3.5,4.7],"ry":[4.9,4.4,3.9,4.4,4.9],"color":"sandstone",
   "noise":{"amp":0.75,"scale":0.22,"seed":7},"cap_color":"sandstone_dark","rules":strata},
  {"prim":"lathe","profile":[[0,0],[5.4,0],[5.2,1.3],[4.2,2.6],[2.0,3.3],[0,3.4]],"seg":9,"scale":[1,0.92,1],"pos":[-10.2,0,-0.3],
   "noise":{"amp":0.16,"scale":0.45,"seed":3,"mode":"radial"},"color":"sandstone","cap_color":"sandstone_dark","rules":strata},
  {"prim":"lathe","profile":[[0,0],[5.4,0],[5.2,1.3],[4.2,2.6],[2.0,3.3],[0,3.4]],"seg":9,"scale":[1,0.92,1],"pos":[10.2,0,-0.3],"rot":[0,0,20],
   "noise":{"amp":0.16,"scale":0.45,"seed":5,"mode":"radial"},"color":"sandstone","cap_color":"sandstone_dark","rules":strata},
 ]})
# 8 GlacierCrystal --------------------------------------------------------
ice=[{"type":"stripes","count":6,"colors":["ice_light","ice_mid","ice_pale"]},{"type":"normal","min_nz":0.55,"color":"ice_pale"}]
def xtal(r,h,tip,pos,rot): return {"prim":"lathe","profile":[[0,-1.2],[r,-1.2],[r,h],[0,h+tip]],"seg":6,"pos":pos,"rot":rot,"color":"ice_light","cap_color":"ice_deep","rules":ice}
A.append({"name":"GlacierCrystal","kind":"rock","origin":"base_centre","tri_cap":4000,"tri_target":600,
 "target_studs":[7,10,7],"front":{"blender":"none","roblox":"none"},"collision":"Hull","clip_below":0.0,
 "parts":[
  {"prim":"ico","r":1.0,"subdiv":1,"scale":[3.3,2.8,1.5],"pos":[0,0,0.3],"color":"glacier_rock","cap_color":"glacier_rock_dark",
   "noise":{"amp":0.12,"scale":1.2,"seed":2},"rules":[{"type":"normal","min_nz":0.55,"color":"snow"},{"type":"normal","max_nz":0.0,"color":"glacier_rock_dark"}]},
  xtal(1.3,7.4,2.2,[0,0,0],[0,0,0]),
  xtal(0.9,4.4,1.5,[1.9,0.6,0],[0,24,10]),
  xtal(0.95,4.8,1.5,[-1.8,-0.3,0],[0,-22,-8]),
  xtal(0.7,3.0,1.1,[0.6,-1.9,0],[28,8,0]),
  xtal(0.65,2.6,1.0,[-0.7,1.9,0],[-30,-6,0]),
  xtal(0.5,1.8,0.8,[2.6,-1.4,0],[15,35,0]),
 ]})
# 9 VolcanoBoulder --------------------------------------------------------
A.append({"name":"VolcanoBoulder","kind":"rock","origin":"base_centre","tri_cap":4000,"tri_target":600,
 "target_studs":[9,8,8],"front":{"blender":"none","roblox":"none"},"collision":"Hull","clip_below":0.0,"glow_radius":3.0,"glow_max":4,
 "parts":[
  {"prim":"ico","r":0.86,"subdiv":1,"scale":[4.8,4.2,4.6],"pos":[0,0,3.4],"color":"lava_yellow","cap_color":"lava_orange"},
  {"prim":"ico","r":1.0,"subdiv":2,"scale":[4.8,4.2,4.6],"pos":[0,0,3.4],"color":"basalt","cap_color":"basalt_dark",
   "noise":{"amp":0.14,"scale":1.3,"seed":11},
   "shatter":{"planes":[[1,0.25,0.1,0.12],[0.15,1,-0.35,-0.08],[0.25,-0.3,1,0.22]],"gap":0.1,"cut_color":"lava_orange"},
   "rules":[{"type":"normal","min_nz":0.6,"color":"basalt_light"},{"type":"normal","max_nz":-0.3,"color":"basalt_dark"}]},
 ]})
# 10 SkyBalloon -----------------------------------------------------------
A.append({"name":"SkyBalloon","kind":"prop","origin":"base_centre","tri_cap":5000,
 "target_studs":[10,16,10],"front":{"blender":"none (radial)","roblox":"none (radial)"},"collision":"CanCollide=false (sky decor)",
 "glow_radius":1.5,"glow_max":1,"parts":[
  {"prim":"lathe","profile":[[0.9,6.6],[1.6,7.3],[3.0,8.6],[4.3,10.2],[5.0,12.0],[5.0,13.6],[4.3,15.0],[3.0,15.9],[1.4,16.4],[0,16.5]],
   "seg":16,"color":"red","rules":[{"type":"stripes","count":16,"colors":["red","white","yellow","white"]},
     {"type":"bands","zmin":16.0,"stops":[[16.0,"gold"]]},{"type":"normal","max_nz":-0.95,"color":"charcoal"}]},
  {"prim":"torus","R":0.95,"r":0.16,"seg":12,"seg2":4,"pos":[0,0,6.6],"color":"wood_dark"},
  {"prim":"rod","a":[0,0,0],"b":[0,0,1],"r":0.07,"seg":4,"color":"rope_dark","pos":[0,0,0]},
  {"prim":"lathe","profile":[[0,-0.2],[0.4,-0.2],[0.4,0.2],[0,0.2]],"seg":8,"pos":[0,0,4.4],"color":"steel_dark"},
  {"prim":"lathe","profile":[[0,0],[0.38,0.35],[0,1.3]],"seg":6,"pos":[0,0,4.6],"color":"lava_orange",
   "rules":[{"type":"normal","min_nz":0.2,"color":"lava_yellow"}]},
  {"prim":"box","size":[2.4,2.4,2.0],"bevel":0.12,"pos":[0,0,1.0],"color":"wood_light","rules":[{"type":"normal","max_nz":-0.5,"color":"wood_dark"}]},
  {"prim":"box","size":[2.65,2.65,0.35],"bevel":0.08,"pos":[0,0,2.05],"color":"wood_dark"},
 ]+[{"prim":"rod","a":[sx_*1.05,sy_*1.05,2.2],"b":[sx_*0.72,sy_*0.72,6.6],"r":0.07,"seg":4,"color":"rope_dark"}
    for sx_,sy_ in [(1,1),(1,-1),(-1,1),(-1,-1)]]+
   [{"prim":"rod","a":[sx_*1.0,0,4.4],"b":[sx_*0.4,0,4.4],"r":0.06,"seg":4,"color":"steel_dark"} for sx_ in (1,-1)]})
# drop the stray zero-length helper rod
A[-1]["parts"]=[p for p in A[-1]["parts"] if not (p["prim"]=="rod" and p.get("b")==[0,0,1])]
# 11-15 islands ------------------------------------------------------------
prof=[[0,0],[1.0,0],[1.0,-0.9],[0.98,-1.9],[0.93,-2.9],[0.86,-4.4],[0.78,-6.1],[0.69,-7.7],[0.58,-9.6],[0.47,-11.4],[0.36,-13.2],[0.24,-15.0],[0.12,-16.7],[0,-18.0]]
def island(name, color, rules, extra=None, noise_amp=0.13, seed=1, glow=None, notes="", seg=24):
    body={"prim":"lathe","profile":prof,"seg":seg,"superellipse":5,"scale":[15,20,1],"color":color,
          "noise":{"amp":noise_amp,"scale":3.1,"scale_z":0.45,"seed":seed,"mode":"radial","lock_above":-1.0,"one_sided":"in"},"rules":rules}
    d={"name":name,"kind":"cliff","origin":"top_centre","tri_cap":1500,"tri_target":1500,
       "target_studs":[30,18,40],"front":{"blender":"none (top footprint 30 X by 40 Y)","roblox":"none (top footprint 30 X by 40 Z)"},
       "collision":"CanCollide=false if the deck part above carries collision; otherwise Hull (Box makes a 30x18x40 block)",
       "notes":"top is a superellipse (n=5) touching 30x40 at the axis midpoints; deck corners overhang the rounded corners by ~1.6 studs per axis. Stretch-safe: one lathe body, no small detail."+notes,
       "parts":[body]+(extra or [])}
    if glow: d.update(glow)
    return d
A.append(island("FloatingIsland_Meadow","earth",[
  {"type":"strata","step":3.0,"colors":["earth","earth_dark"]},
  {"type":"bands","zmin":-14.0,"zmax":99,"stops":[[-1.0,"grass"],[-2.0,"grass_dark"]]},
  {"type":"bands","zmax":-13.0,"stops":[[-99,"steel_dark"]]},
  {"type":"normal","min_nz":0.9,"color":"grass"}],seed=1))
A.append(island("FloatingIsland_Canyon","sandstone",[
  {"type":"strata","step":2.3,"colors":["sandstone_light","sandstone","sandstone_dark","sandstone"]},
  {"type":"bands","zmin":-1.0,"stops":[[-1.0,"canyon_tan"]]},
  {"type":"bands","zmax":-14.5,"stops":[[-99,"sandstone_deep"]]},
  {"type":"normal","min_nz":0.9,"color":"canyon_tan"}],seed=2))
A.append(island("FloatingIsland_Glacier","ice_light",[
  {"type":"strata","step":3.0,"colors":["ice_light","ice_mid"]},
  {"type":"bands","zmax":-10.0,"stops":[[-14.0,"ice_deep"],[-99,"ice_dark"]]},
  {"type":"bands","zmin":-2.0,"stops":[[-2.0,"snow"]]},
  {"type":"normal","min_nz":0.9,"color":"snow"}],seed=3))
A.append(island("FloatingIsland_Volcano","basalt",[
  {"type":"strata","step":2.6,"colors":["basalt","basalt_dark"]},
  {"type":"bands","zmin":-1.0,"stops":[[-1.0,"ash"]]},
  {"type":"normal","min_nz":0.9,"color":"basalt_light"},
  {"type":"stripes","count":36,"colors":[None, None, None, "lava_orange", None, None, None, None, None, None, None, None, None, None, None, None, None, None, None, None, None, None, None, None, None, None, None, None, None, None, None, None, None, None, None, None],"zmax":-1.2,"zmin":-15.5},
  {"type":"stripes","count":36,"colors":[None, None, None, None, "lava_red", None, None, None, None, None, None, None, None, None, None, None, None, None, None, None, None, None, None, None, None, None, None, None, None, None, None, None, None, None, None, None],"zmax":-1.2,"zmin":-9.0},
  {"type":"stripes","count":36,"colors":[None, None, None, None, None, None, None, None, None, None, None, None, "lava_orange", None, None, None, None, None, None, None, None, None, None, None, None, None, None, None, None, None, None, None, None, None, None, None],"zmax":-1.2,"zmin":-13.0},
  {"type":"stripes","count":36,"colors":[None, None, None, None, None, None, None, None, None, None, None, None, None, None, None, None, None, None, None, None, None, "lava_orange", None, None, None, None, None, None, None, None, None, None, None, None, None, None],"zmax":-1.2,"zmin":-16.5},
  {"type":"stripes","count":36,"colors":[None, None, None, None, None, None, None, None, None, None, None, None, None, None, None, None, None, None, None, None, None, None, "lava_yellow", None, None, None, None, None, None, None, None, None, None, None, None, None],"zmax":-1.2,"zmin":-6.0},
  {"type":"stripes","count":36,"colors":[None, None, None, None, None, None, None, None, None, None, None, None, None, None, None, None, None, None, None, None, None, None, None, None, None, None, None, None, None, "lava_orange", None, None, None, None, None, None],"zmax":-1.2,"zmin":-11.0}],seed=4,seg=36,
  glow={"glow_radius":8.0,"glow_max":4}))
A.append(island("FloatingIsland_Sky","marble",[
  {"type":"strata","step":3.0,"colors":["marble","marble_shade"]},
  {"type":"bands","zmin":-1.0,"stops":[[-1.0,"gold"]]},
  {"type":"bands","zmax":-15.5,"stops":[[-99,"gold"]]},
  {"type":"normal","min_nz":0.9,"color":"marble"}],seed=5,noise_amp=0.08,
  extra=[{"prim":"ico","r":1.0,"subdiv":2,"scale":[4.6,4.6,3.0],"at":[[10.0,0,-5.2],[-10.0,0,-5.2],[0,14.4,-5.6],[0,-14.4,-5.6],[7.4,10.0,-7.4],[-7.4,-10.0,-7.4]],
          "color":"cloud","noise":{"amp":0.15,"scale":1.5,"seed":6},"rules":[{"type":"normal","max_nz":-0.4,"color":"sky_blue"},{"type":"normal","min_nz":0.5,"color":"white"}]}],
  notes=" Four cloud puffs ring the body at y~-6; stretched 4x they become longer cloud banks, which still reads."))

json.dump({"comment":"Prop definitions for procedural_props.py (roblox-3d-model skill). Blender units = studs, Z up. Regenerate: see HANDOFF / manifest.generator.",
           "palette":pal,"assets":A}, open(sys.argv[1],"w"), indent=1)
print(len(A),"assets")
