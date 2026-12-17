--!strict
-- FeedbackController - animation, VFX and sound for the local player, driven by what the game
-- already says: SwingController's state changes, the HUD Toast remote and player attributes.
-- Purely cosmetic: it reads gameplay state and never writes it, and every call it makes into
-- Shared.Vfx / Shared.Sfx / an AnimationTrack fails inert.
--
--   ground/fly -> swing   Hang loop, hook clink, rope creak loop, HookSpark at the ring
--   swing -> fly          FlingTumble loop, release whoosh, ReleaseBurst at the hands, wind loop
--   fly -> ground         Land, land thud, dust
--   -> respawning         falling whistle
--   Toast "zone"          ZoneCheer, zone ding + coins, confetti at the gate just crossed
--   Toast shop/store      purchase sound (and ui click on every button press, anywhere)
--   Rebirths +1           RebirthNova + rebirth fanfare
--   Pad > 0 in the lobby  TrainIdle (upper body) + TrainingAura tinted per pad
--   Power +1              a quiet throttled tick
--   every frame           RingGlow on the ring HOLD would grab; SpeedLines by flight speed
--   music                 lobby loop in the lobby, course loop on the course
--
-- Animation ids: built from Shared.Anim.Clips at startup (AnimBuild). Until real uploaded ids
-- exist (section 6) they are session-local: other players see their own default animations.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Knit = require(ReplicatedStorage.Packages.Knit)
local GameConfig = require(ReplicatedStorage.Shared.Config.GameConfig)
local FlingMath = require(ReplicatedStorage.Shared.Core.FlingMath)
local Net = require(ReplicatedStorage.Shared.Net)
local Sfx = require(ReplicatedStorage.Shared.Sfx)
local Vfx = require(ReplicatedStorage.Shared.Vfx)
local AnimBuild = require(ReplicatedStorage.Shared.Anim.AnimBuild)
local Clips = require(ReplicatedStorage.Shared.Anim.Clips)
local AnimIds = require(ReplicatedStorage.Shared.Config.AnimIds)

local cfg = GameConfig :: any
local player = Players.LocalPlayer

local FeedbackController = Knit.CreateController({ Name = "FeedbackController" })

local anims: { [string]: Animation } = {}
local tracks: { [string]: AnimationTrack } = {}
local character: Model? = nil
local root: BasePart? = nil

local loops: { [string]: Sound? } = {}
local speedLines: Vfx.Toggle? = nil
local aura: Vfx.Toggle? = nil
local ringGlows: { [number]: Vfx.Toggle } = {}
local litRing = 0

local function track(name: string): AnimationTrack?
	local t = tracks[name]
	if t then
		return t
	end
	local char = character
	local anim = anims[name]
	if not char or not anim then
		return nil
	end
	local hum = char:FindFirstChildOfClass("Humanoid")
	local animator = hum and (hum:FindFirstChildOfClass("Animator") :: Animator?)
	if not animator then
		return nil
	end
	local ok, result = pcall(function()
		return (animator :: Animator):LoadAnimation(anim)
	end)
	if ok then
		tracks[name] = result
		return result
	end
	warn(`[Feedback] load {name}: {result}`)
	return nil
end

local function play(name: string, fade: number?, speed: number?)
	local t = track(name)
	if t and not t.IsPlaying then
		t:Play(fade or 0.12, 1, speed or 1)
	end
end

local function stop(name: string, fade: number?)
	local t = tracks[name]
	if t and t.IsPlaying then
		t:Stop(fade or 0.15)
	end
end

local function loop(role: string, on: boolean, parent: Instance?)
	local s = loops[role]
	if on and (s == nil or s.Parent == nil) then
		loops[role] = Sfx.play(role, parent)
	elseif not on and s then
		Sfx.stop(s)
		loops[role] = nil
	end
end

local function handPos(): Vector3?
	local char = character
	local hand = char and char:FindFirstChild("RightHand") :: BasePart?
	if hand then
		return hand.Position
	end
	return root and (root :: BasePart).Position
end

local function ringPart(index: number): BasePart?
	local course = Workspace:FindFirstChild("Course")
	local rings = course and course:FindFirstChild("Rings")
	local r = rings and rings:FindFirstChild(tostring(index))
	if r and r:IsA("BasePart") then
		return r
	end
	if r then
		return r:FindFirstChildWhichIsA("BasePart", true)
	end
	return nil
