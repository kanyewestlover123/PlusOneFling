--!strict
-- AnimBuild - clip DATA (from roblox-animation/scripts/r15_clip.py) -> KeyframeSequence -> AnimationId.
--
-- Copied from the roblox-animation skill (scripts/luau/r15_anim_build.luau); r15_clip.py inlines
-- this same file into its edit-mode verifier, so what is verified is what the game builds.
--
-- Why build at runtime instead of shipping KeyframeSequence instances: the clip data lives in the
-- Rojo tree as a plain ModuleScript, so a rebuild of the place cannot lose or desync it, and
-- KeyframeSequenceProvider:RegisterKeyframeSequence gives a usable id with no upload. Those ids are
-- SESSION-LOCAL: they play on the client that registered them. A published game needs uploaded
-- Animation asset ids - pass them in `uploaded` and they win.
--
-- A Pose for a part that is never keyed is not created; an ancestor of a keyed part is a
-- Weight-0 container, so an upper-body clip does not pin the legs.

local KeyframeSequenceProvider = game:GetService("KeyframeSequenceProvider")

local AnimBuild = {}

local function poseCFrame(c: { number }): CFrame
	return CFrame.new(c[1], c[2], c[3], c[4], c[5], c[6], c[7], c[8], c[9], c[10], c[11], c[12])
end

function AnimBuild.sequence(clip: any, tree: { { string } }): KeyframeSequence
	local parentOf: { [string]: string } = {}
	for _, pair in tree do
		parentOf[pair[1]] = pair[2]
	end
	local seq = Instance.new("KeyframeSequence")
	seq.Name = clip.name
	seq.Priority = (Enum.AnimationPriority :: any)[clip.priority]
	seq.Loop = clip.loop
	for _, k in clip.keys do
		local kf = Instance.new("Keyframe")
		kf.Name = "KF" .. tostring(k.t)
		kf.Time = k.t
		local root = Instance.new("Pose")
		root.Name = "HumanoidRootPart"
		root.Weight = 0
		local poses: { [string]: Pose } = { HumanoidRootPart = root }
		local keep: { [string]: boolean } = {}
		for part in k.poses do
			local j: string? = part
			while j and j ~= "HumanoidRootPart" do
				keep[j] = true
				j = parentOf[j]
			end
		end
		for _, pair in tree do -- TREE is parent-before-child
			local part = pair[1]
			if keep[part] then
				local p = Instance.new("Pose")
				p.Name = part
				local c = k.poses[part]
				if c then
					p.CFrame = poseCFrame(c)
					p.Weight = 1
				else
					p.Weight = 0
				end
				p.EasingStyle = (Enum.PoseEasingStyle :: any)[k.s]
				p.EasingDirection = (Enum.PoseEasingDirection :: any)[k.d]
				p.Parent = poses[pair[2]]
				poses[part] = p
			end
		end
		root.Parent = kf
		if k.m then
			for _, name in k.m do
				local mk = Instance.new("KeyframeMarker")
				mk.Name = name
				kf:AddMarker(mk)
			end
		end
		kf.Parent = seq
	end
	return seq
end

function AnimBuild.register(seq: KeyframeSequence): string
	return KeyframeSequenceProvider:RegisterKeyframeSequence(seq)
end

--- Build every clip and return name -> Animation. `uploaded` maps a clip name to a real
--- rbxassetid:// string and wins over the session-local registered id.
function AnimBuild.animations(data: any, uploaded: { [string]: string }?): { [string]: Animation }
	local out: { [string]: Animation } = {}
	for name, clip in data.clips do
		local ok, err = pcall(function()
			local anim = Instance.new("Animation")
			anim.Name = name
			local id = uploaded and uploaded[name]
			if id and id ~= "" then
				anim.AnimationId = id
			else
				anim.AnimationId = AnimBuild.register(AnimBuild.sequence(clip, data.TREE))
			end
			out[name] = anim
		end)
		if not ok then
			warn(`[AnimBuild] {name} failed inert: {err}`)
		end
	end
	return out
end

return AnimBuild
