-- v0.19.17 (owner, 31 Dec): "Nymo is the only Shaman signed for the raid on
-- Monday so he should be higher up in the list (currently on spot 19)".
-- The class rule left Shamans out.
local H = require("tests.helpers.load")

local AT, HOUR = 20000000, 3600
local function row(name, class, role, h, tier)
	return { guid = "g-" .. name, player = "g-" .. name, name = name, class = class, role = role, status = "y",
		rankTier = tier or 1, signedAt = AT - h * HOUR }
end

-- Everyone signed up before the only Shaman and ranks higher.
local function night(role)
	local rows = {
		row("War", "WARRIOR", "TANK", 900), row("Bear", "DRUID", "TANK", 890), row("Holy", "PRIEST", "HEALER", 880),
		row("Light", "PALADIN", "HEALER", 870), row("Light2", "PALADIN", "HEALER", 860), row("Tree", "DRUID", "HEALER", 850),
	}
	for k = 1, 5 do
		for i, c in ipairs({ "MAGE", "WARLOCK", "ROGUE", "HUNTER" }) do rows[#rows + 1] = row(c .. k, c, "DPS", 800 - k * 10 - i) end
	end
	rows[#rows + 1] = row("Nymo", "SHAMAN", role, 80, 3)
	return rows
end

describe("v0.19.17 the only Shaman", function()
	it("has a spot in every raid with the class rule, whatever they play", function()
		local SK = H.load()
		local IO = SK.InviteOrder
		for _, role in ipairs({ "DPS", "HEALER" }) do
			for _, raid in ipairs({ { "barrow", 1, 10 }, { "barrow", 2, 10 }, { "hyjal", 1, 18 } }) do
				local out = IO.Build(night(role), IO.Needs(raid[1], raid[2]), AT)
				local nymo
				for _, r in ipairs(out.list) do if r.name == "Nymo" then nymo = r end end
				local where = role .. " " .. raid[1] .. " x" .. raid[2] .. ": " .. nymo.invite.n
				assert.is_true(nymo.invite.picked, where)
				assert.is_true(nymo.invite.n <= raid[3], where)
				assert.equal("The only Shaman signed up", IO.Why(nymo)[1])
				-- before the DPS nobody needs
				for _, r in ipairs(out.list) do
					if r.invite.picked and not r.invite.need and raid[2] == 1 then assert.is_true(r.invite.n > nymo.invite.n, where) end
				end
			end
		end
	end)

	it("a raid without one says so", function()
		local IO = H.load().InviteOrder
		local rows = night("DPS")
		rows[#rows] = nil
		local missing = table.concat(IO.Build(rows, IO.Needs("barrow", 2), AT).missing, ", ")
		assert.truthy(missing:find("no Shaman", 1, true), missing)
	end)
end)
