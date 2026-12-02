--!strict
local Check = require("./Check")
local DinoBump = require("../src/shared/DinoBump")

-- Facing -Z (heading 0): its front 17 ahead toward -Z, its back 12 behind.
local BODY: DinoBump.Body = { x = 0, z = 0, heading = 0, floor = 0, Front = 17, Back = 12, Radius = 10, Height = 20 }

local function parked(x: number, y: number, z: number): boolean
	return DinoBump.hits(BODY, x, y, z, x, y, z)
end

Check.test("a car beside its body within Radius hits it, further out misses", function()
	Check.eq(parked(9, 2, 0), true, "beside the middle")
	Check.eq(parked(-9, 2, -15), true, "beside the head")
	Check.eq(parked(11, 2, 0), false, "past Radius")
end)

Check.test("its body runs Front ahead and Back behind along its heading", function()
	Check.eq(parked(0, 2, -17 - 9), true, "just past the snout")
	Check.eq(parked(0, 2, -17 - 11), false, "well past the snout")
	Check.eq(parked(0, 2, 12 + 9), true, "just past the back")
	Check.eq(parked(0, 2, 12 + 11), false, "well past the back")
	local turned = table.clone(BODY)
	turned.heading = math.pi / 2 -- facing -X
	Check.eq(DinoBump.hits(turned, -17 - 9, 2, 0, -17 - 9, 2, 0), true, "ahead when turned")
	Check.eq(DinoBump.hits(turned, 0, 2, -17 - 9, 0, 2, -17 - 9), false, "beside when turned")
end)

Check.test("a fast car crossing it between steps still hits", function()
	Check.eq(DinoBump.hits(BODY, -60, 2, 0, 60, 2, 0), true, "through the middle")
	Check.eq(DinoBump.hits(BODY, -60, 2, 40, 60, 2, 40), false, "behind it")
end)

Check.test("a car flying over it misses, one coming down onto it hits", function()
	Check.eq(parked(0, 20 + 11, 0), false, "over its top")
	Check.eq(DinoBump.hits(BODY, -60, 40, 0, 60, 40, 0), false, "flying over")
	Check.eq(DinoBump.hits(BODY, 0, 40, 0, 0, 5, 0), true, "landing on it")
end)

Check.finish("DinoBump")
