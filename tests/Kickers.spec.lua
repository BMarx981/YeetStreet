--!strict
local Check = require("./Check")
local Kickers = require("../src/shared/Kickers")
local Lagoon = require("../src/shared/Lagoon")

local RECT = { MinX = -1000, MaxX = 1000, MinZ = -500, MaxZ = 500 }

local LAGOON: Lagoon.Tuning = {
	Seed = 5,
	Surface = -1,
	Shore = 12,
	River = {
		Points = { { X = -800, Z = 0 }, { X = -400, Z = 60 }, { X = 0, Z = 0 }, { X = 300, Z = -40 } },
		Step = 20,
		BedHalf = 18,
		Bank = 14,
		Depth = 5,
	},
	Lake = { X = 500, Z = -60, Radius = 180, Depth = 51 },
	Bumps = { Count = 0, Gap = 60, MinRadius = 20, MaxRadius = 50, MinHeight = 2, MaxHeight = 7, Clear = 20 },
}

local T: Kickers.Tuning = {
	Count = 5,
	From = 0.1,
	To = 0.8,
	Edge = 2,
	Length = 16,
	Width = 12,
	Back = 40,
	Landing = 40,
	LaneClear = 6,
}

local shape = Lagoon.shape(LAGOON, RECT)

-- How far a point is from the river's middle line.
local function fromRiver(x: number, z: number): number
	local nearest = math.huge
	local path = shape.river
	for i = 1, #path - 1 do
		local a, b = path[i], path[i + 1]
		local dx, dz = b.X - a.X, b.Z - a.Z
		local t = math.clamp(((x - a.X) * dx + (z - a.Z) * dz) / (dx * dx + dz * dz), 0, 1)
		nearest = math.min(nearest, math.sqrt((x - a.X - dx * t) ^ 2 + (z - a.Z - dz * t) ^ 2))
	end
	return nearest
end

Check.test("kickers stand where asked along the river, the same every time", function()
	local a, b = Kickers.place(T, shape), Kickers.place(T, shape)
	Check.eq(#a >= 3 and #a <= 5, true, `{#a} kickers`)
	Check.eq(#a, #b)
	for i, kicker in a do
		Check.eq(kicker.X, b[i].X, `kicker {i}`)
	end
end)

Check.test("each kicker's lip is at the top of a bank", function()
	for i, kicker in Kickers.place(T, shape) do
		Check.near(fromRiver(kicker.X, kicker.Z), 18 + 14 + 2, `kicker {i}`, 1)
	end
end)

Check.test("each kicker faces straight across the river", function()
	for i, kicker in Kickers.place(T, shape) do
		local dx, dz = math.cos(kicker.Heading), math.sin(kicker.Heading)
		local across = 2 * (18 + 14 + 2)
		Check.eq(fromRiver(kicker.X + dx * across / 2, kicker.Z + dz * across / 2) < 5, true, `kicker {i} midway`)
		Check.near(fromRiver(kicker.X + dx * across, kicker.Z + dz * across), 34, `kicker {i} far bank`, 4)
	end
end)

Check.test("the run-up and landing are dry, crossing the river once", function()
	for i, kicker in Kickers.place(T, shape) do
		local lane = kicker.Lane
		local length = math.sqrt((lane.BX - lane.AX) ^ 2 + (lane.BZ - lane.AZ) ^ 2)
		Check.near(length, 40 + 16 + 2 * 34 + 40, `kicker {i} lane length`, 1e-6)
		Check.eq(lane.Radius, 12 / 2 + 6, `kicker {i} lane radius`)
		local crossings, wasWet = 0, false
		for d = 0, length, 2 do
			local x = lane.AX + (lane.BX - lane.AX) * d / length
			local z = lane.AZ + (lane.BZ - lane.AZ) * d / length
			local wet = Lagoon.carve(shape, x, z) > 0
			if wet and not wasWet then
				crossings += 1
			end
			wasWet = wet
		end
		Check.eq(crossings, 1, `kicker {i} crossings`)
	end
end)

Check.test("the ramp is Length long behind its lip", function()
	local kicker = Kickers.place(T, shape)[1]
	local foot = Kickers.foot(kicker, T)
	Check.near(math.sqrt((foot.X - kicker.X) ^ 2 + (foot.Z - kicker.Z) ^ 2), 16, "foot")
	Check.eq(fromRiver(foot.X, foot.Z) > fromRiver(kicker.X, kicker.Z), true, "back from the river")
end)

Check.finish("Kickers")
