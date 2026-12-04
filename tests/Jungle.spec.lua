--!strict
local Check = require("./Check")
local Jungle = require("../src/shared/Jungle")
local Lagoon = require("../src/shared/Lagoon")

local RECT = { MinX = -1000, MaxX = 1000, MinZ = -500, MaxZ = 500 }

local LAGOON: Lagoon.Tuning = {
	Seed = 5,
	Surface = -1,
	Shore = 12,
	River = {
		Points = { { X = -800, Z = -200 }, { X = -300, Z = -250 }, { X = 200, Z = -200 } },
		Step = 20,
		BedHalf = 18,
		Bank = 14,
		Depth = 5,
	},
	Lake = { X = 500, Z = -150, Radius = 200, Depth = 51 },
	Bumps = { Count = 0, Gap = 60, MinRadius = 20, MaxRadius = 50, MinHeight = 2, MaxHeight = 7, Clear = 20 },
}

local T: Jungle.Tuning = {
	Seed = 9,
	Count = 60,
	Gap = 60,
	Edge = 20,
	Clear = 10,
	Roof = 80,
	RoofSpread = 6,
	CrownThick = 16,
	MinCrown = 28,
	MaxCrown = 45,
	MinTrunk = 5,
	MaxTrunk = 8,
	Line = {
		Inset = 15,
		Step = 16,
		Jitter = 4,
		Gaps = { { X = -500, Width = 80 }, { X = 300, Width = 100 } },
	},
}

local LEAVES: Jungle.Leaves = { Drag = 2.5, Sink = 0.6, Jets = 0.3 }

local function trees(): { Jungle.Tree }
	return Jungle.trees(T, Lagoon.shape(LAGOON, RECT))
end

local function lineTrees(): { Jungle.Tree }
	local line = {}
	for _, tree in trees() do
		if tree.Line then
			table.insert(line, tree)
		end
	end
	return line
end

Check.test("the same seed plants the same trees", function()
	local a, b = trees(), trees()
	Check.eq(#a, #b)
	for i, tree in a do
		Check.eq(tree.X, b[i].X, `tree {i} x`)
		Check.eq(tree.Crown, b[i].Crown, `tree {i} crown`)
	end
end)

Check.test("the tree line runs along the valley's edge, Step apart", function()
	local line = lineTrees()
	Check.eq(#line > 100, true, `{#line} trees in the line`)
	for i, tree in line do
		Check.eq(math.abs(tree.Z - (500 - 15)) <= 4, true, `tree {i} near the edge`)
		if i > 1 and tree.X - line[i - 1].X < 40 then
			Check.eq(tree.X - line[i - 1].X <= 16 + 8, true, `tree {i} close to the last`)
		end
	end
end)

Check.test("the tree line leaves its gaps open, trunks and all", function()
	for _, tree in lineTrees() do
		for _, gap in T.Line.Gaps do
			local clear = math.abs(tree.X - gap.X) - tree.Trunk / 2
			Check.eq(clear >= gap.Width / 2, true, `tree at {tree.X} in the gap at {gap.X}`)
		end
	end
end)

Check.test("scattered trees stand inside the lagoon, apart, and clear of the water", function()
	local shape = Lagoon.shape(LAGOON, RECT)
	local scattered = {}
	for _, tree in Jungle.trees(T, shape) do
		if not tree.Line then
			table.insert(scattered, tree)
		end
	end
	Check.eq(#scattered > 20 and #scattered <= 60, true, `{#scattered} scattered`)
	for i, tree in scattered do
		Check.eq(tree.X >= RECT.MinX + 20 and tree.X <= RECT.MaxX - 20, true, `tree {i} across`)
		Check.eq(tree.Z >= RECT.MinZ + 20 and tree.Z <= RECT.MaxZ - 20, true, `tree {i} along`)
		Check.eq(Lagoon.carve(shape, tree.X, tree.Z), 0, `tree {i} on dry ground`)
		for j = 1, i - 1 do
			local other = scattered[j]
			Check.eq(math.sqrt((tree.X - other.X) ^ 2 + (tree.Z - other.Z) ^ 2) >= 60, true, `trees {j} and {i}`)
		end
	end
end)

Check.test("no trunk stands in a lane it is told to keep out of", function()
	local lane = { AX = -200, AZ = -500, BX = -200, BZ = 500, Radius = 30 }
	local list = Jungle.trees(T, Lagoon.shape(LAGOON, RECT), { lane })
	Check.eq(#list > 50, true, `{#list} trees`)
	for i, tree in list do
		Check.eq(math.abs(tree.X - -200) - tree.Trunk / 2 >= 30 - 1e-6, true, `tree {i} at {tree.X}`)
	end
end)

Check.test("every tree's crown is in the roof, its sizes in range", function()
	for i, tree in trees() do
		Check.eq(tree.Roof >= 74 and tree.Roof <= 86, true, `tree {i} roof`)
		Check.eq(tree.Crown >= 28 and tree.Crown <= 45, true, `tree {i} crown`)
		Check.eq(tree.Trunk >= 5 and tree.Trunk <= 8, true, `tree {i} trunk`)
	end
end)

Check.test("the leaves are a flat disc round each crown", function()
	local list = { { X = 0, Z = 0, Roof = 80, Crown = 30, Trunk = 6, Turn = 0, Line = false } }
	Check.eq(Jungle.inLeaves(list, T, 0, 80, 0), true, "middle")
	Check.eq(Jungle.inLeaves(list, T, 20, 86, -10), true, "near the top, off to the side")
	Check.eq(Jungle.inLeaves(list, T, 0, 70, 0), false, "under it")
	Check.eq(Jungle.inLeaves(list, T, 0, 90, 0), false, "over it")
	Check.eq(Jungle.inLeaves(list, T, 31, 80, 0), false, "past its edge")
end)

Check.test("in the leaves a car is dragged back and pushed down", function()
	local ax, ay, az = Jungle.leafAccel(100, 20, -40, 196.2, LEAVES)
	Check.near(ax, -250, "x")
	Check.near(ay, -50 - 0.6 * 196.2, "y")
	Check.near(az, 100, "z")
end)

Check.finish("Jungle")