end

-- State transitions --------------------------------------------------------------------------------

local lastState = "lobby"

local function onState(swing: any, s: string)
	local prev = lastState
	lastState = s
	if s == "swing" then
		stop("FlingTumble", 0.1)
		stop("Land", 0.05)
		play("Hang", 0.1)
		loop("wind_air", false)
		Sfx.play("hook_attach", root, 0.08)
		loop("rope_creak", true, root)
		local idx = swing:GetSwing()
		local ring = ringPart(idx)
		if ring then
			Vfx.hookSpark(ring.Position)
		end
	elseif s == "fly" then
		stop("Hang", 0.08)
		loop("rope_creak", false)
		if prev == "swing" then
			Sfx.play("release_whoosh", root, 0.1)
			local p = handPos()
			if p then
				Vfx.releaseBurst(p)
			end
		end
		play("FlingTumble", 0.15)
		loop("wind_air", true, root)
	elseif s == "ground" then
		stop("Hang", 0.1)
		stop("FlingTumble", 0.08)
		loop("rope_creak", false)
		loop("wind_air", false)
		if prev == "fly" then
			local t = track("Land")
			if t then
				t:Play(0.05, 1, 1)
			end
			Sfx.play("land_thud", root, 0.1)
			local r = root
			if r then
				Vfx.landDust((r :: BasePart).Position - Vector3.new(0, 3, 0))
			end
		end
	elseif s == "respawning" then
		stop("Hang")
		stop("FlingTumble")
		loop("rope_creak", false)
		loop("wind_air", false)
		Sfx.play("fall_whoosh", nil)
	else -- lobby
		stop("Hang")
		stop("FlingTumble")
		loop("rope_creak", false)
		loop("wind_air", false)
	end
end

-- Music --------------------------------------------------------------------------------------------

local music: Sound? = nil
local musicRole = ""

local function setMusic(role: string)
	if role == musicRole then
		return
	end
	musicRole = role
	local old = music
	if old then
		task.spawn(function()
			for i = 10, 0, -1 do
				if old.Parent == nil then
					return
				end
				old.Volume *= i / (i + 1)
				task.wait(0.08)
			end
			Sfx.stop(old)
		end)
	end
	music = Sfx.play(role, nil)
end

-- Per frame ----------------------------------------------------------------------------------------

local function frame(swing: any)
	local r = root
	if r == nil or r.Parent == nil then
		return
	end
	local state = swing:GetState()
	local pos = (r :: BasePart).Position

	-- RingGlow: the ring HOLD would grab right now (ground / fly / swing-next).
	local target = 0
	if state == "ground" or state == "fly" then
		target = swing:TargetRing(pos.X, pos.Y)
	end
	if target ~= litRing then
		local old = ringGlows[litRing]
		if old then
			old:set(false)
		end
		litRing = target
		if target ~= 0 then
			local g = ringGlows[target]
			if g == nil then
				local part = ringPart(target)
				g = part and Vfx.ringGlow(part) or nil
				if g then
					ringGlows[target] = g
				end
			end
			if g then
				g:set(true)
			end
		end
	end

	-- SpeedLines + wind volume by speed while flying.
	local vx, vy = swing:GetVelocity()
	local speed = math.sqrt(vx * vx + vy * vy)
	if speedLines then
		speedLines:set(state == "fly" or state == "swing", speed, Vector3.new(vx, vy, 0))
	end
	local wind = loops.wind_air
	if wind then
		wind.Volume = math.clamp(0.1 + speed / 400, 0.1, 0.7)
	end
	local tumble = tracks.FlingTumble
	if tumble and tumble.IsPlaying then
		-- spin faster on a big throw, never slower than the authored 0.6 s per turn
		tumble:AdjustSpeed(math.clamp(speed / 120, 1, 2.2))
	end

	-- Training: upper-body press + aura while standing on an unlocked pad in the lobby.
	local pad = (player:GetAttribute("Pad") or 0) :: number
	local training = state == "lobby" and pad > 0
	if training then
		play("TrainIdle", 0.25)
	else
		stop("TrainIdle", 0.25)
	end
	if aura then
		aura:set(training, pad)
	end

	setMusic(if state == "lobby" then "music_lobby" else "music_course")
