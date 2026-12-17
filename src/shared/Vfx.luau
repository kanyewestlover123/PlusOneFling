--!strict
-- Vfx - every visual effect in +1 Fling Power, authored as code from the generated texture set
-- (Config.VfxTex). Client-side and cosmetic: every entry point is pcall-isolated and fails inert,
-- so an effect can never stop a swing, a landing or a purchase.
--
-- Effects (design/vfx.json):
--   releaseBurst  burst at the hands on release: shock ring + glints + sparks
--   hookSpark     spark on the ring the instant it is hooked
--   ringGlow      glow on the ring HOLD would grab right now (one emitter per ring, toggled)
--   speedLines    streaks round a flying character, rate by speed
--   confetti      confetti at a gate when it is crossed
--   aura          rising wisps round a player on a training pad, tinted per pad tier
--   rebirthNova   the big radial burst on rebirth
--   biomes        LavaGlow (Volcano zones 13-16) and CloudDrift (Stratosphere zones 17-20)
--   trail         the equipped Win trail behind a character (Trail instance)
--   ropeStyle     the rope Beam's texture per rope skin, rainbow with the pass
--   landDust      a puff of dust under the feet on landing
--
-- Textures: a flipbook layout is applied only when the uploaded sheet is in use; a built-in
-- fallback image is a single frame (VfxTex.flipbook / VfxTex.isUploaded).

local Debris = game:GetService("Debris")
local Workspace = game:GetService("Workspace")

local VfxTex = require(script.Parent.Config.VfxTex)

local Vfx = {}

local function ns(...: number): NumberSequence
	local args = { ... }
	local keys = {}
	for i = 1, #args, 2 do
		table.insert(keys, NumberSequenceKeypoint.new(args[i], args[i + 1]))
	end
	return NumberSequence.new(keys)
end
Vfx.ns = ns

local function cs(...: any): ColorSequence
	local args = { ... }
	if #args == 1 then
		return ColorSequence.new(args[1])
	end
	local keys = {}
	for i = 1, #args, 2 do
		table.insert(keys, ColorSequenceKeypoint.new(args[i], args[i + 1]))
	end
	return ColorSequence.new(keys)
end
Vfx.cs = cs

local function safe(label: string, fn: () -> any): any
	local ok, result = pcall(fn)
	if not ok then
		warn(`[Vfx] {label} failed inert: {result}`)
		return nil
	end
	return result
end

--- A ParticleEmitter with the texture `tex` (by VfxTex name) and properties `props`.
local function emitter(parent: Instance, tex: string, props: { [string]: any }): ParticleEmitter
	local e = Instance.new("ParticleEmitter")
	e.Name = tex
	e.Texture = VfxTex.id(tex)
	local layout = (VfxTex.flipbook :: any)[tex]
	if layout and VfxTex.isUploaded(tex) then
		e.FlipbookLayout = layout
		e.FlipbookMode = props.FlipbookMode or Enum.ParticleFlipbookMode.OneShot
	end
	e.Rate = 0
	e.LightInfluence = 0
	for k, v in props do
		if k ~= "FlipbookMode" then
			(e :: any)[k] = v
		end
	end
	e.Parent = parent
	return e
end
Vfx.emitter = emitter

--- A throwaway attachment at a world position (parented to Terrain, destroyed after `life`).
local function spot(pos: Vector3, life: number): Attachment
	local a = Instance.new("Attachment")
	a.Name = "VfxSpot"
	a.WorldPosition = pos
	a.Parent = Workspace.Terrain
	Debris:AddItem(a, life)
	return a
end

local function flashLight(
	parent: Instance,
	color: Color3,
	range: number,
	brightness: number,
	life: number
)
	local l = Instance.new("PointLight")
	l.Color = color
	l.Range = range
	l.Brightness = brightness
	l.Shadows = false
	l.Parent = parent
	task.spawn(function()
		local t0 = os.clock()
		while l.Parent and os.clock() - t0 < life do
			l.Brightness = brightness * (1 - (os.clock() - t0) / life)
			task.wait()
		end
		l:Destroy()
	end)
end

-- One-shots ----------------------------------------------------------------------------------------

