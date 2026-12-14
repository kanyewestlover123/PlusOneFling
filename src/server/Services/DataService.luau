--!strict
-- DataService - owns every player's saved Profile.
--
-- Session-locked load (UpdateAsync writes {lock = JobId, at = os.time()}; a
-- lock younger than SessionLockSeconds from another server is waited out),
-- autosave, save on leave and in BindToClose. A load that still fails after
-- retries KICKS the player in a live game: a blank profile would overwrite the
-- real one on the next save. In an unpublished Studio place DataStores cannot
-- be reached at all, so Studio falls back to an in-memory profile and says so.
--
-- Replication: the profile's public fields are mirrored onto Player
-- attributes (Power, Wins, ...) and leaderstats by Publish(). Clients read
-- attributes; they never receive the profile table itself.

local DataStoreService = game:GetService("DataStoreService")
local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Knit = require(ReplicatedStorage.Packages.Knit)
local Signal = require(ReplicatedStorage.Packages.Signal)
local GameConfig = require(ReplicatedStorage.Shared.Config.GameConfig)
local Profile = require(ReplicatedStorage.Shared.Core.Profile)

local cfg = GameConfig :: any

local DataService = Knit.CreateService({
	Name = "DataService",
	ProfileLoaded = Signal.new(),
})

local profiles: { [Player]: Profile.Profile } = {}
local store: DataStore? = nil
local memoryMode = false

local function key(player: Player): string
	return `u_{player.UserId}`
end

local function warnErr(what: string, err: unknown)
	warn(`[DataService] {what}: {tostring(err)}`)
end

local function load(player: Player): Profile.Profile?
	if memoryMode or store == nil then
		return Profile.default(cfg.SchemaVersion)
	end
	local ds = store :: DataStore
	for attempt = 1, cfg.LoadRetries do
		local result: any = nil
		local locked = false
		local ok, err = pcall(function()
			ds:UpdateAsync(key(player), function(old: any)
				local data = if type(old) == "table" then old else {}
				local lock = data.lock
				if
					type(lock) == "table"
					and lock.job ~= game.JobId
					and type(lock.at) == "number"
					and os.time() - lock.at < cfg.SessionLockSeconds
				then
					locked = true
					return nil -- leave it untouched
				end
				result = data.profile
				data.lock = { job = game.JobId, at = os.time() }
				return data
			end)
		end)
		if ok and not locked then
			return Profile.sanitize(result, cfg.SchemaVersion)
		end
		if not ok then
			warnErr(`load {player.Name} attempt {attempt}`, err)
		else
			warn(`[DataService] {player.Name} is session-locked elsewhere, attempt {attempt}`)
		end
		task.wait(2 ^ attempt)
	end
	return nil
end

local function save(player: Player, release: boolean)
	local p = profiles[player]
	if p == nil or memoryMode or store == nil then
		return
	end
	local ds = store :: DataStore
	local ok, err = pcall(function()
		ds:UpdateAsync(key(player), function(old: any)
			local data = if type(old) == "table" then old else {}
			if type(data.lock) == "table" and data.lock.job ~= game.JobId then
				return nil -- another server owns it now; never overwrite
			end
			data.profile = p
			data.lock = if release then nil else { job = game.JobId, at = os.time() }
			return data
		end)
	end)
	if not ok then
		warnErr(`save {player.Name}`, err)
	end
end

local function leaderstats(player: Player)
	local ls = Instance.new("Folder")
	ls.Name = "leaderstats"
	for _, name in { "Power", "Wins", "Rebirths" } do
		local v = Instance.new("NumberValue")
		v.Name = name
		v.Parent = ls
	end
	ls.Parent = player
end

--- Mirror the public profile fields to attributes and leaderstats.
function DataService:Publish(player: Player)
	local p = profiles[player]
	if p == nil then
		return
	end
	player:SetAttribute("Power", p.power)
	player:SetAttribute("Wins", p.wins)
	player:SetAttribute("Rebirths", p.rebirths)
	player:SetAttribute("BestDistance", p.bestDistance)
	player:SetAttribute("FurthestZone", p.furthestZone)
	player:SetAttribute("ZoneSkips", p.zoneSkips)
	player:SetAttribute("BoostEndsAt", p.boostEndsAt)
	player:SetAttribute("EquippedRope", p.equippedRope)
	player:SetAttribute("EquippedTrail", p.equippedTrail)
	player:SetAttribute(
		"Owned",
		HttpService:JSONEncode({ ropes = p.ownedRopes, trails = p.ownedTrails })
	)
	player:SetAttribute("Tutorial", HttpService:JSONEncode(p.tutorial))
	local ls = player:FindFirstChild("leaderstats")
	if ls then
		(ls :: any).Power.Value = math.floor(p.power);
		(ls :: any).Wins.Value = p.wins;
		(ls :: any).Rebirths.Value = p.rebirths
	end
end

function DataService:GetProfile(player: Player): Profile.Profile?
	return profiles[player]
end

function DataService:IsMemoryMode(): boolean
	return memoryMode
end

function DataService:KnitInit()
	local ok, result = pcall(function()
		return DataStoreService:GetDataStore(cfg.DataStoreName)
	end)
	if ok then
		store = result
		-- An unpublished place hands back a store whose first call throws.
		local probeOk, probeErr = pcall(function()
			(result :: DataStore):GetAsync("__probe")
		end)
		if not probeOk then
			if RunService:IsStudio() then
				memoryMode = true
				warn(
					`[DataService] DataStore unreachable in Studio ({probeErr}); using in-memory profiles`
				)
			else
				warnErr("probe", probeErr)
			end
		end
	elseif RunService:IsStudio() then
		memoryMode = true
		warn(`[DataService] no DataStore in Studio ({result}); using in-memory profiles`)
	else
		warnErr("GetDataStore", result)
	end
end

function DataService:KnitStart()
	local function onJoin(player: Player)
		leaderstats(player)
		local p = load(player)
		if player.Parent == nil then
			return
		end
		if p == nil then
			player:Kick(
				"Your save could not be loaded right now. Please rejoin in a minute - nothing was lost."
			)
			return
		end
		profiles[player] = p
		self:Publish(player)
		self.ProfileLoaded:Fire(player, p)
		print(
			`[DataService] loaded {player.Name} power={p.power} wins={p.wins} rebirths={p.rebirths} memory={memoryMode}`
		)
	end
	Players.PlayerAdded:Connect(function(player)
		task.spawn(onJoin, player)
	end)
	for _, player in Players:GetPlayers() do
		task.spawn(onJoin, player)
	end
	Players.PlayerRemoving:Connect(function(player)
		save(player, true)
		profiles[player] = nil
	end)
	task.spawn(function()
		while true do
			task.wait(cfg.AutosaveSeconds)
			for player in profiles do
				task.spawn(save, player, false)
			end
		end
	end)
	game:BindToClose(function()
		local pending = 0
		for player in profiles do
			pending += 1
			task.spawn(function()
				save(player, true)
				pending -= 1
			end)
		end
		local deadline = os.clock() + 25
		while pending > 0 and os.clock() < deadline do
			task.wait(0.1)
		end
	end)
end

return DataService
