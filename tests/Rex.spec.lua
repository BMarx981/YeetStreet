--!strict
local Check = require("./Check")
local Rex = require("../src/shared/Rex")
local Rng = require("../src/shared/Rng")
local Scatter = require("../src/shared/Scatter")

local TUNING: Rex.Tuning = {
	WalkSpeed = 20,
	RunSpeed = 70,
	Accel = 60,
	TurnRate = 60,
	Sight = 300,
	Lose = 450,
	RoamRadius = 400,
	GoalReach = 20,
	GoalTime = 30,
	Body = 50,
	Neck = 30,
	Reach = 110,
	BiteHeight = 110,
	Cone = 45,
	WindUp = 0.6,
	AirWindUp = 0.2,
	Snap = 0.2,
	Recover = 1,
	Grip = 1.5,
	EscapeJets = 0.6,
	SlipChance = 0.3,
	Bite = 14,
	AirHeight = 8,
	Gravity = 130,
}

local CIRCLE: Scatter.Line = { AX = 400, AZ = 0, BX = 400, BZ = 0, Radius = 150 }

local TERRITORY: Rex.Territory = {
	rect = { MinX = -5000, MaxX = 5000, MinZ = -5000, MaxZ = 5000 },
	keepOut = { CIRCLE },
	floor = 0,
}

local DT = 1 / 60
local GROUND = 2 -- a parked car's hull height

local function car(id: string, x: number, y: number, z: number, vx: number?, vy: number?, vz: number?): Rex.Car
	return { id = id, x = x, y = y, z = z, vx = vx or 0, vy = vy or 0, vz = vz or 0 }
end

-- Moves each car on by its speed, falling if it is in the air.
local function drive(cars: { Rex.Car }, dt: number)
	for _, c in cars do
		c.x += c.vx * dt
		c.z += c.vz * dt
		if c.y > TUNING.AirHeight or c.vy ~= 0 then
			c.vy -= TUNING.Gravity * dt
			c.y += c.vy * dt
		end
	end
end

-- Steps for `seconds`, calling `each` after every step. Returns the id of the
-- first car caught and when, if any.
local function run(
	s: Rex.State,
	cars: { Rex.Car },
	seconds: number,
	territory: Rex.Territory?,
	each: ((t: number) -> ())?
): (any?, number?)
	local rng = Rng.new(5)
	local caught, at = nil, nil
	for i = 1, math.floor(seconds / DT + 0.5) do
		local id = Rex.step(s, cars, territory or TERRITORY, rng, DT, TUNING)
		if id ~= nil and caught == nil then
			caught, at = id, i * DT
		end
		drive(cars, DT)
		if each then
			each(i * DT)
		end
	end
	return caught, at
end

Check.test("a new rex stands where it is put, roaming", function()
	local s = Rex.new(10, -20, math.rad(30))
	Check.eq(s.mode, "roam", "mode")
	Check.eq(s.x, 10, "x")
	Check.eq(s.z, -20, "z")
	Check.near(s.heading, math.rad(30), "heading")
	Check.eq(s.speed, 0, "speed")
end)

Check.test("forward faces -Z at heading 0 and turns left as heading grows", function()
	local fx, fz = Rex.forward(0)
	Check.near(fx, 0, "x at 0")
	Check.near(fz, -1, "z at 0")
	fx, fz = Rex.forward(math.pi / 2)
	Check.near(fx, -1, "x at 90")
	Check.near(fz, 0, "z at 90")
end)

Check.test("roaming walks no faster than WalkSpeed and stays in its territory, clear of keep-outs", function()
	local territory: Rex.Territory = {
		rect = { MinX = -600, MaxX = 600, MinZ = -600, MaxZ = 600 },
		keepOut = { CIRCLE },
		floor = 0,
	}
	local s = Rex.new(0, 0, 0)
	local farthest = 0
	run(s, {}, 300, territory, function()
		Check.eq(s.speed <= TUNING.WalkSpeed + 1e-6, true, `speed {s.speed}`)
		Check.eq(s.x >= -550 - 1e-6 and s.x <= 550 + 1e-6, true, `x {s.x}`)
		Check.eq(s.z >= -550 - 1e-6 and s.z <= 550 + 1e-6, true, `z {s.z}`)
		local clear = Scatter.distanceTo(CIRCLE, s.x, s.z)
		Check.eq(clear >= CIRCLE.Radius + TUNING.Body - 1e-6, true, `only {clear} from the keep-out`)
		farthest = math.max(farthest, math.sqrt(s.x * s.x + s.z * s.z))
	end)
	Check.eq(farthest > 200, true, `wandered only {farthest}`)
end)

