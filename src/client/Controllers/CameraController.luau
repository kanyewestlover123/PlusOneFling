--!strict
-- CameraController - the side-view course camera. In the lobby the default
-- Roblox camera is used; once the character is on the course the camera is
-- Scriptable, sits on the +Z side of the plane looking at -Z (so +X is
-- screen-right), leads in the direction of travel and pulls back with speed so
-- a long fling stays readable.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Knit = require(ReplicatedStorage.Packages.Knit)

local player = Players.LocalPlayer

local CameraController = Knit.CreateController({ Name = "CameraController" })

local BASE_DISTANCE = 60
local SPEED_PULLBACK = 0.22
local MAX_DISTANCE = 300
local LEAD = 0.35
local MAX_LEAD = 120
local SMOOTH = 6

function CameraController:KnitStart()
	local Swing = Knit.GetController("SwingController")
	local cam = Workspace.CurrentCamera
	local focus: Vector3? = nil
	local dist = BASE_DISTANCE

	RunService:BindToRenderStep(
		"FlingCamera",
		Enum.RenderPriority.Camera.Value + 1,
		function(dt: number)
			local char = player.Character
			local root = char and char:FindFirstChild("HumanoidRootPart") :: BasePart?
			local s = Swing:GetState()
			if root == nil or s == "lobby" then
				if cam.CameraType ~= Enum.CameraType.Custom then
					cam.CameraType = Enum.CameraType.Custom
				end
				focus = nil
				return
			end
			cam.CameraType = Enum.CameraType.Scriptable
			local vx, vy = Swing:GetVelocity()
			local speed = math.sqrt(vx * vx + vy * vy)
			local lead = Vector3.new(
				math.clamp(vx * LEAD, -MAX_LEAD, MAX_LEAD),
				math.clamp(vy * LEAD * 0.5, -40, 40) + 6,
				0
			)
			local target = (root :: BasePart).Position + lead
			local wantDist = math.min(BASE_DISTANCE + speed * SPEED_PULLBACK, MAX_DISTANCE)
			local a = 1 - math.exp(-SMOOTH * dt)
			focus = if focus then (focus :: Vector3):Lerp(target, a) else target
			dist += (wantDist - dist) * a
			local f = focus :: Vector3
			cam.CFrame = CFrame.lookAt(Vector3.new(f.X, f.Y + 6, dist), Vector3.new(f.X, f.Y, 0))
		end
	)
end

return CameraController
