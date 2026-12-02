--!strict
-- DinoBump (ModuleScript) -> ReplicatedStorage.DinoBump
-- Whether a car crashed into one of Dino Valley's dino NPCs. Pure, see
-- InputAxes. Seen from above, an NPC's body is a line through its middle
-- along its heading, from Back behind to Front ahead, fattened by Radius; it
-- stands Height tall from the floor. A car hits it when its hull's middle,
-- anywhere along its path over a step, comes within Radius of that line, no
-- higher than Height above the floor. Heading is in radians, 0 facing -Z and
-- positive turning left, like Rex.

local DinoBump = {}

export type Body = {
	x: number,
	z: number,
	heading: number,
	floor: number,
	Front: number,
	Back: number,
	Radius: number,
	Height: number,
}

-- Points tried along a car's path, at most this far apart over a Radius.
local SAMPLE_SHARE = 0.5

-- The square of the distance from p to the line from a to b, seen from above.
local function squaredToLine(px: number, pz: number, ax: number, az: number, bx: number, bz: number): number
	local dx, dz = bx - ax, bz - az
	local lengthSquared = dx * dx + dz * dz
	local t = if lengthSquared > 0 then math.clamp(((px - ax) * dx + (pz - az) * dz) / lengthSquared, 0, 1) else 0
	local nx, nz = ax + dx * t - px, az + dz * t - pz
	return nx * nx + nz * nz
end

-- Whether a car whose hull's middle went from a to b this step hit `body`.
function DinoBump.hits(body: Body, ax: number, ay: number, az: number, bx: number, by: number, bz: number): boolean
	local fx, fz = -math.sin(body.heading), -math.cos(body.heading)
	local frontX, frontZ = body.x + fx * body.Front, body.z + fz * body.Front
	local backX, backZ = body.x - fx * body.Back, body.z - fz * body.Back
	local path = math.sqrt((bx - ax) ^ 2 + (by - ay) ^ 2 + (bz - az) ^ 2)
	local steps = math.max(1, math.ceil(path / (body.Radius * SAMPLE_SHARE)))
	for i = 0, steps do
		local t = i / steps
		local x, y, z = ax + (bx - ax) * t, ay + (by - ay) * t, az + (bz - az) * t
		local up = y - body.floor
		if
			up <= body.Height
			and up >= -body.Radius
			and squaredToLine(x, z, backX, backZ, frontX, frontZ) <= body.Radius * body.Radius
		then
			return true
		end
	end
	return false
end

return DinoBump