Check.test("the same seed roams the same way", function()
	local a, b = Rex.new(0, 0, 0), Rex.new(0, 0, 0)
	run(a, {}, 30)
	run(b, {}, 30)
	Check.eq(a.x, b.x, "x")
	Check.eq(a.z, b.z, "z")
end)

Check.test("it chases the nearest car on the ground within Sight", function()
	local s = Rex.new(0, 0, 0)
	Rex.step(s, { car("far", -250, GROUND, 0), car("near", 0, GROUND, 200) }, TERRITORY, Rng.new(1), DT, TUNING)
	Check.eq(s.mode, "chase", "mode")
	Check.eq(s.target, "near", "target")

	local alone = Rex.new(0, 0, 0)
	Rex.step(alone, { car("away", 0, GROUND, 350) }, TERRITORY, Rng.new(1), DT, TUNING)
	Check.eq(alone.mode, "roam", "a car past Sight")
end)

Check.test("it never hunts a car in the air, in a keep-out, or outside its territory", function()
	local s = Rex.new(200, 0, 0)
	local cars = {
		car("flying", 200, 50, 150), -- behind it, so out of its jaws' reach too
		car("in keep-out", 400, GROUND, 0),
		car("outside", 200, GROUND, -150),
	}
	local territory: Rex.Territory = {
		rect = { MinX = -5000, MaxX = 5000, MinZ = -100, MaxZ = 5000 },
		keepOut = { CIRCLE },
		floor = 0,
	}
	run(s, cars, 0.5, territory)
	Check.eq(s.mode, "roam", "mode")
	Check.eq(s.target, nil, "target")
end)

Check.test("chasing, it turns at most TurnRate a second and runs no faster than RunSpeed", function()
	local s = Rex.new(0, 0, 0)
	local cars = { car("behind", 0, GROUND, 250) }
	local last = s.heading
	run(s, cars, 2, nil, function()
		local turned = math.abs((s.heading - last + math.pi) % (2 * math.pi) - math.pi)
		Check.eq(turned <= math.rad(TUNING.TurnRate) * DT + 1e-9, true, `turned {math.deg(turned)} in a step`)
		Check.eq(s.speed <= TUNING.RunSpeed + 1e-6, true, `speed {s.speed}`)
		last = s.heading
	end)
	Check.eq(s.mode, "chase", "still chasing")
	Check.near(math.abs(s.heading), math.rad(120), "turned 120 in 2 s", 1e-6)
end)

Check.test("a car driving away faster than RunSpeed gets away", function()
	local s = Rex.new(0, 0, 0)
	local cars = { car("quick", 0, GROUND, -200, 0, 0, -80) }
	run(s, cars, 60)
	Check.eq(s.mode, "roam", "gave up")
	Check.eq(s.target, nil, "no target")
	Check.eq(math.abs(cars[1].z - s.z) > TUNING.Lose, true, "left behind")
end)

Check.test("a parked car in front of its jaws is caught after WindUp + Snap", function()
	local s = Rex.new(0, 0, 0)
	local caught, at = run(s, { car("parked", 0, GROUND, -80) }, 1.5)
	Check.eq(caught, "parked", "caught")
	Check.near(at :: number, TUNING.WindUp + TUNING.Snap, "when", 3 * DT)
	Check.eq(s.mode, "hold", "holds it after a catch")
	Check.near(s.jawX, 0, "jaw x")
	Check.near(s.jawY, GROUND, "jaw y")
	Check.near(s.jawZ, -80, "jaw z")
end)

