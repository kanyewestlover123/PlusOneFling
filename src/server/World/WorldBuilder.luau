--!strict
-- WorldBuilder - the runtime half of the world (section 3).
--
-- The STATIC world is in the place: Workspace.World (assets/map/World_baked.rbxmx, the
-- proven roblox-map build) holds World.Solid (LobbyIsland, Platform1..20, FarSide) and
-- World.Dressing (480 mesh placements). This module builds only what is driven by config
-- and FlingMath, from the mesh templates in ServerStorage.Props
-- (assets/meshes/Props.rbxmx, mesh ids from Studio Import 3D):
--   Workspace.Lobby  - Spawn, Pads/Pad1-4 + VipPad (TrainingPad), RebirthAltar, ShopStall
--   Workspace.Course - Rings/<index> (HookRing, RingIndex + RopeAttach), Gates/GateN (ZoneGate)
-- Names and attributes are the contract the services and controllers read.
--
-- It also checks every deck in World.Solid against FlingMath.layout and warns on a
-- mismatch: the gap a player meets must be the gap the specs prove, and the map is a
-- separate file that could drift from the maths.

local Workspace = game:GetService("Workspace")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

local GameConfig = require(ReplicatedStorage.Shared.Config.GameConfig)
local FlingMath = require(ReplicatedStorage.Shared.Core.FlingMath)

local cfg = GameConfig :: any

local WorldBuilder = {}

local DECK_TOLERANCE = 0.1 -- studs

local function folder(name: string, parent: Instance): Folder
	local f = Instance.new("Folder")
	f.Name = name
	f.Parent = parent
	return f
end

local function label(adornee: BasePart, text: string, offsetY: number, size: number?)
	local gui = Instance.new("BillboardGui")
	-- Sized in STUDS (scale components), so a far pad's label shrinks with distance.
	-- Pixel-sized labels drew every pad's text at full size across the lobby and covered
	-- the hint line (seen in play 2026-12-15). 22 px per stud keeps the old proportions.
	gui.Size = UDim2.fromScale((size or 220) / 22, 60 / 22)
	gui.StudsOffset = Vector3.new(0, offsetY, 0)
	gui.AlwaysOnTop = false
	gui.MaxDistance = 400
	local t = Instance.new("TextLabel")
	t.Size = UDim2.fromScale(1, 1)
	t.BackgroundTransparency = 1
	t.TextScaled = true
	-- Stud Sky world signs (design/art_direction.md, Mold Evolution "World signs"): floating
	-- upper-case Press Start 2P, white with a black outline, no plate behind.
	t.FontFace = Font.new("rbxasset://fonts/families/PressStart2P.json")
	t.TextColor3 = Color3.new(1, 1, 1)
	t.TextStrokeColor3 = Color3.new(0, 0, 0)
	t.TextStrokeTransparency = 0
	t.Text = string.upper(text)
	t.Parent = gui
	gui.Parent = adornee
end

--- Clone a mesh template, sized so its largest horizontal side is `width` (nil = as measured),
--- standing with its base on `baseY` at (x, z). A missing template is loud and becomes a box,
--- so the game still runs and the miss shows in the Output.
local function prop(
	name: string,
	x: number,
	baseY: number,
	z: number,
	width: number?,
	parent: Instance
): BasePart
	local props = ServerStorage:FindFirstChild("Props")
	local template = props and props:FindFirstChild(name)
	local p: BasePart
	if template and template:IsA("BasePart") then
		p = template:Clone()
		if width then
			local s = p.Size
			p.Size = s * (width / math.max(s.X, s.Z))
		end
	else
		warn(`[WorldBuilder] MISSING mesh template ServerStorage.Props.{name}; using a box`)
		local box = Instance.new("Part")
		box.Size = Vector3.new(width or 6, width or 6, width or 6)
		box.Color = Color3.fromRGB(255, 0, 255)
		p = box
	end
	p.Anchored = true
	p.CFrame = CFrame.new(x, baseY + p.Size.Y / 2, z)
	p.Parent = parent
	return p
end

-- Training pads read left to right by colour (Mold Evolution color theory: tier ramp, low tiers
-- green, high tiers pink and orange). One pad mesh, so the tier colour is a disc on its inner circle.
local TIER_COLORS = {
	Color3.fromRGB(95, 203, 62),
	Color3.fromRGB(79, 163, 255),
	Color3.fromRGB(142, 92, 245),
	Color3.fromRGB(255, 79, 168),
	Color3.fromRGB(255, 138, 61),
}

