--!strict
local Check = require("./Check")
local Layout = require("../src/shared/Layout")

local T: Layout.Tuning = { CompactHeight = 500 }

Check.test("a touch screen gets the phone layout, whatever its size", function()
	Check.eq(Layout.compact(true, 381, T), true, "phone")
	Check.eq(Layout.compact(true, 800, T), true, "tablet")
end)

Check.test("a screen shorter than CompactHeight gets the phone layout without touch", function()
	Check.eq(Layout.compact(false, 499, T), true, "short window")
	Check.eq(Layout.compact(false, 500, T), false, "exactly CompactHeight")
	Check.eq(Layout.compact(false, 1080, T), false, "computer")
end)

Check.finish("Layout")
