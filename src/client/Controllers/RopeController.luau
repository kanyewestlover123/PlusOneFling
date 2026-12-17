--!strict
-- RopeController - draws every player's rope (cosmetic only: fails inert,
-- never touches gameplay state). A rope exists while Character.HookRing is a
-- ring index; it is a Beam from the root part to that ring, coloured by the
-- owner's EquippedRope (rainbow with the Rainbow Rope pass).
-- The local player's rope is drawn from the local hook immediately, so it
-- never lags the server's attribute.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Knit = require(ReplicatedStorage.Packages.Knit)
local GameConfig = require(ReplicatedStorage.Shared.Config.GameConfig)
local Vfx = require(ReplicatedStorage.Shared.Vfx)

local cfg = GameConfig :: any
local localPlayer = Players.LocalPlayer

local RopeController = Knit.CreateController({ Name = "RopeController" })

local beams: { [Player]: Beam } = {}

local function ropeDef(player: Player): (string, Color3)
	local id = player:GetAttribute("EquippedRope")
	for _, rope in cfg.Ropes do
		if rope.id == id then
			return rope.id, Color3.fromRGB(rope.color[1], rope.color[2], rope.color[3])
		end
	end
	return "basic", Color3.new(1, 1, 1)
end

local function update(player: Player, swing: any)
	local char = player.Character
	local root = char and char:FindFirstChild("HumanoidRootPart")
	local index: number = 0
	if player == localPlayer then
		index = swing:GetSwing()
	elseif char then
		index = (char:GetAttribute("HookRing") or 0) :: number
	end
	local beam = beams[player]
	local rings = Workspace:FindFirstChild("Course")
		and (Workspace :: any).Course:FindFirstChild("Rings")
	local ring: Instance? = if rings and index ~= 0
		then rings:FindFirstChild(tostring(index))
		else nil
	if root == nil or ring == nil then
		if beam then
			beam.Enabled = false
		end
		return
	end
	-- The rope ends in the hands (the Hang clip holds both overhead); the root is the fallback for
	-- a rig without grip attachments.
	local hand = char and char:FindFirstChild("RightHand")
	local a0 = (
		hand and hand:FindFirstChild("RightGripAttachment") or root:FindFirstChild("RootAttachment")
	) :: Attachment?
	local a1 = (ring :: Instance):FindFirstChild("RopeAttach") :: Attachment?
	if a0 == nil or a1 == nil then
		return
	end
	if beam == nil or beam.Parent == nil then
		local b = Instance.new("Beam")
		b.Name = "FlingRope"
		b.FaceCamera = true
		b.Segments = 1
		b.Parent = Workspace
		beams[player] = b
		beam = b
	end
	local bm = beam :: Beam
	bm.Attachment0 = a0
	bm.Attachment1 = a1
	local id, color = ropeDef(player)
	Vfx.ropeStyle(bm, id, color, player:GetAttribute("PassRainbowRope") == true)
	bm.Enabled = true
end

function RopeController:KnitStart()
	local swing = Knit.GetController("SwingController")
	Players.PlayerRemoving:Connect(function(player)
		if beams[player] then
			beams[player]:Destroy()
			beams[player] = nil
		end
	end)
	local warned: { [string]: boolean } = {}
	RunService.RenderStepped:Connect(function()
		for _, player in Players:GetPlayers() do
			local ok, err = pcall(update, player, swing)
			if not ok and not warned[tostring(err)] then
				warned[tostring(err)] = true -- once per distinct error, not once per frame
				warn(`[RopeController] {err}`)
			end
		end
	end)
end

return RopeController
