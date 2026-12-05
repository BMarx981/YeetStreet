--!strict
local Check = require("./Check")
local Ambience = require("../src/shared/Ambience")

local HEIGHT: Ambience.Height = { Full = 300, Quiet = 900, Least = 0.3 }

Check.test("full volume on the ground and up to Full", function()
	Check.eq(Ambience.heightShare(0, HEIGHT), 1, "ground")
	Check.eq(Ambience.heightShare(300, HEIGHT), 1, "at Full")
end)

Check.test("full volume below the ground, like in a tunnel", function()
	Check.eq(Ambience.heightShare(-40, HEIGHT), 1)
end)

Check.test("Least at Quiet and above", function()
	Check.near(Ambience.heightShare(900, HEIGHT), 0.3, "at Quiet")
	Check.near(Ambience.heightShare(5000, HEIGHT), 0.3, "far above")
end)

Check.test("fades evenly between Full and Quiet", function()
	Check.near(Ambience.heightShare(600, HEIGHT), 0.65, "halfway")
	Check.near(Ambience.heightShare(450, HEIGHT), 0.825, "a quarter up")
end)

Check.finish("Ambience")