end

-- Character ----------------------------------------------------------------------------------------

local function onCharacter(char: Model)
	character = char
	Sfx.muteCharacter(char)
	tracks = {}
	litRing = 0
	for role in loops do
		loop(role, false)
	end
	root = char:WaitForChild("HumanoidRootPart", 10) :: BasePart?
	if speedLines then
		speedLines:destroy()
		speedLines = nil
	end
	if aura then
		aura:destroy()
		aura = nil
	end
	local r = root
	if r then
		speedLines = Vfx.speedLines(r)
		aura = Vfx.aura(r)
	end
	lastState = "lobby"
end

function FeedbackController:KnitStart()
	local swing = Knit.GetController("SwingController")

	local ok, err = pcall(function()
		anims = AnimBuild.animations(Clips, AnimIds)
	end)
	if not ok then
		warn(`[Feedback] animations unavailable: {err}`)
	end
	local names = {}
	for name in anims do
		table.insert(names, name)
	end
	table.sort(names)
	print(`[Feedback] clips ready: {table.concat(names, ",")}`)

	task.spawn(Sfx.preload)

	player.CharacterAdded:Connect(onCharacter)
	if player.Character then
		task.spawn(onCharacter, player.Character)
	end
	swing.StateChanged:Connect(function(s: string)
		local okS, errS = pcall(onState, swing, s)
		if not okS then
			warn(`[Feedback] state {s}: {errS}`)
		end
	end)

	-- Zone crossings and purchases arrive as HUD toasts.
	local layout = FlingMath.layout(cfg, cfg.CourseZonesBuilt)
	task.spawn(function()
		local toast = Net.client("Toast")
		if not toast then
			return
		end
		toast.OnClientEvent:Connect(function(_text: string, kind: string)
			pcall(function()
				if kind == "zone" then
					Sfx.play("zone_cross", nil)
					task.delay(0.15, Sfx.play, "wins_gain", nil)
					local t = track("ZoneCheer")
					if t then
						t:Play(0.08, 1, 1)
					end
					local zone = (player:GetAttribute("FurthestZone") or 0) :: number
					local r = root
					local z = layout.zones[zone]
					local x = if z then z.gateX else (r and (r :: BasePart).Position.X or 0)
					Vfx.confetti(Vector3.new(x, cfg.PlatformY + 6, cfg.SidePlaneZ))
				elseif kind == "shop" or kind == "store" then
					Sfx.play("purchase", nil)
				end
			end)
		end)
	end)

	-- Rebirth: the biggest moment.
	local rebirths = (player:GetAttribute("Rebirths") or 0) :: number
	player:GetAttributeChangedSignal("Rebirths"):Connect(function()
		local n = (player:GetAttribute("Rebirths") or 0) :: number
		if n > rebirths then
			Sfx.play("rebirth", nil)
			local r = root
			if r then
				Vfx.rebirthNova((r :: BasePart).Position)
			end
		end
		rebirths = n
	end)

	-- The +1 every second: a quiet tick, at most one a second.
	local lastTick = 0
	local power = (player:GetAttribute("Power") or 0) :: number
	player:GetAttributeChangedSignal("Power"):Connect(function()
		local p = (player:GetAttribute("Power") or 0) :: number
		if p > power and os.clock() - lastTick > 0.9 and lastState == "lobby" then
			lastTick = os.clock()
			Sfx.play("power_tick", nil, 0.05)
		end
		power = p
	end)

	-- A click on every button in every ScreenGui, present and future.
	local gui = player:WaitForChild("PlayerGui")
	local function hook(b: Instance)
		if b:IsA("GuiButton") then
			(b :: GuiButton).Activated:Connect(function()
				Sfx.play("ui_click", nil)
			end)
		end
	end
	for _, d in gui:GetDescendants() do
		hook(d)
	end
	gui.DescendantAdded:Connect(hook)

	-- Biome ambience along the course.
	Vfx.biomes(layout.zones, cfg.PlatformY, cfg.SidePlaneZ)

	RunService.RenderStepped:Connect(function()
		local okF, errF = pcall(frame, swing)
		if not okF then
			warn(`[Feedback] frame: {errF}`)
		end
	end)
end

return FeedbackController
