--!strict
-- SwingController - the one button and everything it does on the local
-- character.
--
-- States
--   lobby  normal Roblox walking, 3D; nothing happens on HOLD
--   ground standing on a course platform: walking locked to the side plane,
--          HOLD grabs the nearest ring ahead in range
--   swing  hooked: an assisted pendulum (FlingMath.swingStep) drives the root
--          part; RELEASE launches at FlingMath.releaseVelocity (x Fling Power)
--   fly    ballistic, integrated here with cfg.Gravity; HOLD re-hooks any ring
--          in range; landing on a platform returns to ground; below the kill
--          plane the server is told and answers with Respawn
--
-- Why the client integrates swing and flight itself instead of leaving it to
-- physics: the gaps are sized from FlingMath's ideal range, so the motion the
-- player gets must be FlingMath's motion. The server checks the consequences
-- (CourseService), not the motion.
--
-- Input: Input Action System (InputContext/InputAction/InputBinding) - mouse
-- button, Space, gamepad A, and a full-screen touch button shown only when the
-- preferred input is touch. Falls back to UserInputService only if the IAS
-- classes cannot be created (logged).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local Knit = require(ReplicatedStorage.Packages.Knit)
local Signal = require(ReplicatedStorage.Packages.Signal)
local GameConfig = require(ReplicatedStorage.Shared.Config.GameConfig)
local FlingMath = require(ReplicatedStorage.Shared.Core.FlingMath)
local Net = require(ReplicatedStorage.Shared.Net)

local cfg = GameConfig :: any
local player = Players.LocalPlayer

local SwingController = Knit.CreateController({
	Name = "SwingController",
	StateChanged = Signal.new(),
})

export type State = "lobby" | "ground" | "swing" | "fly" | "respawning"

local FEET = 3 -- root part centre above the feet
local REHOOK_COOLDOWN = 0.25

local state: State = "lobby"
local held = false
local root: BasePart? = nil
local humanoid: Humanoid? = nil
local rings: { { x: number, y: number, index: number } } = {}

-- swing
local ringIdx = 0
local ringX, ringY = 0, 0
local ropeLen, theta, swingSpeed = 0, 0, 0
-- flight
local vx, vy = 0, 0
local lastReleaseIdx, lastReleaseAt = 0, -math.huge

local remotes: { [string]: RemoteEvent? } = {}

local function fire(name: string, ...: any)
	local r = remotes[name]
	if r then
		r:FireServer(...)
	end
end

local function setState(s: State)
	if s == state then
		return
	end
	state = s
	if humanoid then
		humanoid.PlatformStand = (s == "swing" or s == "fly")
	end
	SwingController.StateChanged:Fire(s)
end

function SwingController:GetState(): State
	return state
end

function SwingController:GetSwing(): (number, number, number)
	return ringIdx, theta, swingSpeed
end

function SwingController:GetVelocity(): (number, number)
	if state == "swing" then
		return swingSpeed * math.cos(theta), swingSpeed * math.sin(theta)
	end
	if state == "fly" then
		return vx, vy -- the root's own velocity is held at zero in flight (see HOLD_STILL)
	end
	if root then
		local v = (root :: BasePart).AssemblyLinearVelocity
		return v.X, v.Y
	end
	return 0, 0
end

function SwingController:IsHeld(): boolean
	return held
end

--- Nearest ring at or ahead of (x, y) within hook range, excluding one index.
function SwingController:TargetRing(
	x: number,
	y: number,
	exclude: number?
): (number, number, number)
	local best, bestD = 0, math.huge
	local bx, by = 0, 0
	for _, r in rings do
		if r.index ~= exclude and FlingMath.canHook(cfg, x, y, r.x, r.y) then
			local dx, dy = r.x - x, r.y - y
			local d = math.sqrt(dx * dx + dy * dy)
			if d < bestD then
				best, bestD, bx, by = r.index, d, r.x, r.y
			end
		end
	end
	return best, bx, by
end

local function power(): number
	return (player:GetAttribute("Power") or 0) :: number
end

-- HOLD_STILL. While swinging or flying this controller IS the integrator: step() runs on
-- PreSimulation and writes the root's CFrame to the next position itself. Writing the
-- velocity as well made the physics step that follows move the body a SECOND time, so a
-- fling travelled at twice the designed speed with half the designed gravity per stud -
-- double the range FlingMath (and every gating spec) promises. Measured 2026-12-16 in a
-- Studio playtest: 1112 studs/s of real horizontal travel against vx = 556. The internal
-- vx, vy stay the truth; GetVelocity() returns them.
local HOLD_STILL = Vector3.zero

local function place(x: number, y: number, up: Vector3?)
	local r = root :: BasePart
	local p = Vector3.new(x, y, cfg.SidePlaneZ)
	if up then
		-- Swinging: the body hangs along the rope (its up axis points at the ring), still facing
		-- the direction of travel, so the Hang clip's overhead arms line up with the rope.
		local fwd = Vector3.new(up.Y, -up.X, 0)
		r.CFrame = CFrame.lookAt(p, p + fwd, up)
	else
		r.CFrame = CFrame.lookAt(p, p + Vector3.new(1, 0, 0))
	end
