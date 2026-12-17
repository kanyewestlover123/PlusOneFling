-- roblox-sfx: create every candidate Sound. Generated, do not hand-edit.
local SoundService = game:GetService("SoundService")

local root = SoundService:FindFirstChild("SFXProbe")
if not root then
	root = Instance.new("Folder")
	root.Name = "SFXProbe"
	root.Parent = SoundService
end
root:ClearAllChildren()

local SPEC = {
	{ role = "hook_attach", ids = { 9125781216, 9125782643, 9125782644, 9125782642, 9125782020, 9125783032 } },
	{ role = "rope_creak", ids = { 9118714213, 9120839010, 9126263691, 9120839174, 9120838740, 9120881979 } },
	{ role = "release_whoosh", ids = { 12222200, 12222095, 15674975792, 15675028888, 9126229255, 9125648149 } },
	{ role = "wind_air", ids = { 9120698415, 9120697823, 9120698168, 9120697984, 9120697982, 9120698420 } },
	{ role = "land_thud", ids = { 9113480915, 9113480917, 9113525391, 9113525643, 9125668055, 9113524237 } },
	{ role = "zone_cross", ids = { 99465753537158, 93360393539898, 4612373756, 128460880879263, 76943780441459, 113307491257691 } },
	{ role = "wins_gain", ids = { 135483737426662, 80977935658780, 1169806635, 8646410774, 116120982042508, 7772692875 } },
	{ role = "rebirth", ids = { 3406813517, 130114397986399, 133977339172345, 131677760492710, 114672007947933, 18613451236 } },
	{ role = "ui_click", ids = { 15675059323, 15675032796, 9119717523, 9119717529, 6042053626, 96591611478915 } },
	{ role = "purchase", ids = { 9113728049, 9113728042, 9113728625, 9113728756, 120891770644830, 134810204798705 } },
	{ role = "fall_whoosh", ids = { 9120860399, 116150406781332, 132173082718180, 89485009204188, 73199119545758, 110155202304639 } },
	{ role = "power_tick", ids = { 16480568148, 16480568294, 16480568432, 16480568611, 16480568821, 134410911353980 } },
	{ role = "music_lobby", ids = { 9047876673, 1843404009, 1840383905, 1842414898, 1841476350, 1835924107 } },
	{ role = "music_course", ids = { 1836137248, 1838909164, 1836754302, 1837324500, 139997523791273, 99190652411254 } },
}

local made = 0
for _, role in ipairs(SPEC) do
	local folder = Instance.new("Folder")
	folder.Name = role.role
	folder.Parent = root
	for _, id in ipairs(role.ids) do
		local s = Instance.new("Sound")
		s.Name = tostring(id)
		s.SoundId = "rbxassetid://" .. tostring(id)
		s.Volume = 0
		s.Parent = folder
		made += 1
	end
end

return string.format("created %d sounds across %d roles", made, #SPEC)
