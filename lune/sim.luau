--!strict
-- Balance sim: `lune run sim`
--
-- Drives the real FlingMath with the real GameConfig and a simple player
-- policy, and prints when each zone is first reached. This is how the
-- progression numbers in GameConfig were chosen (section 2, 2026-12-14).
--
-- Policy: always stands on the best unlocked training pad, does one run every
-- RUN_EVERY seconds reaching the furthest zone its power allows, rebirths as
-- soon as Wins cover the cost. No passes, no boosts (the free player).

local process = require("@lune/process")
local cfg = require("../src/shared/Config/GameConfig") :: any
local M = require("../src/shared/Core/FlingMath")

-- Overrides for tuning: `lune run sim -- ZonePowerThresholdGrowth=3 MultExponent=0.1`
for _, arg in process.args do
	local k, v = string.match(arg, "^(%w+)=([%d%.e%-]+)$")
	if k and v then
		cfg[k] = tonumber(v)
	end
end

local RUN_EVERY = 45
local HORIZON = 60 * 60 * 60 -- 60 hours
local STEP = 5

local power, wins, rebirths = 0, 0, 0
local reached: { [number]: number } = {}
local rebirthAt: { number } = {}
local sinceRun = 0
local t = 0
while t < HORIZON do
	local pad = M.padMultiplier(cfg, M.bestPad(cfg, rebirths), rebirths)
	power += M.gainRate(cfg, rebirths, pad, 1, 1, false) * STEP
	sinceRun += STEP
	if sinceRun >= RUN_EVERY then
		sinceRun = 0
		local z = M.reachableZone(cfg, power)
		for k = 1, z do
			if reached[k] == nil then
				reached[k] = t
			end
		end
		wins += M.winsForRun(cfg, z)
		local cost = M.rebirthCost(cfg, rebirths)
		if wins >= cost then
			wins -= cost
			rebirths += 1
			power = 0
			table.insert(rebirthAt, t)
		end
	end
	t += STEP
end

local function hm(s: number): string
	return string.format("%dh%02dm", s // 3600, (s % 3600) // 60)
end
print("zone  threshold     gap(studs)  launch  first reached")
for n = 1, cfg.ZoneCount + 1 do
	local th = if n <= cfg.ZoneCount then M.zoneThreshold(cfg, n) else 0
	local gap = if n <= cfg.ZoneCount then M.gapWidth(cfg, n) else 0
	local v = M.launchSpeed(cfg, cfg.SwingSpeedCap, th)
	print(
		string.format(
			"%4d  %-12s  %10.0f  %6.0f  %s",
			n,
			M.short(th),
			gap,
			v,
			if reached[n] then hm(reached[n]) else "-"
		)
	)
end
print(
	string.format(
		"rebirths in %s: %d (first at %s)",
		hm(HORIZON),
		rebirths,
		if rebirthAt[1] then hm(rebirthAt[1]) else "-"
	)
)
local layout = M.layout(cfg, cfg.ZoneCount)
print(string.format("course length to Far Side: %.0f studs", layout.farSideX))
