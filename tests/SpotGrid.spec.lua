--!strict
local Check = require("./Check")
local SpotGrid = require("../src/shared/SpotGrid")

local function has(list: { any }, item: any): boolean
	return table.find(list, item) ~= nil
end

Check.test("finds what is near, and not what is far", function()
	local grid = SpotGrid.new(40)
	SpotGrid.add(grid, "a", 10, 10)
	SpotGrid.add(grid, "b", 70, 10)
	SpotGrid.add(grid, "c", 500, 500)
	local near = SpotGrid.near(grid, 30, 10, 45)
	Check.eq(has(near, "a"), true, "a")
	Check.eq(has(near, "b"), true, "b")
	Check.eq(has(near, "c"), false, "c")
end)

Check.test("anything within reach is found, across cell edges and below zero", function()
	local grid = SpotGrid.new(40)
	SpotGrid.add(grid, "edge", -41, -79)
	local near = SpotGrid.near(grid, -39, -81, 5)
	Check.eq(has(near, "edge"), true)
end)

Check.test("removed things are not found", function()
	local grid = SpotGrid.new(40)
	SpotGrid.add(grid, "a", 10, 10)
	SpotGrid.add(grid, "b", 12, 12)
	SpotGrid.remove(grid, "a")
	local near = SpotGrid.near(grid, 10, 10, 10)
	Check.eq(has(near, "a"), false, "a")
	Check.eq(has(near, "b"), true, "b")
	SpotGrid.remove(grid, "never added")
end)

Check.test("each thing is found once", function()
	local grid = SpotGrid.new(10)
	SpotGrid.add(grid, "a", 5, 5)
	Check.eq(#SpotGrid.near(grid, 5, 5, 30), 1)
end)

Check.finish("SpotGrid")
