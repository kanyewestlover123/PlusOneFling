--!strict
-- MonetizationService - game passes and developer products.
--
-- Ids live in GameConfig and are 0 until the universe is minted (section 6);
-- a 0 id is "not on sale": never owned, never prompted. ProcessReceipt is
-- idempotent: a receipt id already in the profile is acknowledged without
-- granting twice.
--
-- Ownership is mirrored to Player attributes Pass<Key> = true so other
-- services and the client read one place.

local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Knit = require(ReplicatedStorage.Packages.Knit)
local GameConfig = require(ReplicatedStorage.Shared.Config.GameConfig)
local Net = require(ReplicatedStorage.Shared.Net)
local Profile = require(ReplicatedStorage.Shared.Core.Profile)

local cfg = GameConfig :: any

local MonetizationService = Knit.CreateService({ Name = "MonetizationService" })

local function passByKey(k: string): any
	for _, p in cfg.Passes do
		if p.key == k then
			return p
		end
	end
	return nil
end

local function productByKey(k: string): any
	for _, p in cfg.Products do
		if p.key == k then
			return p
		end
	end
	return nil
end

function MonetizationService:HasPass(player: Player, k: string): boolean
	return player:GetAttribute(`Pass{k}`) == true
end

--- Power-gain multiplier from passes (2x and 4x stack to 8x).
function MonetizationService:PowerPassMultiplier(player: Player): number
	local m = 1
	if self:HasPass(player, "Power2x") then
		m *= 2
	end
	if self:HasPass(player, "Power4x") then
		m *= 4
	end
	return m
end

function MonetizationService:KnitInit()
	self._toast = Net.server("Toast")
	self._buyPass = Net.server("BuyPass")
	self._buyProduct = Net.server("BuyProduct")
end

function MonetizationService:KnitStart()
	local DataService = Knit.GetService("DataService")

	local function refresh(player: Player)
		for _, pass in cfg.Passes do
			if pass.id ~= 0 then
				local ok, owns = pcall(
					MarketplaceService.UserOwnsGamePassAsync,
					MarketplaceService,
					player.UserId,
					pass.id
				)
				if ok then
					player:SetAttribute(`Pass{pass.key}`, owns == true)
				else
					warn(`[Monetization] ownership check {pass.key}: {owns}`)
				end
			end
		end
	end
	Players.PlayerAdded:Connect(refresh)
	for _, p in Players:GetPlayers() do
		task.spawn(refresh, p)
	end

	MarketplaceService.PromptGamePassPurchaseFinished:Connect(function(player, passId, bought)
		if not bought then
			return
		end
		for _, pass in cfg.Passes do
			if pass.id == passId then
				player:SetAttribute(`Pass{pass.key}`, true)
				self._toast:FireClient(player, `{pass.name} unlocked!`, "store")
			end
		end
	end)

	self._buyPass.OnServerEvent:Connect(function(player: Player, k: unknown)
		if type(k) ~= "string" then
			return
		end
		local pass = passByKey(k)
		if pass == nil then
			return
		end
		if pass.id == 0 then
			self._toast:FireClient(player, `{pass.name} is not on sale yet`, "info")
			return
		end
		MarketplaceService:PromptGamePassPurchase(player, pass.id)
	end)

	self._buyProduct.OnServerEvent:Connect(function(player: Player, k: unknown)
		if type(k) ~= "string" then
			return
		end
		local product = productByKey(k)
		if product == nil then
			return
		end
		if product.id == 0 then
			self._toast:FireClient(player, `{product.name} is not on sale yet`, "info")
			return
		end
		MarketplaceService:PromptProductPurchase(player, product.id)
	end)

	MarketplaceService.ProcessReceipt = function(info)
		local player = Players:GetPlayerByUserId(info.PlayerId)
		local p = player and DataService:GetProfile(player)
		if player == nil or p == nil then
			return Enum.ProductPurchaseDecision.NotProcessedYet
		end
		if Profile.hasReceipt(p, info.PurchaseId) then
			return Enum.ProductPurchaseDecision.PurchaseGranted
		end
		local granted = false
		for _, product in cfg.Products do
			if product.id == info.ProductId then
				if product.key == "PowerBoost" then
					p.boostEndsAt = math.max(p.boostEndsAt, os.time()) + cfg.PowerBoostMinutes * 60
				elseif product.key == "ZoneSkip" then
					p.zoneSkips += 1
				end
				granted = true
				self._toast:FireClient(player, `{product.name} applied!`, "store")
			end
		end
		if not granted then
			return Enum.ProductPurchaseDecision.NotProcessedYet
		end
		Profile.addReceipt(p, info.PurchaseId)
		DataService:Publish(player)
		return Enum.ProductPurchaseDecision.PurchaseGranted
	end
end

return MonetizationService