Check.test("it bites where a moving car is going to be", function()
	local s = Rex.new(0, 0, 0)
	local caught = run(s, { car("passing", -60, GROUND, -80, 40, 0, 0) }, 1.5)
	Check.eq(caught, "passing", "caught")
	Check.near(s.jawX, -60 + 40 * (TUNING.WindUp + TUNING.Snap), "led the car", 1)
end)

Check.test("a car that gets out of the way during the wind-up is missed", function()
	local s = Rex.new(0, 0, 0)
	local cars = { car("dodger", 0, GROUND, -80) }
	Rex.step(s, cars, TERRITORY, Rng.new(1), DT, TUNING)
	Check.eq(s.mode, "lunge", "lunges")
	cars[1].vx = 80
	local caught = run(s, cars, TUNING.WindUp + TUNING.Snap + 0.05)
	Check.eq(caught, nil, "missed")
	Check.eq(s.mode, "recover", "recovers")
end)

Check.test("it never lunges at a car beside or behind it", function()
	local s = Rex.new(0, 0, 0)
	local caught = run(s, { car("beside", 90, GROUND, 0), car("behind", 0, GROUND, 60) }, 0.5)
	Check.eq(caught, nil, "caught")
	Check.eq(s.mode, "chase", "chases instead")
end)

Check.test("it snaps a car flying low past its head", function()
	local s = Rex.new(0, 0, 0)
	local caught = run(s, { car("low", -150, 60, -70, 150, 0, 0) }, 2)
	Check.eq(caught, "low", "caught")
end)

Check.test("a car flying high over its head is safe", function()
	local s = Rex.new(0, 0, 0)
	local caught = run(s, { car("high", -150, 300, -70, 150, 0, 0) }, 1.2)
	Check.eq(caught, nil, "caught")
	Check.eq(s.mode, "roam", "mode")
end)

Check.test("after a catch it holds still, ignoring cars, until let go", function()
	local s = Rex.new(0, 0, 0)
	local cars = { car("parked", 0, GROUND, -80), car("another", 0, GROUND, -60) }
	run(s, cars, TUNING.WindUp + TUNING.Snap + 0.1)
	Check.eq(s.mode, "hold", "holds")
	local x, z = s.x, s.z
	local again = run(s, cars, 10, nil, function()
		Check.eq(s.mode, "hold", "still holding")
		Check.eq(s.x, x, "x while holding")
		Check.eq(s.z, z, "z while holding")
		Check.eq(s.speed, 0, "speed while holding")
	end)
	Check.eq(again, nil, "caught while holding")
end)

Check.test("let go, it rests for the seconds given, ignoring cars, then hunts again", function()
	local s = Rex.new(0, 0, 0)
	local cars = { car("parked", 0, GROUND, -80) }
	run(s, cars, TUNING.WindUp + TUNING.Snap + 0.1)
	Rex.letGo(s, 3)
	Check.eq(s.mode, "rest", "rests")
	local again = run(s, cars, 3 - 0.05, nil, function()
		Check.eq(s.mode, "rest", "still resting")
	end)
	Check.eq(again, nil, "caught while resting")
	run(s, cars, 0.2)
	Check.eq(s.mode ~= "rest", true, "hunting again")
end)

Check.test("provoked by a car, it goes after that car, even one it would not have spotted", function()
	for _, mode in { "roam", "rest", "recover" } do
		local s = Rex.new(0, 0, 0)
		if mode == "rest" then
			Rex.letGo(s, 10)
		elseif mode == "recover" then
			s.mode = "recover"
		end
		local far = car("far", 0, GROUND, -(TUNING.Sight + 50))
		Rex.provoke(s, "far")
		Check.eq(s.mode, "chase", mode)
		Check.eq(s.target, "far", mode)
		local start = (far.x - s.x) ^ 2 + (far.z - s.z) ^ 2
		run(s, { far }, 1)
		Check.eq((far.x - s.x) ^ 2 + (far.z - s.z) ^ 2 < start, true, `{mode}: closer`)
	end
end)

