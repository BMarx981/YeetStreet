--!strict
local Check = require("./Check")
local Layout = require("../src/shared/Layout")

local T: Layout.Tuning = {
	CompactHeight = 500,
	PadHeight = 500,
	PadMaxScale = 1,
	MinButton = 44,
	CleanFlight = { On = 0.4, Off = 0.6 },
}

Check.test("a touch screen gets the phone layout, whatever its size", function()
	Check.eq(Layout.compact(true, 381, T), true, "phone")
	Check.eq(Layout.compact(true, 800, T), true, "tablet")
end)

Check.test("a screen shorter than CompactHeight gets the phone layout without touch", function()
	Check.eq(Layout.compact(false, 499, T), true, "short window")
	Check.eq(Layout.compact(false, 500, T), false, "exactly CompactHeight")
	Check.eq(Layout.compact(false, 1080, T), false, "computer")
end)

-- A stack with plenty of room, so only the height and MinButton matter.
local function scale(height: number, smallest: number): number
	return Layout.padScale(height, smallest, 100, math.huge, T)
end

Check.test("padScale follows the screen height", function()
	Check.near(scale(500, 56), 1, "at PadHeight")
	Check.near(scale(400, 56), 0.8, "shorter screen")
end)

Check.test("padScale stops at PadMaxScale on tall screens", function()
	Check.near(scale(1000, 56), 1, "tablet")
end)

Check.test("padScale keeps the smallest button at least MinButton", function()
	Check.near(scale(300, 56), 44 / 56, "tiny screen")
	Check.near(scale(300, 56) * 56, 44, "smallest button")
	Check.near(scale(300, 88), 0.6, "floor not reached")
end)

Check.test("padScale shrinks the stack to fit its room", function()
	-- 400 tall scales 0.8, which makes a 304 stack 243: too tall for 220.
	Check.near(Layout.padScale(400, 56, 304, 220, T), 220 / 304, "fits")
	Check.near(Layout.padScale(400, 56, 304, 260, T), 0.8, "already fits")
end)

Check.test("fitting the room wins over MinButton", function()
	-- 338 tall would be held at 44 / 56, but the stack only has 220.
	local s = Layout.padScale(338, 56, 304, 220, T)
	Check.near(s, 220 / 304, "scale")
	Check.eq(s * 56 < 44, true, "smallest button under MinButton")
end)

Check.test("padScale never grows past PadMaxScale to fill the room", function()
	Check.near(Layout.padScale(1000, 56, 304, 900, T), 1, "tablet")
end)

local function run(state: Layout.Flying, airborne: boolean, seconds: number, step: number?): Layout.Flying
	local dt = step or 0.1
	local steps = math.floor(seconds / dt + 0.5)
	for _ = 1, steps do
		state = Layout.stepFlying(state, airborne, dt, T.CleanFlight)
	end
	return state
end

Check.test("stepFlying starts on the ground", function()
	Check.eq(Layout.FLYING_START.flying, false)
	Check.eq(Layout.FLYING_START.held, 0)
end)

Check.test("stepFlying turns on only after On seconds in the air", function()
	local s = run(Layout.FLYING_START, true, 0.3)
	Check.eq(s.flying, false, "0.3 s up")
	s = run(s, true, 0.1)
	Check.eq(s.flying, true, "0.4 s up")
end)

Check.test("a small hop never turns it on", function()
	local s = run(Layout.FLYING_START, true, 0.3)
	s = run(s, false, 0.1)
	s = run(s, true, 0.3)
	Check.eq(s.flying, false, "the touchdown restarts the wait")
end)

Check.test("stepFlying turns off only after Off seconds on the ground", function()
	local s = run(Layout.FLYING_START, true, 1)
	s = run(s, false, 0.5)
	Check.eq(s.flying, true, "0.5 s down")
	s = run(s, false, 0.1)
	Check.eq(s.flying, false, "0.6 s down")
end)

Check.test("a short touchdown in flight keeps it on", function()
	local s = run(Layout.FLYING_START, true, 1)
	s = run(s, false, 0.5)
	s = run(s, true, 0.1)
	s = run(s, false, 0.5)
	Check.eq(s.flying, true, "back in the air restarts the wait")
end)

Check.test("a zero delay flips on the first step", function()
	local now = { On = 0, Off = 0 }
	local s = Layout.stepFlying(Layout.FLYING_START, true, 1 / 60, now)
	Check.eq(s.flying, true, "on")
	s = Layout.stepFlying(s, false, 1 / 60, now)
	Check.eq(s.flying, false, "off")
end)

Check.test("stepFlying leaves the old state alone", function()
	local before = Layout.FLYING_START
	local after = Layout.stepFlying(before, true, 0.2, T.CleanFlight)
	Check.eq(before.held, 0, "old held")
	Check.near(after.held, 0.2, "new held")
end)

Check.finish("Layout")
