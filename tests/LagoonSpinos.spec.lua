--!strict
local Check = require("./Check")
local Lagoon = require("../src/shared/Lagoon")
local LagoonSpinos = require("../src/shared/LagoonSpinos")

local RECT = { MinX = -1000, MaxX = 1000, MinZ = -500, MaxZ = 500 }

local LAGOON: Lagoon.Tuning = {
	Seed = 5,
	Surface = -1,
	Shore = 12,
	River = {
		Points = { { X = -800, Z = 0 }, { X = -300, Z = 0 }, { X = 200, Z = 0 } },
		Step = 20,
		BedHalf = 18,
		Bank = 14,
		Depth = 5,
	},
	Lake = { X = 500, Z = 0, Radius = 200, Depth = 51 },
	Bumps = { Count = 0, Gap = 60, MinRadius = 20, MaxRadius = 50, MinHeight = 2, MaxHeight = 7, Clear = 20 },
}

local T: LagoonSpinos.Tuning = { Bank = 60, HomeIn = 14, Sink = 40 }

-- The park's middle at (1000, 2000), its floor at 0.1.
local AREA = { X = 1000, Z = 2000 }
local FLOOR = 0.1

local shape = Lagoon.shape(LAGOON, RECT)

Check.test("its ground is the lagoon, in the world", function()
	local territory = LagoonSpinos.territory(shape, T, AREA, FLOOR)
	Check.eq(territory.rect.MinX, 0, "min x")
	Check.eq(territory.rect.MaxX, 2000, "max x")
	Check.eq(territory.rect.MinZ, 1500, "min z")
	Check.eq(territory.rect.MaxZ, 2500, "max z")
	Check.eq(territory.floor, FLOOR)
	Check.eq(#territory.keepOut, 0, "nothing kept out")
end)

Check.test("its zone runs Bank past the river's banks and the lake's rim", function()
	local territory = LagoonSpinos.territory(shape, T, AREA, FLOOR)
	local zone = territory.zone :: { any }
	Check.eq(#zone, #shape.river, "a line per stretch of river and one for the lake")
	Check.eq(zone[1].Radius, 18 + 14 + 60, "river")
	Check.eq(zone[1].AX, 1000 - 800, "shifted into the world")
	Check.eq(zone[1].AZ, 2000, "shifted into the world")
	local lake = zone[#zone]
	Check.eq(lake.Radius, 200 + 60, "lake")
	Check.eq(lake.AX, 1500, "lake's middle")
end)

Check.test("its home is the water, HomeIn inside the banks' tops and the rim", function()
	local territory = LagoonSpinos.territory(shape, T, AREA, FLOOR)
	local home = territory.home :: { any }
	Check.eq(home[1].Radius, 18, "river")
	Check.eq(home[#home].Radius, 200 - 14, "lake")
end)

Check.test("in the water its feet sink Sink under the water's top", function()
	Check.eq(LagoonSpinos.hips(shape, T, 500, 0), -1 - 40, "lake")
	Check.eq(LagoonSpinos.hips(shape, T, -500, 0), -1 - 40, "river")
end)

Check.test("out of the water its feet are on the ground", function()
	Check.eq(LagoonSpinos.hips(shape, T, -500, 300), 0, "grass")
	local bank = LagoonSpinos.hips(shape, T, -500, 30)
	Check.eq(bank > -1 and bank <= 0, true, `a bank above the water at {bank}`)
end)

Check.finish("LagoonSpinos")