Check.test("provoked while it holds a car or lunges, it carries on", function()
	local s = Rex.new(0, 0, 0)
	local cars = { car("parked", 0, GROUND, -80) }
	run(s, cars, TUNING.WindUp + TUNING.Snap + 0.1)
	Check.eq(s.mode, "hold")
	Rex.provoke(s, "other")
	Check.eq(s.mode, "hold", "still holding")
	local t = Rex.new(0, 0, 0)
	run(t, { car("parked", 0, GROUND, -80) }, 0.1)
	Check.eq(t.mode, "lunge")
	Rex.provoke(t, "other")
	Check.eq(t.mode, "lunge", "still lunging")
end)

Check.test("held, a car slips free with EscapeJets seconds of jets in the grip", function()
	Check.eq(Rex.grip(0.5, 0.2, false, TUNING), "hold", "too few jets yet")
	Check.eq(Rex.grip(0.9, TUNING.EscapeJets, false, TUNING), "slip", "enough jets")
	Check.eq(Rex.grip(TUNING.Grip, TUNING.EscapeJets - 0.01, false, TUNING), "chew", "jets too late")
end)

Check.test("held, a car that rolled a slip drops at the end of the grip, otherwise it is chewed", function()
	Check.eq(Rex.grip(TUNING.Grip - 0.01, 0, true, TUNING), "hold", "slipping, still in the grip")
	Check.eq(Rex.grip(TUNING.Grip, 0, true, TUNING), "slip", "slips")
	Check.eq(Rex.grip(TUNING.Grip, 0, false, TUNING), "chew", "chewed")
end)

Check.test("a roll under SlipChance slips", function()
	Check.eq(Rex.slips(TUNING.SlipChance - 0.01, TUNING), true, "under")
	Check.eq(Rex.slips(TUNING.SlipChance, TUNING), false, "at")
	Check.eq(Rex.slips(0.99, TUNING), false, "over")
end)

Check.test("chasing a car past a keep-out, it goes round, never in, and catches it", function()
	local small: Scatter.Line = { AX = 400, AZ = 0, BX = 400, BZ = 0, Radius = 60 }
	local territory: Rex.Territory = { rect = TERRITORY.rect, keepOut = { small }, floor = 0 }
	local s = Rex.new(250, 0, math.rad(-90)) -- facing +X, straight at it
	local caught = run(s, { car("beyond", 520, GROUND, 0) }, 20, territory, function()
		local clear = Scatter.distanceTo(small, s.x, s.z)
		Check.eq(clear >= small.Radius + TUNING.Body - 1e-6, true, `only {clear} from the keep-out`)
	end)
	Check.eq(caught, "beyond", "caught")
end)

-- Downtown's shape: an avenue down the middle and two cross streets.
local AVENUE: Rex.Rect = { MinX = -80, MaxX = 80, MinZ = -1800, MaxZ = 150 }
local UPPER: Rex.Rect = { MinX = -900, MaxX = 900, MinZ = -650, MaxZ = -550 }
local LOWER: Rex.Rect = { MinX = -900, MaxX = 900, MinZ = -1450, MaxZ = -1350 }
local CITY: Rex.Territory = {
	rect = { MinX = -1000, MaxX = 1000, MinZ = -1800, MaxZ = 150 },
	keepOut = {},
	floor = 0,
	streets = { AVENUE, UPPER, LOWER },
}
local STREET_TUNING = table.clone(TUNING)
STREET_TUNING.Body = 20
STREET_TUNING.Sight = 1000
STREET_TUNING.Lose = 1500

local function onStreet(x: number, z: number): boolean
	for _, r in { AVENUE, UPPER, LOWER } do
		local clear = STREET_TUNING.Body - 1e-6
		if x >= r.MinX + clear and x <= r.MaxX - clear and z >= r.MinZ + clear and z <= r.MaxZ - clear then
			return true
		end
	end
	return false
end

-- Steps on Downtown's streets for `seconds`, checking it never leaves them.
local function runStreets(s: Rex.State, cars: { Rex.Car }, seconds: number): (any?, number?)
	local rng = Rng.new(5)
	for i = 1, math.floor(seconds / DT + 0.5) do
		local id = Rex.step(s, cars, CITY, rng, DT, STREET_TUNING)
		Check.eq(onStreet(s.x, s.z), true, `off the streets at {math.floor(s.x)}, {math.floor(s.z)}`)
		if id ~= nil then
			return id, i * DT
		end
		drive(cars, DT)
	end
	return nil, nil