local function tierDisc(pad: BasePart, color: Color3)
	local scale = pad.Size.X / 10 -- the pad mesh is 10 studs wide; inner circle r 3.4 at height 1.02 of 2.3
	local d = Instance.new("Part")
	d.Name = "TierDisc"
	d.Shape = Enum.PartType.Cylinder
	d.Size = Vector3.new(0.14 * scale, 6.9 * scale, 6.9 * scale)
	local base = pad.Position.Y - pad.Size.Y / 2
	d.CFrame = CFrame.new(pad.Position.X, base + 1.06 * scale, pad.Position.Z)
		* CFrame.Angles(0, 0, math.rad(90))
	d.Color = color
	d.Material = Enum.Material.SmoothPlastic
	d.Anchored = true
	d.CanCollide = false
	d.CanQuery = false
	d.CanTouch = false
	d.Parent = pad
end

local function buildLobby(): Folder
	local L = cfg.Lobby
	local lobby = folder("Lobby", Workspace)

	local spawn = Instance.new("SpawnLocation")
	spawn.Name = "Spawn"
	spawn.Anchored = true
	spawn.Neutral = true
	spawn.Duration = 0
	spawn.Size = Vector3.new(10, 1, 10)
	spawn.Position = Vector3.new(L.Spawn[1], 0.5, L.Spawn[3])
	-- The spawn box is invisible: a round aqua spawn pad with a white rim is what players see
	-- (Mold Evolution hub spawn court; a grey slab read as concrete, 2026-12-17).
	spawn.Transparency = 1
	spawn.Material = Enum.Material.SmoothPlastic
	spawn.Parent = lobby
	local function disc(name: string, d: number, h: number, y: number, color: Color3)
		local c = Instance.new("Part")
		c.Name = name
		c.Shape = Enum.PartType.Cylinder
		c.Size = Vector3.new(h, d, d)
		c.CFrame = CFrame.new(L.Spawn[1], y, L.Spawn[3]) * CFrame.Angles(0, 0, math.rad(90))
		c.Color = color
		c.Material = Enum.Material.SmoothPlastic
		c.Anchored = true
		c.CanCollide = false
		c.CanQuery = false
		c.CanTouch = false
		c.Parent = lobby
	end
	disc("SpawnRim", 12, 0.7, 0.35, Color3.fromRGB(255, 255, 255))
	disc("SpawnPad", 10, 0.76, 0.38, Color3.fromRGB(111, 221, 235))

	local pads = folder("Pads", lobby)
	for i, xz in L.Pads do
		local mult = cfg.TrainingPadMultipliers[i]
		local need = cfg.TrainingPadRebirthsRequired[i]
		local pad = prop("TrainingPad", xz[1], 0, xz[2], L.PadSize, pads)
		pad.Name = `Pad{i}`
		pad.CanCollide = true
		pad:SetAttribute("PadIndex", i)
		pad:SetAttribute("Multiplier", mult)
		pad:SetAttribute("RebirthsRequired", need)
		tierDisc(pad, TIER_COLORS[math.min(i, #TIER_COLORS)])
		label(pad, if need == 0 then `x{mult} Power` else `x{mult} Power - Rebirth {need}`, 4)
	end
	local vip = prop("TrainingPad", L.VipPad[1], 0, L.VipPad[2], L.PadSize, pads)
	vip.Name = "VipPad"
	vip.CanCollide = true
	vip:SetAttribute("PadIndex", 0)
	vip:SetAttribute("Multiplier", cfg.VipPadMultiplier)
	local glow = Instance.new("PointLight")
	glow.Color = Color3.fromRGB(255, 200, 40)
	glow.Range = 14
	glow.Brightness = 2
	glow.Parent = vip
	tierDisc(vip, Color3.fromRGB(255, 200, 61))
	label(vip, `VIP x{cfg.VipPadMultiplier}`, 4)

	local function station(name: string, xz: { number }, action: string)
		local p = prop(name, xz[1], 0, xz[2], 8, lobby)
		p.Name = name
		p.CanCollide = true
		label(p, action, p.Size.Y / 2 + 2)
		local prompt = Instance.new("ProximityPrompt")
		prompt.Name = "Open"
		prompt.ActionText = action
		prompt.ObjectText = ""
		prompt.HoldDuration = 0
		prompt.MaxActivationDistance = 12
		prompt.RequiresLineOfSight = false
		prompt.Parent = p
	end
	station("RebirthAltar", L.RebirthAltar, "Rebirth")
	station("ShopStall", L.ShopStall, "Shop")
	return lobby
end

local function gate(zone: number, x: number, threshold: number, parent: Instance)
	local p = prop("ZoneGate", x, cfg.PlatformY, 0, nil, parent)
	p.Name = `Gate{zone}`
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p:SetAttribute("Zone", zone)
	local top = p.Size.Y / 2 + 4
	label(p, if zone > cfg.ZoneCount then "THE FAR SIDE" else `ZONE {zone}`, top, 260)
	if threshold > 0 then
		label(p, `gap ahead needs {FlingMath.short(threshold)} power`, top + 5, 300)
	end
end

--- Warn for every deck the map is missing or has in the wrong place.
local function checkDecks(layout: FlingMath.Layout): number
	local world = Workspace:FindFirstChild("World")
	local solid = world and world:FindFirstChild("Solid")
	if solid == nil then
		warn("[WorldBuilder] Workspace.World.Solid is missing: the map is not in the place")
		return -1
	end
	local bad = 0
	local function expect(name: string, x0: number, x1: number)
		local deck = solid:FindFirstChild(name) :: BasePart?
		if deck == nil then
			warn(`[WorldBuilder] deck {name} missing from World.Solid`)
			bad += 1
			return
		end
		local dx0 = deck.Position.X - deck.Size.X / 2
		local dx1 = deck.Position.X + deck.Size.X / 2
		local top = deck.Position.Y + deck.Size.Y / 2
		if
			math.abs(dx0 - x0) > DECK_TOLERANCE
			or math.abs(dx1 - x1) > DECK_TOLERANCE
			or math.abs(top - cfg.PlatformY) > DECK_TOLERANCE
		then
			warn(
				`[WorldBuilder] deck {name} spans x {dx0}..{dx1} top {top}; the layout says {x0}..{x1} top {cfg.PlatformY}`
			)
			bad += 1
		end
	end
	for _, zone in layout.zones do
		expect(`Platform{zone.index}`, zone.platformX0, zone.platformX1)
	end
	expect("FarSide", layout.farSideX, layout.farSideX + 80)
	return bad
end

--- Build the runtime world. Idempotent: an earlier build is replaced.
function WorldBuilder.build(): FlingMath.Layout
	for _, name in { "Lobby", "Course" } do
		local old = Workspace:FindFirstChild(name)
		if old then
			old:Destroy()
		end
	end
	buildLobby()

	-- White cloud layer under the course (Terrain.Clouds replicates from the server).
	local clouds = Workspace.Terrain:FindFirstChildOfClass("Clouds") or Instance.new("Clouds")
	clouds.Cover = 0.55
	clouds.Density = 0.55
	clouds.Color = Color3.fromRGB(255, 255, 255)
	clouds.Parent = Workspace.Terrain

	local layout = FlingMath.layout(cfg, cfg.CourseZonesBuilt)
	local course = folder("Course", Workspace)
	local rings = folder("Rings", course)
	local gates = folder("Gates", course)
	local ringIndex = 0
	for _, zone in layout.zones do
		gate(zone.index, zone.gateX, zone.threshold, gates)
		for _, r in zone.rings do
			ringIndex += 1
			local ring = prop("HookRing", r.x, r.y, cfg.SidePlaneZ, nil, rings)
			ring.CFrame = CFrame.new(r.x, r.y, cfg.SidePlaneZ)
			ring.Name = tostring(ringIndex)
			ring.CanCollide = false
			ring.CanQuery = false
			ring.CanTouch = false
			ring:SetAttribute("RingIndex", ringIndex)
			ring:SetAttribute("Zone", zone.index)
			local att = Instance.new("Attachment")
			att.Name = "RopeAttach"
			att.Parent = ring
		end
	end
	gate(cfg.CourseZonesBuilt + 1, layout.farSideX, 0, gates)

	local bad = checkDecks(layout)
	print(`[WorldBuilder] {#layout.zones} zones, {ringIndex} rings, deck check: {bad} mismatches`)
	return layout
end

return WorldBuilder
