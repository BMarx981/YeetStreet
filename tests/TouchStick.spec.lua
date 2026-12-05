--!strict
local Check = require("./Check")
local TouchStick = require("../src/shared/TouchStick")

local T: TouchStick.Tuning = { StickRadius = 60, StickDeadzone = 0.15 }

Check.test("the thumb on the middle reads nothing", function()
	local steer, pitch = TouchStick.axes(0, 0, T)
	Check.eq(steer, 0, "steer")
	Check.eq(pitch, 0, "pitch")
end)

Check.test("sideways steers, right is positive", function()
	local steer, pitch = TouchStick.axes(60, 0, T)
	Check.near(steer, 1, "full right")
	Check.eq(pitch, 0, "pitch")
	steer = TouchStick.axes(-60, 0, T)
	Check.near(steer, -1, "full left")
end)

Check.test("screen up is positive pitch, like the gamepad's Thumbstick1", function()
	local _, up = TouchStick.axes(0, -60, T)
	Check.near(up, 1, "up")
	local _, down = TouchStick.axes(0, 60, T)
	Check.near(down, -1, "down")
end)

Check.test("small moves inside the deadzone read nothing", function()
	local steer, pitch = TouchStick.axes(9, -9, T)
	Check.eq(steer, 0, "steer")
	Check.eq(pitch, 0, "pitch")
end)

Check.test("past the deadzone it rescales like InputAxes.deadzone", function()
	-- Halfway out is 0.5, which reads (0.5 - 0.15) / 0.85.
	local steer = TouchStick.axes(30, 0, T)
	Check.near(steer, 0.35 / 0.85, "half right")
end)

Check.test("a thumb past the edge reads the same as on the edge", function()
	local steer, pitch = TouchStick.axes(200, 0, T)
	Check.near(steer, 1, "far right")
	Check.eq(pitch, 0, "pitch")
end)

Check.test("a diagonal past the edge keeps its direction", function()
	local steer, pitch = TouchStick.axes(300, -300, T)
	local edge = math.sqrt(0.5)
	local expected = (edge - 0.15) / 0.85
	Check.near(steer, expected, "steer")
	Check.near(pitch, expected, "pitch")
end)

Check.finish("TouchStick")