end

Check.test("on streets, roaming keeps its Body inside them", function()
	local s = Rex.new(0, -1000, 0)
	runStreets(s, {}, 300)
end)

Check.test("chasing a car round a corner, it turns at the crossing and catches it", function()
	local s = Rex.new(0, -1000, 0) -- on the avenue facing up it
	local caught = runStreets(s, { car("corner", 500, GROUND, -600) }, 60)
	Check.eq(caught, "corner")
end)

Check.test("a car on the other cross street is reached by the avenue, not through the block", function()
	local s = Rex.new(500, -600, math.rad(180)) -- on the upper street facing +Z
	local caught = runStreets(s, { car("beyond", 500, GROUND, -1400) }, 60)
	Check.eq(caught, "beyond")
end)

Check.test("on streets, it never hunts a car off them", function()
	local s = Rex.new(0, -1000, 0)
	runStreets(s, { car("roof", 300, GROUND, -1000) }, 5)
	Check.eq(s.target, nil)
end)

-- A river along z = 0: it may come out to 120 from the middle line (the
-- water and a band of bank), and is at home within 40 (the water).
local RIVER_ZONE: Scatter.Line = { AX = -1000, AZ = 0, BX = 1000, BZ = 0, Radius = 120 }
local RIVER_HOME: Scatter.Line = { AX = -1000, AZ = 0, BX = 1000, BZ = 0, Radius = 40 }
local WATER: Rex.Territory = {
	rect = { MinX = -5000, MaxX = 5000, MinZ = -5000, MaxZ = 5000 },
	keepOut = {},
	floor = 0,
	zone = { RIVER_ZONE },
	home = { RIVER_HOME },
}

Check.test("with a zone, it never leaves it, roaming", function()
	local s = Rex.new(0, 0, 0)
	run(s, {}, 120, WATER, function()
		Check.eq(math.abs(s.z) <= 120 + 1e-6, true, `out at {s.z}`)
		Check.eq(math.abs(s.x) <= 1000 + 120, true, `past the end at {s.x}`)
	end)
end)

Check.test("with a home, it roams only in it", function()
	local s = Rex.new(0, 0, 0)
	local most = 0
	run(s, {}, 120, WATER, function()
		most = math.max(most, math.abs(s.goalZ))
	end)
	Check.eq(most <= 40, true, `a goal at {most} from the middle`)
end)

Check.test("it hunts a car on the bank in its zone, but not one past it", function()
	local s = Rex.new(0, 0, 0)
	run(s, { car("bank", 150, GROUND, 90) }, 0.5, WATER)
	Check.eq(s.target, "bank", "on the bank")
	local t = Rex.new(0, 0, 0)
	run(t, { car("field", 150, GROUND, 160) }, 0.5, WATER)
	Check.eq(t.target, nil, "past the zone")
end)

Check.test("it comes out after a car, and goes back home once it gets away", function()
	-- Facing the bank, after a car driving off along it faster than it runs.
	local s = Rex.new(0, 0, math.pi)
	local cars = { car("bank", 200, GROUND, 100, 90, 0, 0) }
	local most = 0
	run(s, cars, 3, WATER, function()
		most = math.max(most, s.z)
	end)
	Check.eq(s.target, "bank", "hunting it")
	Check.eq(most > 40, true, `it came out to {most}`)
	cars[1].z = 400
	run(s, cars, 20, WATER)
	Check.eq(s.mode, "roam", "gave up")
	Check.eq(math.abs(s.z) <= 40, true, `back in the water at {s.z}`)
end)

Check.test("without a zone or home, nothing changes", function()
	local s = Rex.new(0, 0, 0)
	run(s, {}, 60, TERRITORY, function()
		Check.eq(s.x >= -5000 and s.x <= 5000, true)
	end)
end)

Check.finish("Rex")