end

local function startSwing(index: number, rx: number, ry: number)
	local r = root :: BasePart
	local pos = r.Position
	local v = r.AssemblyLinearVelocity
	local inVx, inVy = v.X, v.Y
	if state == "fly" then
		inVx, inVy = vx, vy
	end
	ropeLen, theta, swingSpeed = FlingMath.hook(cfg, pos.X, pos.Y, inVx, inVy, rx, ry)
	ringIdx, ringX, ringY = index, rx, ry
	setState("swing")
	fire("Hook", index)
	if player:GetAttribute("TutorialHooked") ~= true then
		player:SetAttribute("TutorialHooked", true)
		fire("TutorialFlag", "hooked")
	end
end

local function release()
	vx, vy = FlingMath.releaseVelocity(cfg, theta, swingSpeed, power())
	lastReleaseIdx, lastReleaseAt = ringIdx, os.clock()
	ringIdx = 0
	setState("fly")
	fire("Release")
	if player:GetAttribute("TutorialReleased") ~= true then
		player:SetAttribute("TutorialReleased", true)
		fire("TutorialFlag", "released")
	end
end

local function land(y: number)
	local r = root :: BasePart
	place(r.Position.X, y + FEET)
	r.AssemblyLinearVelocity = Vector3.new(vx * 0.2, 0, 0)
	vx, vy = 0, 0
	setState("ground")
	if humanoid then
		(humanoid :: Humanoid):ChangeState(Enum.HumanoidStateType.Landed)
	end
end

local function fell()
	setState("respawning")
	fire("Fell")
	if player:GetAttribute("TutorialFell") ~= true then
		player:SetAttribute("TutorialFell", true)
		fire("TutorialFlag", "fell")
	end
	-- If the server never answers, CourseService's own kill-plane check
	-- respawns us after 3 s; drop back to lobby state so input is not stuck.
	task.delay(4, function()
		if state == "respawning" then
			setState("lobby")
		end
	end)
end

local rayParams = RaycastParams.new()
rayParams.FilterType = Enum.RaycastFilterType.Include

local function solids(): { Instance }
	local list = {}
	local course = Workspace:FindFirstChild("Course")
	if course and course:FindFirstChild("Solid") then
		table.insert(list, (course :: any).Solid)
	end
	local lobby = Workspace:FindFirstChild("Lobby")
	if lobby then
		table.insert(list, lobby)
	end
	local world = Workspace:FindFirstChild("World")
	if world and world:FindFirstChild("Solid") then
		table.insert(list, (world :: any).Solid) -- the map's decks (LobbyIsland, PlatformN, FarSide)
	end
	return list
end

local function step(dt: number)
	local r = root
	if r == nil or r.Parent == nil then
		return
	end
	dt = math.min(dt, 1 / 20)
	local pos = r.Position

	if state == "lobby" then
		if pos.X > cfg.LaunchEdgeX - 2 then
			setState("ground")
		elseif pos.Y < cfg.KillPlaneY then
			fell() -- walked off the side of the lobby island
		end
		return
	elseif state == "respawning" then
		return
	elseif state == "ground" then
		-- Lock to the side plane without a pop: slide Z home.
		local dz = cfg.SidePlaneZ - pos.Z
		if math.abs(dz) > 0.05 then
			local move = math.sign(dz) * math.min(math.abs(dz), 60 * dt)
			r.CFrame += Vector3.new(0, 0, move)
			local v = r.AssemblyLinearVelocity
			r.AssemblyLinearVelocity = Vector3.new(v.X, v.Y, 0)
		end
		if pos.X < cfg.LaunchEdgeX - 4 then
			setState("lobby")
			return
		end
		if pos.Y < cfg.KillPlaneY then
			fell()
			return
		end
		-- Walked off a platform edge: hand over to the flight integrator.
		if
			humanoid
			and (humanoid :: Humanoid).FloorMaterial == Enum.Material.Air
			and r.AssemblyLinearVelocity.Y < -20
		then
			local v = r.AssemblyLinearVelocity
			vx, vy = v.X, v.Y
			setState("fly")
			return
		end
		if held then
			local idx, rx, ry = SwingController:TargetRing(pos.X, pos.Y)
			if idx ~= 0 then
				startSwing(idx, rx, ry)
			end
		end
		return
	elseif state == "swing" then
		if not held then
			release()
			return
		end
		theta, swingSpeed = FlingMath.swingStep(cfg, theta, swingSpeed, ropeLen, dt)
		local ox, oy = FlingMath.swingOffset(theta, ropeLen)
		local len = math.max(math.sqrt(ox * ox + oy * oy), 1e-3)
		place(ringX + ox, ringY + oy, Vector3.new(-ox / len, -oy / len, 0))
		r.AssemblyLinearVelocity = HOLD_STILL
		if player:GetAttribute("PassAutoSwing") == true and theta >= math.rad(45) then
			release()
		end
		return
	elseif state == "fly" then
		vy -= cfg.Gravity * dt
		local nx, ny = pos.X + vx * dt, pos.Y + vy * dt
		if vy < 0 then
			rayParams.FilterDescendantsInstances = solids()
			local from = Vector3.new(pos.X, pos.Y - FEET + 0.5, cfg.SidePlaneZ)
			local hit =
				Workspace:Raycast(from, Vector3.new(nx - pos.X, ny - pos.Y - 0.5, 0), rayParams)
			if hit and hit.Normal.Y > 0.5 then
				land(hit.Position.Y)
				return
			elseif hit then
				vx = 0 -- hit a wall face: lose the forward speed, keep falling
				nx = pos.X
			end
		end
		place(nx, ny)
		r.AssemblyLinearVelocity = HOLD_STILL
		if ny < cfg.KillPlaneY then
			fell()
			return
		end
		if held then
			local exclude = if os.clock() - lastReleaseAt < REHOOK_COOLDOWN
				then lastReleaseIdx
				else nil
			local idx, rx, ry = SwingController:TargetRing(nx, ny, exclude)
			if idx ~= 0 then
				startSwing(idx, rx, ry)
			end
		end
	end
