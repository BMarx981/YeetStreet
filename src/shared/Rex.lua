--!strict
-- Rex (ModuleScript) -> ReplicatedStorage.Rex
-- Dino Valley's T-Rex, seen from above: where it walks, which car it hunts,
-- and when its jaws catch one. Pure, see InputAxes. The server steps it and
-- decides every catch (Parks.DinoRex); clients only draw it.
--
--   roam     walks at WalkSpeed toward a spot within RoamRadius, picking a
--            new one on reaching it or after GoalTime
--   chase    runs at the nearest car on the ground within Sight, up to
--            RunSpeed, turning at most TurnRate degrees a second, so a sharp
--            turn throws it off. It gives up on a car past Lose, or one that
--            leaves its territory.
--   lunge    a car its jaws can reach where that car will be in WindUp +
--            Snap seconds (AirWindUp for a car in the air): in front, within
--            Cone degrees, Neck to Reach out and up to BiteHeight above the
--            floor. It stops and rears back for the wind-up, then snaps at
--            that spot, and a car within Bite of it then is caught.
--   recover  missed: Recover seconds walking after its car before it hunts
--            again
--   hold     caught one: stands still holding it, ignoring every car, until
--            the server lets go (letGo). Held, a car slips free with
--            EscapeJets seconds of jets in the first Grip seconds, or at the
--            end of them if it rolled a slip (slips, SlipChance); otherwise it
--            is chewed (grip).
--   rest     let go: the seconds the server gives, roaming and ignoring
--            every car
--
-- A car more than AirHeight above the floor is in the air: never chased,
-- only snapped at. Its territory is a rectangle less keep-out lines
-- (Scatter's shape: a line with a radius, one with no length a circle). It
-- keeps its middle Body inside the rectangle and Body clear of each
-- keep-out, steering round one in its way, and never hunts or bites a car
-- inside one or outside the rectangle.
--
-- A territory with streets (Downtown's kaiju) is also only those
-- rectangles: it keeps its middle Body inside one of them, and hunts and
-- bites only cars on them. To reach a spot on another street it walks to
-- the middle of the crossing onto the next street on the way there.
--
-- A territory with a zone (the lagoon's Spinosauruses) is also only within
-- one of its lines (a river's water and a band of its banks): its middle
-- stays in the zone, and it hunts and bites only cars in it. One with a
-- home (the water itself) roams only to spots in its home, so once a car
-- gets away it goes back there.
--
-- Heading is in radians, 0 facing -Z and positive turning left, like the
-- parks' Heading. Positions are world studs.

local Rex = {}

-- Same as Rng.Rng and Scatter's shapes, declared here so this module needs
-- no require.
type Rng = {
	next: () -> number,
	range: (low: number, high: number) -> number,
	int: (low: number, high: number) -> number,
}

export type Rect = {
	MinX: number,
	MaxX: number,
	MinZ: number,
	MaxZ: number,
}

export type Line = {
	AX: number,
	AZ: number,
	BX: number,
	BZ: number,
	Radius: number,
}

export type Territory = {
	rect: Rect,
	keepOut: { Line },
	floor: number, -- the ground's height
	streets: { Rect }?, -- crossing streets where they overlap
	zone: { Line }?, -- where its middle may go, and the cars it may hunt
	home: { Line }?, -- where it roams to
}

-- A car's hull and how fast it moves, as the server sees it.
export type Car = {
	id: any,
	x: number,
	y: number,
	z: number,
	vx: number,
	vy: number,
	vz: number,
}

export type Mode = "roam" | "chase" | "lunge" | "recover" | "hold" | "rest"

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
	target: any?, -- the id of the car it hunts
	-- Where its last lunge bites, and whether at a car in the air.
	jawX: number,
	jawY: number,
	jawZ: number,
	air: boolean,
	restFor: number, -- seconds it rests once let go
}

export type Tuning = {
	WalkSpeed: number,
	RunSpeed: number,
	Accel: number, -- studs per second squared, speeding up or slowing down
	TurnRate: number, -- degrees per second
	Sight: number,
	Lose: number,
	RoamRadius: number,
	GoalReach: number,
	GoalTime: number,
	Body: number,
	Neck: number,
	Reach: number,
	BiteHeight: number,
	Cone: number, -- degrees
	WindUp: number,
	AirWindUp: number,
	Snap: number,
	Recover: number,
	Grip: number,
	EscapeJets: number,
	SlipChance: number,
	Bite: number,
	AirHeight: number,
	Gravity: number,
}

local TAU = 2 * math.pi
-- Tries for a roaming spot clear of the keep-outs before standing still.
local GOAL_TRIES = 20
-- How much harder it brakes for a lunge than it speeds up.
local LUNGE_BRAKE = 3

local function wrap(angle: number): number
	return (angle + math.pi) % TAU - math.pi
end

function Rex.forward(heading: number): (number, number)
	return -math.sin(heading), -math.cos(heading)
end

function Rex.new(x: number, z: number, heading: number): State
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
		target = nil,
		jawX = x,
		jawY = 0,
		jawZ = z,
		air = false,
		restFor = 0,
	}
end

-- The nearest point on the line to x, z.
local function nearest(line: Line, x: number, z: number): (number, number)
	local dx, dz = line.BX - line.AX, line.BZ - line.AZ
	local lengthSquared = dx * dx + dz * dz
	local t = if lengthSquared > 0
		then math.clamp(((x - line.AX) * dx + (z - line.AZ) * dz) / lengthSquared, 0, 1)
		else 0
	return line.AX + dx * t, line.AZ + dz * t
end

-- Whether x, z is within any of the lines' radii.
local function inLines(lines: { Line }, x: number, z: number): boolean
	for _, line in lines do
		local nx, nz = nearest(line, x, z)
		if (x - nx) ^ 2 + (z - nz) ^ 2 <= line.Radius * line.Radius then
			return true
		end
	end
	return false
end

local function within(r: Rect, x: number, z: number, clear: number): boolean
	return x >= r.MinX + clear and x <= r.MaxX - clear and z >= r.MinZ + clear and z <= r.MaxZ - clear
end

-- Whether x, z is in the rectangle, `clear` in from its edges and `clear`
-- beyond every keep-out's radius, in its zone if it has one, and on a
-- street if there are any.
local function inside(territory: Territory, x: number, z: number, clear: number): boolean
	if not within(territory.rect, x, z, clear) then
		return false
	end
	local zone = territory.zone
	if zone and not inLines(zone, x, z) then
		return false
	end
	for _, line in territory.keepOut do
		local nx, nz = nearest(line, x, z)
		if (x - nx) ^ 2 + (z - nz) ^ 2 < (line.Radius + clear) ^ 2 then
			return false
		end
	end
	local streets = territory.streets
	if streets then
		for _, street in streets do
			if within(street, x, z, clear) then
				return true
			end
		end
		return false
	end
	return true
end

-- Where to head on the way to x, z from s: straight there, or to the middle
-- of the crossing onto the next street on the fewest streets there.
local function waypoint(s: State, x: number, z: number, territory: Territory): (number, number)
	local streets = territory.streets
	if not streets then
		return x, z
	end
	local goals: { [number]: boolean } = {}
	for i, street in streets do
		goals[i] = within(street, x, z, 0)
	end
	-- Breadth first from every street it is on, remembering where it came
	-- from, to the first street the spot is on.
	local from: { [number]: number } = {}
	local queue: { number } = {}
	for i, street in streets do
		if within(street, s.x, s.z, 0) then
			if goals[i] then
				return x, z
			end
			from[i] = 0
			table.insert(queue, i)
		end
	end
	local head = 1
	while head <= #queue do
		local at = queue[head]
		head += 1
		local a = streets[at]
		for i, b in streets do
			local overlaps = a.MinX <= b.MaxX and b.MinX <= a.MaxX and a.MinZ <= b.MaxZ and b.MinZ <= a.MaxZ
			if from[i] == nil and overlaps then
				from[i] = at
				if goals[i] then
					-- Back to the street after the one it is on.
					local next = i
					while from[from[next]] ~= 0 do
						next = from[next]
					end
					local c, d = streets[from[next]], streets[next]
					local minX, maxX = math.max(c.MinX, d.MinX), math.min(c.MaxX, d.MaxX)
					local minZ, maxZ = math.max(c.MinZ, d.MinZ), math.min(c.MaxZ, d.MaxZ)
					return (minX + maxX) / 2, (minZ + maxZ) / 2
				end
				table.insert(queue, i)
			end
		end
	end
	return x, z
end

local function airborne(car: Car, territory: Territory, tuning: Tuning): boolean
	return car.y - territory.floor > tuning.AirHeight
end

local function find(cars: { Car }, id: any): Car?
	for _, car in cars do
		if car.id == id then
			return car
		end
	end
	return nil
end

local function setMode(s: State, mode: Mode)
	s.mode = mode
	s.timer = 0
end

-- Where the car will be in `t` seconds, falling if it is in the air.
local function predict(
	car: Car,
	t: number,
	air: boolean,
	territory: Territory,
	tuning: Tuning
): (number, number, number)
	local y = car.y
	if air then
		y = math.max(car.y + car.vy * t - 0.5 * tuning.Gravity * t * t, territory.floor)
	end
	return car.x + car.vx * t, y, car.z + car.vz * t
end

local function reachable(s: State, x: number, y: number, z: number, territory: Territory, tuning: Tuning): boolean
	local dx, dz = x - s.x, z - s.z
	local out = math.sqrt(dx * dx + dz * dz)
	local fx, fz = Rex.forward(s.heading)
	local ahead = dx * fx + dz * fz
	return ahead >= tuning.Neck
		and out <= tuning.Reach
		and ahead >= out * math.cos(math.rad(tuning.Cone))
		and y - territory.floor <= tuning.BiteHeight
end

-- Starts a lunge at the car whose coming spot is nearest among those its
-- jaws can reach. Returns whether it did.
local function lungeAtAny(s: State, cars: { Car }, territory: Territory, tuning: Tuning): boolean
	local best, bestOut = nil, math.huge
	for _, car in cars do
		local air = airborne(car, territory, tuning)
		local t = (if air then tuning.AirWindUp else tuning.WindUp) + tuning.Snap
		local x, y, z = predict(car, t, air, territory, tuning)
		if
			inside(territory, car.x, car.z, 0)
			and inside(territory, x, z, 0)
			and reachable(s, x, y, z, territory, tuning)
		then
			local out = (x - s.x) ^ 2 + (z - s.z) ^ 2
			if out < bestOut then
				best, bestOut = { x = x, y = y, z = z, air = air }, out
			end
		end
	end
	if not best then
		return false
	end
	s.jawX, s.jawY, s.jawZ, s.air = best.x, best.y, best.z, best.air
	setMode(s, "lunge")
	return true
end

-- The car its jaws close on, if any.
local function bitten(s: State, cars: { Car }, tuning: Tuning): any?
	local best, bestDistance = nil, tuning.Bite
	for _, car in cars do
		local distance = math.sqrt((car.x - s.jawX) ^ 2 + (car.y - s.jawY) ^ 2 + (car.z - s.jawZ) ^ 2)
		if distance <= bestDistance then
			best, bestDistance = car.id, distance
		end
	end
	return best
end

-- A car it may keep hunting: in its territory and within Lose.
local function stillHunted(s: State, car: Car?, territory: Territory, tuning: Tuning): boolean
	return car ~= nil
		and inside(territory, car.x, car.z, 0)
		and (car.x - s.x) ^ 2 + (car.z - s.z) ^ 2 <= tuning.Lose * tuning.Lose
end

-- The nearest car on the ground in its territory within Sight.
local function spot(s: State, cars: { Car }, territory: Territory, tuning: Tuning): any?
	local best, bestDistance = nil, tuning.Sight * tuning.Sight
	for _, car in cars do
		local distance = (car.x - s.x) ^ 2 + (car.z - s.z) ^ 2
		if distance <= bestDistance and not airborne(car, territory, tuning) and inside(territory, car.x, car.z, 0) then
			best, bestDistance = car.id, distance
		end
	end
	return best
end

local function newGoal(s: State, territory: Territory, rng: Rng, tuning: Tuning)
	s.goalAge = 0
	local home = territory.home
	for _ = 1, GOAL_TRIES do
		local angle = rng.range(0, TAU)
		local out = tuning.RoamRadius * math.sqrt(rng.next())
		local x, z = s.x + math.cos(angle) * out, s.z + math.sin(angle) * out
		if inside(territory, x, z, tuning.Body) and (home == nil or inLines(home, x, z)) then
			s.goalX, s.goalZ = x, z
			return
		end
	end
	-- Too far from home to roam to it nearby: anywhere in it.
	if home and #home > 0 then
		for _ = 1, GOAL_TRIES do
			local line = home[rng.int(1, #home)]
			local t = rng.next()
			local angle = rng.range(0, TAU)
			local out = line.Radius * math.sqrt(rng.next())
			local x = line.AX + (line.BX - line.AX) * t + math.cos(angle) * out
			local z = line.AZ + (line.BZ - line.AZ) * t + math.sin(angle) * out
			if inside(territory, x, z, tuning.Body) then
				s.goalX, s.goalZ = x, z
				return
			end
		end
	end
	s.goalX, s.goalZ = s.x, s.z
end

-- Turns a way round the keep-out in its way, if one is: along its edge, on
-- the side nearer the way it wants to go.
local function avoid(
	s: State,
	dx: number,
	dz: number,
	toGoal: number,
	territory: Territory,
	tuning: Tuning
): (number, number)
	for _, line in territory.keepOut do
		local nx, nz = nearest(line, s.x, s.z)
		local ox, oz = s.x - nx, s.z - nz
		local r = math.sqrt(ox * ox + oz * oz)
		local edge = line.Radius + tuning.Body
		if r > 1e-6 and r < edge + tuning.Body and toGoal > r - edge then
			ox, oz = ox / r, oz / r
			if dx * ox + dz * oz < 0 then
				local leftX, leftZ = -oz, ox
				if dx * leftX + dz * leftZ >= 0 then
					return leftX, leftZ
				end
				return -leftX, -leftZ
			end
		end
	end
	return dx, dz
end

-- Pushes it back inside its territory.
local function keepIn(s: State, territory: Territory, tuning: Tuning)
	local r = territory.rect
	local body = tuning.Body
	s.x = math.clamp(s.x, r.MinX + body, math.max(r.MaxX - body, r.MinX + body))
	s.z = math.clamp(s.z, r.MinZ + body, math.max(r.MaxZ - body, r.MinZ + body))
	for _, line in territory.keepOut do
		local nx, nz = nearest(line, s.x, s.z)
		local ox, oz = s.x - nx, s.z - nz
		local d = math.sqrt(ox * ox + oz * oz)
		local edge = line.Radius + body
		if d < edge then
			if d < 1e-6 then
				local fx, fz = Rex.forward(s.heading)
				ox, oz, d = -fx, -fz, 1
			end
			s.x, s.z = nx + ox / d * edge, nz + oz / d * edge
		end
	end
	local zone = territory.zone
	if zone and #zone > 0 and not inLines(zone, s.x, s.z) then
		-- Back to the edge of the nearest of its zone's lines.
		local bestX, bestZ, best = s.x, s.z, math.huge
		for _, line in zone do
			local nx, nz = nearest(line, s.x, s.z)
			local ox, oz = s.x - nx, s.z - nz
			local d = math.sqrt(ox * ox + oz * oz)
			if d - line.Radius < best then
				best = d - line.Radius
				bestX, bestZ = nx + ox / d * line.Radius, nz + oz / d * line.Radius
			end
		end
		s.x, s.z = bestX, bestZ
	end
	local streets = territory.streets
	if streets and not inside(territory, s.x, s.z, body) then
		-- Back onto the nearest street, Body in from its edges.
		local bestX, bestZ, best = s.x, s.z, math.huge
		for _, street in streets do
			local midX, midZ = (street.MinX + street.MaxX) / 2, (street.MinZ + street.MaxZ) / 2
			local x = math.clamp(s.x, math.min(street.MinX + body, midX), math.max(street.MaxX - body, midX))
			local z = math.clamp(s.z, math.min(street.MinZ + body, midZ), math.max(street.MaxZ - body, midZ))
			local off = (x - s.x) ^ 2 + (z - s.z) ^ 2
			if off < best then
				bestX, bestZ, best = x, z, off
			end
		end
		s.x, s.z = bestX, bestZ
	end
end

local function approach(value: number, goal: number, most: number): number
	if value < goal then
		return math.min(value + most, goal)
	end
	return math.max(value - most, goal)
end

-- Turns toward x, z, speeds up or slows to `speed`, and walks on.
local function walk(s: State, x: number, z: number, speed: number, territory: Territory, dt: number, tuning: Tuning)
	x, z = waypoint(s, x, z, territory)
	local dx, dz = x - s.x, z - s.z
	local distance = math.sqrt(dx * dx + dz * dz)
	if distance > 1e-6 then
		dx, dz = avoid(s, dx / distance, dz / distance, distance, territory, tuning)
		local turn = wrap(math.atan2(-dx, -dz) - s.heading)
		local most = math.rad(tuning.TurnRate) * dt
		s.heading = wrap(s.heading + math.clamp(turn, -most, most))
	end
	s.speed = approach(s.speed, speed, tuning.Accel * dt)
	local fx, fz = Rex.forward(s.heading)
	s.x += fx * s.speed * dt
	s.z += fz * s.speed * dt
	keepIn(s, territory, tuning)
end

local function roam(s: State, territory: Territory, rng: Rng, dt: number, tuning: Tuning)
	s.goalAge += dt
	local near = (s.goalX - s.x) ^ 2 + (s.goalZ - s.z) ^ 2 <= tuning.GoalReach * tuning.GoalReach
	local home = territory.home
	local astray = home ~= nil and not inLines(home, s.goalX, s.goalZ)
	if near or astray or s.goalAge >= tuning.GoalTime then
		newGoal(s, territory, rng, tuning)
	end
	walk(s, s.goalX, s.goalZ, tuning.WalkSpeed, territory, dt, tuning)
end

-- Its territory check, walking and roaming, shared with the plant eaters
-- (Grazer), whose state and tuning have the fields these use.
Rex.inside = inside
Rex.walk = walk
Rex.roam = roam

-- One step of `dt` seconds. Returns the id of the car its jaws caught this
-- step, if any.
function Rex.step(s: State, cars: { Car }, territory: Territory, rng: Rng, dt: number, tuning: Tuning): any?
	s.timer += dt

	if s.mode == "lunge" then
		s.speed = approach(s.speed, 0, LUNGE_BRAKE * tuning.Accel * dt)
		local fx, fz = Rex.forward(s.heading)
		s.x += fx * s.speed * dt
		s.z += fz * s.speed * dt
		keepIn(s, territory, tuning)
		local windUp = if s.air then tuning.AirWindUp else tuning.WindUp
		if s.timer < windUp + tuning.Snap then
			return nil
		end
		local caught = bitten(s, cars, tuning)
		if caught ~= nil then
			s.target = nil
			setMode(s, "hold")
		else
			setMode(s, "recover")
		end
		return caught
	end

	if s.mode == "hold" then
		s.speed = 0
		return nil
	end

	if s.mode == "rest" and s.timer >= s.restFor then
		setMode(s, "roam")
	elseif s.mode == "recover" and s.timer >= tuning.Recover then
		setMode(s, "chase")
	end

	if s.mode == "chase" or s.mode == "recover" then
		if not stillHunted(s, find(cars, s.target), territory, tuning) then
			s.target = nil
			setMode(s, "roam")
		end
	end
	if s.mode == "roam" then
		local seen = spot(s, cars, territory, tuning)
		if seen ~= nil then
			s.target = seen
			setMode(s, "chase")
		end
	end
	if (s.mode == "roam" or s.mode == "chase") and lungeAtAny(s, cars, territory, tuning) then
		return nil
	end

	local car = find(cars, s.target)
	if car and (s.mode == "chase" or s.mode == "recover") then
		walk(s, car.x, car.z, if s.mode == "chase" then tuning.RunSpeed else tuning.WalkSpeed, territory, dt, tuning)
	else
		roam(s, territory, rng, dt, tuning)
	end
	return nil
end

-- Hit by the car `id`: it goes after that car, unless its jaws are busy
-- (lunging or holding one). It keeps after it while the car stays in its
-- territory and within Lose, like any car it hunts.
function Rex.provoke(s: State, id: any)
	if s.mode == "hold" or s.mode == "lunge" then
		return
	end
	s.target = id
	setMode(s, "chase")
end

-- Lets go of the car it holds and rests for `seconds`.
function Rex.letGo(s: State, seconds: number)
	s.restFor = seconds
	setMode(s, "rest")
end

-- Whether a catch rolled a slip, from a roll from 0 up to 1.
function Rex.slips(roll: number, tuning: Tuning): boolean
	return roll < tuning.SlipChance
end

-- What becomes of a car held `held` seconds, with `jets` seconds of its jets
-- burning so far, that did or did not roll a slip: still in the grip, slips
-- free, or chewed.
function Rex.grip(held: number, jets: number, slips: boolean, tuning: Tuning): "hold" | "slip" | "chew"
	if jets >= tuning.EscapeJets then
		return "slip"
	end
	if held < tuning.Grip then
		return "hold"
	end
	return if slips then "slip" else "chew"
end

return Rex
