--!strict
local Check = require("./Check")
local Grazer = require("../src/shared/Grazer")
local Rex = require("../src/shared/Rex")
local Rng = require("../src/shared/Rng")
local Scatter = require("../src/shared/Scatter")

local TUNING: Grazer.Tuning = {
	WalkSpeed = 12,
	RunSpeed = 45,
	Accel = 40,
	TurnRate = 90,
	Sight = 150,
	Calm = 300,
	RoamRadius = 300,
	GoalReach = 20,
	GoalTime = 30,
	Body = 20,
	AirHeight = 8,
	StumbleTime = 1.5,
	FleeAhead = 120,
}

local CIRCLE: Scatter.Line = { AX = 400, AZ = 0, BX = 400, BZ = 0, Radius = 150 }

local TERRITORY: Rex.Territory = {
	rect = { MinX = -1000, MaxX = 1000, MinZ = -1000, MaxZ = 1000 },
	keepOut = { CIRCLE },
	floor = 0,
}

local DT = 1 / 60
local GROUND = 2 -- a parked car's hull height

local function car(id: string, x: number, y: number, z: number, vx: number?, vz: number?): Rex.Car
	return { id = id, x = x, y = y, z = z, vx = vx or 0, vy = 0, vz = vz or 0 }
end

-- Steps for `seconds`, moving each car on by its speed, and calls `each`
-- after every step.
local function run(s: Grazer.State, cars: { Rex.Car }, seconds: number, each: ((t: number) -> ())?)
	local rng = Rng.new(5)
	for i = 1, math.floor(seconds / DT + 0.5) do
		Grazer.step(s, cars, TERRITORY, rng, DT, TUNING)
		for _, c in cars do
			c.x += c.vx * DT
			c.z += c.vz * DT
		end
		if each then
			each(i * DT)
		end
	end
end

local function away(s: Grazer.State, c: Rex.Car): number
	return math.sqrt((s.x - c.x) ^ 2 + (s.z - c.z) ^ 2)
end

-- Whether x, z is in the territory with its Body clear of every edge.
local function clear(x: number, z: number): boolean
	local r = TERRITORY.rect
	if x < r.MinX + TUNING.Body - 1e-6 or x > r.MaxX - TUNING.Body + 1e-6 then
		return false
	end
	if z < r.MinZ + TUNING.Body - 1e-6 or z > r.MaxZ - TUNING.Body + 1e-6 then
		return false
	end
	return (x - CIRCLE.AX) ^ 2 + (z - CIRCLE.AZ) ^ 2 >= (CIRCLE.Radius + TUNING.Body) ^ 2 - 1e-3
end

Check.test("a new grazer stands where it is put, roaming", function()
	local s = Grazer.new(10, -20, 1)
	Check.eq(s.mode, "roam")
	Check.eq(s.x, 10)
	Check.eq(s.z, -20)
	Check.eq(s.heading, 1)
	Check.eq(s.speed, 0)
end)

Check.test("roaming walks no faster than WalkSpeed and stays in its territory, clear of keep-outs", function()
	local s = Grazer.new(0, 0, 0)
	local moved = 0
	local lastX, lastZ = s.x, s.z
	run(s, {}, 120, function()
		Check.eq(s.speed <= TUNING.WalkSpeed + 1e-6, true, "walking pace")
		Check.eq(clear(s.x, s.z), true, "inside and clear")
		moved += math.sqrt((s.x - lastX) ^ 2 + (s.z - lastZ) ^ 2)
		lastX, lastZ = s.x, s.z
	end)
	Check.eq(moved > TUNING.WalkSpeed * 30, true, "it gets about")
end)

Check.test("the same seed roams the same way", function()
	local a, b = Grazer.new(0, 0, 0), Grazer.new(0, 0, 0)
	run(a, {}, 40)
	run(b, {}, 40)
	Check.eq(a.x, b.x)
	Check.eq(a.z, b.z)
end)

Check.test("it runs from a car on the ground within Sight, up to RunSpeed", function()
	local s = Grazer.new(0, 0, 0)
	local c = car("a", 0, GROUND, 100)
	local fastest = 0
	run(s, { c }, 5, function()
		fastest = math.max(fastest, s.speed)
	end)
	Check.eq(s.mode, "flee")
	Check.eq(s.from, "a")
	Check.eq(away(s, c) > 100 + TUNING.RunSpeed * 2, true, "well away")
	Check.eq(fastest <= TUNING.RunSpeed + 1e-6, true, "no faster than RunSpeed")
	Check.eq(fastest > TUNING.WalkSpeed, true, "faster than walking")
end)

Check.test("it ignores a car in the air, past Sight, in a keep-out, or outside its territory", function()
	for _, c in
		{
			car("air", 0, 50, 60),
			car("far", 0, GROUND, TUNING.Sight + 20),
			car("keepOut", 260, GROUND, 0),
			car("outside", 0, GROUND, -1050),
		}
	do
		local s = Grazer.new(if c.id == "keepOut" then 228 else 0, if c.id == "outside" then -950 else 0, 0)
		run(s, { c }, 1)
		Check.eq(s.mode, "roam", c.id)
	end
end)

Check.test("it calms down once the car is past Calm, and roams again", function()
	local s = Grazer.new(0, 0, 0)
	local c = car("a", 0, GROUND, 100)
	run(s, { c }, 1)
	Check.eq(s.mode, "flee")
	c.x, c.z = 0, 900
	run(s, { c }, 0.1)
	Check.eq(s.mode, "roam")
	Check.eq(s.from, nil)
end)

Check.test("cornered by its territory's edge, it runs along it, never out", function()
	local s = Grazer.new(950, 0, 0)
	local c = car("a", 860, GROUND, 0)
	local start = away(s, c)
	run(s, { c }, 4, function()
		Check.eq(clear(s.x, s.z), true, "inside")
	end)
	Check.eq(away(s, c) > start + 60, true, "got away along the edge")
end)

Check.test("a hit makes it stumble to a stop for StumbleTime, ignoring cars, then run from that car", function()
	local s = Grazer.new(0, 0, 0)
	local c = car("a", 0, GROUND, 400)
	s.speed = TUNING.WalkSpeed
	Grazer.hit(s, "b")
	Check.eq(s.mode, "stumble")
	local hitter = car("b", 0, GROUND, 30)
	run(s, { c, hitter }, TUNING.StumbleTime - 0.1)
	Check.eq(s.mode, "stumble", "still stumbling")
	Check.near(s.speed, 0, "stopped")
	run(s, { c, hitter }, 0.2)
	Check.eq(s.mode, "flee")
	Check.eq(s.from, "b")
end)

Check.test("after a stumble with the hitter gone, it roams", function()
	local s = Grazer.new(0, 0, 0)
	Grazer.hit(s, "gone")
	run(s, {}, TUNING.StumbleTime + 0.1)
	Check.eq(s.mode, "roam")
end)

Check.finish("Grazer")
