--!strict
-- RebirthService - spend Wins on the next rebirth: Fling Power resets to 0,
-- the compounding gain bonus rises and the next training pad may unlock.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Knit = require(ReplicatedStorage.Packages.Knit)
local GameConfig = require(ReplicatedStorage.Shared.Config.GameConfig)
local FlingMath = require(ReplicatedStorage.Shared.Core.FlingMath)
local Net = require(ReplicatedStorage.Shared.Net)

local cfg = GameConfig :: any

local RebirthService = Knit.CreateService({ Name = "RebirthService" })

function RebirthService:KnitInit()
	self._rebirth = Net.server("Rebirth")
	self._toast = Net.server("Toast")
end

function RebirthService:KnitStart()
	local DataService = Knit.GetService("DataService")
	local lastAt: { [Player]: number } = {}
	self._rebirth.OnServerEvent:Connect(function(player: Player)
		local now = os.clock()
		if (lastAt[player] or 0) > now - 1 then
			return -- one per second; a double tap must not spend twice
		end
		lastAt[player] = now
		local p = DataService:GetProfile(player)
		if p == nil then
			return
		end
		local cost = FlingMath.rebirthCost(cfg, p.rebirths)
		if p.wins < cost then
			self._toast:FireClient(player, `Need {FlingMath.short(cost)} Wins to rebirth`, "info")
			return
		end
		p.wins -= cost
		p.rebirths += 1
		p.power = 0
		DataService:Publish(player)
		self._toast:FireClient(
			player,
			`Rebirth {p.rebirths}! Power gain x{FlingMath.short(
				(1 + cfg.RebirthPowerGainBonus) ^ p.rebirths
			)}`,
			"rebirth"
		)
		print(`[RebirthService] {player.Name} -> rebirth {p.rebirths}`)
	end)
end

return RebirthService