function Vfx.releaseBurst(pos: Vector3, color: Color3?)
	safe("releaseBurst", function()
		local c = color or Color3.fromRGB(255, 230, 120)
		local a = spot(pos, 1.5)
		-- shock ring: one particle, Size does the expansion, the sheet erodes it
		emitter(a, "ring_cel_4x4", {
			Size = ns(0, 1.5, 0.2, 7, 1, 9),
			Transparency = ns(0, 0, 0.6, 0.2, 1, 1),
			Lifetime = NumberRange.new(0.35),
			Speed = NumberRange.new(0),
			Color = cs(Color3.new(1, 1, 1)),
			LightEmission = 1,
			ZOffset = 1,
		}):Emit(1)
		emitter(a, "impact_star4_2x2", {
			Size = ns(0, 2.2, 0.3, 1.4, 1, 0),
			Lifetime = NumberRange.new(0.25, 0.4),
			Speed = NumberRange.new(4, 9),
			SpreadAngle = Vector2.new(180, 180),
			Rotation = NumberRange.new(0, 360),
			Color = cs(0, Color3.new(1, 1, 1), 1, c),
			LightEmission = 1,
			FlipbookStartRandom = true,
		}):Emit(5)
		emitter(a, "spark_needle", {
			Size = ns(0, 0.5, 1, 0),
			Squash = ns(0, -2.5, 1, -1),
			Lifetime = NumberRange.new(0.25, 0.45),
			Speed = NumberRange.new(30, 55),
			Drag = 6,
			SpreadAngle = Vector2.new(180, 180),
			Orientation = Enum.ParticleOrientation.VelocityParallel,
			Color = cs(0, Color3.new(1, 1, 0.9), 1, c),
			LightEmission = 1,
		}):Emit(16)
		flashLight(a, c, 14, 4, 0.3)
	end)
end

function Vfx.hookSpark(pos: Vector3)
	safe("hookSpark", function()
		local a = spot(pos, 1)
		emitter(a, "spark_star4", {
			Size = ns(0, 1.4, 1, 0),
			Lifetime = NumberRange.new(0.15, 0.3),
			Speed = NumberRange.new(2, 6),
			SpreadAngle = Vector2.new(180, 180),
			Rotation = NumberRange.new(0, 90),
			Color = cs(Color3.fromRGB(255, 255, 220)),
			LightEmission = 1,
		}):Emit(4)
		emitter(a, "spark_needle", {
			Size = ns(0, 0.3, 1, 0),
			Squash = ns(0, -2, 1, -1),
			Lifetime = NumberRange.new(0.15, 0.3),
			Speed = NumberRange.new(18, 30),
			Drag = 5,
			SpreadAngle = Vector2.new(180, 180),
			Acceleration = Vector3.new(0, -40, 0),
			Orientation = Enum.ParticleOrientation.VelocityParallel,
			Color = cs(0, Color3.fromRGB(255, 250, 200), 1, Color3.fromRGB(255, 170, 60)),
			LightEmission = 1,
		}):Emit(12)
	end)
end

local CONFETTI = {
	Color3.fromRGB(255, 80, 90),
	Color3.fromRGB(255, 210, 60),
	Color3.fromRGB(80, 200, 255),
	Color3.fromRGB(120, 230, 110),
	Color3.fromRGB(200, 120, 255),
}

function Vfx.confetti(pos: Vector3, scale: number?)
	safe("confetti", function()
		local k = scale or 1
		local a = spot(pos, 3.5)
		for _, color in CONFETTI do
			emitter(a, "confetti_2x2", {
				Size = ns(0, 0.6 * k, 1, 0.5 * k),
				Lifetime = NumberRange.new(1.8, 2.8),
				Speed = NumberRange.new(30 * k, 55 * k),
				SpreadAngle = Vector2.new(35, 35),
				EmissionDirection = Enum.NormalId.Top,
				Acceleration = Vector3.new(0, -45, 0),
				Drag = 1.6,
				Rotation = NumberRange.new(0, 360),
				RotSpeed = NumberRange.new(-400, 400),
				Transparency = ns(0, 0, 0.8, 0, 1, 1),
				Color = cs(color),
				FlipbookStartRandom = true,
				FlipbookFramerate = NumberRange.new(0),
				LightEmission = 0.2,
			}):Emit(14)
		end
	end)
end

