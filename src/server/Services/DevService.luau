--!strict
-- DevService - STUDIO ONLY. A BindableFunction at ServerStorage.FlingDev so a
-- tool (execute_luau on the Server DataModel) can read and set a player's
-- state during a playtest without going through Knit, which plugin code cannot
-- reach. Does nothing in a live server.
--
--   FlingDev:Invoke("state")                      -> { [name] = {power, wins, ...} }
--   FlingDev:Invoke("set", name, field, value)    -> true
--   FlingDev:Invoke("respawn", name)              -> true

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local ServerStorage = game:GetService("ServerStorage")

local Knit = require(ReplicatedStorage.Packages.Knit)

local DevService = Knit.CreateService({ Name = "DevService" })

local SETTABLE =
	{ power = true, wins = true, rebirths = true, zoneSkips = true, furthestZone = true }

function DevService:KnitStart()
	if not RunService:IsStudio() then
		return
	end
	local DataService = Knit.GetService("DataService")
	local CourseService = Knit.GetService("CourseService")
	local fn = Instance.new("BindableFunction")
	fn.Name = "FlingDev"
	fn.OnInvoke = function(cmd: string, name: string?, field: string?, value: any)
		if cmd == "state" then
			local out = {}
			for _, player in Players:GetPlayers() do
				local p = DataService:GetProfile(player)
				local char = player.Character
				local root = char and char:FindFirstChild("HumanoidRootPart") :: BasePart?
				out[player.Name] = p
					and {
						power = p.power,
						wins = p.wins,
						rebirths = p.rebirths,
						best = p.bestDistance,
						furthest = p.furthestZone,
						rate = player:GetAttribute("PowerRate"),
						pad = player:GetAttribute("Pad"),
						runZone = player:GetAttribute("RunZone"),
						hook = char and char:GetAttribute("HookRing"),
						pos = root and {
							math.floor(root.Position.X),
							math.floor(root.Position.Y),
							math.floor(root.Position.Z),
						},
					}
			end
			return out
		end
		local player = name and Players:FindFirstChild(name) :: Player?
		if player == nil then
			return false
		end
		if cmd == "set" and field and SETTABLE[field] and type(value) == "number" then
			local p = DataService:GetProfile(player) :: any
			if p then
				p[field] = value
				DataService:Publish(player)
				return true
			end
		elseif cmd == "respawn" then
			CourseService:Respawn(player, "dev")
			return true
		end
		return false
	end
	fn.Parent = ServerStorage
end

return DevService
