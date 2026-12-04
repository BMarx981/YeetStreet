--!strict
local Check = require("./Check")
local Lagoon = require("../src/shared/Lagoon")
local LagoonBones = require("../src/shared/LagoonBones")
local Undergrowth = require("../src/shared/Undergrowth")

local RECT = { MinX = -1000, MaxX = 1000, MinZ = -500, MaxZ = 500 }

local LAGOON: Lagoon.Tuning = {
	Seed = 5,
	Surface = -1,
	Shore = 12,
	River = {
		Points = { { X = -800, Z = 0 }, { X = -300, Z = 100 }, { X = 200, Z = 0 } },
		Step = 20,
		BedHalf = 18,
		Bank = 14,
		Depth = 5,
	},
	Lake = { X = 500, Z = 0, Radius = 200, Depth = 51 },
	Bumps = { Count = 0, Gap = 60, MinRadius = 20, MaxRadius = 50, MinHeight = 2, MaxHeight = 7, Clear = 20 },
}

local T: LagoonBones.Tuning = { Seed = 4, Ferns = 6, River = 5, Lake = 4, Gap = 60, Respawn = 180 }

local shape = Lagoon.shape(LAGOON, RECT)

-- Ferns in a row along z = 300, 20 apart.
local function ferns(): { Undergrowth.Plant }
	local list: { Undergrowth.Plant } = {}
	for i = 0, 60 do
		table.insert(list, { Kind = "Fern", X = -900 + i * 20, Z = 300, Size = 8, Turn = 0 })
	end
	table.insert(list, { Kind = "Cycad", X = 0, Z = -300, Size = 6, Turn = 0 })
	return list
end

local function spots(): { LagoonBones.Spot }
	return LagoonBones.spots(T, shape, ferns())
end

local function count(where: string): number
	local n = 0
	for _, spot in spots() do
		if spot.Where == where then
			n += 1
		end
	end
	return n
end

Check.test("as many bones as asked for in each place, the same every time", function()
	Check.eq(count("Fern"), 6, "ferns")
	Check.eq(count("River"), 5, "river")
	Check.eq(count("Lake"), 4, "lake")
	local a, b = spots(), spots()
	for i, spot in a do
		Check.eq(spot.X, b[i].X, `bone {i} x`)
		Check.eq(spot.Z, b[i].Z, `bone {i} z`)
	end
end)

Check.test("fern bones lie at ferns, Gap apart, never at another plant", function()
	local chosen = {}
	for _, spot in spots() do
		if spot.Where == "Fern" then
			Check.eq(spot.Z, 300, "on the row of ferns")
			Check.eq((spot.X + 900) % 20, 0, "at a fern")
			for _, other in chosen do
				Check.eq(math.abs(spot.X - other) >= 60, true, `{spot.X} near {other}`)
			end
			table.insert(chosen, spot.X)
		end
	end
end)

Check.test("river bones lie under the river's water, not in the lake", function()
	for i, spot in spots() do
		if spot.Where == "River" then
			local top, kind = Lagoon.water(shape, spot.X, spot.Z)
			Check.eq(top ~= nil, true, `river bone {i} under water`)
			Check.eq(kind, "River", `river bone {i} in the river`)
		end
	end
end)

Check.test("lake bones lie on the lake's bed, Gap apart", function()
	local lake = {}
	for _, spot in spots() do
		if spot.Where == "Lake" then
			local _, kind = Lagoon.water(shape, spot.X, spot.Z)
			Check.eq(kind, "Lake", "in the lake")
			for _, other in lake do
				Check.eq(math.sqrt((spot.X - other.X) ^ 2 + (spot.Z - other.Z) ^ 2) >= 60, true, "apart")
			end
			table.insert(lake, spot)
		end
	end
end)

Check.test("a bone is there for a player until they grab it, and back Respawn seconds after", function()
	Check.eq(LagoonBones.ready(nil, 100, T), true, "never grabbed")
	Check.eq(LagoonBones.ready(100, 150, T), false, "just grabbed")
	Check.eq(LagoonBones.ready(100, 279, T), false, "nearly back")
	Check.eq(LagoonBones.ready(100, 280, T), true, "back")
end)

Check.finish("LagoonBones")
