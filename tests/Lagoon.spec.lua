--!strict
local Check = require("./Check")
local Lagoon = require("../src/shared/Lagoon")

local RECT = { MinX = -1000, MaxX = 1000, MinZ = -500, MaxZ = 500 }

local TUNING: Lagoon.Tuning = {
	Seed = 5,
	Surface = -1,
	Shore = 12,
	River = {
		Points = {
			{ X = -800, Z = 0 },
			{ X = -500, Z = 0 },
			{ X = -200, Z = 200 },
			{ X = 100, Z = 0 },
			{ X = 400, Z = 0 },
		},
		Step = 20,
		BedHalf = 18,
		Bank = 14,
		Depth = 5,
	},
	Lake = { X = 600, Z = 0, Radius = 200, Depth = 51 },
	Bumps = { Count = 30, Gap = 60, MinRadius = 20, MaxRadius = 50, MinHeight = 2, MaxHeight = 7, Clear = 20 },
}

local function shape(): Lagoon.Shape
	return Lagoon.shape(TUNING, RECT)
end

local function flatShape(): Lagoon.Shape
	local s = shape()
	s.bumps = {}
	return s
end

Check.test("the river passes through every point it is given, about a step apart", function()
	local path = Lagoon.path(TUNING.River.Points, 20)
	Check.near(path[1].X, -800, "starts at the first")
	Check.near(path[#path].X, 400, "ends at the last")
	for _, point in TUNING.River.Points do
		local nearest = math.huge
		for _, p in path do
			nearest = math.min(nearest, math.sqrt((p.X - point.X) ^ 2 + (p.Z - point.Z) ^ 2))
		end
		Check.near(nearest, 0, `passes {point.X}`, 1e-6)
	end
	for i = 2, #path do
		local gap = math.sqrt((path[i].X - path[i - 1].X) ^ 2 + (path[i].Z - path[i - 1].Z) ^ 2)
		Check.eq(gap > 5 and gap < 30, true, `gap {i} is {gap}`)
	end
end)

Check.test("the ground is flat away from the water and the bumps", function()
	Check.near(Lagoon.height(flatShape(), -800, 400), 0)
end)

Check.test("the river bed is Depth down, and its banks rise to the grass", function()
	local s = flatShape()
	Check.near(Lagoon.height(s, -800, 0), -5, "middle of the start")
	Check.near(Lagoon.height(s, -800, 17), -5, "still on the bed")
	local bank = Lagoon.height(s, -800, 25)
	Check.eq(bank > -5 and bank < 0, true, "partway up the bank")
	Check.near(Lagoon.height(s, -800, 34), 0, "past the bank")
end)

Check.test("the lake is a bowl Depth deep in the middle, coming up to the grass at its rim", function()
	local s = flatShape()
	Check.near(Lagoon.height(s, 600, 0), -51, "middle")
	local half = Lagoon.height(s, 700, 0)
	Check.eq(half < -20 and half > -51, true, "halfway out")
	Check.near(Lagoon.height(s, 600, 201), 0, "past the rim")
end)

Check.test("water is over the river and the lake, at the surface, and nowhere else", function()
	local s = flatShape()
	local top, kind = Lagoon.water(s, -200, 200)
	Check.eq(top, -1, "river surface")
	Check.eq(kind, "River")
	top, kind = Lagoon.water(s, 600, 50)
	Check.eq(top, -1, "lake surface")
	Check.eq(kind, "Lake")
	top, kind = Lagoon.water(s, -800, 400)
	Check.eq(top, nil, "grass is dry")
	Check.eq(kind, nil)
	top = Lagoon.water(s, -800, 31)
	Check.eq(top, nil, "a bank above the surface is dry")
end)

Check.test("the same seed gives the same bumps", function()
	local a, b = shape().bumps, shape().bumps
	Check.eq(#a > 10, true, "some bumps")
	Check.eq(#a, #b)
	for i, bump in a do
		Check.eq(bump.X, b[i].X, `bump {i}`)
		Check.eq(bump.Height, b[i].Height, `bump {i} height`)
	end
end)

Check.test("bumps stay inside the lagoon and clear of the water", function()
	local s = shape()
	for i, bump in s.bumps do
		Check.eq(bump.X - bump.Radius >= RECT.MinX and bump.X + bump.Radius <= RECT.MaxX, true, `bump {i} across`)
		Check.eq(bump.Z - bump.Radius >= RECT.MinZ and bump.Z + bump.Radius <= RECT.MaxZ, true, `bump {i} along`)
		Check.eq(bump.Height >= 2 and bump.Height <= 7, true, `bump {i} height`)
		local wet = Lagoon.carve(s, bump.X, bump.Z)
		Check.eq(wet, 0, `bump {i} on dry ground`)
	end
end)

Check.test("a bump peaks at its height and fades to the grass at its edge", function()
	local s = flatShape()
	s.bumps = { { X = -600, Z = 400, Radius = 40, Height = 6 } }
	Check.near(Lagoon.height(s, -600, 400), 6, "top")
	local side = Lagoon.height(s, -580, 400)
	Check.eq(side > 0 and side < 6, true, "side")
	Check.near(Lagoon.height(s, -560, 400), 0, "edge")
end)

Check.test("mud under the water, bare ground on the shore, grass elsewhere", function()
	local s = flatShape()
	Check.eq(Lagoon.material(s, -800, 0), "Mud", "river bed")
	Check.eq(Lagoon.material(s, 600, 0), "Mud", "lake bed")
	Check.eq(Lagoon.material(s, 600, 205), "Ground", "lake shore")
	Check.eq(Lagoon.material(s, -800, 400), "Grass", "away from the water")
end)

-- The park's middle at (100, 200), its annex the same rectangle as RECT.
local AREA = { X = 100, Z = 200, Annex = { X = 100, Z = 200, Width = 2000, Depth = 1000 } }
local FLOOR = 0.1

Check.test("the lagoon's rectangle is the area's annex, from the park's middle", function()
	local rect = Lagoon.rect({ X = 100, Z = 200, Annex = { X = 300, Z = -400, Width = 200, Depth = 100 } })
	Check.near(rect.MinX, 100, "min x")
	Check.near(rect.MaxX, 300, "max x")
	Check.near(rect.MinZ, -650, "min z")
	Check.near(rect.MaxZ, -550, "max z")
end)

Check.test("depth under the water's top, in the world, over the lake and the river", function()
	local world = Lagoon.world(TUNING, AREA, FLOOR)
	world.shape.bumps = {}
	-- The lake's middle is at park (600, 0), world (700, 200); its top is FLOOR - 1.
	Check.near(Lagoon.depthAt(world, 700, FLOOR - 1 - 3, 200) :: number, 3, "3 under the lake")
	Check.near(Lagoon.depthAt(world, 700, FLOOR - 1 + 2, 200) :: number, -2, "2 above the lake")
	-- The river's start is at park (-800, 0).
	Check.near(Lagoon.depthAt(world, -700, FLOOR - 1 - 1, 200) :: number, 1, "1 under the river")
end)

Check.test("no depth over dry ground or outside the lagoon", function()
	local world = Lagoon.world(TUNING, AREA, FLOOR)
	world.shape.bumps = {}
	Check.eq(Lagoon.depthAt(world, -700, FLOOR - 10, 600), nil, "grass")
	Check.eq(Lagoon.depthAt(world, 700, FLOOR - 10, 900), nil, "past the lagoon's edge")
	Check.eq(Lagoon.depthAt(world, 5000, FLOOR - 10, 200), nil, "far away")
end)

Check.finish("Lagoon")
