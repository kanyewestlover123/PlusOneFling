-- Print FlingMath.layout(cfg, ZoneCount) as JSON: the course geometry the map
-- stage builds and proves. `lune run lune/layout > design/layout.json`
local serde = require("@lune/serde")
local cfg = require("../src/shared/Config/GameConfig") :: any
local M = require("../src/shared/Core/FlingMath")
local layout = M.layout(cfg, cfg.ZoneCount)
local out = {
	zones = {},
	farSideX = layout.farSideX,
	platformY = cfg.PlatformY,
	platformWidth = cfg.PlatformWidth,
	sidePlaneZ = cfg.SidePlaneZ,
	killPlaneY = cfg.KillPlaneY,
	gravity = cfg.Gravity,
	launchEdgeX = cfg.LaunchEdgeX,
	lobby = cfg.Lobby,
}
for _, z in layout.zones do
	local rings = {}
	for _, r in z.rings do
		table.insert(rings, { r.x, r.y })
	end
	table.insert(out.zones, {
		index = z.index,
		gateX = z.gateX,
		platformX0 = z.platformX0,
		platformX1 = z.platformX1,
		rings = rings,
		gapStartX = z.gapStartX,
		gapWidth = z.gapWidth,
		threshold = z.threshold,
		reach = M.reach and M.reach(cfg, z.threshold) or nil,
	})
end
print(serde.encode("json", out, true))
