--!strict
-- FlingMath - every rule of +1 Fling Power that can be written without an
-- Instance. Pure: plain numbers in, plain numbers out, and the config table is
-- passed in so `lune run test` and `lune run sim` drive exactly the code the
-- game runs.
--
-- Conventions
--   * The course runs along +X on the plane Z = cfg.SidePlaneZ.
--   * A swing angle `theta` is measured from straight DOWN under the ring,
--     positive toward +X. Position = ring + L * (sin theta, -cos theta), and a
--     forward swing moves along the tangent (cos theta, sin theta). So releasing
--     at theta = 45 degrees launches at 45 degrees up: the ideal-range angle.
--   * Zone n's GAP (after its ring run) needs zoneThreshold(n) power. Reaching
--     the gate of zone n + 1 therefore needs zoneThreshold(n).

export type Cfg = { [string]: any }

export type Ring = { x: number, y: number }
export type Zone = {
	index: number,
	gateX: number,
	platformX0: number,
	platformX1: number,
	rings: { Ring },
	gapStartX: number,
	gapWidth: number,
	threshold: number,
}
export type Layout = { zones: { Zone }, farSideX: number }

local FlingMath = {}

-- Fling ------------------------------------------------------------------------

--- Launch multiplier from Fling Power. Never below the base, never nan.
function FlingMath.multiplier(cfg: Cfg, power: number): number
	local p = math.max(0, power)
	return cfg.FlingMultiplierBase * (1 + p / cfg.MultPowerRef) ^ cfg.MultExponent
end

--- Release speed: the swing speed (clamped to the cap, so chained hooks cannot
--- compound) times the multiplier, clamped to the hard cap.
function FlingMath.launchSpeed(cfg: Cfg, swingSpeed: number, power: number): number
	local s = math.clamp(swingSpeed, 0, cfg.SwingSpeedCap)
	return math.min(s * FlingMath.multiplier(cfg, power), cfg.MaxLaunchSpeed)
end

--- Level-ground range of a 45-degree launch at `speed`.
function FlingMath.idealRange(cfg: Cfg, speed: number): number
	return speed * speed / cfg.Gravity
end

--- One forward step of the assisted pendulum. The swing pumps itself toward
--- the cap (one-button design: the player only chooses WHEN to let go).
function FlingMath.swingStep(
	cfg: Cfg,
	theta: number,
	speed: number,
	ropeLength: number,
	dt: number
): (number, number)
	local newSpeed = math.min(speed + cfg.SwingAccel * dt, cfg.SwingSpeedCap)
	local newTheta = theta + newSpeed / math.max(ropeLength, cfg.MinRopeLength) * dt
	return math.min(newTheta, cfg.SwingMaxTheta), newSpeed
end

--- Swing position relative to the ring, and the forward tangent velocity.
function FlingMath.swingOffset(theta: number, ropeLength: number): (number, number)
	return ropeLength * math.sin(theta), -ropeLength * math.cos(theta)
end

function FlingMath.releaseVelocity(
	cfg: Cfg,
	theta: number,
	swingSpeed: number,
	power: number
): (number, number)
	local v = FlingMath.launchSpeed(cfg, swingSpeed, power)
	return v * math.cos(theta), v * math.sin(theta)
end

--- Hook from an arbitrary position (px, py) onto ring (rx, ry): rope length,
--- starting angle, and starting swing speed from the incoming velocity.
function FlingMath.hook(
	cfg: Cfg,
	px: number,
	py: number,
	vx: number,
	vy: number,
	rx: number,
	ry: number
): (number, number, number)
	local dx, dy = px - rx, py - ry
	local length = math.max(math.sqrt(dx * dx + dy * dy), cfg.MinRopeLength)
	local theta = math.atan2(dx, -dy)
	-- Tangential component of the incoming velocity along the forward tangent.
	local along = vx * math.cos(theta) + vy * math.sin(theta)
	local speed = math.clamp(along, cfg.SwingMinSpeed, cfg.SwingSpeedCap)
	return length, theta, speed
end

--- Can a character at (px, py) hook ring (rx, ry)? In range, not behind,
--- and ABOVE the character. Measured 2026-12-14: hooking a ring from above
--- started the swing near theta = 180 and launched the player backwards.
function FlingMath.canHook(cfg: Cfg, px: number, py: number, rx: number, ry: number): boolean
	local dx, dy = rx - px, ry - py
	if dx < -10 or dy < cfg.MinRopeLength then
		return false
	end
	return dx * dx + dy * dy <= cfg.HookRangeStuds * cfg.HookRangeStuds
