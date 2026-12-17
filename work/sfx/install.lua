-- roblox-sfx: build the verified sounds straight into this place.
-- Generated. Creates SoundService/SFX/<role>, ready to hear immediately.
local SoundService = game:GetService("SoundService")

local root = SoundService:FindFirstChild("SFX")
if not root then
	root = Instance.new("Folder")
	root.Name = "SFX"
	root.Parent = SoundService
end
root:ClearAllChildren()

local BANK = {
	{ role = "fall_whoosh", id = 132173082718180, volume = 0.5, looped = false },
	{ role = "hook_attach", id = 9125782643, volume = 0.6, looped = false },
	{ role = "land_thud", id = 9113480915, volume = 0.6, looped = false },
	{ role = "music_course", id = 1836137248, volume = 0.3, looped = true },
	{ role = "music_lobby", id = 9047876673, volume = 0.3, looped = true },
	{ role = "power_tick", id = 134410911353980, volume = 0.2, looped = false },
	{ role = "purchase", id = 9113728049, volume = 0.6, looped = false },
	{ role = "rebirth", id = 3406813517, volume = 0.7, looped = false },
	{ role = "release_whoosh", id = 12222200, volume = 0.6, looped = false },
	{ role = "rope_creak", id = 9118714213, volume = 0.35, looped = true },
	{ role = "ui_click", id = 15675059323, volume = 0.5, looped = false },
	{ role = "wind_air", id = 9120698415, volume = 0.4, looped = true },
	{ role = "wins_gain", id = 135483737426662, volume = 0.5, looped = false },
	{ role = "zone_cross", id = 99465753537158, volume = 0.6, looped = false },
}

for _, e in ipairs(BANK) do
	local s = Instance.new("Sound")
	s.Name = e.role
	s.SoundId = "rbxassetid://" .. tostring(e.id)
	s.Volume = e.volume
	s.Looped = e.looped
	s.Parent = root
end

return string.format("installed %d sounds under SoundService.SFX", #BANK)
