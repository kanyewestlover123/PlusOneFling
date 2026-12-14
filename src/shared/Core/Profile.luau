--!strict
-- Profile - the saved shape of one player, and how any stored blob (old
-- schema, corrupt, hand-edited) is turned into a valid one. Pure, so the
-- migration rules are specced headlessly.

export type Profile = {
	version: number,
	power: number,
	wins: number,
	rebirths: number,
	bestDistance: number,
	furthestZone: number,
	ownedRopes: { [string]: boolean },
	ownedTrails: { [string]: boolean },
	equippedRope: string,
	equippedTrail: string,
	tutorial: { [string]: boolean },
	receipts: { string },
	zoneSkips: number,
	boostEndsAt: number,
}

local Profile = {}

local MAX_RECEIPTS = 50

function Profile.default(schemaVersion: number): Profile
	return {
		version = schemaVersion,
		power = 0,
		wins = 0,
		rebirths = 0,
		bestDistance = 0,
		furthestZone = 0,
		ownedRopes = { basic = true },
		ownedTrails = { none = true },
		equippedRope = "basic",
		equippedTrail = "none",
		tutorial = {},
		receipts = {},
		zoneSkips = 0,
		boostEndsAt = 0,
	}
end

local function num(v: unknown, fallback: number): number
	if type(v) == "number" and v == v and v ~= math.huge and v ~= -math.huge then
		return math.max(0, v)
	end
	return fallback
end

local function flags(v: unknown): { [string]: boolean }
	local out = {}
	if type(v) == "table" then
		for k, on in v :: { [any]: any } do
			if type(k) == "string" and on == true then
				out[k] = true
			end
		end
	end
	return out
end

--- Any stored value -> a valid Profile. Unknown fields are dropped, bad
--- numbers fall back to defaults, and owned defaults are always present.
function Profile.sanitize(raw: unknown, schemaVersion: number): Profile
	local p = Profile.default(schemaVersion)
	if type(raw) ~= "table" then
		return p
	end
	local r = raw :: { [string]: any }
	p.power = num(r.power, 0)
	p.wins = math.floor(num(r.wins, 0))
	p.rebirths = math.floor(num(r.rebirths, 0))
	p.bestDistance = num(r.bestDistance, 0)
	p.furthestZone = math.floor(num(r.furthestZone, 0))
	p.zoneSkips = math.floor(num(r.zoneSkips, 0))
	p.boostEndsAt = num(r.boostEndsAt, 0)
	p.tutorial = flags(r.tutorial)
	for k in flags(r.ownedRopes) do
		p.ownedRopes[k] = true
	end
	for k in flags(r.ownedTrails) do
		p.ownedTrails[k] = true
	end
	if type(r.equippedRope) == "string" and p.ownedRopes[r.equippedRope] then
		p.equippedRope = r.equippedRope
	end
	if type(r.equippedTrail) == "string" and p.ownedTrails[r.equippedTrail] then
		p.equippedTrail = r.equippedTrail
	end
	if type(r.receipts) == "table" then
		for _, id in r.receipts :: { any } do
			if type(id) == "string" then
				table.insert(p.receipts, id)
			end
		end
	end
	return p
end

function Profile.hasReceipt(p: Profile, id: string): boolean
	return table.find(p.receipts, id) ~= nil
end

--- Record a processed receipt, keeping only the newest MAX_RECEIPTS.
function Profile.addReceipt(p: Profile, id: string)
	if Profile.hasReceipt(p, id) then
		return
	end
	table.insert(p.receipts, id)
	while #p.receipts > MAX_RECEIPTS do
		table.remove(p.receipts, 1)
	end
end

return Profile