end

--- Where a ballistic flight from (x, y) at (vx, vy) comes down to groundY,
--- integrated with the same fixed-step Euler the client uses.
function FlingMath.landingX(
	cfg: Cfg,
	x: number,
	y: number,
	vx: number,
	vy: number,
	groundY: number,
	dt: number?
): number
	local step = dt or 1 / 60
	for _ = 1, 20000 do
		vy -= cfg.Gravity * step
		x += vx * step
		y += vy * step
		if vy < 0 and y <= groundY then
			return x
		end
	end
	return x
end

--- The whole gap attempt from one ring, exactly as the client plays it: hook
--- from (px, py) with no incoming speed, hold until theta >= releaseTheta,
--- release, fly. Returns the landing X at the platform line (feet height).
function FlingMath.attemptX(
	cfg: Cfg,
	px: number,
	py: number,
	rx: number,
	ry: number,
	power: number,
	releaseTheta: number
): number
	local len, theta, speed = FlingMath.hook(cfg, px, py, 0, 0, rx, ry)
	local dt = 1 / 60
	for _ = 1, 2000 do
		if theta >= releaseTheta then
			break
		end
		theta, speed = FlingMath.swingStep(cfg, theta, speed, len, dt)
	end
	local ox, oy = FlingMath.swingOffset(theta, len)
	local vx, vy = FlingMath.releaseVelocity(cfg, theta, speed, power)
	return FlingMath.landingX(cfg, rx + ox, ry + oy, vx, vy, cfg.PlatformY + 3, dt)
end

-- Zones ------------------------------------------------------------------------

function FlingMath.zoneThreshold(cfg: Cfg, n: number): number
	return math.floor(cfg.ZonePowerThresholdBase * cfg.ZonePowerThresholdGrowth ^ (n - 1) + 0.5)
end

--- How far past a ring one standard swing carries a player with `power`:
--- hook from 20 studs behind and 30 below the ring (where a chain through the
--- ring run arrives), release at 45 degrees, land at platform height. This is
--- the game's own motion (attemptX), not level-ground physics: measured
--- 2026-12-14, the ~11-stud release height added enough range under the
--- textbook formula for Zone 1 power to clear Zone 2's gap.
function FlingMath.reach(cfg: Cfg, power: number): number
	local ry = cfg.PlatformY + cfg.RingHeight
	return FlingMath.attemptX(cfg, -20, ry - 30, 0, ry, power, math.rad(45))
end

--- Width of zone n's gap, measured from its last ring: GapFill of one standard
--- swing's reach at the zone's threshold. Less power falls short.
function FlingMath.gapWidth(cfg: Cfg, n: number): number
	return FlingMath.reach(cfg, FlingMath.zoneThreshold(cfg, n)) * cfg.GapFill
end

--- Furthest zone gate a player with `power` can physically reach.
--- Returns cfg.ZoneCount + 1 for the Far Side.
function FlingMath.reachableZone(cfg: Cfg, power: number): number
	local z = 1
	while z <= cfg.ZoneCount and FlingMath.zoneThreshold(cfg, z) <= power do
		z += 1
	end
	return z
end

function FlingMath.winsForGate(cfg: Cfg, n: number): number
	return math.floor(cfg.ZoneWinsBase * cfg.ZoneWinsGrowth ^ (n - 1) + 0.5)
end

--- Wins for one run that crosses gates 1..furthest.
function FlingMath.winsForRun(cfg: Cfg, furthest: number): number
	local total = 0
	for n = 1, math.min(furthest, cfg.ZoneCount) do
		total += FlingMath.winsForGate(cfg, n)
	end
	return total
end

-- Rebirth and gain -------------------------------------------------------------

function FlingMath.rebirthCost(cfg: Cfg, rebirths: number): number
	return math.floor(cfg.RebirthCostBase * cfg.RebirthCostGrowth ^ rebirths + 0.5)
end

--- Multiplier of training pad `index` for a player with `rebirths`, or 1 if
--- the pad is still locked (standing on a locked pad does nothing).
function FlingMath.padMultiplier(cfg: Cfg, index: number, rebirths: number): number
	local need = cfg.TrainingPadRebirthsRequired[index]
	if need == nil or rebirths < need then
		return 1
	end
	return cfg.TrainingPadMultipliers[index]
end

function FlingMath.bestPad(cfg: Cfg, rebirths: number): number
	local best = 1
	for i, need in cfg.TrainingPadRebirthsRequired do
		if rebirths >= need then
			best = i
		end
	end
	return best
