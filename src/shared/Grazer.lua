--!strict
-- Grazer (ModuleScript) -> ReplicatedStorage.Grazer
-- One of Dino Valley's plant eaters (the Brachiosaurus and Triceratops NPCs),
-- seen from above: where it walks, and what it runs from. Pure, see
-- InputAxes. The server steps it; clients only draw it.
--
--   roam     walks at WalkSpeed toward a spot within RoamRadius, like the
--            T-Rex (Rex.roam), picking a new one on reaching it or after
--            GoalTime
--   flee     runs from the nearest car on the ground within Sight, at up to
--            RunSpeed, aiming FleeAhead out the way straight away from it,
--            or turned the least that stays in its territory. It calms down
--            once that car is past Calm or gone.
--   stumble  hit by a car (hit): slows to a stop and ignores every car for
--            StumbleTime, then runs from the car that hit it
--
-- Its territory is the T-Rex's shape (Rex.Territory), and it walks and steers
-- the way the T-Rex does (Rex.walk): its middle Body inside the rectangle and
-- clear of each keep-out. A car more than AirHeight above the floor is in the
-- air and never scares it. Heading is in radians, 0 facing -Z and positive
-- turning left. Positions are world studs.

-- By relative path, which both Roblox and the luau CLI resolve to the
-- sibling module.
local Rex = require("./Rex")

local Grazer = {}

type Rng = {
	next: () -> number,
	range: (low: number, high: number) -> number,
	int: (low: number, high: number) -> number,
}

type Territory = Rex.Territory

export type Mode = "roam" | "flee" | "stumble"

export type State = {
	mode: Mode,
	timer: number, -- seconds in this mode
	x: number,
	z: number,
	heading: number,
	speed: number,
	goalX: number, -- where it roams to
	goalZ: number,
	goalAge: number,
	from: any?, -- the id of the car it runs from, or will once it stops stumbling
}

export type Tuning = {
	WalkSpeed: number,
	RunSpeed: number,
	Accel: number, -- studs per second squared, speeding up or slowing down
	TurnRate: number, -- degrees per second
	Sight: number,
	Calm: number,
	RoamRadius: number,
	GoalReach: number,
	GoalTime: number,
	Body: number,
	AirHeight: number,
	StumbleTime: number,
	FleeAhead: number,
}

-- Turns tried off straight away from a car, in degrees, least first.
local DODGE_STEP = 20
local DODGE_MOST = 160

function Grazer.new(x: number, z: number, heading: number): State
	return {
		mode = "roam",
		timer = 0,
		x = x,
		z = z,
		heading = heading,
		speed = 0,
		goalX = x,
		goalZ = z,
		goalAge = 0,
		from = nil,
	}
end

local function setMode(s: State, mode: Mode)
	s.mode = mode
	s.timer = 0
end

local function find(cars: { Rex.Car }, id: any): Rex.Car?
	for _, car in cars do
		if car.id == id then
			return car
		end
	end
	return nil
end

-- The nearest car on the ground in its territory within Sight.
local function spot(s: State, cars: { Rex.Car }, territory: Rex.Territory, tuning: Tuning): any?
	local best, bestDistance = nil, tuning.Sight * tuning.Sight
	for _, car in cars do
		local distance = (car.x - s.x) ^ 2 + (car.z - s.z) ^ 2
		if
			distance <= bestDistance
			and car.y - territory.floor <= tuning.AirHeight
			and Rex.inside(territory, car.x, car.z, 0)
		then
			best, bestDistance = car.id, distance
		end
	end
	return best
end

-- Where to run to from `car`: FleeAhead straight away, or turned the least
-- that lands inside its territory, the side nearer its heading first.
local function refuge(s: State, car: Rex.Car, territory: Territory, tuning: Tuning): (number, number)
	local dx, dz = s.x - car.x, s.z - car.z
	local away = if dx * dx + dz * dz > 1e-6 then math.atan2(dx, dz) else s.heading
	local fx, fz = Rex.forward(s.heading)
	local facing = math.atan2(fx, fz)
	for turn = 0, DODGE_MOST, DODGE_STEP do
		local sides = { away + math.rad(turn), away - math.rad(turn) }
		local function off(angle: number): number
			return math.abs((angle - facing + math.pi) % (2 * math.pi) - math.pi)
		end
		if off(sides[2]) < off(sides[1]) then
			sides = { sides[2], sides[1] }
		end
		for _, angle in sides do
			local x, z = s.x + math.sin(angle) * tuning.FleeAhead, s.z + math.cos(angle) * tuning.FleeAhead
			if Rex.inside(territory, x, z, tuning.Body) then
				return x, z
			end
		end
	end
	return s.x + math.sin(away) * tuning.FleeAhead, s.z + math.cos(away) * tuning.FleeAhead
end

-- One step of `dt` seconds.
function Grazer.step(s: State, cars: { Rex.Car }, territory: Territory, rng: Rng, dt: number, tuning: Tuning)
	s.timer += dt

	if s.mode == "stumble" then
		s.speed = math.max(s.speed - tuning.Accel * 2 * dt, 0)
		local fx, fz = Rex.forward(s.heading)
		s.x += fx * s.speed * dt
		s.z += fz * s.speed * dt
		if s.timer < tuning.StumbleTime then
			return
		end
		setMode(s, if find(cars, s.from) then "flee" else "roam")
	end

	if s.mode == "flee" then
		local car = find(cars, s.from)
		if not car or (car.x - s.x) ^ 2 + (car.z - s.z) ^ 2 > tuning.Calm * tuning.Calm then
			s.from = nil
			setMode(s, "roam")
		end
	end
	if s.mode == "roam" then
		local seen = spot(s, cars, territory, tuning)
		if seen ~= nil then
			s.from = seen
			setMode(s, "flee")
		end
	end

	local car = find(cars, s.from)
	if s.mode == "flee" and car then
		local x, z = refuge(s, car, territory, tuning)
		Rex.walk(s :: any, x, z, tuning.RunSpeed, territory, dt, tuning :: any)
	else
		s.from = nil
		Rex.roam(s :: any, territory, rng :: any, dt, tuning :: any)
	end
end

-- Hit by the car `id`: it stumbles, then runs from that car.
function Grazer.hit(s: State, id: any)
	s.from = id
	setMode(s, "stumble")
end

return Grazer
