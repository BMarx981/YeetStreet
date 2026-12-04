--!strict
local Check = require("./Check")
local Jungle = require("../src/shared/Jungle")
local Lagoon = require("../src/shared/Lagoon")
local Undergrowth = require("../src/shared/Undergrowth")

local RECT = { MinX = -600, MaxX = 600, MinZ = -300, MaxZ = 300 }

local LAGOON: Lagoon.Tuning = {
	Seed = 5,
	Surface = -1,
	Shore = 12,
	River = {
		Points = { { X = -500, Z = -100 }, { X = -200, Z = -150 }, { X = 150, Z = -100 } },
		Step = 20,
		BedHalf = 18,
		Bank = 14,
		Depth = 5,
	},
	Lake = { X = 350, Z = -80, Radius = 150, Depth = 51 },
	Bumps = { Count = 0, Gap = 60, MinRadius = 20, MaxRadius = 50, MinHeight = 2, MaxHeight = 7, Clear = 20 },
}

local JUNGLE: Jungle.Tuning = {
	Seed = 9,
	Count = 30,
	Gap = 75,
	Edge = 20,
	Clear = 10,
	Roof = 80,
	RoofSpread = 6,
	CrownThick = 16,
	MinCrown = 45,
	MaxCrown = 65,
	MinTrunk = 6,
	MaxTrunk = 10,
	Line = { Inset = 15, Step = 16, Jitter = 4, Gaps = { { X = 0, Width = 90 } } },
}

local T: Undergrowth.Tuning = {
	Seed = 3,
	TrunkClear = 4,
	Boulders = { Count = 15, Gap = 50, MinSize = 6, MaxSize = 14 },
	TreeFerns = { Count = 15, Gap = 40, MinSize = 8, MaxSize = 12 },
	Cycads = { Count = 15, Gap = 40, MinSize = 5, MaxSize = 8 },
	Ferns = { Count = 80, Gap = 22, MinSize = 5, MaxSize = 10 },
	Reeds = { Count = 40, Gap = 14, MinSize = 3, MaxSize = 5, Wet = 1.5, Dry = 1 },
	LilyPads = { Count = 40, Gap = 10, MinSize = 2.5, MaxSize = 5, Shallow = 1.5 },
	Vines = { Share = 0.5, MinLength = 15, MaxLength = 40, Reach = 0.7 },
}

local shape = Lagoon.shape(LAGOON, RECT)
local trees = Jungle.trees(JUNGLE, shape)

local function plants(): { Undergrowth.Plant }
	return Undergrowth.plants(T, shape, trees)
end

local function ofKind(kind: Undergrowth.Kind): { Undergrowth.Plant }
	local list = {}
	for _, plant in plants() do
		if plant.Kind == kind then
			table.insert(list, plant)
		end
	end
	return list
end

