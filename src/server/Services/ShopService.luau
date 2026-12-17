--!strict
-- ShopService - Wins-priced ropes and trails: buy, equip, and the equipped
-- trail applied to the character (the rope colour is drawn by each client
-- from the EquippedRope attribute). Price and ownership are checked here.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Knit = require(ReplicatedStorage.Packages.Knit)
local GameConfig = require(ReplicatedStorage.Shared.Config.GameConfig)
local Vfx = require(ReplicatedStorage.Shared.Vfx)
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
	-- Built on the server so every client sees it; the look (texture, colour ramp, width) is
	-- Shared.Vfx.trail, which fails inert. "none" or an unknown id removes the trail.
	local char = player.Character
	if char == nil then
		return
	end
	local id = player:GetAttribute("EquippedTrail")
	local item = find("trail", if type(id) == "string" then id else "none")
	Vfx.trail(char, if item and item.id ~= "none" then item.id else nil)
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
