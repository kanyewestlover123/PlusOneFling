-- r15_pose_strip.luau - edit-mode POSE STRIP for r15_clip.py clips: N grey R15 dummies in a row,
-- each frozen at (clip, t), with a numbered bar of i+1 studs at its feet. One screenshot shows them all.
-- Usage (project served with `python -m http.server 8765`):
--   local strip = loadstring(HttpService:GetAsync(BASE.."/<skill>/r15_pose_strip.luau"))()
--   strip(BASE, "src/shared/Anim", { {"Hang",0.5}, {"FlingTumble",0.15}, ... }, Vector3.new(0,300,0))
-- Returns camera position + look-at for screen_capture, and the cell order (camera looks down -Z,
-- so cell 1 is on the LEFT of the shot). WHY (2026-12-15): numbers proved the clips, a picture
-- proves they read as the move; one strip is the cheapest picture.
return function(base: string, animDir: string, cells: { { any } }, origin: Vector3)
	local Http = game:GetService("HttpService")
	local function mod(path)
		return loadstring(Http:GetAsync(base .. "/" .. path))()
	end
	local AnimBuild = mod(animDir .. "/AnimBuild.luau")
	local Clips = mod(animDir .. "/Clips.luau")
	local folder = workspace:FindFirstChild("PoseStrip")
	if folder then folder:Destroy() end
	folder = Instance.new("Folder")
	folder.Name = "PoseStrip"
	folder.Parent = workspace
	local desc = Instance.new("HumanoidDescription")
	for _, k in { "HeadColor", "LeftArmColor", "RightArmColor", "LeftLegColor", "RightLegColor", "TorsoColor" } do
		(desc :: any)[k] = Color3.fromRGB(170, 170, 175)
	end
	desc.TorsoColor = Color3.fromRGB(90, 140, 220) -- front/back readable
	local ids = {}
	local spacing = 6
	for i, cell in cells do
		local name, t = cell[1], cell[2]
		local m = game:GetService("Players"):CreateHumanoidModelFromDescription(desc, Enum.HumanoidRigType.R15)
		m.Name = ("%d_%s_%.2f"):format(i, name, t)
		local spot = origin + Vector3.new((i - 1) * spacing, 0, 0)
		-- face +X (the game's travel direction) so a side camera looking down -Z sees the profile
		m:PivotTo(CFrame.lookAt(spot, spot + Vector3.new(1, 0, 0)))
		m.Parent = folder
		for _, p in m:GetDescendants() do
			if p:IsA("BasePart") then p.Anchored = (p.Name == "HumanoidRootPart") end
		end
		local animator = m.Humanoid:FindFirstChildOfClass("Animator") or Instance.new("Animator", m.Humanoid)
		if not ids[name] then
			local a = Instance.new("Animation")
			a.AnimationId = AnimBuild.register(AnimBuild.sequence(Clips.clips[name], Clips.TREE))
			ids[name] = a
		end
		local tr = animator:LoadAnimation(ids[name])
		local t0 = os.clock()
		while tr.Length == 0 and os.clock() - t0 < 5 do task.wait() end
		tr:Play(0, 1, 0)
		tr.TimePosition = t
		animator:StepAnimations(0.1)
		tr.TimePosition = t
		animator:StepAnimations(0)
		local bar = Instance.new("Part")
		bar.Anchored, bar.CanCollide = true, false
		bar.Size = Vector3.new(i + 1, 0.3, 0.3)
		bar.Color = Color3.fromRGB(255, 60, 60)
		bar.Position = spot + Vector3.new(0, -3.6, 1.5)
		bar.Parent = folder
	end
	local mid = origin + Vector3.new((#cells - 1) * spacing / 2, 0, 0)
	local cam = mid + Vector3.new(0, 1, (#cells * spacing) * 0.95 + 8)
	return ("camera %.1f,%.1f,%.1f look %.1f,%.1f,%.1f cells(left->right) %d"):format(
		cam.X, cam.Y, cam.Z, mid.X, mid.Y, mid.Z, #cells)
end
