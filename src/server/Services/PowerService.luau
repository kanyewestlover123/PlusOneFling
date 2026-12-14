--!strict
-- PowerService - Fling Power and its per-second gain. Ticks once a second on
-- the server for every loaded player: rate = FlingMath.gainRate(rebirths, pad,
-- passes, boost, vip). The rate is published as the PowerRate attribute so the
-- HUD shows the same number the server adds.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Knit = require(ReplicatedStorage.Packages.Knit)
local GameConfig = require(ReplicatedStorage.Shared.Config.GameConfig)
local FlingMath = require(ReplicatedStorage.Shared.Core.FlingMath)

local cfg = GameConfig :: any

local PowerService = Knit.CreateService({ Name = "PowerService" })

function PowerService:RateFor(player: Player): number
	local DataService = Knit.GetService("DataService")
	local TrainingService = Knit.GetService("TrainingService")
	local MonetizationService = Knit.GetService("MonetizationService")
	local p = DataService:GetProfile(player)
	if p == nil then
		return 0
	end
	local boost = if p.boostEndsAt > os.time() then cfg.PowerBoostMultiplier else 1
	local vip = MonetizationService:HasPass(player, "VIP")
	return FlingMath.gainRate(
		cfg,
		p.rebirths,
		TrainingService:PadMultiplier(player),
		MonetizationService:PowerPassMultiplier(player),
		boost,
		vip
	)
end

function PowerService:KnitStart()
	local DataService = Knit.GetService("DataService")
	task.spawn(function()
		while true do
			local dt = task.wait(1)
			for _, player in Players:GetPlayers() do
				local p = DataService:GetProfile(player)
				if p then
					local rate = self:RateFor(player)
					p.power += rate * math.min(dt, 2)
					player:SetAttribute("PowerRate", rate)
					DataService:Publish(player)
				end
			end
		end
	end)
end

return PowerService