function Vfx.rebirthNova(pos: Vector3)
	safe("rebirthNova", function()
		local gold = Color3.fromRGB(255, 215, 90)
		local violet = Color3.fromRGB(180, 110, 255)
		local a = spot(pos, 3)
		emitter(a, "glow_soft", {
			Size = ns(0, 4, 0.15, 26, 1, 30),
			Transparency = ns(0, 0, 0.3, 0.3, 1, 1),
			Lifetime = NumberRange.new(0.6),
			Speed = NumberRange.new(0),
			Color = cs(0, Color3.new(1, 1, 1), 1, gold),
			LightEmission = 1,
		}):Emit(1)
		for i, sz in { 34, 22 } do
			emitter(a, "ring_cel_4x4", {
				Size = ns(0, 2, 0.25, sz * 0.8, 1, sz),
				Transparency = ns(0, 0, 0.7, 0.3, 1, 1),
				Lifetime = NumberRange.new(0.5 + i * 0.15),
				Speed = NumberRange.new(0),
				Color = cs(if i == 1 then gold else violet),
				LightEmission = 1,
				ZOffset = 2,
			}):Emit(1)
		end
		emitter(a, "impact_burst_4x4", {
			Size = ns(0, 6, 0.3, 16, 1, 18),
			Lifetime = NumberRange.new(0.45),
			Speed = NumberRange.new(0),
			Rotation = NumberRange.new(0, 360),
			Color = cs(0, Color3.new(1, 1, 1), 1, gold),
			LightEmission = 1,
		}):Emit(1)
		emitter(a, "spark_star4", {
			Size = ns(0, 1.6, 0.5, 1.1, 1, 0),
			Lifetime = NumberRange.new(0.8, 1.4),
			Speed = NumberRange.new(25, 45),
			Drag = 2.5,
			SpreadAngle = Vector2.new(180, 180),
			Rotation = NumberRange.new(0, 90),
			Color = cs(0, gold, 1, violet),
			LightEmission = 1,
		}):Emit(40)
		emitter(a, "spark_needle", {
			Size = ns(0, 0.8, 1, 0),
			Squash = ns(0, -3, 1, -1),
			Lifetime = NumberRange.new(0.4, 0.7),
			Speed = NumberRange.new(60, 90),
			Drag = 4,
			SpreadAngle = Vector2.new(180, 180),
			Orientation = Enum.ParticleOrientation.VelocityParallel,
			Color = cs(Color3.new(1, 0.95, 0.8)),
			LightEmission = 1,
		}):Emit(30)
		flashLight(a, gold, 40, 8, 0.8)
	end)
end

function Vfx.landDust(pos: Vector3)
	safe("landDust", function()
		local a = spot(pos, 1.5)
		emitter(a, "smoke_cel_4x4", {
			Size = ns(0, 1.2, 1, 3),
			Transparency = ns(0, 0.2, 1, 1),
			Lifetime = NumberRange.new(0.5, 0.8),
			Speed = NumberRange.new(6, 12),
			SpreadAngle = Vector2.new(80, 5),
			EmissionDirection = Enum.NormalId.Top,
			Acceleration = Vector3.new(0, -6, 0),
			Drag = 4,
			Rotation = NumberRange.new(0, 360),
			Color = cs(Color3.fromRGB(235, 225, 205)),
			LightInfluence = 1,
		}):Emit(8)
	end)
end

-- Persistent ---------------------------------------------------------------------------------------

export type Toggle = {
	set: (self: Toggle, on: boolean, value: number?, dir: Vector3?) -> (),
	destroy: (self: Toggle) -> (),
}

--- Glow on a hook ring (the in-range one). Build once per ring; toggle with :set(on).
function Vfx.ringGlow(ring: BasePart): Toggle?
	return safe("ringGlow", function()
		local a = Instance.new("Attachment")
		a.Name = "RingGlow"
		a.Parent = ring
		local glow = emitter(a, "ring_energy", {
			Size = ns(0, 6, 0.5, 7.5, 1, 6),
			Transparency = ns(0, 1, 0.3, 0.35, 0.7, 0.35, 1, 1),
			Lifetime = NumberRange.new(0.6),
			Speed = NumberRange.new(0),
			Rate = 5,
			LockedToPart = true,
			Color = cs(Color3.fromRGB(120, 230, 255)),
			LightEmission = 1,
			Enabled = false,
		})
		local light = Instance.new("PointLight")
		light.Color = Color3.fromRGB(120, 230, 255)
		light.Range = 12
		light.Brightness = 2
		light.Enabled = false
		light.Parent = a
		local t = {}
		function t:set(on: boolean)
			glow.Enabled = on
			light.Enabled = on
		end
		function t:destroy()
			a:Destroy()
		end
		return t
	end)
