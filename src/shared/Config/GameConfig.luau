--!strict
-- GameConfig - every tunable in +1 Fling Power, in one place.
--
-- A number a designer might want to change lives here, never inline in a
-- Service or Controller, so a balance pass is a data edit. The balance numbers
-- below were set by `lune run sim` (lune/sim.luau), which drives the same
-- FlingMath the game uses; re-run it after changing anything in the
-- "Progression" or "Fling" blocks.

local GameConfig = {
	-- Build stamp printed by both boot scripts. Bump it on every sync you test.
	Build = "stud-sky-3",
	-- SOUND IS OFF BY THE USER'S CALL (2026-12-16, "remove sound from the game for now").
	-- false: Sfx creates no Sound at all and the default character sounds are muted.
	-- The bank (Config/SoundBank) and its 14 measured ids are kept; true turns it all back on.
	SoundEnabled = false,

	-- Power gain -------------------------------------------------------------
	PowerPerSecondBase = 1,
	RebirthPowerGainBonus = 0.5, -- x1.5 power gain per rebirth, COMPOUNDING (see FlingMath.gainRate)
	TrainingPadMultipliers = { 2, 5, 20, 100 },
	TrainingPadRebirthsRequired = { 0, 1, 3, 6 },
	VipPadMultiplier = 10,
	VipPowerBonus = 0.5, -- +50% gain with the VIP pass
	PowerBoostMinutes = 15,
	PowerBoostMultiplier = 3,

	-- Fling ------------------------------------------------------------------
	-- Launch multiplier = FlingMultiplierBase * (1 + power / MultPowerRef) ^ MultExponent.
	-- A power law (not a log) so every zone threshold buys the same RELATIVE
	-- range increase; a log multiplier flattens out and makes late gaps
	-- indistinguishable (measured in the section 2 sim).
	FlingMultiplierBase = 1,
	MultPowerRef = 1,
	MultExponent = 0.1168, -- ln(1.25) / (2 ln 2.6): each zone threshold buys exactly 25% more range
	SwingSpeedCap = 72, -- studs/s; hooking clamps incoming speed to this, so chained releases cannot compound
	SwingAccel = 110, -- studs/s^2 the assisted swing pumps itself by
	SwingMinSpeed = 18, -- a hook never starts slower than this
	-- The swing stops climbing at 88 degrees. Measured 2026-12-14: at 150 a long
	-- hold carried the swing past vertical and the release flung the player
	-- BACKWARDS (cos theta < 0) into the lobby side of the canyon.
	SwingMaxTheta = math.rad(88),
	MaxLaunchSpeed = 1500, -- hard cap on any release speed (also the server teleport check)
	Gravity = 140, -- Workspace.Gravity; FlingMath ranges assume the same value
	GapFill = 0.9, -- a gap is this fraction of one standard swing's reach at its zone's threshold (FlingMath.reach)
	HookRangeStuds = 45,
	MinRopeLength = 8,
	SidePlaneZ = 0,
	KillPlaneY = -120,

	-- Course layout (studs) ---------------------------------------------------
	LaunchEdgeX = 60, -- the lobby's +X edge; past it the course camera and side plane apply
	PlatformWidth = 30,
	PlatformY = 0, -- top surface of every zone platform
	RingsPerZone = 4,
	RingFirstOffset = 10, -- first ring sits this far past the platform's end, so the swing clears the edge
	RingSpacing = 30,
	RingHeight = 38, -- above the platform line
	CourseZonesBuilt = 20, -- the whole course (section 3 map)

	-- Lobby blockout (studs; the top surface is y = 0) ---------------------------
	Lobby = {
		SizeX = 120,
		SizeZ = 60,
		CenterX = 0,
		Spawn = { -40, 0, 0 },
		PadSize = 10,
		Pads = { { -20, -18 }, { 0, -18 }, { 20, -18 }, { 40, -18 } }, -- x, z of each training pad
		VipPad = { 40, 18 },
		RebirthAltar = { -20, 18 },
		ShopStall = { 0, 18 },
	},

	-- Progression -------------------------------------------------------------
	ZoneCount = 20,
	ZonePowerThresholdBase = 10,
	ZonePowerThresholdGrowth = 2.6,
	ZoneWinsBase = 5,
	ZoneWinsGrowth = 1.55,
	RebirthCostBase = 500,
	RebirthCostGrowth = 2.4,

	-- Persistence / server ------------------------------------------------------
	DataStoreName = "PlusOneFling_v1",
	SchemaVersion = 1,
	AutosaveSeconds = 60,
	SessionLockSeconds = 180,
	LoadRetries = 4,
	HookRemoteRateLimitPerSecond = 10,
	PositionToleranceStuds = 12,
	TravelSlack = 1.25, -- teleport check: credit accrues at max launch speed x this
	TravelWindowSeconds = 1, -- ...and banks at most this many seconds of travel (absorbs replication bursts)
	PositionSampleSeconds = 0.2,
	MaxPlayers = 12,
	RespawnSeconds = 1,

	-- Cosmetics (Wins-priced). Ids are stable save keys - never renumber.
	Ropes = {
		{ id = "basic", name = "Basic Rope", price = 0, color = { 230, 230, 230 } },
		{ id = "jungle", name = "Jungle Vine", price = 40, color = { 70, 160, 60 } },
		{ id = "gold", name = "Gold Chain", price = 400, color = { 240, 200, 60 } },
		{ id = "neon", name = "Neon Cable", price = 3000, color = { 60, 220, 255 } },
	},
	Trails = {
		{ id = "none", name = "No Trail", price = 0, color = { 255, 255, 255 } },
		{ id = "cloud", name = "Cloud Puff", price = 75, color = { 245, 245, 255 } },
		{ id = "flame", name = "Flame Streak", price = 800, color = { 255, 120, 30 } },
		{ id = "star", name = "Star Dust", price = 6000, color = { 255, 240, 120 } },
	},

	-- Monetisation. Ids are 0 until the universe is minted (section 6); a 0 id
	-- is treated as "not on sale" and never owned.
	Passes = {
		{ key = "Power2x", name = "2x Power", robux = 49, id = 0 },
		{ key = "Power4x", name = "4x Power", robux = 129, id = 0 },
		{ key = "Wins2x", name = "2x Wins", robux = 99, id = 0 },
		{ key = "VIP", name = "VIP", robux = 199, id = 0 },
		{ key = "AutoSwing", name = "Auto-Swing", robux = 149, id = 0 },
		{ key = "RainbowRope", name = "Rainbow Rope", robux = 79, id = 0 },
	},
	Products = {
		{ key = "PowerBoost", name = "Power Boost (3x, 15 min)", robux = 29, id = 0 },
		{ key = "ZoneSkip", name = "Zone Skip", robux = 49, id = 0 },
	},
}

export type Config = typeof(GameConfig)

return GameConfig
