--!strict
local Check = require("./Check")
local LoadFlight = require("../src/first/LoadFlight")

Check.test("no stages done is 0", function()
	Check.eq(LoadFlight.done({}), 0)
end)

Check.test("every stage done is 1", function()
	Check.near(LoadFlight.done({ Game = true, Save = true, Car = true }), 1)
end)

Check.test("each stage adds its own weight", function()
	Check.near(LoadFlight.done({ Game = true }), LoadFlight.Weights.Game)
	Check.near(LoadFlight.done({ Save = true, Car = true }), LoadFlight.Weights.Save + LoadFlight.Weights.Car)
end)

Check.test("the weights add up to 1", function()
	local sum = 0
	for _, weight in LoadFlight.Weights do
		sum += weight
	end
	Check.near(sum, 1)
end)

Check.test("the goal starts where the finished stages are", function()
	Check.near(LoadFlight.goal(0, 0), 0)
	Check.near(LoadFlight.goal(0.6, 0), 0.6)
end)

Check.test("the goal creeps forward while a stage is still loading", function()
	local early = LoadFlight.goal(0.6, 1)
	local later = LoadFlight.goal(0.6, 5)
	Check.eq(early > 0.6, true, "creeps past the finished stages")
	Check.eq(later > early, true, "keeps creeping")
end)

Check.test("creeping alone never lands the car", function()
	Check.eq(LoadFlight.goal(0, 1000) < 1, true, "from nothing")
	Check.eq(LoadFlight.goal(0.85, 1000) < 1, true, "from the last stage")
	Check.eq(LoadFlight.goal(0, 1000) <= LoadFlight.CreepShare + 1e-9, true, "keeps to its share of what is left")
end)

Check.test("the goal is 1 once every stage is done", function()
	Check.near(LoadFlight.goal(1, 0), 1)
	Check.near(LoadFlight.goal(1, 30), 1)
end)

Check.test("the shown progress moves toward the goal", function()
	local shown = LoadFlight.step(0.2, 0.6, 0.1)
	Check.eq(shown > 0.2 and shown < 0.6, true)
end)

Check.test("the shown progress never goes back", function()
	Check.near(LoadFlight.step(0.5, 0.3, 0.1), 0.5)
end)

Check.test("the shown progress snaps to 1 when it is close", function()
	Check.near(LoadFlight.step(0.999, 1, 0.1), 1)
end)

Check.test("the shown progress never passes the goal", function()
	Check.eq(LoadFlight.step(0, 0.4, 100) <= 0.4, true)
end)

Check.test("the car is on the ramp at 0 and on the pad at 1", function()
	local x0, y0 = LoadFlight.arc(0, 600, 200)
	local x1, y1 = LoadFlight.arc(1, 600, 200)
	Check.near(x0, 0, "start x")
	Check.near(y0, 0, "start height")
	Check.near(x1, 600, "end x")
	Check.near(y1, 0, "end height")
end)

Check.test("the car is at the top of the arc halfway", function()
	local x, y = LoadFlight.arc(0.5, 600, 200)
	Check.near(x, 300)
	Check.near(y, 200)
end)

Check.test("the car noses up on the way up and down on the way down", function()
	local _, _, up = LoadFlight.arc(0.1, 600, 200)
	local _, _, top = LoadFlight.arc(0.5, 600, 200)
	local _, _, down = LoadFlight.arc(0.9, 600, 200)
	-- Roblox rotation is clockwise, so nose up is negative.
	Check.eq(up < 0, true, "nose up")
	Check.near(top, 0, "level at the top")
	Check.eq(down > 0, true, "nose down")
	Check.near(up, -down, "same tilt both ways")
end)

Check.test("the tilt follows the arc's slope", function()
	local _, _, tilt = LoadFlight.arc(0, 400, 100)
	-- Slope at the start is 4 * height / width = 1, so 45 degrees nose up.
	Check.near(tilt, -45)
end)

Check.test("progress outside 0 to 1 stays on the arc's ends", function()
	local x, y = LoadFlight.arc(1.5, 600, 200)
	Check.near(x, 600)
	Check.near(y, 0)
end)

Check.test("tips change every few seconds and wrap around", function()
	Check.eq(LoadFlight.tip(0, 3), 1)
	Check.eq(LoadFlight.tip(LoadFlight.TipSeconds - 0.01, 3), 1)
	Check.eq(LoadFlight.tip(LoadFlight.TipSeconds, 3), 2)
	Check.eq(LoadFlight.tip(LoadFlight.TipSeconds * 3, 3), 1)
end)

Check.test("no tips means no tip", function()
	Check.eq(LoadFlight.tip(10, 0), nil)
end)

Check.test("each preferred input picks its tips", function()
	Check.eq(LoadFlight.kind("Touch"), "Touch")
	Check.eq(LoadFlight.kind("Gamepad"), "Pad")
	Check.eq(LoadFlight.kind("KeyboardAndMouse"), "Keys")
end)

Check.test("anything else gets the keyboard tips", function()
	Check.eq(LoadFlight.kind("SomethingNew"), "Keys")
end)

Check.test("every input has the same number of tips", function()
	local count = #LoadFlight.Tips.Keys
	Check.eq(count > 0, true, "has tips")
	Check.eq(#LoadFlight.Tips.Touch, count, "touch")
	Check.eq(#LoadFlight.Tips.Pad, count, "gamepad")
end)

Check.test("tips are short enough for a phone", function()
	for kind, tips in LoadFlight.Tips do
		for i, tip in tips do
			Check.eq(#tip <= LoadFlight.TipLength, true, `{kind} tip {i} is {#tip} long`)
		end
	end
end)

Check.test("touch and gamepad tips never name keyboard keys", function()
	for _, kind in { "Touch", "Pad" } do
		for _, tip in LoadFlight.Tips[kind] do
			Check.eq(string.find(tip, "SHIFT", 1, true), nil, tip)
			Check.eq(string.find(tip, "Q and E", 1, true), nil, tip)
			Check.eq(string.find(tip, "Press R", 1, true), nil, tip)
		end
	end
end)

Check.test("tip text is escaped for rich text", function()
	Check.eq(LoadFlight.escape("Roll with ROLL < and >"), "Roll with ROLL &lt; and &gt;")
	Check.eq(LoadFlight.escape("Salt & pepper"), "Salt &amp; pepper")
	Check.eq(LoadFlight.escape("<&>"), "&lt;&amp;&gt;")
	Check.eq(LoadFlight.escape("Plain"), "Plain")
end)

Check.test("SKIP shows after 5 seconds", function()
	Check.eq(LoadFlight.showSkip(4.9), false)
	Check.eq(LoadFlight.showSkip(5), true)
end)

Check.test("the screen gives up after 20 seconds", function()
	Check.eq(LoadFlight.timedOut(19.9), false)
	Check.eq(LoadFlight.timedOut(20), true)
end)

Check.finish("LoadFlight")