end

local function bindInput()
	local ok, err = pcall(function()
		local context = Instance.new("InputContext")
		context.Name = "FlingContext"
		local action = Instance.new("InputAction")
		action.Name = "Swing"
		action.Type = Enum.InputActionType.Bool
		for _, key in
			{
				Enum.KeyCode.MouseLeftButton,
				Enum.KeyCode.Space,
				Enum.KeyCode.ButtonA,
				Enum.KeyCode.ButtonR2,
			}
		do
			local b = Instance.new("InputBinding")
			b.Name = key.Name
			b.KeyCode = key
			b.Parent = action
		end
		-- Touch: a full-screen button, visible only to touch players on the course.
		local gui = Instance.new("ScreenGui")
		gui.Name = "SwingTouch"
		gui.ResetOnSpawn = false
		gui.DisplayOrder = -10
		local button = Instance.new("TextButton")
		button.Name = "Hold"
		button.Size = UDim2.fromScale(1, 1)
		button.BackgroundTransparency = 1
		button.Text = ""
		button.Visible = false
		button.Parent = gui
		gui.Parent = player:WaitForChild("PlayerGui")
		local touch = Instance.new("InputBinding")
		touch.Name = "Touch"
		touch.UIButton = button
		touch.Parent = action
		action.Parent = context
		context.Parent = player:WaitForChild("PlayerScripts")
		action.Pressed:Connect(function()
			held = true
		end)
		action.Released:Connect(function()
			held = false
		end)
		local function refresh()
			button.Visible = state ~= "lobby"
				and UserInputService.PreferredInput == Enum.PreferredInput.Touch
		end
		UserInputService:GetPropertyChangedSignal("PreferredInput"):Connect(refresh)
		SwingController.StateChanged:Connect(refresh)
	end)
	if not ok then
		warn(
			`[SwingController] Input Action System unavailable ({err}); falling back to UserInputService`
		)
		local keys = { [Enum.KeyCode.Space] = true, [Enum.KeyCode.ButtonA] = true }
		UserInputService.InputBegan:Connect(function(input, processed)
			if processed then
				return
			end
			if
				input.UserInputType == Enum.UserInputType.MouseButton1
				or input.UserInputType == Enum.UserInputType.Touch
				or keys[input.KeyCode]
			then
				held = true
			end
		end)
		UserInputService.InputEnded:Connect(function(input)
			if
				input.UserInputType == Enum.UserInputType.MouseButton1
				or input.UserInputType == Enum.UserInputType.Touch
				or keys[input.KeyCode]
			then
				held = false
			end
		end)
	end
end

function SwingController:KnitStart()
	local layout = FlingMath.layout(cfg, cfg.CourseZonesBuilt)
	local i = 0
	for _, zone in layout.zones do
		for _, r in zone.rings do
			i += 1
			table.insert(rings, { x = r.x, y = r.y, index = i })
		end
	end
	for _, name in { "Hook", "Release", "Fell", "TutorialFlag" } do
		task.spawn(function()
			remotes[name] = Net.client(name :: any)
		end)
	end
	task.spawn(function()
		local respawn = Net.client("Respawn")
		if respawn then
			respawn.OnClientEvent:Connect(function(x: number, y: number, z: number)
				local r = root
				if r then
					r.CFrame = CFrame.new(x, y, z)
					r.AssemblyLinearVelocity = Vector3.zero
				end
				vx, vy = 0, 0
				ringIdx = 0
				setState(if x > cfg.LaunchEdgeX - 2 then "ground" else "lobby")
				if humanoid then
					(humanoid :: Humanoid).PlatformStand = false
				end
			end)
		end
	end)

	local function onCharacter(char: Model)
		root = char:WaitForChild("HumanoidRootPart", 10) :: BasePart?
		humanoid = char:WaitForChild("Humanoid", 10) :: Humanoid?
		state = "lobby"
		ringIdx = 0
		SwingController.StateChanged:Fire(state)
	end
	player.CharacterAdded:Connect(onCharacter)
	if player.Character then
		task.spawn(onCharacter, player.Character)
	end

	bindInput()
	RunService.PreSimulation:Connect(step)
end

return SwingController
