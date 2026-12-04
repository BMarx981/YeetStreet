--!strict
local Check = require("./Check")
local MapLayout = require("../src/shared/MapLayout")

local BOUNDS: MapLayout.Bounds = { MinX = -1000, MaxX = 1000, MinZ = -1000, MaxZ = 1000 }

local function area(id: string, x: number, z: number, width: number, depth: number): MapLayout.Area
	return {
		Id = id,
		Name = id,
		Kind = "Park",
		X = x,
		Z = z,
		Width = width,
		Depth = depth,
		ArriveX = x,
		ArriveZ = z,
		Heading = 0,
	}
end

local function has(problems: { string }, text: string): boolean
	for _, problem in problems do
		if string.find(problem, text, 1, true) then
			return true
		end
	end
	return false
end

Check.test("areas apart do not overlap", function()
	Check.eq(MapLayout.overlaps(area("A", 0, 0, 100, 100), area("B", 300, 0, 100, 100), 50), false)
end)

Check.test("areas that cross overlap", function()
	Check.eq(MapLayout.overlaps(area("A", 0, 0, 100, 100), area("B", 80, 20, 100, 100), 0), true)
end)

Check.test("areas closer than the gap overlap", function()
	-- Edges 20 apart, gap 50.
	Check.eq(MapLayout.overlaps(area("A", 0, 0, 100, 100), area("B", 120, 0, 100, 100), 50), true)
	Check.eq(MapLayout.overlaps(area("A", 0, 0, 100, 100), area("B", 120, 0, 100, 100), 10), false)
end)

Check.test("contains is true inside and on the edge, false outside", function()
	local a = area("A", 0, 0, 100, 200)
	Check.eq(MapLayout.contains(a, 10, -90), true, "inside")
	Check.eq(MapLayout.contains(a, 50, 100), true, "corner")
	Check.eq(MapLayout.contains(a, 51, 0), false, "past the side")
	Check.eq(MapLayout.contains(a, 0, -101), false, "past the front")
end)

Check.test("a good layout has no problems", function()
	local problems = MapLayout.problems({ area("A", -500, 0, 200, 200), area("B", 500, 0, 200, 200) }, BOUNDS, 100)
	Check.eq(#problems, 0)
end)

Check.test("overlapping areas are a problem naming both", function()
	local problems = MapLayout.problems({ area("A", 0, 0, 200, 200), area("B", 150, 0, 200, 200) }, BOUNDS, 0)
	Check.eq(#problems, 1)
	Check.eq(has(problems, "A") and has(problems, "B"), true)
end)

Check.test("an area past the bounds is a problem", function()
	local problems = MapLayout.problems({ area("Far", 950, 0, 200, 200) }, BOUNDS, 0)
	Check.eq(has(problems, "Far"), true)
end)

Check.test("an arrival point outside its own area is a problem", function()
	local a = area("A", 0, 0, 200, 200)
	a.ArriveX = 300
	local problems = MapLayout.problems({ a }, BOUNDS, 0)
	Check.eq(has(problems, "A"), true)
end)

Check.test("a repeated id is a problem", function()
	local problems = MapLayout.problems({ area("A", -500, 0, 100, 100), area("A", 500, 0, 100, 100) }, BOUNDS, 0)
	Check.eq(has(problems, "A"), true)
end)

Check.test("find returns the area with that id, or nil", function()
	local areas = { area("A", 0, 0, 10, 10), area("B", 100, 0, 10, 10) }
	local found = MapLayout.find(areas, "B")
	Check.eq(found and found.X, 100)
	Check.eq(MapLayout.find(areas, "C"), nil)
end)

Check.test("stops are the hub and parks in layout order, without open areas", function()
	local hub = area("Hub", 0, 0, 10, 10)
	hub.Kind = "Hub"
	local field = area("Field", 0, -500, 10, 10)
	field.Kind = "Open"
	local stops = MapLayout.stops({ area("Skate", 500, 0, 10, 10), field, hub })
	Check.eq(#stops, 2)
	Check.eq(stops[1].Id, "Skate")
	Check.eq(stops[2].Id, "Hub")
end)

Check.test("an area on an extra lot past the bounds is not a problem", function()
	local lot: MapLayout.Bounds = { MinX = 1000, MaxX = 1400, MinZ = -200, MaxZ = 200 }
	local problems = MapLayout.problems({ area("Yard", 1200, 0, 400, 400) }, BOUNDS, 0, { lot })
	Check.eq(#problems, 0)
end)

Check.test("an area hanging off its lot is a problem", function()
	local lot: MapLayout.Bounds = { MinX = 1000, MaxX = 1400, MinZ = -200, MaxZ = 200 }
	local problems = MapLayout.problems({ area("Yard", 1200, 0, 400, 600) }, BOUNDS, 0, { lot })
	Check.eq(has(problems, "Yard"), true)
end)

Check.test("at names the area a point is in, or nil between areas", function()
	local areas = { area("A", 0, 0, 100, 100), area("B", 300, 0, 100, 100) }
	local inA = MapLayout.at(areas, 10, -20)
	Check.eq(inA and inA.Id, "A")
	local inB = MapLayout.at(areas, 340, 50)
	Check.eq(inB and inB.Id, "B", "on the edge")
	Check.eq(MapLayout.at(areas, 150, 0), nil, "between")
end)

Check.test("an annex is part of its area", function()
	local a = area("A", 0, 0, 100, 100)
	a.Annex = { X = 0, Z = -100, Width = 100, Depth = 100 }
	Check.eq(MapLayout.contains(a, 20, -120), true, "in the annex")
	Check.eq(MapLayout.contains(a, 20, -151), false, "past the annex")
	local found = MapLayout.at({ a }, -40, -140)
	Check.eq(found and found.Id, "A", "at names the area")
end)

Check.test("an annex touching its own area is not a problem", function()
	local a = area("A", 0, 0, 200, 200)
	a.Annex = { X = 0, Z = -200, Width = 200, Depth = 200 }
	Check.eq(#MapLayout.problems({ a }, BOUNDS, 100), 0)
end)

Check.test("an annex too close to another area is a problem naming both", function()
	local a = area("A", 0, 0, 200, 200)
	a.Annex = { X = 0, Z = -400, Width = 200, Depth = 200 }
	local problems = MapLayout.problems({ a, area("B", 250, -400, 200, 200) }, BOUNDS, 100)
	Check.eq(#problems, 1)
	Check.eq(has(problems, "A") and has(problems, "B"), true)
end)

Check.test("an annex past the bounds is a problem", function()
	local a = area("A", 0, 800, 200, 200)
	a.Annex = { X = 0, Z = 1000, Width = 200, Depth = 200 }
	Check.eq(has(MapLayout.problems({ a }, BOUNDS, 0), "A"), true)
end)

Check.finish("MapLayout")
