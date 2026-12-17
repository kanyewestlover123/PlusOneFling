--!strict
-- VfxTex - every texture an effect uses, by NAME. Nothing outside this file names a texture id.
--
-- `uploaded` holds the Image asset ids of the generated textures in assets/vfx/tex (made by the
-- roblox-vfx skill: sim/tex/make_textures.py + make_cosmetic_tex.py). They went up on
-- 2026-12-16 through the Studio MCP's upload_image (served from localhost; no API key);
-- the ids are recorded in assets/upload/vfx_tex.json.
--
-- Until an id is filled in, `fallback` keeps the effect visible with a Roblox built-in particle
-- texture (rbxasset://, always loadable, measured Success in Studio 2026-12-15), or "" for a
-- Beam/Trail, which then draws as a plain coloured strip. A fallback is a DEBT, not a look: the
-- handoff lists every name still on it.

local VfxTex = {}

VfxTex.uploaded = {
	-- library (sim/tex/make_textures.py)
	impact_star4_2x2 = "91250542742068",
	impact_burst_4x4 = "109038896814583",
	spark_needle = "105594018513877",
	spark_star4 = "121373722926429",
	spark_ember_8x8 = "81803527686623",
	ring_cel_4x4 = "88520430082899",
	ring_energy = "86510726512346",
	glow_soft = "74974600180582",
	glow_falloff = "137622287036325",
	fire_cel_4x4 = "128727116250401",
	smoke_cel_4x4 = "102547638547812",
	-- cosmetic (sim/tex/make_cosmetic_tex.py)
	rope_twist = "132978823544151",
	vine_leafy = "127559414740621",
	chain_links = "95370208981881",
	cable_neon = "88700112540199",
	trail_cloud = "85109659205900",
	trail_flame = "104801021542418",
	trail_stardust = "76811387241901",
	confetti_2x2 = "119379050550755",
	aura_wisp = "139328190530229",
	cloud_bank = "138042513119590",
}

local SPARKLE = "rbxasset://textures/particles/sparkles_main.dds"
local GLOW = "rbxasset://textures/particles/forcefield_glow_main.dds"
local VORTEX = "rbxasset://textures/particles/forcefield_vortex_main.dds"
local FIRE = "rbxasset://textures/particles/fire_main.dds"
local SMOKE = "rbxasset://textures/particles/smoke_main.dds"
local EMBER = "rbxasset://textures/particles/fire_sparks_main.dds"

VfxTex.fallback = {
	impact_star4_2x2 = SPARKLE,
	impact_burst_4x4 = GLOW,
	spark_needle = SPARKLE,
	spark_star4 = SPARKLE,
	spark_ember_8x8 = EMBER,
	ring_cel_4x4 = VORTEX,
	ring_energy = GLOW,
	glow_soft = GLOW,
	glow_falloff = GLOW,
	fire_cel_4x4 = FIRE,
	smoke_cel_4x4 = SMOKE,
	rope_twist = "",
	vine_leafy = "",
	chain_links = "",
	cable_neon = "",
	trail_cloud = "",
	trail_flame = "",
	trail_stardust = "",
	confetti_2x2 = SPARKLE,
	aura_wisp = FIRE,
	cloud_bank = SMOKE,
}

-- A flipbook layout only applies to the uploaded sheet; a built-in fallback is a single image.
VfxTex.flipbook = {
	impact_star4_2x2 = Enum.ParticleFlipbookLayout.Grid2x2,
	confetti_2x2 = Enum.ParticleFlipbookLayout.Grid2x2,
	impact_burst_4x4 = Enum.ParticleFlipbookLayout.Grid4x4,
	ring_cel_4x4 = Enum.ParticleFlipbookLayout.Grid4x4,
	fire_cel_4x4 = Enum.ParticleFlipbookLayout.Grid4x4,
	smoke_cel_4x4 = Enum.ParticleFlipbookLayout.Grid4x4,
	spark_ember_8x8 = Enum.ParticleFlipbookLayout.Grid8x8,
}

function VfxTex.isUploaded(name: string): boolean
	local id = (VfxTex.uploaded :: any)[name]
	return id ~= nil and id ~= ""
end

--- Content string for `name`: the uploaded asset if there is one, else the fallback.
function VfxTex.id(name: string): string
	local id = (VfxTex.uploaded :: any)[name]
	if id and id ~= "" then
		return "rbxassetid://" .. id
	end
	return (VfxTex.fallback :: any)[name] or ""
end

--- Every name still drawing a fallback (the handoff and the stage gate read this).
function VfxTex.missing(): { string }
	local out = {}
	for name, id in VfxTex.uploaded do
		if id == "" then
			table.insert(out, name)
		end
	end
	table.sort(out)
	return out
end

return VfxTex
