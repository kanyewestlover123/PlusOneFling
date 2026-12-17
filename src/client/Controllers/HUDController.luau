--!strict
-- HUDController - drives the roblox-ui screens in StarterGui (src/gui/*.model.json):
--   HUD (always on), HoldHint and ZoneToast (overlays), ShopScreen, RebirthScreen,
--   StoreScreen (pages, one open at a time).
-- design/ui_contract.json is the contract: every path below comes from it, every
-- '<unbound>' label is written here (gate: roblox-ui verify_labels.py), every
-- ImageLabel gets its image from UiIcons by its IconName attribute.
--
-- Values are the section 2 contract, all read from Player attributes the server
-- publishes: Power, PowerRate, Pad, Wins, Rebirths, BestDistance, FurthestZone,
-- Owned, EquippedRope/Trail, Pass<key>, Tutorial.

local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ProximityPromptService = game:GetService("ProximityPromptService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TextChatService = game:GetService("TextChatService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local Knit = require(ReplicatedStorage.Packages.Knit)
local GameConfig = require(ReplicatedStorage.Shared.Config.GameConfig)
local UiIcons = require(ReplicatedStorage.Shared.Config.UiIcons)
local FlingMath = require(ReplicatedStorage.Shared.Core.FlingMath)
local Net = require(ReplicatedStorage.Shared.Net)

local cfg = GameConfig :: any
local player = Players.LocalPlayer
local short = FlingMath.short

local HUDController = Knit.CreateController({ Name = "HUDController" })

local REF_W, REF_H = 1920, 1080
local TAB_ACTIVE = Color3.fromHex("FFD43B")
local TAB_INACTIVE = Color3.fromHex("EAF6FF")
local CONFIRM_READY = Color3.fromHex("4CD137")
local CONFIRM_BLOCKED = Color3.fromHex("B7C3D0")
local TOAST_TIME = 2.5
local PAGES = { "ShopScreen", "RebirthScreen", "StoreScreen" }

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

--- Walk a contract path ("HUD/CanvasFrame/...") below `root`, which is the first segment.
local function at(root: Instance, path: string): any
	local node: Instance = root
	local first = true
	for seg in string.gmatch(path, "[^/]+") do
		if first then
			first = false
		else
			node = node:WaitForChild(seg, 10) :: Instance
			assert(node, `[HUDController] missing {path} at {seg}`)
		end
	end
	return node
end

--- Give every ImageLabel under `root` its image from its IconName attribute (icons) or its
--- PatternName attribute (the stud texture on Stud UI kit plates).
local function applyIcons(root: Instance)
	local list = root:GetDescendants()
	table.insert(list, root)
	for _, d in list do
		if d:IsA("ImageLabel") or d:IsA("ImageButton") then
			local name = d:GetAttribute("IconName") or d:GetAttribute("PatternName")
			if type(name) == "string" then
				local id = UiIcons[name]
				if id then
					(d :: ImageLabel).Image = id
				else
					warn(`[HUDController] no icon id for {name}`)
				end
			end
		end
	end
end

--- Letterbox the 1920x1080 canvas into the screen: Scale = min(w/1920, h/1080).
local function fitCanvas(gui: ScreenGui)
	local canvas = gui:FindFirstChild("CanvasFrame") :: Frame?
	local scale = canvas and canvas:FindFirstChild("Scale") :: UIScale?
	if canvas == nil or scale == nil then
		return
	end
	local function fit()
		local size = gui.AbsoluteSize
		if size.X <= 0 or size.Y <= 0 then
			return
		end
		canvas.Size = UDim2.fromOffset(REF_W, REF_H)
		scale.Scale = math.min(size.X / REF_W, size.Y / REF_H)
	end
	gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(fit)
	fit()
end

local function clearClones(container: Instance, template: Instance)
	for _, c in container:GetChildren() do
		if c ~= template and c:IsA("GuiObject") then
			c:Destroy()
		end
	end
end

-- The chat window opens top-left by default, which is exactly where the Fling Power panel, the
-- Wins/Rebirths pills and the menu live: measured 2026-12-17 in a two-client test, the open chat
-- covered the whole PowerPanel. The bottom-left is empty in this HUD on desktop (the column ends
-- at y 640 of 1080), and the mobile hold/jump controls sit bottom-right, so chat goes there.
local function moveChatOffHud()
	local window = TextChatService:FindFirstChildOfClass("ChatWindowConfiguration")
	if window then
		window.VerticalAlignment = Enum.VerticalAlignment.Bottom
		window.HorizontalAlignment = Enum.HorizontalAlignment.Left
	end
end

function HUDController:KnitStart()
	local Swing = Knit.GetController("SwingController")
	pcall(moveChatOffHud) -- cosmetic: never let a chat setting stop the HUD
	for _, name in { "Rebirth", "ShopBuy", "ShopEquip", "BuyPass", "BuyProduct", "TutorialFlag" } do
		task.spawn(function()
			remotes[name] = Net.client(name :: any)
		end)
	end

	local playerGui = player:WaitForChild("PlayerGui")
	local guis: { [string]: ScreenGui } = {}
	for _, name in { "HUD", "HoldHint", "ZoneToast", "ShopScreen", "RebirthScreen", "StoreScreen" } do
		local g = playerGui:WaitForChild(name, 20) :: ScreenGui
		assert(g, `[HUDController] PlayerGui.{name} never arrived`)
		g.ResetOnSpawn = false -- a fall respawns the character every run; keep the same screens
		-- Every text node roblox-ui emits is TextScaled (capped by its SizeCap), but the flag
		-- does not survive `rojo build` into the .rbxl: measured 2026-12-15, the built place
		-- loads TextScaled=false, TextSize=8, and every HUD value rendered 3 px tall. Re-assert
		-- it here, before any template is cloned, so cloned rows inherit it.
		for _, d in g:GetDescendants() do
			if d:IsA("TextLabel") or d:IsA("TextButton") then
				d.TextScaled = true
			end
		end
		guis[name] = g
		fitCanvas(g)
		applyIcons(g)
	end

	-- HUD ---------------------------------------------------------------------------
	local H = guis.HUD
	local fromLabel = at(H, "HUD/CanvasFrame/ZoneProgressBar/Face/FromLabel") :: TextLabel
	local toLabel = at(H, "HUD/CanvasFrame/ZoneProgressBar/Face/ToLabel") :: TextLabel
	local fill = at(H, "HUD/CanvasFrame/ZoneProgressBar/Face/Track/Fill") :: Frame
	local distanceLabel = at(H, "HUD/CanvasFrame/ZoneProgressBar/Face/DistanceLabel") :: TextLabel
	local powerLabel = at(H, "HUD/CanvasFrame/PowerPanel/Face/Content/PowerLabel") :: TextLabel
	local rateLabel = at(H, "HUD/CanvasFrame/PowerPanel/Face/Content/RateLabel") :: TextLabel
	local winsLabel = at(H, "HUD/CanvasFrame/WinsPill/Face/Content/WinsLabel") :: TextLabel
	local rebirthsLabel =
		at(H, "HUD/CanvasFrame/RebirthsPill/Face/Content/RebirthsLabel") :: TextLabel

	-- HoldHint ----------------------------------------------------------------------
	local HH = guis.HoldHint
	local holdPrompt = at(HH, "HoldHint/CanvasFrame/Hint/Prompts/HoldPrompt") :: TextLabel
	local releasePrompt = at(HH, "HoldHint/CanvasFrame/Hint/Prompts/ReleasePrompt") :: TextLabel
	local arrow = at(HH, "HoldHint/CanvasFrame/Hint/Prompts/Arrow") :: ImageLabel
	local hintLabel = at(HH, "HoldHint/CanvasFrame/Hint/HintLabel") :: TextLabel
	local holdPulse = holdPrompt:FindFirstChildWhichIsA("UIScale") or Instance.new("UIScale")
	holdPulse.Parent = holdPrompt
	local releaseBase = releasePrompt.TextColor3

	-- ZoneToast ---------------------------------------------------------------------
	local ZT = guis.ZoneToast
	local zoneTitle = at(ZT, "ZoneToast/CanvasFrame/Toast/Face/ZoneTitle") :: TextLabel
	local winsGained = at(ZT, "ZoneToast/CanvasFrame/Toast/Face/WinsGained") :: TextLabel
	local toastSerial = 0
	local function showToast(title: string, wins: string?)
		toastSerial += 1
		local mine = toastSerial
		zoneTitle.Text = title
		winsGained.Text = wins or ""
		winsGained.Visible = wins ~= nil
		ZT.Enabled = true
		task.delay(TOAST_TIME, function()
			if toastSerial == mine then
				ZT.Enabled = false
			end
		end)
	end
	task.spawn(function()
		local r = Net.client("Toast")
		if r then
			r.OnClientEvent:Connect(function(msg: string, kind: string?)
				-- zone toasts read "+<wins> Wins · Zone N" / "· the Far Side"
				local wins, place = string.match(msg, "^(%+.- Wins) · (.+)$")
				if kind == "zone" and wins and place then
					local title = if place == "the Far Side"
						then "THE FAR SIDE!"
						else `{string.upper(place)} REACHED!`
					showToast(title, wins)
				else
					showToast(msg, nil)
				end
			end)
		end
	end)

	-- Pages: one open at a time -------------------------------------------------------
	local fillers: { [string]: () -> () } = {}
	local openName: string? = nil
	local function setOpen(name: string?)
		openName = name
		for _, page in PAGES do
			guis[page].Enabled = page == name
		end
		if name and fillers[name] then
			fillers[name]()
		end
	end
	local function toggle(name: string)
		setOpen(if openName == name then nil else name)
		if name == "ShopScreen" and openName == name then
			fire("TutorialFlag", "shop")
		end
	end
	for _, b in at(H, "HUD/CanvasFrame/Menu"):GetChildren() do
		local page = b:GetAttribute("OpensPage")
		if b:IsA("GuiButton") and type(page) == "string" then
			b.Activated:Connect(function()
				toggle(page)
			end)
		end
	end
	for _, page in PAGES do
		local close = at(guis[page], `{page}/CanvasFrame/Window/Face/CloseButton`) :: GuiButton
		close.Activated:Connect(function()
			setOpen(nil)
		end)
	end
	UserInputService.InputBegan:Connect(function(input, processed)
		if not processed and input.KeyCode == Enum.KeyCode.Escape and openName then
			setOpen(nil)
		end
	end)

	-- Shop ------------------------------------------------------------------------------
	local S = guis.ShopScreen
	local tabRopes =
		at(S, "ShopScreen/CanvasFrame/Window/Face/Tabs/TabRopesCell/TabRopes") :: TextButton
	local tabTrails =
		at(S, "ShopScreen/CanvasFrame/Window/Face/Tabs/TabTrailsCell/TabTrails") :: TextButton
	local balanceLabel =
		at(S, "ShopScreen/CanvasFrame/Window/Face/Balance/Face/BalanceLabel") :: TextLabel
	local itemGrid = at(S, "ShopScreen/CanvasFrame/Window/Face/ItemGrid") :: Frame
	local itemTemplate = at(S, "ShopScreen/CanvasFrame/Window/Face/ItemGrid/ItemTemplate") :: Frame
	itemTemplate.Visible = false
	local shopKind = "rope"
	fillers.ShopScreen = function()
		tabRopes.BackgroundColor3 = if shopKind == "rope" then TAB_ACTIVE else TAB_INACTIVE
		tabTrails.BackgroundColor3 = if shopKind == "trail" then TAB_ACTIVE else TAB_INACTIVE
		local wins = attr("Wins", 0)
		balanceLabel.Text = short(wins)
		clearClones(itemGrid, itemTemplate)
		local owned = decode("Owned")
		local items = if shopKind == "rope" then cfg.Ropes else cfg.Trails
		local ownedSet = owned[if shopKind == "rope" then "ropes" else "trails"] or {}
		local equippedId = attr(if shopKind == "rope" then "EquippedRope" else "EquippedTrail", "")
		for i, item in items do
			local row = itemTemplate:Clone()
			row.Name = `Item_{item.id}`
			row.LayoutOrder = i
			local icon = at(row, "ItemTemplate/Face/Well/Icon") :: ImageLabel
			icon:SetAttribute(
				"IconName",
				if shopKind == "rope" then `icon_RopeIcon_{item.id}` else `icon_TrailIcon_{item.id}`
			)
			applyIcons(icon);
			(at(row, "ItemTemplate/Face/NameLabel") :: TextLabel).Text = item.name
			local has = ownedSet[item.id] == true or item.price == 0
			local equipped = equippedId == item.id or (equippedId == "" and item.price == 0)
			local equip = at(row, "ItemTemplate/Face/EquipButton") :: TextButton
			local tag = at(row, "ItemTemplate/Face/EquippedTag") :: Frame
			local buy = at(row, "ItemTemplate/Face/BuyButton") :: TextButton;
			(at(row, "ItemTemplate/Face/BuyButton/Face/PriceLabel") :: TextLabel).Text =
				short(item.price)
			tag.Visible = equipped
			equip.Visible = has and not equipped
			buy.Visible = not has
			buy.AutoButtonColor = wins >= item.price
			local kind, id = shopKind, item.id
			equip.Activated:Connect(function()
				fire("ShopEquip", kind, id)
			end)
			buy.Activated:Connect(function()
				if attr("Wins", 0) >= item.price then
					fire("ShopBuy", kind, id)
				end
			end)
			row.Visible = true
			row.Parent = itemGrid
		end
	end
	tabRopes.Activated:Connect(function()
		shopKind = "rope"
		fillers.ShopScreen()
	end)
	tabTrails.Activated:Connect(function()
		shopKind = "trail"
		fillers.ShopScreen()
	end)

	-- Rebirth ---------------------------------------------------------------------------
	local R = guis.RebirthScreen
	local currentMult = at(
		R,
		"RebirthScreen/CanvasFrame/Window/Face/Compare/CurrentCard/Face/CurrentMultiplier"
	) :: TextLabel
	local nextMult = at(
		R,
		"RebirthScreen/CanvasFrame/Window/Face/Compare/NextCard/Face/NextMultiplier"
	) :: TextLabel
	local nextPad = at(R, "RebirthScreen/CanvasFrame/Window/Face/NextPadUnlock") :: TextLabel
	local costLabel =
		at(R, "RebirthScreen/CanvasFrame/Window/Face/CostPill/Face/CostLabel") :: TextLabel
	local confirm =
		at(R, "RebirthScreen/CanvasFrame/Window/Face/ConfirmButtonCell/ConfirmButton") :: TextButton
	local confirmLabel = confirm:FindFirstChild("Label") :: TextLabel?
	fillers.RebirthScreen = function()
		local r = attr("Rebirths", 0)
		local cost = FlingMath.rebirthCost(cfg, r)
		currentMult.Text = `x{short((1 + cfg.RebirthPowerGainBonus) ^ r)}`
		nextMult.Text = `x{short((1 + cfg.RebirthPowerGainBonus) ^ (r + 1))}`
		local pad = ""
		for i, need in cfg.TrainingPadRebirthsRequired do
			if need == r + 1 then
				pad = `Unlocks the x{cfg.TrainingPadMultipliers[i]} training pad!`
			end
		end
		nextPad.Text = pad
		nextPad.Visible = pad ~= ""
		costLabel.Text = short(cost)
		local can = attr("Wins", 0) >= cost
		confirm.BackgroundColor3 = if can then CONFIRM_READY else CONFIRM_BLOCKED
		confirm.AutoButtonColor = can
		if confirmLabel then
			confirmLabel.Text = if can then "REBIRTH!" else "NEED WINS"
		end
	end
	confirm.Activated:Connect(function()
		if attr("Wins", 0) >= FlingMath.rebirthCost(cfg, attr("Rebirths", 0)) then
			fire("Rebirth")
		end
	end)

	-- Store -----------------------------------------------------------------------------
	local ST = guis.StoreScreen
	local passList = at(ST, "StoreScreen/CanvasFrame/Window/Face/PassList") :: Frame
	local passTemplate =
		at(ST, "StoreScreen/CanvasFrame/Window/Face/PassList/PassTemplate") :: Frame
	local productList = at(ST, "StoreScreen/CanvasFrame/Window/Face/ProductList") :: Frame
	local productTemplate =
		at(ST, "StoreScreen/CanvasFrame/Window/Face/ProductList/ProductTemplate") :: Frame
	passTemplate.Visible = false
	productTemplate.Visible = false
	fillers.StoreScreen = function()
		clearClones(passList, passTemplate)
		for i, pass in cfg.Passes do
			local row = passTemplate:Clone()
			row.Name = `Pass_{pass.key}`
			row.LayoutOrder = i
			local icon = at(row, "PassTemplate/Face/Icon") :: ImageLabel
			icon:SetAttribute("IconName", `icon_Pass_{pass.key}`)
			applyIcons(row);
			(at(row, "PassTemplate/Face/NameLabel") :: TextLabel).Text = pass.name;
			(at(row, "PassTemplate/Face/BuyButton/Face/PriceLabel") :: TextLabel).Text =
				tostring(pass.robux)
			local owned = attr(`Pass{pass.key}`, false) == true;
			(at(row, "PassTemplate/Face/OwnedTag") :: Frame).Visible = owned
			local buy = at(row, "PassTemplate/Face/BuyButton") :: TextButton
			buy.Visible = not owned
			local key = pass.key
			buy.Activated:Connect(function()
				fire("BuyPass", key)
			end)
			row.Visible = true
			row.Parent = passList
		end
		clearClones(productList, productTemplate)
		for i, product in cfg.Products do
			local row = productTemplate:Clone()
			row.Name = `Product_{product.key}`
			row.LayoutOrder = i
			local icon = at(row, "ProductTemplate/Face/Icon") :: ImageLabel
			icon:SetAttribute("IconName", `icon_Product_{product.key}`)
			applyIcons(row);
			(at(row, "ProductTemplate/Face/NameLabel") :: TextLabel).Text = product.name;
			(at(row, "ProductTemplate/Face/BuyButton/Face/PriceLabel") :: TextLabel).Text =
				tostring(product.robux)
			local key = product.key;
			(at(row, "ProductTemplate/Face/BuyButton") :: TextButton).Activated:Connect(function()
				fire("BuyProduct", key)
			end)
			row.Visible = true
			row.Parent = productList
		end
	end

	-- Rebuild the open page when what it shows changes.
	for _, a in { "Wins", "Owned", "EquippedRope", "EquippedTrail", "Rebirths" } do
		player:GetAttributeChangedSignal(a):Connect(function()
			if openName and fillers[openName] then
				fillers[openName]()
			end
		end)
	end
	player.AttributeChanged:Connect(function(a)
		if openName == "StoreScreen" and string.sub(a, 1, 4) == "Pass" then
			fillers.StoreScreen()
		end
	end)

	-- Stations: ProximityPrompt, and walk-up (measured 2026-12-14: an injected E never
	-- raised the prompt in a Studio playtest; a walk-up trigger is the genre's usual pad).
	local STATIONS = { ShopStall = "ShopScreen", RebirthAltar = "RebirthScreen" }
	ProximityPromptService.PromptTriggered:Connect(function(prompt)
		local station = prompt.Parent
		local page = station and STATIONS[station.Name]
		if page and openName ~= page then
			setOpen(page)
		end
	end)
	local STATION_RADIUS = 7 -- studs from the station's centre
	local insideStation: { [string]: boolean } = {}
	local function checkStations(rootPos: Vector3)
		local lobby = workspace:FindFirstChild("Lobby")
		if lobby == nil then
			return
		end
		for stationName, page in STATIONS do
			local station = lobby:FindFirstChild(stationName) :: BasePart?
			if station then
				local d = Vector3.new(
					station.Position.X - rootPos.X,
					0,
					station.Position.Z - rootPos.Z
				).Magnitude
				local inside = d < STATION_RADIUS
				-- walking up opens the page; walking away closes it, so it never follows
				-- the player onto the course
				if inside and not insideStation[stationName] and openName ~= page then
					setOpen(page)
				elseif not inside and insideStation[stationName] and openName == page then
					setOpen(nil)
				end
				insideStation[stationName] = inside
			end
		end
	end

	-- Live values -------------------------------------------------------------------------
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
	local pulseTween = TweenService:Create(
		holdPulse,
		TweenInfo.new(0.45, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true),
		{
			Scale = 1.15,
		}
	)

	task.spawn(function()
		while H.Parent do
			local p = attr("Power", 0)
			powerLabel.Text = short(p)
			rateLabel.Text = `+{short(attr("PowerRate", 0))}/s  x{string.format(
				"%.2f",
				FlingMath.multiplier(cfg, p)
			)}`
			winsLabel.Text = short(attr("Wins", 0))
			rebirthsLabel.Text = tostring(attr("Rebirths", 0))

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
			fromLabel.Text = if z > cfg.ZoneCount
				then "Far Side"
				elseif z == 0 then "Lobby"
				else `Zone {z}`
			toLabel.Text = if nextZone > cfg.ZoneCount then "Far Side" else `Zone {nextZone}`
			fill.Size = UDim2.new(frac, if frac > 0 then -16 else 0, 1, -16)
			fill.Visible = frac > 0
			distanceLabel.Text = `{short(math.max(0, x - cfg.LaunchEdgeX))} studs   best {short(
				attr("BestDistance", 0)
			)}`

			-- Hold / release hint and tutorial beats (each stops once its flag is saved).
			local tut = decode("Tutorial")
			local pad = attr("Pad", 0)
			local s = Swing:GetState()
			local msg = ""
			local showHold, showRelease = false, false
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
				showRelease = theta >= math.rad(30)
				showHold = not showRelease
				if not tut.released then
					msg = if showRelease then "RELEASE to fling!" else "keep holding..."
				end
			elseif (s == "ground" or s == "fly") and root then
				local idx = Swing:TargetRing(root.Position.X, root.Position.Y)
				if idx ~= 0 then
					showHold = true
					if not tut.hooked then
						msg = `{holdWord()} to grab the ring`
					end
				end
			end
			if attr("FurthestZone", 0) >= 1 and not tut.gate then
				fire("TutorialFlag", "gate")
			end
			hintLabel.Text = msg
			hintLabel.Visible = msg ~= ""
			holdPrompt.Visible = showHold or showRelease
			releasePrompt.Visible = showHold or showRelease
			arrow.Visible = showHold or showRelease
			releasePrompt.TextColor3 = if showRelease then TAB_ACTIVE else releaseBase
			if showHold then
				pulseTween:Play()
			else
				pulseTween:Cancel()
				holdPulse.Scale = 1
			end
			HH.Enabled = msg ~= "" or showHold or showRelease
			task.wait(0.1)
		end
	end)
end

return HUDController
