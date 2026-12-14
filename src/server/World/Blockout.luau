--!strict
-- Blockout - the section 2 placeholder world: the lobby island and the first
-- cfg.CourseZonesBuilt zones of the course, as plain parts, built from
-- FlingMath.layout so the gaps the player meets are exactly the gaps the specs
-- prove. Section 3 replaces this with the proven roblox-map build; the names
-- and attributes below (Course.Rings[i].RingIndex, Lobby pads' PadIndex) are
-- the contract that build must keep.

local Workspace = game:GetService("Workspace")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local GameConfig = require(ReplicatedStorage.Shared.Config.GameConfig)
local FlingMath = require(ReplicatedStorage.Shared.Core.FlingMath)

local cfg = GameConfig :: any

local Blockout = {}

local BIOME_COLORS = {
	Color3.fromRGB(110, 190, 90), -- Meadow 1-4
	Color3.fromRGB(200, 100, 60), -- Canyon 5-8
	Color3.fromRGB(170, 220, 255), -- Glacier 9-12
	Color3.fromRGB(70, 50, 50), -- Volcano 13-16
	Color3.fromRGB(240, 240, 255), -- Stratosphere 17-20
}

local function biomeColor(zone: number): Color3
	return BIOME_COLORS[math.clamp((zone - 1) // 4 + 1, 1, #BIOME_COLORS)]
end

local function part(props: { [string]: any }, parent: Instance): Part
	local p = Instance.new("Part")
	p.Anchored = true
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	for k, v in props do
		(p :: any)[k] = v
	end
	p.Parent = parent
	return p
end

local function label(adornee: BasePart, text: string, offsetY: number, size: number?)
	local gui = Instance.new("BillboardGui")
	gui.Size = UDim2.fromOffset(size or 220, 60)
	gui.StudsOffset = Vector3.new(0, offsetY, 0)
	gui.AlwaysOnTop = false
	gui.MaxDistance = 400
	local t = Instance.new("TextLabel")
	t.Size = UDim2.fromScale(1, 1)
	t.BackgroundTransparency = 1
	t.TextScaled = true
	t.Font = Enum.Font.GothamBlack
	t.TextColor3 = Color3.new(1, 1, 1)
	t.TextStrokeTransparency = 0.2
	t.Text = text
	t.Parent = gui
	gui.Parent = adornee
end

local function folder(name: string, parent: Instance): Folder
	local f = Instance.new("Folder")
	f.Name = name
	f.Parent = parent
	return f
end

local function buildLobby(): Folder
	local L = cfg.Lobby
	local lobby = folder("Lobby", Workspace)
	part({
		Name = "Island",
		Size = Vector3.new(L.SizeX, 8, L.SizeZ),
		Position = Vector3.new(L.CenterX, -4, 0),
		Color = Color3.fromRGB(120, 170, 100),
		Material = Enum.Material.Grass,
	}, lobby)

	local spawn = Instance.new("SpawnLocation")
	spawn.Name = "Spawn"
	spawn.Anchored = true
	spawn.Neutral = true
	spawn.Duration = 0
	spawn.Size = Vector3.new(10, 1, 10)
	spawn.Position = Vector3.new(L.Spawn[1], 0.5, L.Spawn[3])
	spawn.Color = Color3.fromRGB(240, 240, 240)
	spawn.Parent = lobby

	local pads = folder("Pads", lobby)
	for i, xz in L.Pads do
		local mult = cfg.TrainingPadMultipliers[i]
		local need = cfg.TrainingPadRebirthsRequired[i]
		local pad = part({
			Name = `Pad{i}`,
			Size = Vector3.new(L.PadSize, 1, L.PadSize),
			Position = Vector3.new(xz[1], 0.5, xz[2]),
			Color = Color3.fromHSV(0.12 + i * 0.12, 0.7, 1),
			Material = Enum.Material.Neon,
		}, pads)
		pad:SetAttribute("PadIndex", i)
		pad:SetAttribute("Multiplier", mult)
		pad:SetAttribute("RebirthsRequired", need)
		label(pad, if need == 0 then `x{mult} Power` else `x{mult} Power · Rebirth {need}`, 4)
	end
	local vip = part({
		Name = "VipPad",
		Size = Vector3.new(L.PadSize, 1, L.PadSize),
		Position = Vector3.new(L.VipPad[1], 0.5, L.VipPad[2]),
		Color = Color3.fromRGB(255, 200, 40),
		Material = Enum.Material.Neon,
	}, pads)
	vip:SetAttribute("PadIndex", 0)
	vip:SetAttribute("Multiplier", cfg.VipPadMultiplier)
	label(vip, `VIP x{cfg.VipPadMultiplier}`, 4)

	local function station(name: string, xz: { number }, color: Color3, action: string)
		local p = part({
			Name = name,
			Size = Vector3.new(8, 6, 8),
			Position = Vector3.new(xz[1], 3, xz[2]),
			Color = color,
			Material = Enum.Material.SmoothPlastic,
		}, lobby)
		label(p, action, 5)
		local prompt = Instance.new("ProximityPrompt")
		prompt.Name = "Open"
		prompt.ActionText = action
		prompt.ObjectText = ""
		prompt.HoldDuration = 0
		prompt.MaxActivationDistance = 12
		prompt.RequiresLineOfSight = false
		prompt.Parent = p
	end
	station("RebirthAltar", L.RebirthAltar, Color3.fromRGB(160, 90, 255), "Rebirth")
	station("ShopStall", L.ShopStall, Color3.fromRGB(80, 160, 255), "Shop")
	return lobby
end

local function gate(zone: number, x: number, threshold: number, parent: Instance)
	local color = biomeColor(zone)
	local m = Instance.new("Model")
	m.Name = `Gate{zone}`
	for _, z in { -16, 16 } do
		part({
			Size = Vector3.new(2, 24, 2),
			Position = Vector3.new(x, 12, z),
			Color = color,
			Material = Enum.Material.Neon,
		}, m)
	end
	local top = part({
		Name = "Top",
		Size = Vector3.new(2, 3, 34),
		Position = Vector3.new(x, 25, 0),
		Color = color,
		Material = Enum.Material.Neon,
	}, m)
	label(top, `ZONE {zone}`, 4, 260)
	if threshold > 0 then
		label(top, `gap ahead needs {FlingMath.short(threshold)} power`, 9, 300)
	end
	m:SetAttribute("Zone", zone)
	m.Parent = parent
end

--- Build the lobby and the course. Idempotent: an earlier build is replaced.
function Blockout.build(): FlingMath.Layout
	for _, name in { "Lobby", "Course" } do
		local old = Workspace:FindFirstChild(name)
		if old then
			old:Destroy()
		end
	end
	buildLobby()

	local layout = FlingMath.layout(cfg, cfg.CourseZonesBuilt)
	local course = folder("Course", Workspace)
	local solid = folder("Solid", course)
	local rings = folder("Rings", course)
	local gates = folder("Gates", course)
	local ringIndex = 0
	for _, zone in layout.zones do
		local color = biomeColor(zone.index)
		part({
			Name = `Platform{zone.index}`,
			Size = Vector3.new(zone.platformX1 - zone.platformX0, 6, 40),
			Position = Vector3.new((zone.platformX0 + zone.platformX1) / 2, cfg.PlatformY - 3, 0),
			Color = color,
			Material = Enum.Material.Slate,
		}, solid)
		gate(zone.index, zone.gateX, zone.threshold, gates)
		for _, r in zone.rings do
			ringIndex += 1
			local ring = part({
				Name = tostring(ringIndex),
				Shape = Enum.PartType.Ball,
				Size = Vector3.new(4, 4, 4),
				Position = Vector3.new(r.x, r.y, cfg.SidePlaneZ),
				Color = color:Lerp(Color3.new(1, 1, 1), 0.4),
				Material = Enum.Material.Neon,
				CanCollide = false,
				CanQuery = false,
			}, rings)
			ring:SetAttribute("RingIndex", ringIndex)
			ring:SetAttribute("Zone", zone.index)
			local att = Instance.new("Attachment")
			att.Name = "RopeAttach"
			att.Parent = ring
		end
	end
	-- The landing after the last built gap: the next zone's platform (or the Far Side).
	local endIndex = cfg.CourseZonesBuilt + 1
	local endX = layout.farSideX
	part({
		Name = if endIndex > cfg.ZoneCount then "FarSide" else `Platform{endIndex}`,
		Size = Vector3.new(80, 6, 40),
		Position = Vector3.new(endX + 40, cfg.PlatformY - 3, 0),
		Color = biomeColor(endIndex),
		Material = Enum.Material.Slate,
	}, solid)
	gate(endIndex, endX, 0, gates)
	return layout
end

return Blockout
