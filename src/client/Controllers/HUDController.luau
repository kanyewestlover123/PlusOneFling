--!strict
-- HUDController - SECTION 2 PLACEHOLDER UI, built in code so the loop can be
-- played before any UI art exists. Section 3 replaces the look with the
-- roblox-ui build; the VALUES shown here (all read from Player attributes the
-- server publishes) and the screen list are the contract that build keeps:
--   HUD: Fling Power, +rate/s, launch multiplier, Wins, Rebirths,
--        Zone N -> N+1 progress bar, distance and best, hold/release hint, toast
--   Screens: Shop (ropes, trails), Rebirth, Store (passes, products)

local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ProximityPromptService = game:GetService("ProximityPromptService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local Knit = require(ReplicatedStorage.Packages.Knit)
local GameConfig = require(ReplicatedStorage.Shared.Config.GameConfig)
local FlingMath = require(ReplicatedStorage.Shared.Core.FlingMath)
local Net = require(ReplicatedStorage.Shared.Net)

local cfg = GameConfig :: any
local player = Players.LocalPlayer
local short = FlingMath.short

local HUDController = Knit.CreateController({ Name = "HUDController" })

local FONT = Enum.Font.GothamBold
local WHITE = Color3.new(1, 1, 1)
local PANEL = Color3.fromRGB(25, 30, 45)

local function new(class: string, props: { [string]: any }, parent: Instance?): any
	local i = Instance.new(class)
	for k, v in props do
		(i :: any)[k] = v
	end
	if parent then
		i.Parent = parent
	end
	return i
end

local function text(parent: Instance, props: { [string]: any }): TextLabel
	local base = {
		BackgroundTransparency = 1,
		Font = FONT,
		TextColor3 = WHITE,
		TextStrokeTransparency = 0.4,
		TextScaled = true,
		TextXAlignment = Enum.TextXAlignment.Left,
	}
	for k, v in props do
		base[k] = v
	end
	return new("TextLabel", base, parent)
end

local function button(parent: Instance, label: string, props: { [string]: any }): TextButton
	local base = {
		BackgroundColor3 = Color3.fromRGB(60, 130, 255),
		Font = FONT,
		TextColor3 = WHITE,
		TextScaled = true,
		Text = label,
		AutoButtonColor = true,
	}
	for k, v in props do
		base[k] = v
	end
	local b = new("TextButton", base, parent)
	new("UICorner", { CornerRadius = UDim.new(0, 8) }, b)
	return b
end

local remotes: { [string]: RemoteEvent? } = {}
local function fire(name: string, ...: any)
	local r = remotes[name]
	if r then
		r:FireServer(...)
	end
end

local function attr(name: string, default: any): any
	local v = player:GetAttribute(name)
	if v == nil then
		return default
	end
	return v
end

local function decode(name: string): { [string]: any }
	local raw = player:GetAttribute(name)
	if type(raw) ~= "string" then
		return {}
	end
	local ok, v = pcall(HttpService.JSONDecode, HttpService, raw)
	return if ok and type(v) == "table" then v else {}
end

function HUDController:KnitStart()
	local Swing = Knit.GetController("SwingController")
	for _, name in { "Rebirth", "ShopBuy", "ShopEquip", "BuyPass", "BuyProduct", "TutorialFlag" } do
		task.spawn(function()
			remotes[name] = Net.client(name :: any)
		end)
	end

	local gui = new(
		"ScreenGui",
		{ Name = "HUD", ResetOnSpawn = false, ZIndexBehavior = Enum.ZIndexBehavior.Sibling }
	)

	-- Left: stats ---------------------------------------------------------------
	local stats = new("Frame", {
		Name = "Stats",
		Position = UDim2.new(0, 16, 0.3, 0),
		Size = UDim2.fromOffset(260, 170),
		BackgroundColor3 = PANEL,
		BackgroundTransparency = 0.35,
	}, gui)
	new("UICorner", { CornerRadius = UDim.new(0, 10) }, stats)
	local powerLabel = text(
		stats,
		{ Name = "Power", Position = UDim2.fromOffset(12, 8), Size = UDim2.new(1, -24, 0, 40) }
	)
	local rateLabel = text(
		stats,
		{ Name = "Rate", Position = UDim2.fromOffset(12, 50), Size = UDim2.new(1, -24, 0, 24) }
	)
	local multLabel = text(
		stats,
		{ Name = "Mult", Position = UDim2.fromOffset(12, 78), Size = UDim2.new(1, -24, 0, 24) }
	)
	local winsLabel = text(
		stats,
		{ Name = "Wins", Position = UDim2.fromOffset(12, 108), Size = UDim2.new(1, -24, 0, 28) }
	)
	local rebirthLabel = text(
		stats,
		{ Name = "Rebirths", Position = UDim2.fromOffset(12, 140), Size = UDim2.new(1, -24, 0, 22) }
	)

	-- Top: zone progress ---------------------------------------------------------
	local top = new("Frame", {
		Name = "Progress",
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, 12),
		Size = UDim2.fromOffset(440, 74),
		BackgroundTransparency = 1,
	}, gui)
	local zoneLabel = text(top, {
		Name = "Zone",
		Size = UDim2.new(1, 0, 0, 26),
		TextXAlignment = Enum.TextXAlignment.Center,
	})
	local barBack = new("Frame", {
		Name = "Bar",
		Position = UDim2.fromOffset(0, 30),
		Size = UDim2.new(1, 0, 0, 16),
		BackgroundColor3 = PANEL,
	}, top)
	new("UICorner", { CornerRadius = UDim.new(1, 0) }, barBack)
	local barFill = new("Frame", {
		Name = "Fill",
		Size = UDim2.fromScale(0, 1),
		BackgroundColor3 = Color3.fromRGB(120, 220, 90),
	}, barBack)
	new("UICorner", { CornerRadius = UDim.new(1, 0) }, barFill)
	local distLabel = text(top, {
		Name = "Distance",
		Position = UDim2.fromOffset(0, 50),
		Size = UDim2.new(1, 0, 0, 22),
		TextXAlignment = Enum.TextXAlignment.Center,
	})

	-- Right: menu buttons -----------------------------------------------------
	local menu = new("Frame", {
		Name = "Menu",
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, -16, 0.5, 0),
		Size = UDim2.fromOffset(120, 3 * 56),
		BackgroundTransparency = 1,
	}, gui)
	new("UIListLayout", { Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder }, menu)

	-- Hint and toast ---------------------------------------------------------
	local hint = text(gui, {
		Name = "Hint",
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, -90),
		Size = UDim2.fromOffset(560, 44),
		TextXAlignment = Enum.TextXAlignment.Center,
		TextColor3 = Color3.fromRGB(255, 240, 120),
	})
	local toast = text(gui, {
		Name = "Toast",
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, 100),
		Size = UDim2.fromOffset(520, 40),
		TextXAlignment = Enum.TextXAlignment.Center,
		TextColor3 = Color3.fromRGB(120, 255, 140),
		Visible = false,
	})
	local toastSerial = 0
	task.spawn(function()
		local r = Net.client("Toast")
		if r then
			r.OnClientEvent:Connect(function(msg: string)
				toastSerial += 1
				local mine = toastSerial
				toast.Text = msg
				toast.Visible = true
				task.delay(2.5, function()
					if toastSerial == mine then
						toast.Visible = false
					end
				end)
			end)
		end
	end)

	-- Screens -------------------------------------------------------------------
	local screens: { [string]: Frame } = {}
	local fillers: { [string]: (ScrollingFrame) -> () } = {}
	local openName: string? = nil

	local function makeScreen(name: string, title: string): ScrollingFrame
		local f = new("Frame", {
			Name = name,
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.5),
			Size = UDim2.fromOffset(460, 400),
			BackgroundColor3 = PANEL,
			Visible = false,
			ZIndex = 5,
		}, gui)
		new("UICorner", { CornerRadius = UDim.new(0, 12) }, f)
		text(f, {
			Name = "Title",
			Position = UDim2.fromOffset(16, 10),
			Size = UDim2.new(1, -80, 0, 36),
			Text = title,
			ZIndex = 6,
		})
		local close = button(f, "X", {
			Name = "Close",
			AnchorPoint = Vector2.new(1, 0),
			Position = UDim2.new(1, -10, 0, 10),
			Size = UDim2.fromOffset(36, 36),
			BackgroundColor3 = Color3.fromRGB(220, 70, 70),
			ZIndex = 6,
		})
		close.Activated:Connect(function()
			f.Visible = false
			openName = nil
		end)
		local list = new("ScrollingFrame", {
			Name = "List",
			Position = UDim2.fromOffset(16, 56),
			Size = UDim2.new(1, -32, 1, -72),
			BackgroundTransparency = 1,
			AutomaticCanvasSize = Enum.AutomaticSize.Y,
			CanvasSize = UDim2.new(),
			ScrollBarThickness = 6,
			ZIndex = 6,
		}, f)
		new(
			"UIListLayout",
			{ Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder },
			list
		)
		screens[name] = f
		return list
	end

	local function row(
		list: Instance,
		order: number,
		label: string,
		actionText: string?,
		onClick: (() -> ())?
	)
		local r = new("Frame", {
			Name = `Row{order}`,
			LayoutOrder = order,
			Size = UDim2.new(1, -8, 0, 44),
			BackgroundColor3 = Color3.fromRGB(45, 52, 75),
			ZIndex = 6,
		}, list)
		new("UICorner", { CornerRadius = UDim.new(0, 8) }, r)
		text(r, {
			Position = UDim2.fromOffset(10, 6),
			Size = UDim2.new(1, -150, 1, -12),
			Text = label,
			ZIndex = 7,
		})
		if actionText then
			local b = button(r, actionText, {
				AnchorPoint = Vector2.new(1, 0.5),
				Position = UDim2.new(1, -8, 0.5, 0),
				Size = UDim2.fromOffset(120, 32),
				ZIndex = 7,
				BackgroundColor3 = if onClick
					then Color3.fromRGB(60, 180, 90)
					else Color3.fromRGB(90, 90, 100),
			})
			if onClick then
				b.Activated:Connect(onClick)
			end
		end
	end

	local function clear(list: Instance)
		for _, c in list:GetChildren() do
			if c:IsA("Frame") then
				c:Destroy()
			end
		end
	end

	local shopList = makeScreen("Shop", "Shop")
	fillers.Shop = function(list)
		clear(list)
		local owned = decode("Owned")
		local wins = attr("Wins", 0)
		local order = 0
		for _, section in
			{
				{ "rope", cfg.Ropes, "ropes", "EquippedRope" },
				{ "trail", cfg.Trails, "trails", "EquippedTrail" },
			}
		do
			local kind, items, ownedKey, eqAttr = section[1], section[2], section[3], section[4]
			order += 1
			row(list, order, if kind == "rope" then "ROPES" else "TRAILS", nil, nil)
			for _, item in items do
				order += 1
				local has = (owned[ownedKey] or {})[item.id] == true
				local equipped = attr(eqAttr, "") == item.id
				local action, click
				if equipped then
					action = "Equipped"
				elseif has then
					action, click =
						"Equip", function()
							fire("ShopEquip", kind, item.id)
						end
				else
					action = `{item.price} Wins`
					if wins >= item.price then
						click = function()
							fire("ShopBuy", kind, item.id)
						end
					end
				end
				row(list, order, item.name, action, click)
			end
		end
	end

	local rebirthList = makeScreen("Rebirth", "Rebirth")
	fillers.Rebirth = function(list)
		clear(list)
		local r = attr("Rebirths", 0)
		local cost = FlingMath.rebirthCost(cfg, r)
		local now = (1 + cfg.RebirthPowerGainBonus) ^ r
		local nxt = (1 + cfg.RebirthPowerGainBonus) ^ (r + 1)
		row(list, 1, `Rebirths: {r}`)
		row(list, 2, `Power gain x{short(now)} -> x{short(nxt)}`)
		row(list, 3, "Resets Fling Power to 0")
		local pad = ""
		for i, need in cfg.TrainingPadRebirthsRequired do
			if need == r + 1 then
				pad = `Unlocks the x{cfg.TrainingPadMultipliers[i]} pad`
			end
		end
		if pad ~= "" then
			row(list, 4, pad)
		end
		local can = attr("Wins", 0) >= cost
		row(
			list,
			5,
			`Cost: {short(cost)} Wins`,
			if can then "Rebirth" else "Need Wins",
			if can
				then function()
					fire("Rebirth")
				end
				else nil
		)
	end

	local storeList = makeScreen("Store", "Store")
	fillers.Store = function(list)
		clear(list)
		local order = 0
		for _, pass in cfg.Passes do
			order += 1
			local owned = attr(`Pass{pass.key}`, false) == true
			row(
				list,
				order,
				pass.name,
				if owned then "Owned" else `R$ {pass.robux}`,
				if owned
					then nil
					else function()
						fire("BuyPass", pass.key)
					end
			)
		end
		for _, product in cfg.Products do
			order += 1
			row(list, order, product.name, `R$ {product.robux}`, function()
				fire("BuyProduct", product.key)
			end)
		end
	end

	local function open(name: string)
		for n, f in screens do
			f.Visible = n == name and openName ~= name
		end
		openName = if openName == name then nil else name
		if openName then
			fillers[name]((screens[name] :: any).List)
		end
		if name == "Shop" then
			fire("TutorialFlag", "shop")
		end
	end
	for i, name in { "Shop", "Rebirth", "Store" } do
		local b =
			button(menu, name, { Name = name, LayoutOrder = i, Size = UDim2.new(1, 0, 0, 48) })
		b.Activated:Connect(function()
			open(name)
		end)
	end
	ProximityPromptService.PromptTriggered:Connect(function(prompt)
		local station = prompt.Parent
		if station and station.Name == "ShopStall" then
			open("Shop")
		elseif station and station.Name == "RebirthAltar" then
			open("Rebirth")
		end
	end)
	-- Walk-up stations: stepping close to the Shop stall or the Rebirth altar
	-- opens its screen once per approach (the ProximityPrompt is a second way
	-- in). Measured 2026-12-14: an injected E never raised the prompt in a
	-- Studio playtest, and a walk-up trigger is the genre's usual shop pad.
	local STATIONS = { ShopStall = "Shop", RebirthAltar = "Rebirth" }
	local STATION_RADIUS = 7 -- studs from the station's centre (it is 8 wide)
	local insideStation: { [string]: boolean } = {}
	local function checkStations(rootPos: Vector3)
		local lobby = workspace:FindFirstChild("Lobby")
		if lobby == nil then
			return
		end
		for stationName, screenName in STATIONS do
			local station = lobby:FindFirstChild(stationName) :: BasePart?
			if station then
				local d = Vector3.new(
					station.Position.X - rootPos.X,
					0,
					station.Position.Z - rootPos.Z
				).Magnitude
				local inside = d < STATION_RADIUS
				-- open() toggles: walking up opens the station's screen, and walking
				-- away closes it, so it never follows the player onto the course.
				local entering = inside
					and not insideStation[stationName]
					and openName ~= screenName
				local leaving = not inside and insideStation[stationName] and openName == screenName
				if entering or leaving then
					open(screenName)
				end
				insideStation[stationName] = inside
			end
		end
	end

	-- Rebuild the open screen when what it shows changes.
	for _, a in { "Wins", "Owned", "EquippedRope", "EquippedTrail", "Rebirths" } do
		player:GetAttributeChangedSignal(a):Connect(function()
			if openName then
				fillers[openName]((screens[openName] :: any).List)
			end
		end)
	end
	_ = shopList
	_ = rebirthList
	_ = storeList

	gui.Parent = player:WaitForChild("PlayerGui")

	-- Live values -----------------------------------------------------------
	local layout = FlingMath.layout(cfg, cfg.ZoneCount)
	local function holdWord(): string
		local pref = UserInputService.PreferredInput
		if pref == Enum.PreferredInput.Touch then
			return "HOLD the screen"
		elseif pref == Enum.PreferredInput.Gamepad then
			return "HOLD A"
		end
		return "HOLD click or Space"
	end

	task.spawn(function()
		while gui.Parent do
			local p = attr("Power", 0)
			local rate = attr("PowerRate", 0)
			local pad = attr("Pad", 0)
			powerLabel.Text = `{short(p)} Fling Power`
			rateLabel.Text = `+{short(rate)}/s`
				.. (
					if pad > 0 then "  (training pad)" elseif pad == -1 then "  (pad locked)" else ""
				)
			multLabel.Text = `Fling x{string.format("%.2f", FlingMath.multiplier(cfg, p))}`
			winsLabel.Text = `{short(attr("Wins", 0))} Wins`
			rebirthLabel.Text = `Rebirths {attr("Rebirths", 0)}`

			local char = player.Character
			local root = char and char:FindFirstChild("HumanoidRootPart") :: BasePart?
			local x = if root then root.Position.X else 0
			if root then
				checkStations(root.Position)
			end
			local z = FlingMath.zoneAtX(layout, x)
			local fromX = if z == 0
				then cfg.Lobby.Spawn[1]
				else layout.zones[math.min(z, #layout.zones)].gateX
			local nextZone = math.min(z + 1, #layout.zones + 1)
			local toX = if nextZone > #layout.zones
				then layout.farSideX
				else layout.zones[nextZone].gateX
			local frac = if z > #layout.zones
				then 1
				else math.clamp((x - fromX) / math.max(toX - fromX, 1), 0, 1)
			zoneLabel.Text = if z > cfg.ZoneCount
				then "The Far Side!"
				elseif z == 0 then "Lobby -> Zone 1"
				else `Zone {z} -> {nextZone}`
			barFill.Size = UDim2.fromScale(frac, 1)
			distLabel.Text = `{short(math.max(0, x - cfg.LaunchEdgeX))} studs   ·   best {short(
				attr("BestDistance", 0)
			)}`

			-- Tutorial beats (each stops once its flag is saved).
			local tut = decode("Tutorial")
			local s = Swing:GetState()
			local msg = ""
			if s == "lobby" then
				if tut.fell and not tut.pad and pad <= 0 then
					msg = "Your power grows every second - stand on a training pad!"
				elseif not tut.gate and attr("FurthestZone", 0) == 0 then
					msg = "Walk to the edge ->"
				end
				if pad > 0 and not tut.pad then
					fire("TutorialFlag", "pad")
				end
			elseif s == "swing" then
				local _, theta = Swing:GetSwing()
				if not tut.released then
					msg = if theta >= math.rad(30) then "RELEASE to fling!" else "keep holding..."
				end
			elseif (s == "ground" or s == "fly") and not tut.hooked and root then
				local idx = Swing:TargetRing(root.Position.X, root.Position.Y)
				if idx ~= 0 then
					msg = `{holdWord()} to grab the ring`
				end
			end
			if attr("FurthestZone", 0) >= 1 and not tut.gate then
				fire("TutorialFlag", "gate")
			end
			hint.Text = msg
			hint.Visible = msg ~= ""
			task.wait(0.1)
		end
	end)
end

return HUDController