Check.test("the same seed grows the same plants", function()
	local a, b = plants(), plants()
	Check.eq(#a, #b)
	for i, plant in a do
		Check.eq(plant.Kind, b[i].Kind, `plant {i} kind`)
		Check.eq(plant.X, b[i].X, `plant {i} x`)
		Check.eq(plant.Size, b[i].Size, `plant {i} size`)
	end
end)

Check.test(
	"boulders, ferns, tree ferns and cycads stand on dry ground inside the lagoon, clear of the trunks",
	function()
		for _, kind: Undergrowth.Kind in { "Boulder", "Fern", "TreeFern", "Cycad" } do
			local list = ofKind(kind)
			Check.eq(#list >= 8, true, `{#list} of {kind}`)
			for i, plant in list do
				Check.eq(Lagoon.water(shape, plant.X, plant.Z), nil, `{kind} {i} dry`)
				Check.eq(
					plant.X - plant.Size >= RECT.MinX and plant.X + plant.Size <= RECT.MaxX,
					true,
					`{kind} {i} across`
				)
				Check.eq(
					plant.Z - plant.Size >= RECT.MinZ and plant.Z + plant.Size <= RECT.MaxZ,
					true,
					`{kind} {i} along`
				)
				for _, tree in trees do
					local d = math.sqrt((plant.X - tree.X) ^ 2 + (plant.Z - tree.Z) ^ 2)
					Check.eq(d >= tree.Trunk / 2 + T.TrunkClear, true, `{kind} {i} in a trunk`)
				end
			end
		end
	end
)

Check.test("sizes are in range", function()
	for _, plant in plants() do
		local K = ({
			Boulder = T.Boulders,
			Fern = T.Ferns,
			TreeFern = T.TreeFerns,
			Cycad = T.Cycads,
			Reeds = T.Reeds,
			LilyPad = T.LilyPads,
		} :: any)[plant.Kind]
		Check.eq(plant.Size >= K.MinSize and plant.Size <= K.MaxSize, true, `{plant.Kind} size {plant.Size}`)
	end
end)

Check.test("nothing on the dry ground stands in a lane it is told to keep out of", function()
	local lane = { AX = -100, AZ = -300, BX = -100, BZ = 300, Radius = 25 }
	for i, plant in Undergrowth.plants(T, shape, trees, { lane }) do
		if plant.Kind ~= "Reeds" and plant.Kind ~= "LilyPad" then
			Check.eq(math.abs(plant.X - -100) >= 25, true, `{plant.Kind} {i} at {plant.X}`)
		end
	end
end)

Check.test("boulders come first, and nothing grows inside one", function()
	local list = plants()
	local boulders = {}
	for _, plant in list do
		if plant.Kind == "Boulder" then
			table.insert(boulders, plant)
		end
	end
	for _, plant in list do
		if plant.Kind ~= "Boulder" and plant.Kind ~= "Reeds" and plant.Kind ~= "LilyPad" then
			for _, boulder in boulders do
				local d = math.sqrt((plant.X - boulder.X) ^ 2 + (plant.Z - boulder.Z) ^ 2)
				Check.eq(d >= boulder.Size, true, `{plant.Kind} inside a boulder`)
			end
		end
	end
end)

Check.test("reeds grow at the water's edge", function()
	local list = ofKind("Reeds")
	Check.eq(#list >= 20, true, `{#list} reeds`)
	for i, plant in list do
		local ground = Lagoon.height(shape, plant.X, plant.Z)
		Check.eq(ground >= LAGOON.Surface - 1.5 and ground <= LAGOON.Surface + 1, true, `reeds {i} at {ground}`)
	end
end)

Check.test("lily pads float on water deep enough", function()
	local list = ofKind("LilyPad")
	Check.eq(#list >= 20, true, `{#list} lily pads`)
	for i, plant in list do
		local top = Lagoon.water(shape, plant.X, plant.Z)
		Check.eq(top ~= nil, true, `pad {i} on water`)
		Check.eq((top :: number) - Lagoon.height(shape, plant.X, plant.Z) >= 1.5, true, `pad {i} deep enough`)
	end
end)

Check.test("plants of one kind keep their gap", function()
	for _, kind: Undergrowth.Kind in { "Fern", "Reeds", "LilyPad" } do
		local list = ofKind(kind)
		local gap = ({ Fern = T.Ferns.Gap, Reeds = T.Reeds.Gap, LilyPad = T.LilyPads.Gap } :: any)[kind]
		for i, a in list do
			for j = i + 1, #list do
				local b = list[j]
				Check.eq(math.sqrt((a.X - b.X) ^ 2 + (a.Z - b.Z) ^ 2) >= gap, true, `{kind} {i} and {j}`)
			end
		end
	end
end)

Check.test("vines hang from under the crowns of some trees", function()
	local vines = Undergrowth.vines(T, trees, JUNGLE.CrownThick)
	Check.eq(#vines > #trees * 0.3 and #vines < #trees * 0.7, true, `{#vines} vines on {#trees} trees`)
	for i, vine in vines do
		local tree = trees[vine.Tree]
		local d = math.sqrt((vine.X - tree.X) ^ 2 + (vine.Z - tree.Z) ^ 2)
		Check.eq(d <= tree.Crown * 0.7, true, `vine {i} under its crown`)
		Check.near(vine.Top, tree.Roof - 8, `vine {i} top`)
		Check.eq(vine.Length >= 15 and vine.Length <= 40, true, `vine {i} length`)
	end
end)

Check.finish("Undergrowth")
