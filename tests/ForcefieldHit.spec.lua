--!strict
local Check = require("./Check")
local ForcefieldHit = require("../src/shared/ForcefieldHit")

local T: ForcefieldHit.Tuning = {
	MinStrength = 20,
	FullStrength = 120,
	MinRadius = 10,
	MaxRadius = 40,
	MinOpacity = 0.3,
	MaxOpacity = 0.9,
}

Check.test("the softest hit that shows makes the smallest, faintest burst", function()
	local burst = ForcefieldHit.burst(20, T)
	Check.near(burst.radius, 10)
	Check.near(burst.opacity, 0.3)
end)

Check.test("a full strength hit spreads the whole 40 studs", function()
	local burst = ForcefieldHit.burst(120, T)
	Check.near(burst.radius, 40)
	Check.near(burst.opacity, 0.9)
end)

Check.test("harder hits spread further in between", function()
	local burst = ForcefieldHit.burst(70, T)
	Check.near(burst.radius, 25)
	Check.near(burst.opacity, 0.6)
end)

Check.test("hits past full strength stop at the biggest burst", function()
	Check.near(ForcefieldHit.burst(500, T).radius, 40)
end)

Check.test("hits under the minimum still make the smallest burst", function()
	Check.near(ForcefieldHit.burst(5, T).radius, 10)
end)

Check.finish("ForcefieldHit")
