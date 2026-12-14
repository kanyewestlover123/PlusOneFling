--!strict
local Profile = require("../src/shared/Core/Profile")

return {
	["a corrupt blob becomes a default profile, not an error"] = function()
		local p = Profile.sanitize("garbage", 1)
		assert(p.power == 0 and p.ownedRopes.basic == true)
	end,

	["nan and negative numbers fall back instead of poisoning the save"] = function()
		local p = Profile.sanitize({ power = 0 / 0, wins = -5, rebirths = math.huge }, 1)
		assert(p.power == 0 and p.wins == 0 and p.rebirths == 0)
	end,

	["equipping something not owned is refused on load"] = function()
		local p = Profile.sanitize({ equippedRope = "gold", ownedRopes = { jungle = true } }, 1)
		assert(p.equippedRope == "basic", "a hand-edited equip must not grant the item")
		assert(p.ownedRopes.jungle and p.ownedRopes.basic)
	end,

	["a receipt is only ever recorded once and the list is bounded"] = function()
		local p = Profile.default(1)
		Profile.addReceipt(p, "a")
		Profile.addReceipt(p, "a")
		assert(#p.receipts == 1)
		for i = 1, 80 do
			Profile.addReceipt(p, tostring(i))
		end
		assert(#p.receipts == 50 and Profile.hasReceipt(p, "80") and not Profile.hasReceipt(p, "a"))
	end,
}
