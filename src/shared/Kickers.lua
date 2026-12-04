--!strict
-- Kickers (ModuleScript) -> ReplicatedStorage.Kickers
-- Small kicker ramps on the lagoon's river banks (Lagoon), for short low
-- hops across the river. Count of them stand evenly along the river from
-- From to To of its length, on alternate banks, each with its lip Edge past
-- the top of its bank, facing straight across. A spot is used only if the
-- jump's lane, Back of run-up behind the ramp out to Landing past the far
-- bank, crosses the river once and nothing else wet, so some may be left
-- out. Trees, palms and boulders keep out of each lane (its Lane line).
-- Pure, see InputAxes. Numbers are in Tuning.Dino.Lagoon.Kickers.

local Lagoon = require("./Lagoon")
local Scatter = require("./Scatter")

local Kickers = {}

export type Tuning = {
	Count: number,
	From: number, -- share of the river's length the first stands at
	To: number, -- and the last
	Edge: number, -- the lip past the top of the bank
	Length: number, -- the ramp, from its foot to its lip
	Width: number,
	Back: number, -- run-up kept clear behind the ramp
	Landing: number, -- kept clear past the far bank
	LaneClear: number, -- past each side of the ramp
}

export type Kicker = {
	X: number, -- the middle of its lip, in the park's space
	Z: number,
	Heading: number, -- radians round from +X toward +Z: the way it jumps
	Lane: Scatter.Line,
}

local STEP = 2 -- studs between the points a lane is checked at

-- Whether the line from (ax, az) to (bx, bz) crosses the river once and is
-- dry everywhere else.
local function crossesOnce(shape: Lagoon.Shape, ax: number, az: number, bx: number, bz: number): boolean
	local length = math.sqrt((bx - ax) ^ 2 + (bz - az) ^ 2)
	local L = shape.tuning.Lake
	local crossings, wasWet = 0, false
	for d = 0, length, STEP do
		local x, z = ax + (bx - ax) * d / length, az + (bz - az) * d / length
		local wet = Lagoon.carve(shape, x, z) > 0
		if wet and not wasWet then
			crossings += 1
		end
		wasWet = wet
		if (x - L.X) ^ 2 + (z - L.Z) ^ 2 < L.Radius ^ 2 then
			return false
		end
	end
	return crossings == 1
end

function Kickers.place(T: Tuning, shape: Lagoon.Shape): { Kicker }
	local path = shape.river
	local R = shape.tuning.River
	local reach = R.BedHalf + R.Bank + T.Edge
	local rect = shape.rect
	local kickers: { Kicker } = {}
	for i = 1, T.Count do
		local share = T.From + (T.To - T.From) * (i - 1) / math.max(T.Count - 1, 1)
		local index = math.clamp(math.round(share * (#path - 1)) + 1, 2, #path - 1)
		local before, after, at = path[index - 1], path[index + 1], path[index]
		local tx, tz = after.X - before.X, after.Z - before.Z
		local length = math.sqrt(tx * tx + tz * tz)
		local side = if i % 2 == 1 then 1 else -1
		-- Out from the river on `side`, and the jump back across.
		local nx, nz = -tz / length * side, tx / length * side
		local lipX, lipZ = at.X + nx * reach, at.Z + nz * reach
		local startX, startZ = lipX + nx * (T.Length + T.Back), lipZ + nz * (T.Length + T.Back)
		local endX, endZ = lipX - nx * (2 * reach + T.Landing), lipZ - nz * (2 * reach + T.Landing)
		local margin = T.Width / 2 + T.LaneClear
		local inside = math.min(startX, endX) - margin >= rect.MinX
			and math.max(startX, endX) + margin <= rect.MaxX
			and math.min(startZ, endZ) - margin >= rect.MinZ
			and math.max(startZ, endZ) + margin <= rect.MaxZ
		if inside and crossesOnce(shape, startX, startZ, endX, endZ) then
			table.insert(kickers, {
				X = lipX,
				Z = lipZ,
				Heading = math.atan2(-nz, -nx),
				Lane = { AX = startX, AZ = startZ, BX = endX, BZ = endZ, Radius = margin },
			})
		end
	end
	return kickers
end

-- The middle of the ramp's foot, Length behind its lip.
function Kickers.foot(kicker: Kicker, T: Tuning): { X: number, Z: number }
	return {
		X = kicker.X - math.cos(kicker.Heading) * T.Length,
		Z = kicker.Z - math.sin(kicker.Heading) * T.Length,
	}
end

-- Every kicker's lane, to keep out of (Scatter).
function Kickers.lanes(kickers: { Kicker }): { Scatter.Line }
	local lanes: { Scatter.Line } = {}
	for _, kicker in kickers do
		table.insert(lanes, kicker.Lane)
	end
	return lanes
end

return Kickers
