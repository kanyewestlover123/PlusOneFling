--!strict
-- CourseService - each player's run on the course.
--
-- The client owns its character (default network ownership) and drives the
-- swing; this service owns every CONSEQUENCE of movement:
--   * gate crossings and the Wins they pay, from server-side position samples
--     every PositionSampleSeconds - never from a client call;
--   * a teleport check: a forward jump between samples larger than the
--     player's own maximum launch speed allows is not credited;
--   * a power check: a gate past a gap is not credited to a player whose power
--     is far below that gap's threshold (the gap should have stopped them);
--   * hook validation (ring exists, within HookRange + tolerance of the
--     server's own root position, rate-limited) - a valid hook sets
--     Character.HookRing, which every client draws as the rope;
--   * falls: the run ends, the server picks the respawn point (lobby, or the
--     furthest gate if a Zone Skip is banked) and tells the client.
--
-- Trace: set workspace attribute FlingDebug = true to print every refusal.

local Players = game:GetService("Players")
local PhysicsService = game:GetService("PhysicsService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")
local Workspace = game:GetService("Workspace")

local Knit = require(ReplicatedStorage.Packages.Knit)
local GameConfig = require(ReplicatedStorage.Shared.Config.GameConfig)
local FlingMath = require(ReplicatedStorage.Shared.Core.FlingMath)
local Net = require(ReplicatedStorage.Shared.Net)
local WorldBuilder = require(ServerScriptService.Server.World.WorldBuilder)

local cfg = GameConfig :: any

local CourseService = Knit.CreateService({ Name = "CourseService" })

local PLAYER_GROUP = "Players"
local TUTORIAL_FLAGS =
	{ hooked = true, released = true, gate = true, fell = true, pad = true, shop = true }

type Run = {
	zone: number, -- last gate credited this run
	lastX: number?,
	lastT: number,
	credit: number, -- travel budget for the teleport check (FlingMath.travelBudget)
	skipCheck: boolean, -- the server just moved them; do not teleport-check this sample
	belowSince: number?,
	hookTokens: number,
	hookRefill: number,
}

local runs: { [Player]: Run } = {}

local function trace(msg: string)
	if Workspace:GetAttribute("FlingDebug") == true then
		print(`[CourseService] {msg}`)
	end
end

local function root(player: Player): BasePart?
	local char = player.Character
	return char and char:FindFirstChild("HumanoidRootPart") :: BasePart?
end

local function newRun(): Run
	return {
		zone = 0,
		lastX = nil,
		lastT = os.clock(),
		credit = 0,
		skipCheck = true,
		belowSince = nil,
		hookTokens = cfg.HookRemoteRateLimitPerSecond,
		hookRefill = os.clock(),
	}
end

function CourseService:GetLayout(): FlingMath.Layout
	return self._layout
end

function CourseService:KnitInit()
	self._layout = WorldBuilder.build()
	Workspace.Gravity = cfg.Gravity
	pcall(function()
		PhysicsService:RegisterCollisionGroup(PLAYER_GROUP)
	end)
	PhysicsService:CollisionGroupSetCollidable(PLAYER_GROUP, PLAYER_GROUP, false)
	self._hook = Net.server("Hook")
	self._release = Net.server("Release")
	self._fell = Net.server("Fell")
	self._respawn = Net.server("Respawn")
	self._toast = Net.server("Toast")
	self._tutorial = Net.server("TutorialFlag")
	print(
		`[CourseService] world built: {#self._layout.zones} zones, landing at x={math.floor(
			self._layout.farSideX
		)}`
	)
end

--- Where a respawn puts this player right now (consumes a Zone Skip).
function CourseService:_respawnPoint(player: Player): Vector3
	local DataService = Knit.GetService("DataService")
	local p = DataService:GetProfile(player)
	if p and p.zoneSkips > 0 and p.furthestZone >= 2 then
		local z = math.min(p.furthestZone, #self._layout.zones)
		local zone = self._layout.zones[z]
		p.zoneSkips -= 1
		DataService:Publish(player)
		self._toast:FireClient(player, `Zone Skip used: Zone {z}`, "store")
		return Vector3.new(
			(zone.platformX0 + zone.platformX1) / 2,
			cfg.PlatformY + 4,
			cfg.SidePlaneZ
		)
	end
	local s = cfg.Lobby.Spawn
	return Vector3.new(s[1], s[2] + 4, s[3])
end

function CourseService:Respawn(player: Player, why: string)
	local char = player.Character
	local r = root(player)
	if char == nil or r == nil then
		player:LoadCharacter()
		return
	end
	local at = self:_respawnPoint(player)
	char:SetAttribute("HookRing", 0)
	char:PivotTo(CFrame.new(at))
	r.AssemblyLinearVelocity = Vector3.zero
	local run = newRun()
	run.zone = FlingMath.zoneAtX(self._layout, at.X)
	runs[player] = run
	self._respawn:FireClient(player, at.X, at.Y, at.Z)
	trace(`{player.Name} respawned ({why}) at x={math.floor(at.X)}`)
end

function CourseService:_creditGates(player: Player, run: Run, zone: number)
	local DataService = Knit.GetService("DataService")
	local MonetizationService = Knit.GetService("MonetizationService")
	local p = DataService:GetProfile(player)
	if p == nil then
		return
	end
	local paid, crossed = 0, run.zone
	for g = run.zone + 1, zone do
		if g >= 2 then
			local need = FlingMath.zoneThreshold(cfg, g - 1)
			if p.power < need * 0.5 then
				warn(
					`[CourseService] {player.Name} reached gate {g} with power {math.floor(p.power)} < half of {need}; not credited`
				)
				break
			end
		end
		local w = FlingMath.winsForGate(cfg, math.min(g, cfg.ZoneCount))
		if MonetizationService:HasPass(player, "Wins2x") then
			w *= 2
		end
		paid += w
		crossed = g
	end
	if crossed == run.zone then
		return
	end
	run.zone = crossed
	p.wins += paid
	if crossed > p.furthestZone then
		p.furthestZone = crossed
	end
	DataService:Publish(player)
	local label = if crossed > cfg.ZoneCount then "the Far Side" else `Zone {crossed}`
	self._toast:FireClient(player, `+{FlingMath.short(paid)} Wins · {label}`, "zone")
	print(`[CourseService] {player.Name} crossed gate {crossed} +{paid} wins`)
end

function CourseService:_sample()
	local DataService = Knit.GetService("DataService")
	local now = os.clock()
	for _, player in Players:GetPlayers() do
		local run = runs[player]
		local r = root(player)
		local p = DataService:GetProfile(player)
		if run == nil or r == nil or p == nil then
			continue
		end
		local pos = r.Position
		local dt = now - run.lastT
		local suspect = false
		if run.lastX ~= nil and not run.skipCheck then
			local maxSpeed = FlingMath.launchSpeed(cfg, cfg.SwingSpeedCap, p.power)
			local dx = pos.X - (run.lastX :: number)
			local ok, credit = FlingMath.travelBudget(
				run.credit,
				dx,
				dt,
				maxSpeed,
				cfg.TravelSlack,
				cfg.TravelWindowSeconds,
				cfg.PositionToleranceStuds
			)
			run.credit = credit
			if not ok then
				suspect = true
				warn(
					`[CourseService] {player.Name} moved {math.floor(dx)} studs in {string.format(
						"%.2f",
						dt
					)}s (budget {math.floor(credit)}); not credited`
				)
			end
		end
		run.lastX = pos.X
		run.lastT = now
		run.skipCheck = false

		if not suspect then
			local zone = FlingMath.zoneAtX(self._layout, pos.X)
			if zone > run.zone then
				self:_creditGates(player, run, zone)
			end
			local dist = pos.X - cfg.LaunchEdgeX
			if dist > p.bestDistance then
				p.bestDistance = dist
			end
			player:SetAttribute("RunDistance", math.max(0, dist))
			player:SetAttribute("RunZone", run.zone)
		end

		if pos.Y < cfg.KillPlaneY then
			run.belowSince = run.belowSince or now
			if now - (run.belowSince :: number) > 3 then
				self:Respawn(player, "kill plane, no client report")
			end
		else
			run.belowSince = nil
		end
	end
end

function CourseService:KnitStart()
	local DataService = Knit.GetService("DataService")

	local function onCharacter(player: Player, char: Model)
		runs[player] = newRun()
		char:SetAttribute("HookRing", 0)
		local function group(d: Instance)
			if d:IsA("BasePart") then
				d.CollisionGroup = PLAYER_GROUP
			end
		end
		for _, d in char:GetDescendants() do
			group(d)
		end
		char.DescendantAdded:Connect(group)
	end
	local function onPlayer(player: Player)
		player.CharacterAdded:Connect(function(char)
			onCharacter(player, char)
		end)
		if player.Character then
			onCharacter(player, player.Character)
		end
	end
	Players.PlayerAdded:Connect(onPlayer)
	for _, p in Players:GetPlayers() do
		onPlayer(p)
	end
	Players.PlayerRemoving:Connect(function(player)
		runs[player] = nil
	end)

	self._hook.OnServerEvent:Connect(function(player: Player, index: unknown)
		local run = runs[player]
		local r = root(player)
		if run == nil or r == nil or type(index) ~= "number" then
			return
		end
		local now = os.clock()
		run.hookTokens = math.min(
			cfg.HookRemoteRateLimitPerSecond,
			run.hookTokens + (now - run.hookRefill) * cfg.HookRemoteRateLimitPerSecond
		)
		run.hookRefill = now
		if run.hookTokens < 1 then
			trace(`{player.Name} hook rate-limited`)
			return
		end
		run.hookTokens -= 1
		local rings = Workspace:FindFirstChild("Course")
			and (Workspace :: any).Course:FindFirstChild("Rings")
		local ring = rings and rings:FindFirstChild(tostring(index)) :: BasePart?
		if ring == nil then
			trace(`{player.Name} hook: no ring {index}`)
			return
		end
		local dist = (ring.Position - r.Position).Magnitude
		if dist > cfg.HookRangeStuds + cfg.PositionToleranceStuds then
			trace(`{player.Name} hook ring {index} refused: {math.floor(dist)} studs`)
			return
		end
		(player.Character :: Model):SetAttribute("HookRing", index)
	end)

	self._release.OnServerEvent:Connect(function(player: Player)
		if player.Character then
			player.Character:SetAttribute("HookRing", 0)
		end
	end)

	self._fell.OnServerEvent:Connect(function(player: Player)
		local r = root(player)
		if r == nil then
			return
		end
		-- Only a player actually out on the course or below it may report a fall.
		if r.Position.X < cfg.LaunchEdgeX and r.Position.Y > cfg.KillPlaneY then
			trace(`{player.Name} reported a fall from the lobby; ignored`)
			return
		end
		self:Respawn(player, "fell")
	end)

	self._tutorial.OnServerEvent:Connect(function(player: Player, flag: unknown)
		if type(flag) ~= "string" or not TUTORIAL_FLAGS[flag] then
			return
		end
		local p = DataService:GetProfile(player)
		if p and not p.tutorial[flag] then
			p.tutorial[flag] = true
			DataService:Publish(player)
		end
	end)

	task.spawn(function()
		while true do
			task.wait(cfg.PositionSampleSeconds)
			local ok, err = pcall(self._sample, self)
			if not ok then
				warn(`[CourseService] sample: {err}`)
			end
		end
	end)
end

return CourseService