end

--- Power gained per second.
function FlingMath.gainRate(
	cfg: Cfg,
	rebirths: number,
	padMult: number,
	passMult: number,
	boostMult: number,
	vip: boolean
): number
	-- Each rebirth compounds (+50% of everything before it). Linear stacking was
	-- tried first and stalls the late game: past the last pad the sim never
	-- reached Zone 16 in 60 hours.
	local bonus = (1 + cfg.RebirthPowerGainBonus) ^ rebirths
		* (if vip then 1 + cfg.VipPowerBonus else 1)
	return cfg.PowerPerSecondBase * bonus * padMult * passMult * boostMult
end

-- Layout -----------------------------------------------------------------------

--- The whole course as numbers: where every gate, platform, ring and gap is.
--- The map blockout and the server's gate check are both built from this, so
--- they cannot disagree.
function FlingMath.layout(cfg: Cfg, zoneCount: number): Layout
	local zones: { Zone } = {}
	local x = cfg.LaunchEdgeX
	for n = 1, zoneCount do
		local rings: { Ring } = {}
		for i = 0, cfg.RingsPerZone - 1 do
			table.insert(rings, {
				x = x + cfg.PlatformWidth + cfg.RingFirstOffset + i * cfg.RingSpacing,
				y = cfg.PlatformY + cfg.RingHeight,
			})
		end
		local lastRing = rings[#rings]
		local gap = FlingMath.gapWidth(cfg, n)
		table.insert(zones, {
			index = n,
			gateX = x,
			platformX0 = x,
			platformX1 = x + cfg.PlatformWidth,
			rings = rings,
			gapStartX = lastRing.x,
			gapWidth = gap,
			threshold = FlingMath.zoneThreshold(cfg, n),
		})
		x = lastRing.x + gap
	end
	return { zones = zones, farSideX = x }
end

--- Index of the last gate at or behind world X (0 = still in the lobby,
--- zoneCount + 1 = on the Far Side).
function FlingMath.zoneAtX(layout: Layout, x: number): number
	local z = 0
	for _, zone in layout.zones do
		if x >= zone.gateX then
			z = zone.index
		end
	end
	if x >= layout.farSideX then
		z = #layout.zones + 1
	end
	return z
end

-- Display ----------------------------------------------------------------------

local SUFFIXES = { "", "K", "M", "B", "T", "Qa", "Qi" }

--- 1234 -> "1.23K". Never "nan", never "inf".
function FlingMath.short(n: number): string
	if n ~= n then
		return "0"
	end
	local sign = if n < 0 then "-" else ""
	local v = math.abs(n)
	local i = 1
	while v >= 1000 and i < #SUFFIXES do
		v /= 1000
		i += 1
	end
	if i == 1 then
		-- Under 1000: integers as-is, fractions to 3 significant digits. Measured
		-- 2026-12-14: flooring here showed a x1.5 rebirth bonus as "x1 -> x1".
		if v == math.floor(v) or v >= 100 then
			return sign .. tostring(math.floor(v))
		end
		return sign .. (string.gsub(string.format("%.3g", v), "%.?0+$", ""))
	end
	local text = if v >= 100 then string.format("%d", math.floor(v)) else string.format("%.3g", v)
	return sign .. text .. SUFFIXES[i]
end

--- Server travel budget (teleport check). Credit accrues at the player's own
--- max launch speed times `slack`, capped at `windowSeconds` of travel, and
--- each sample's forward distance spends it. Returns (ok, creditAfter).
---
--- WHY A BUDGET AND NOT A PER-SAMPLE LIMIT. The client moves its own character
--- every frame, but the server receives those positions in network bursts: one
--- 0.22 s server sample held 56 studs of a legitimate throw where 0.22 s at max
--- speed allows 53 (section 4 playtest, 2026-12-15), so real throws went
--- uncredited. Credit banked while replication stalls pays for the burst that
--- follows; a jump larger than a full window of max-speed travel still fails.
function FlingMath.travelBudget(
	credit: number,
	dx: number,
	dt: number,
	maxSpeed: number,
	slack: number,
	windowSeconds: number,
	tolerance: number
): (boolean, number)
	local cap = maxSpeed * windowSeconds + tolerance
	local c = math.min(credit + maxSpeed * math.max(dt, 0) * slack, cap)
	if dx > c then
		return false, c
	end
	return true, c - math.max(dx, 0)
end

return FlingMath
