--!strict
local Check = require("./Check")
local TouchStick = require("../src/shared/TouchStick")

local T: TouchStick.Tuning = { StickRadius = 60, StickDeadzone = 0.15 }

Check.test("the thumb on the middle reads nothing", function()
	local steer, throttle = TouchStick.axes(0, 0, T)
	Check.eq(steer, 0, "steer")
	Check.eq(throttle, 0, "throttle")
end)

Check.test("straight sideways only steers, like A or D alone", function()
	local steer, throttle = TouchStick.axes(60, 0, T)
	Check.near(steer, 1, "3 o'clock steer")
	Check.eq(throttle, 0, "3 o'clock throttle")
	steer, throttle = TouchStick.axes(-60, 0, T)
	Check.near(steer, -1, "9 o'clock steer")
	Check.eq(throttle, 0, "9 o'clock throttle")
end)

Check.test("any push up is full gas, like W", function()
	local _, up = TouchStick.axes(0, -60, T)
	Check.eq(up, 1, "12 o'clock")
	local _, partway = TouchStick.axes(0, -20, T)
	Check.eq(partway, 1, "a third of the way up")
	local steer, diagonal = TouchStick.axes(52, -30, T)
	Check.eq(diagonal, 1, "2 o'clock")
	Check.eq(steer > 0, true, "2 o'clock steers right too")
end)

Check.test("any push down is full brake, like S", function()
	local _, down = TouchStick.axes(0, 60, T)
	Check.eq(down, -1, "6 o'clock")
	local steer, diagonal = TouchStick.axes(-52, 30, T)
	Check.eq(diagonal, -1, "8 o'clock")
	Check.eq(steer < 0, true, "8 o'clock steers left too")
end)

Check.test("a push just off sideways stays inside the deadzone band", function()
	-- 3 o'clock with the thumb 5 points high: 5 / 60 is under 0.15.
	local steer, throttle = TouchStick.axes(60, -5, T)
	Check.eq(throttle, 0, "no gas")
	Check.eq(steer > 0.9, true, "still steering")
end)

Check.test("small moves inside the deadzone read nothing", function()
	local steer, throttle = TouchStick.axes(9, -9, T)
	Check.eq(steer, 0, "steer")
	Check.eq(throttle, 0, "throttle")
end)

Check.test("steer rescales past the deadzone like InputAxes.deadzone", function()
	-- Halfway out is 0.5, which reads (0.5 - 0.15) / 0.85.
	local steer = TouchStick.axes(30, 0, T)
	Check.near(steer, 0.35 / 0.85, "half right")
end)

Check.test("a thumb past the edge reads the same as on the edge", function()
	local steer, throttle = TouchStick.axes(200, 0, T)
	Check.near(steer, 1, "far right")
	Check.eq(throttle, 0, "throttle")
	steer, throttle = TouchStick.axes(300, -300, T)
	Check.near(steer, (math.sqrt(0.5) - 0.15) / 0.85, "far up right steer")
	Check.eq(throttle, 1, "far up right throttle")
end)

Check.finish("TouchStick")