end

--- Streaks around a flying character. :set(on, speed, velocityDir) every frame.
function Vfx.speedLines(root: BasePart): Toggle?
	return safe("speedLines", function()
		local a = Instance.new("Attachment")
		a.Name = "SpeedLines"
		a.Parent = root
		local e = emitter(a, "spark_needle", {
			Size = ns(0, 0.35, 1, 0.1),
			Squash = ns(0, -4, 1, -4),
			Transparency = ns(0, 1, 0.2, 0.3, 1, 1),
			Lifetime = NumberRange.new(0.18, 0.28),
			Speed = NumberRange.new(70, 100),
			Shape = Enum.ParticleEmitterShape.Box,
			ShapeStyle = Enum.ParticleEmitterShapeStyle.Volume,
			EmissionDirection = Enum.NormalId.Back,
			Orientation = Enum.ParticleOrientation.VelocityParallel,
			Color = cs(Color3.new(1, 1, 1)),
			LightEmission = 0.6,
			Enabled = false,
		})
		local t = {}
		function t:set(on: boolean, speed: number?, dir: Vector3?)
			local s = speed or 0
			e.Enabled = on and s > 60
			if e.Enabled and dir and dir.Magnitude > 0.01 then
				-- Back (+Z of the attachment) must point opposite the motion; the emitter's box
				-- sits around the body so streaks pass the character rather than leave it.
				a.WorldCFrame = CFrame.lookAt(root.Position, root.Position + dir)
				e.Rate = math.clamp((s - 60) * 0.5, 5, 90)
			end
		end
		function t:destroy()
			a:Destroy()
		end
		return t
	end)
end

local TIER = {
	Color3.fromRGB(110, 230, 120), -- pad 1 x2
	Color3.fromRGB(90, 170, 255), -- pad 2 x5
	Color3.fromRGB(190, 110, 255), -- pad 3 x20
	Color3.fromRGB(255, 140, 50), -- pad 4 x100
	Color3.fromRGB(255, 215, 70), -- VIP
}
Vfx.TIER = TIER

