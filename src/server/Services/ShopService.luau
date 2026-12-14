--!strict
-- ShopService - Wins-priced ropes and trails: buy, equip, and the equipped
-- trail applied to the character (the rope colour is drawn by each client
-- from the EquippedRope attribute). Price and ownership are checked here.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Knit = require(ReplicatedStorage.Packages.Knit)
local GameConfig = require(ReplicatedStorage.Shared.Config.GameConfig)
local Net = require(ReplicatedStorage.Shared.Net)

local cfg = GameConfig :: any

local ShopService = Knit.CreateService({ Name = "ShopService" })

local function find(kind: string, id: string): any
	local list = if kind == "rope" then cfg.Ropes elseif kind == "trail" then cfg.Trails else nil
	if list == nil then
		return nil
	end
	for _, item in list do
		if item.id == id then
			return item
		end
	end
	return nil
end

local function applyTrail(player: Player)
	local char = player.Character
	local root = char and char:FindFirstChild("HumanoidRootPart")
	if root == nil then
		return
	end
	local old = root:FindFirstChild("FlingTrail")
	if old then
		old:Destroy()
	end
	local id = player:GetAttribute("EquippedTrail")
	local item = find("trail", if type(id) == "string" then id else "none")
	if item == nil or item.id == "none" then
		return
	end
	local ok, err = pcall(function()
		local a0 = Instance.new("Attachment")
		a0.Name = "TrailA0"
		a0.Position = Vector3.new(0, 0.8, 0)
		local a1 = Instance.new("Attachment")
		a1.Name = "TrailA1"
		a1.Position = Vector3.new(0, -0.8, 0)
		local trail = Instance.new("Trail")
		trail.Name = "FlingTrail"
		trail.Color = ColorSequence.new(Color3.fromRGB(item.color[1], item.color[2], item.color[3]))
		trail.Lifetime = 0.6
		trail.Attachment0 = a0
		trail.Attachment1 = a1
		a0.Parent = root
		a1.Parent = root
		trail.Parent = root
	end)
	if not ok then
		warn(`[ShopService] trail: {err}`) -- cosmetic: fail inert
	end
end

function ShopService:KnitInit()
	self._buy = Net.server("ShopBuy")
	self._equip = Net.server("ShopEquip")
	self._toast = Net.server("Toast")
end

function ShopService:KnitStart()
	local DataService = Knit.GetService("DataService")

	self._buy.OnServerEvent:Connect(function(player: Player, kind: unknown, id: unknown)
		if type(kind) ~= "string" or type(id) ~= "string" then
			return
		end
		local item = find(kind, id)
		local p = DataService:GetProfile(player)
		if item == nil or p == nil then
			return
		end
		local owned = if kind == "rope" then p.ownedRopes else p.ownedTrails
		if owned[id] then
			return
		end
		if p.wins < item.price then
			self._toast:FireClient(player, `Need {item.price} Wins`, "info")
			return
		end
		p.wins -= item.price
		owned[id] = true
		if kind == "rope" then
			p.equippedRope = id
		else
			p.equippedTrail = id
		end
		DataService:Publish(player)
		applyTrail(player)
		self._toast:FireClient(player, `Bought {item.name}!`, "shop")
	end)

	self._equip.OnServerEvent:Connect(function(player: Player, kind: unknown, id: unknown)
		if type(kind) ~= "string" or type(id) ~= "string" then
			return
		end
		local p = DataService:GetProfile(player)
		if p == nil or find(kind, id) == nil then
			return
		end
		if kind == "rope" and p.ownedRopes[id] then
			p.equippedRope = id
		elseif kind == "trail" and p.ownedTrails[id] then
			p.equippedTrail = id
		else
			return
		end
		DataService:Publish(player)
		applyTrail(player)
	end)

	local function hook(player: Player)
		player.CharacterAdded:Connect(function(char)
			char:WaitForChild("HumanoidRootPart", 10)
			applyTrail(player)
		end)
	end
	Players.PlayerAdded:Connect(hook)
	for _, p in Players:GetPlayers() do
		hook(p)
	end
end

return ShopService
