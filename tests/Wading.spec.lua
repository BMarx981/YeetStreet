--!strict
local Check = require("./Check")
local Wading = require("../src/shared/Wading")

local T: Wading.Tuning = {
	Soak = 4,
	Lift = 0.7,
	Drag = 0.5,
	RiseDrag = 2,
	TopSpeed = 0.55,
	Jets = 0.4,
	SplashSpeed = 20,
	SplashFull = 100,
	SprayRate = 60,
}

local GRAVITY = 196.2

Check.test("how much of the car is in the water, from its middle's depth", function()
	Check.eq(Wading.share(nil, T), 0, "no water")
	Check.eq(Wading.share(-3, T), 0, "well above the top")
	Check.near(Wading.share(-2, T), 0, "wheels just touching")
	Check.near(Wading.share(0, T), 0.5, "middle at the top")
	Check.near(Wading.share(1, T), 0.75, "most of the way in")
	Check.eq(Wading.share(2, T), 1, "all the way under")
	Check.eq(Wading.share(30, T), 1, "deep down")
end)

Check.test("dry, the water does nothing", function()
	local ax, ay, az = Wading.accel(30, -40, 10, 0, GRAVITY, T)
	Check.eq(ax, 0, "x")
	Check.eq(ay, 0, "y")
	Check.eq(az, 0, "z")
end)

Check.test("under, the water holds up Lift of gravity", function()
	local ax, ay, az = Wading.accel(0, 0, 0, 1, GRAVITY, T)
	Check.near(ax, 0, "x")
	Check.near(ay, 0.7 * GRAVITY, "y")
	Check.near(az, 0, "z")
end)

Check.test("under, the water drags on the car, harder up and down", function()
	local ax, ay, az = Wading.accel(10, -20, -6, 1, GRAVITY, T)
	Check.near(ax, -5, "x")
	Check.near(ay, 0.7 * GRAVITY + 40, "y")
	Check.near(az, 3, "z")
end)

Check.test("half in, half the push", function()
	local ax, ay = Wading.accel(10, 0, 0, 0.5, GRAVITY, T)
	Check.near(ax, -2.5, "x")
	Check.near(ay, 0.35 * GRAVITY, "y")
end)

Check.test("top speed and jets shrink toward their share under water", function()
	Check.eq(Wading.scale(100, 0, T.TopSpeed), 100, "dry")
	Check.near(Wading.scale(100, 1, T.TopSpeed), 55, "under")
	Check.near(Wading.scale(100, 0.5, T.TopSpeed), 77.5, "half in")
	Check.near(Wading.scale(200, 1, T.Jets), 80, "jets under")
end)

Check.test("going into the water fast splashes, harder the faster", function()
	Check.near(Wading.splash(0, 0.3, 50, T), 0.5, "in at 50")
	Check.eq(Wading.splash(0, 0.3, 300, T), 1, "in at 300")
	Check.eq(Wading.splash(0, 0.3, 10, T), 0, "too slow")
	Check.eq(Wading.splash(0.2, 0.5, 80, T), 0, "already in")
	Check.eq(Wading.splash(0, 0, 80, T), 0, "still dry")
end)

Check.test("spray while partly in, more the faster, none dry or under", function()
	Check.near(Wading.spray(0.5, 50, T), 30, "half in at 50")
	Check.near(Wading.spray(0.5, 200, T), 60, "flat out")
	Check.eq(Wading.spray(0, 50, T), 0, "dry")
	Check.eq(Wading.spray(1, 50, T), 0, "under")
end)

Check.finish("Wading")
