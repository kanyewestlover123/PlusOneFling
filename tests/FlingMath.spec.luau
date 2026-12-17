--!strict
local cfg = require("../src/shared/Config/GameConfig")
local M = require("../src/shared/Core/FlingMath")

local function near(a: number, b: number, eps: number?): boolean
	return math.abs(a - b) <= (eps or 1e-6)
end

return {
	["zero power multiplies by exactly the base"] = function()
		assert(near(M.multiplier(cfg, 0), cfg.FlingMultiplierBase))
		assert(
			near(M.multiplier(cfg, -50), cfg.FlingMultiplierBase),
			"negative power must be inert"
		)
	end,

	["chained hooks cannot compound: launch speed is bounded by the cap times the multiplier"] = function()
		-- The whole reason hooking clamps speed: release at 1000 studs/s, re-hook,
		-- release again - the second launch must not exceed the first.
		local first = M.launchSpeed(cfg, cfg.SwingSpeedCap, 1000)
		local second = M.launchSpeed(cfg, first, 1000)
		assert(near(first, second), `compounded {first} -> {second}`)
		assert(M.launchSpeed(cfg, 1e9, 1e30) <= cfg.MaxLaunchSpeed)
	end,

	["every zone gap is clearable AT its threshold and NOT one zone below it"] = function()
		-- This is the gating promise of the whole map. A perfect swing at the
		-- previous zone's threshold must fall short; at this zone's it must clear.
		for n = 1, cfg.ZoneCount do
			local gap = M.gapWidth(cfg, n)
			local at = M.reach(cfg, M.zoneThreshold(cfg, n))
			local belowPower = if n == 1 then 0 else M.zoneThreshold(cfg, n - 1)
			local below = M.reach(cfg, belowPower)
			assert(at > gap, `zone {n}: threshold range {at} does not clear gap {gap}`)
			-- Strictly short everywhere; by 5% from Zone 5. Meadow (1-4) is the
			-- teaching biome and its gaps are small enough that the rope geometry's
			-- fixed offset dominates (measured 0.95-0.96): a great release there
			-- may sneak a gap early, which is a skill reward, not a broken gate.
			local margin = if n >= 5 then 0.95 else 1
			assert(
				below < gap * margin,
				`zone {n}: one zone below ({below}) clears gap {gap} x {margin}`
			)
		end
	end,

	["late gaps never collapse into the speed cap"] = function()
		-- Measured in the first sim: with a log multiplier and a 900 cap, zones 19
		-- and 20 had the same gap, so Zone 19 power walked into Zone 20.
		for n = 2, cfg.ZoneCount do
			assert(
				M.gapWidth(cfg, n) > M.gapWidth(cfg, n - 1) * 1.1,
				`gap {n} not wider than gap {n - 1}`
			)
		end
	end,

	["reachable zone: the gate after a gap needs that gap's threshold"] = function()
		assert(M.reachableZone(cfg, 0) == 1)
		assert(M.reachableZone(cfg, M.zoneThreshold(cfg, 1) - 1) == 1)
		assert(M.reachableZone(cfg, M.zoneThreshold(cfg, 1)) == 2)
		assert(
			M.reachableZone(cfg, math.huge) == cfg.ZoneCount + 1,
			"infinite power reaches the Far Side"
		)
	end,

	["a 45-degree release launches at 45 degrees up and forward"] = function()
		local vx, vy = M.releaseVelocity(cfg, math.rad(45), cfg.SwingSpeedCap, 0)
		assert(vx > 0 and near(vx, vy, 1e-9))
	end,

	["hooking a ring directly above sets theta 0 and the rope to the distance"] = function()
		local len, theta, speed = M.hook(cfg, 100, 0, 50, 0, 100, 30)
		assert(near(len, 30) and near(theta, 0) and near(speed, 50))
	end,

	["a hook never starts below the minimum speed or above the cap"] = function()
		local _, _, slow = M.hook(cfg, 0, 0, -500, 0, 10, 30)
		local _, _, fast = M.hook(cfg, 0, 0, 5000, 0, 10, 30)
		assert(near(slow, cfg.SwingMinSpeed) and near(fast, cfg.SwingSpeedCap))
	end,

	["the swing stops climbing at the max angle"] = function()
		local theta, speed = 0, cfg.SwingSpeedCap
		for _ = 1, 1000 do
			theta, speed = M.swingStep(cfg, theta, speed, 30, 1 / 60)
		end
		assert(near(theta, cfg.SwingMaxTheta))
	end,

	["a locked training pad multiplies by 1, not by its value"] = function()
		assert(M.padMultiplier(cfg, 4, 0) == 1)
		assert(
			M.padMultiplier(cfg, 4, cfg.TrainingPadRebirthsRequired[4])
				== cfg.TrainingPadMultipliers[4]
		)
		assert(M.bestPad(cfg, 0) == 1)
	end,

	["rebirth cost strictly rises"] = function()
		for r = 1, 30 do
			assert(M.rebirthCost(cfg, r) > M.rebirthCost(cfg, r - 1))
		end
	end,

	["layout: zones are in order, the first gate is the lobby edge, no zone overlaps the next"] = function()
		local layout = M.layout(cfg, cfg.ZoneCount)
		assert(layout.zones[1].gateX == cfg.LaunchEdgeX)
		for n = 2, #layout.zones do
			local prev, z = layout.zones[n - 1], layout.zones[n]
			assert(
				z.gateX >= prev.gapStartX + prev.gapWidth - 1e-6,
				`zone {n} overlaps zone {n - 1}'s gap`
			)
		end
		assert(
			M.zoneAtX(layout, 0) == 0 and M.zoneAtX(layout, layout.farSideX) == cfg.ZoneCount + 1
		)
		assert(M.zoneAtX(layout, layout.zones[3].gateX + 1) == 3)
	end,

	["the first ring is hookable from the middle of its platform"] = function()
		local z = M.layout(cfg, 1).zones[1]
		local dx = z.rings[1].x - (z.platformX0 + z.platformX1) / 2
		local dy = z.rings[1].y - (cfg.PlatformY + 3)
		assert(math.sqrt(dx * dx + dy * dy) <= cfg.HookRangeStuds)
	end,

	["short numbers never print nan"] = function()
		assert(M.short(0 / 0) == "0")
		assert(M.short(999) == "999")
		assert(M.short(1.5) == "1.5", M.short(1.5))
		assert(M.short(7.5) == "7.5" and M.short(2.25) == "2.25" and M.short(12.5) == "12.5")
		assert(M.short(1234) == "1.23K")
		assert(M.short(766e6) == "766M")
	end,

	["a ring below or level with the character cannot be hooked"] = function()
		assert(not M.canHook(cfg, 100, 50, 110, 45), "ring below")
		assert(not M.canHook(cfg, 100, 40, 110, 40), "ring level")
		assert(M.canHook(cfg, 100, 10, 110, 40), "ring above and ahead")
		assert(not M.canHook(cfg, 100, 10, 80, 40), "ring behind")
	end,

	["no hook a player can make ever launches them backwards"] = function()
		-- Sweep hook points around a ring; for every legal hook, hold until the
		-- swing stops climbing and release: the launch must not point back.
		for px = -45, 45, 5 do
			for py = -45, 45, 5 do
				if M.canHook(cfg, px, py, 0, 0) then
					local len, theta, speed = M.hook(cfg, px, py, 0, 0, 0, 0)
					for _ = 1, 600 do
						theta, speed = M.swingStep(cfg, theta, speed, len, 1 / 60)
					end
					local vx = M.releaseVelocity(cfg, theta, speed, 100)
					assert(vx >= 0, `hook from ({px},{py}) released backwards: vx={vx}`)
				end
			end
		end
	end,

	["playing the real swing: each gap is cleared at its threshold and missed one zone below"] = function()
		-- The idealRange spec is level-ground physics. This one plays the game's
		-- own motion: arrive under the zone's LAST ring (as a chain through the
		-- ring run does), hook it, release at 45 degrees, fly. The landing must
		-- be on the next platform at the threshold and in the gap one zone below.
		local layout = M.layout(cfg, cfg.ZoneCount)
		for n = 1, cfg.ZoneCount - 1 do
			local z = layout.zones[n]
			local ring = z.rings[#z.rings]
			local nextX = layout.zones[n + 1].platformX0
			local px, py = ring.x - 20, ring.y - 30
			local at = M.attemptX(cfg, px, py, ring.x, ring.y, z.threshold, math.rad(45))
			local belowPower = if n == 1 then 0 else layout.zones[n - 1].threshold
			local below = M.attemptX(cfg, px, py, ring.x, ring.y, belowPower, math.rad(45))
			assert(
				at >= nextX + 1,
				`zone {n}: threshold lands at {math.floor(at)}, platform starts {math.floor(nextX)}`
			)
			assert(
				below < nextX,
				`zone {n}: one zone below still lands at {math.floor(below)} >= {math.floor(nextX)}`
			)
		end
	end,

	["travel budget: the measured replication burst is credited, a teleport is not"] = function()
		-- 2026-12-15: a real power-31 throw showed 56 studs in 0.22 s against a
		-- per-sample allowance of 53. With samples arriving at 0.2 s and one
		-- stalled sample before the burst, the budget must accept it.
		local maxSpeed = 53 / (0.22 * 1.5) -- the speed that produced "allowed 53"
		local credit = 0
		local ok
		ok, credit = M.travelBudget(credit, 10, 0.2, maxSpeed, cfg.TravelSlack, cfg.TravelWindowSeconds, cfg.PositionToleranceStuds)
		assert(ok, "a slow sample must pass")
		ok, credit = M.travelBudget(credit, 0, 0.2, maxSpeed, cfg.TravelSlack, cfg.TravelWindowSeconds, cfg.PositionToleranceStuds)
		assert(ok, "a stalled sample must pass")
		ok, credit = M.travelBudget(credit, 56, 0.22, maxSpeed, cfg.TravelSlack, cfg.TravelWindowSeconds, cfg.PositionToleranceStuds)
		assert(ok, `the measured burst must be credited (credit {credit})`)
		-- a teleport: three windows of max-speed travel in one sample, from a full bank
		local full = maxSpeed * cfg.TravelWindowSeconds + cfg.PositionToleranceStuds
		ok = M.travelBudget(full, maxSpeed * 3, 0.2, maxSpeed, cfg.TravelSlack, cfg.TravelWindowSeconds, cfg.PositionToleranceStuds)
		assert(not ok, "a jump of three seconds of max-speed travel must not be credited")
	end,

	["travel budget banks at most one window, so idling cannot store a teleport"] = function()
		local _, c = M.travelBudget(0, 0, 3600, 100, cfg.TravelSlack, cfg.TravelWindowSeconds, cfg.PositionToleranceStuds)
		assert(c <= 100 * cfg.TravelWindowSeconds + cfg.PositionToleranceStuds + 1e-6, `banked {c}`)
	end,
}