--- Rising aura around a character on a training pad. :set(on, tier).
function Vfx.aura(root: BasePart): Toggle?
	return safe("aura", function()
		local a = Instance.new("Attachment")
		a.Name = "TrainingAura"
		a.Position = Vector3.new(0, -2.6, 0)
		a.Parent = root
		local wisps = emitter(a, "aura_wisp", {
			Size = ns(0, 0.8, 0.5, 1.6, 1, 0.4),
			Transparency = ns(0, 1, 0.2, 0.25, 0.8, 0.4, 1, 1),
			Lifetime = NumberRange.new(0.7, 1.1),
			Speed = NumberRange.new(4, 8),
			Shape = Enum.ParticleEmitterShape.Cylinder,
			ShapeStyle = Enum.ParticleEmitterShapeStyle.Surface,
			EmissionDirection = Enum.NormalId.Top,
			Acceleration = Vector3.new(0, 4, 0),
			Rate = 14,
			LightEmission = 0.7,
			Enabled = false,
		})
		local ring = emitter(a, "glow_soft", {
			Size = ns(0, 5, 1, 5.5),
			Transparency = ns(0, 1, 0.3, 0.6, 1, 1),
			Lifetime = NumberRange.new(0.8),
			Speed = NumberRange.new(0),
			Rate = 3,
			LockedToPart = true,
			Orientation = Enum.ParticleOrientation.VelocityPerpendicular,
			EmissionDirection = Enum.NormalId.Top,
			LightEmission = 1,
			Enabled = false,
		})
		-- the attachment is a child of the root part: size the cylinder to the body
		local t = {}
		function t:set(on: boolean, tier: number?)
			wisps.Enabled = on
			ring.Enabled = on
			if on and tier then
				local c = TIER[math.clamp(math.floor(tier), 1, #TIER)]
				wisps.Color = cs(0, Color3.new(1, 1, 1), 0.4, c, 1, c)
				ring.Color = cs(c)
			end
		end
		function t:destroy()
			a:Destroy()
		end
		return t
	end)
end

-- Cosmetics ----------------------------------------------------------------------------------------

local TRAILS = {
	cloud = {
		tex = "trail_cloud",
		color = cs(Color3.new(1, 1, 1)),
		light = 0.2,
		life = 0.7,
		width = 2.6,
	},
	flame = {
		tex = "trail_flame",
		color = cs(
			0,
			Color3.fromRGB(255, 240, 150),
			0.4,
			Color3.fromRGB(255, 140, 40),
			1,
			Color3.fromRGB(200, 40, 20)
		),
		light = 0.8,
		life = 0.45,
		width = 2.2,
	},
	star = {
		tex = "trail_stardust",
		color = cs(0, Color3.fromRGB(255, 250, 210), 1, Color3.fromRGB(255, 210, 90)),
		light = 1,
		life = 0.8,
		width = 2.4,
	},
}

--- Put (or update, or remove) the Win trail `id` on a character. Idempotent; call on change.
--- The Trail and its two attachments live on the root part, named WinTrail / WinTrailA0 / A1.
function Vfx.trail(character: Model, id: string?)
	safe("trail", function()
		local root = character:FindFirstChild("HumanoidRootPart") :: BasePart?
		if not root then
			return
		end
		local old = root:FindFirstChild("WinTrail")
		local def = id and (TRAILS :: any)[id]
		if old and def and old:GetAttribute("TrailId") == id then
			return
		end
		for _, n in { "WinTrail", "WinTrailA0", "WinTrailA1" } do
			local x = root:FindFirstChild(n)
			if x then
				x:Destroy()
			end
		end
		if not def then
			return
		end
		local a0 = Instance.new("Attachment")
		a0.Name = "WinTrailA0"
		a0.Position = Vector3.new(0, def.width / 2, 0)
		a0.Parent = root
		local a1 = Instance.new("Attachment")
		a1.Name = "WinTrailA1"
		a1.Position = Vector3.new(0, -def.width / 2, 0)
		a1.Parent = root
		local tr = Instance.new("Trail")
		tr.Name = "WinTrail"
		tr:SetAttribute("TrailId", id)
		tr.Attachment0 = a0
		tr.Attachment1 = a1
		tr.Texture = VfxTex.id(def.tex)
		tr.TextureMode = Enum.TextureMode.Wrap
		tr.TextureLength = def.width * 3
		tr.Color = def.color
		tr.LightEmission = def.light
		tr.LightInfluence = 0
		tr.Lifetime = def.life
		tr.MinLength = 0.2
		tr.FaceCamera = true
		tr.Transparency = ns(0, 0, 0.7, 0.3, 1, 1)
		tr.WidthScale = ns(0, 1, 1, 0.3)
		tr.Parent = root
	end)
end

local ROPES = {
	basic = { tex = "rope_twist", width = 0.45, length = 2, light = 0 },
	jungle = { tex = "vine_leafy", width = 0.9, length = 4, light = 0 },
	gold = { tex = "chain_links", width = 0.55, length = 2.2, light = 0.3 },
	neon = { tex = "cable_neon", width = 0.6, length = 3, light = 1 },
}

--- Style a rope Beam for a rope skin. `color` is the rope's config colour; `rainbow` the pass.
function Vfx.ropeStyle(beam: Beam, ropeId: string?, color: Color3, rainbow: boolean)
	safe("ropeStyle", function()
		local def = (ROPES :: any)[ropeId or "basic"] or ROPES.basic
		local key = `{ropeId}|{rainbow}`
		if beam:GetAttribute("Style") == key then
			return
		end
		beam:SetAttribute("Style", key)
		beam.Texture = VfxTex.id(def.tex)
		beam.TextureMode = Enum.TextureMode.Wrap
		beam.TextureLength = def.length
		beam.TextureSpeed = 0
		beam.Width0 = def.width
		beam.Width1 = def.width
		beam.LightEmission = def.light
		beam.LightInfluence = if def.light > 0 then 0 else 1
		if rainbow then
			local keys = {}
			for i = 0, 6 do
				table.insert(keys, ColorSequenceKeypoint.new(i / 6, Color3.fromHSV(i / 6, 0.8, 1)))
			end
			beam.Color = ColorSequence.new(keys)
			beam.Texture = VfxTex.id("rope_twist")
			beam.LightEmission = 0.5
		elseif ropeId == "jungle" and VfxTex.isUploaded("vine_leafy") then
			beam.Color = cs(Color3.new(1, 1, 1)) -- the vine texture carries its own colour
		else
			beam.Color = cs(color)
		end
	end)
end

-- Biomes -------------------------------------------------------------------------------------------

--- LavaGlow under the Volcano zones and CloudDrift through the Stratosphere zones. Built once on
--- the client from the same layout the course is built from. `zones` = FlingMath layout zones.
function Vfx.biomes(zones: { any }, platformY: number, sideZ: number): Folder?
	return safe("biomes", function()
		local old = Workspace:FindFirstChild("BiomeVfx")
		if old then
			old:Destroy()
		end
		local folder = Instance.new("Folder")
		folder.Name = "BiomeVfx"
		local function anchor(name: string, cf: CFrame, size: Vector3): Part
			local p = Instance.new("Part")
			p.Name = name
			p.Anchored = true
			p.CanCollide = false
			p.CanQuery = false
			p.CanTouch = false
			p.Transparency = 1
			p.Size = size
			p.CFrame = cf
			p.Parent = folder
			return p
		end
		for _, z in zones do
			local x0 = z.platformX0
			local x1 = z.gapStartX + z.gapWidth
			local mid, len = (x0 + x1) / 2, x1 - x0
			if z.index >= 13 and z.index <= 16 then
				-- glow sheet + rising embers below the course. The first placement (-70, additive) was
				-- invisible in a playtest on 2026-12-17: the course camera's frame stops about y -27 at the
				-- side plane, and LightEmission 1 adds orange onto a bright daytime sky, which washes out to
				-- nothing (glow) or white specks (embers). At -30 with low emission the glow fills the band
				-- under the islands as an orange haze and the light warms their undersides; measured on screen.
				local p = anchor(
					`Lava{z.index}`,
					CFrame.new(mid, platformY - 30, sideZ),
					Vector3.new(len, 1, 80)
				)
				emitter(p, "glow_falloff", {
					Size = ns(0, 40, 1, 46),
					Transparency = ns(0, 1, 0.3, 0.35, 0.7, 0.35, 1, 1),
					Lifetime = NumberRange.new(3, 4),
					Speed = NumberRange.new(0.5, 1),
					Rate = len / 60,
					Color = cs(Color3.fromRGB(255, 110, 30)),
					LightEmission = 0.15,
					EmissionDirection = Enum.NormalId.Top,
				})
				emitter(p, "spark_ember_8x8", {
					Size = ns(0, 1.3, 1, 0.4),
					Transparency = ns(0, 0, 0.8, 0.2, 1, 1),
					Lifetime = NumberRange.new(3, 5),
					Speed = NumberRange.new(10, 22),
					EmissionDirection = Enum.NormalId.Top,
					SpreadAngle = Vector2.new(15, 15),
					Acceleration = Vector3.new(0, 3, 0),
					Rate = len / 12,
					FlipbookMode = Enum.ParticleFlipbookMode.Loop,
					FlipbookStartRandom = true,
					Color = cs(0, Color3.fromRGB(255, 230, 120), 1, Color3.fromRGB(255, 70, 20)),
					LightEmission = 0.3,
				})
				local l = Instance.new("PointLight")
				l.Color = Color3.fromRGB(255, 120, 40)
				l.Range = 60
				l.Brightness = 1.5
				l.Parent = p
			elseif z.index >= 17 then
				-- slow cloud banks drifting through the course, behind and in front of the plane
				for _, dz in { -55, 45 } do
					local p = anchor(
						`Clouds{z.index}_{dz}`,
						CFrame.new(mid, platformY + 10, sideZ + dz)
							* CFrame.Angles(0, 0, math.rad(90)),
						Vector3.new(60, len, 30)
					)
					emitter(p, "cloud_bank", {
						Size = ns(0, 22, 1, 26),
						Transparency = ns(0, 1, 0.2, 0.15, 0.8, 0.15, 1, 1),
						Lifetime = NumberRange.new(14, 20),
						Speed = NumberRange.new(3, 6),
						Shape = Enum.ParticleEmitterShape.Box,
						EmissionDirection = Enum.NormalId.Back,
						Rate = len / 200,
						Color = cs(Color3.new(1, 1, 1)),
						LightInfluence = 0.6,
					})
				end
			end
		end
		folder.Parent = Workspace
		return folder
	end)
end

return Vfx
