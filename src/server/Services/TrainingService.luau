--!strict
-- TrainingService - which training pad each player is standing on, and the
-- multiplier it gives them. Measured on the server from the character's
-- position against the pads' footprints (never told by the client). A locked
-- pad (rebirths below its requirement) gives x1; the VIP pad needs the pass.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Knit = require(ReplicatedStorage.Packages.Knit)
local GameConfig = require(ReplicatedStorage.Shared.Config.GameConfig)
local FlingMath = require(ReplicatedStorage.Shared.Core.FlingMath)

local cfg = GameConfig :: any

local TrainingService = Knit.CreateService({ Name = "TrainingService" })

local STAND_HEIGHT = 8 -- the root part may be this far above a pad's top

--- Multiplier of the pad under `player` right now (1 if none or locked).
function TrainingService:PadMultiplier(player: Player): number
	local char = player.Character
	local root = char and char:FindFirstChild("HumanoidRootPart") :: BasePart?
	local lobby = Workspace:FindFirstChild("Lobby")
	local pads = lobby and lobby:FindFirstChild("Pads")
	if root == nil or pads == nil then
		player:SetAttribute("Pad", 0)
		return 1
	end
	local pos = root.Position
	local rebirths = (player:GetAttribute("Rebirths") or 0) :: number
	for _, pad in pads:GetChildren() do
		if not pad:IsA("BasePart") then
			continue
		end
		local rel = pad.CFrame:PointToObjectSpace(pos)
		local half = pad.Size / 2
		if
			math.abs(rel.X) <= half.X
			and math.abs(rel.Z) <= half.Z
			and rel.Y >= 0
			and rel.Y <= STAND_HEIGHT
		then
			local index = pad:GetAttribute("PadIndex") :: number
			local mult: number
			if index == 0 then
				mult = if player:GetAttribute("PassVIP") == true then cfg.VipPadMultiplier else 1
			else
				mult = FlingMath.padMultiplier(cfg, index, rebirths)
			end
			player:SetAttribute("Pad", if mult > 1 then index else -1) -- -1 = on a locked pad
			return mult
		end
	end
	player:SetAttribute("Pad", 0)
	return 1
end

return TrainingService
