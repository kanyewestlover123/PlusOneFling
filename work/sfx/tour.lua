-- roblox-sfx: play the whole bank out loud, spaced by each sound's real length.
-- Generated. Studio plays Sounds in edit mode, so this needs no playtest.
-- Returns immediately and schedules the rest with task.delay, because
-- execute_luau drops its output if the script yields.
local SoundService = game:GetService("SoundService")

local root = SoundService:FindFirstChild("SFX")
if not root then
	return "run install.lua first"
end

local TOUR = {
	{ role = "fall_whoosh", length = 2.685 },
	{ role = "hook_attach", length = 1.046 },
	{ role = "land_thud", length = 1.081 },
	{ role = "music_course", length = 126.641 },
	{ role = "music_lobby", length = 70.844 },
	{ role = "power_tick", length = 0.18 },
	{ role = "purchase", length = 1.717 },
	{ role = "rebirth", length = 1.895 },
	{ role = "release_whoosh", length = 0.202 },
	{ role = "rope_creak", length = 5.273 },
	{ role = "ui_click", length = 0.371 },
	{ role = "wind_air", length = 5.621 },
	{ role = "wins_gain", length = 0.874 },
	{ role = "zone_cross", length = 1.8 },
}

local GAP = 0.4
local at = 0
for _, e in ipairs(TOUR) do
	local offset = at
	task.delay(offset, function()
		local s = root:FindFirstChild(e.role)
		if s and s:IsA("Sound") then
			s.TimePosition = 0
			s:Play()
			print(string.format("%5.1fs  %s", offset, e.role))
		end
	end)
	at += e.length + GAP
end

return string.format("touring %d sounds over %.1f seconds - listen", #TOUR, at)
