--!strict
-- Lagoon (ModuleScript) -> ReplicatedStorage.Lagoon
-- The shape of Dino Valley's lagoon, the jungle strip behind the volcano,
-- seen from above in the park's own space (X and Z from the park's middle).
-- A shallow river winds along a smooth path through the points it is given
-- (Catmull-Rom) into a deep round lake, a bowl. Low bumps are scattered over
-- the dry ground, clear of the water. height gives the ground's top at any
-- point, studs above the park's floor, which is where the grass sits; water
-- gives the water's top over the river and the lake. Pure, see InputAxes.
-- Numbers are in Tuning.Dino.Lagoon.

local Rng = require("./Rng")
local Scatter = require("./Scatter")

local Lagoon = {}

export type Point = { X: number, Z: number }

export type Tuning = {
	Seed: number,
	Surface: number, -- the water's top, below the grass
	Shore: number, -- how far bare ground runs back from the water's edge
	River: {
		Points: { Point },
		Step: number, -- about how far apart the path's points are
		BedHalf: number, -- the flat bed's half width
		Bank: number, -- how far each bank runs out from the bed to the grass
		Depth: number, -- the bed, below the grass
	},
	Lake: { X: number, Z: number, Radius: number, Depth: number },
	Bumps: {
		Count: number,
		Gap: number,
		MinRadius: number,
		MaxRadius: number,
		MinHeight: number,
		MaxHeight: number,
		Clear: number, -- how far a bump's foot stays from the water's edge
	},
}

export type Bump = { X: number, Z: number, Radius: number, Height: number }

export type Shape = {
	tuning: Tuning,
	rect: Scatter.Rect,
	river: { Point },
	bumps: { Bump },
}

-- The lagoon placed in the world: the park's middle and its floor's top.
export type World = {
	shape: Shape,
	x: number,
	z: number,
	floor: number,
}

-- A park area with an annex, as MapLayout has it.
export type Area = {
	X: number,
	Z: number,
	Annex: { X: number, Z: number, Width: number, Depth: number }?,
}

export type Kind = "River" | "Lake"

-- Eases from 0 to 1 with flat ends.
local function smooth(t: number): number
	return t * t * (3 - 2 * t)
end

-- A smooth path through every point, about `step` apart.
function Lagoon.path(points: { Point }, step: number): { Point }
	local path: { Point } = {}
	for i = 1, #points - 1 do
		local p0, p1, p2 = points[i - 1] or points[i], points[i], points[i + 1]
		local p3 = points[i + 2] or p2
		local length = math.sqrt((p2.X - p1.X) ^ 2 + (p2.Z - p1.Z) ^ 2)
		local count = math.max(1, math.ceil(length / step))
		for k = 0, count - 1 do
			local t = k / count
			local t2, t3 = t * t, t * t * t
			local function along(a: number, b: number, c: number, d: number): number
				return 0.5 * (2 * b + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t2 + (3 * b - a - 3 * c + d) * t3)
			end
			table.insert(path, { X = along(p0.X, p1.X, p2.X, p3.X), Z = along(p0.Z, p1.Z, p2.Z, p3.Z) })
		end
	end
	local last = points[#points]
	table.insert(path, { X = last.X, Z = last.Z })
	return path
end

-- How far the point is from the nearest point on the path.
local function distanceToPath(path: { Point }, x: number, z: number): number
	local nearest = math.huge
	for i = 1, #path - 1 do
		local a, b = path[i], path[i + 1]
		local dx, dz = b.X - a.X, b.Z - a.Z
		local lengthSquared = dx * dx + dz * dz
		local t = if lengthSquared > 0 then math.clamp(((x - a.X) * dx + (z - a.Z) * dz) / lengthSquared, 0, 1) else 0
		local ox, oz = x - (a.X + dx * t), z - (a.Z + dz * t)
		nearest = math.min(nearest, ox * ox + oz * oz)
	end
	return math.sqrt(nearest)
end

-- Lines along the river, out to its banks' tops, and round the lake's rim,
-- each `extra` wider.
local function waterLines(tuning: Tuning, river: { Point }, extra: number): { Scatter.Line }
	local R, L = tuning.River, tuning.Lake
	local lines: { Scatter.Line } = {}
	for i = 1, #river - 1 do
		local a, b = river[i], river[i + 1]
		table.insert(lines, { AX = a.X, AZ = a.Z, BX = b.X, BZ = b.Z, Radius = R.BedHalf + R.Bank + extra })
	end
	table.insert(lines, { AX = L.X, AZ = L.Z, BX = L.X, BZ = L.Z, Radius = L.Radius + extra })
	return lines
end

-- The river and lake, and bumps scattered inside `rect` clear of both.
function Lagoon.shape(tuning: Tuning, rect: Scatter.Rect): Shape
	local B = tuning.Bumps
	local river = Lagoon.path(tuning.River.Points, tuning.River.Step)
	local keepOut = waterLines(tuning, river, B.Clear + B.MaxRadius)
	local inner: Scatter.Rect = {
		MinX = rect.MinX + B.MaxRadius,
		MaxX = rect.MaxX - B.MaxRadius,
		MinZ = rect.MinZ + B.MaxRadius,
		MaxZ = rect.MaxZ - B.MaxRadius,
	}
	local rng = Rng.new(tuning.Seed)
	local bumps: { Bump } = {}
	for _, spot in Scatter.points(rng, B.Count, inner, B.Gap, keepOut) do
		table.insert(bumps, {
			X = spot.x,
			Z = spot.z,
			Radius = rng.range(B.MinRadius, B.MaxRadius),
			Height = rng.range(B.MinHeight, B.MaxHeight),
		})
	end
	return { tuning = tuning, rect = rect, river = river, bumps = bumps }
end

local function riverCarve(shape: Shape, x: number, z: number): number
	local R = shape.tuning.River
	local d = distanceToPath(shape.river, x, z)
	if d <= R.BedHalf then
		return R.Depth
	elseif d < R.BedHalf + R.Bank then
		return R.Depth * (1 - smooth((d - R.BedHalf) / R.Bank))
	end
	return 0
end

local function lakeCarve(shape: Shape, x: number, z: number): number
	local L = shape.tuning.Lake
	local r = math.sqrt((x - L.X) ^ 2 + (z - L.Z) ^ 2)
	if r < L.Radius then
		return L.Depth * (1 - (r / L.Radius) ^ 2)
	end
	return 0
end

-- How far the river and lake cut the ground down below the grass.
function Lagoon.carve(shape: Shape, x: number, z: number): number
	return math.max(riverCarve(shape, x, z), lakeCarve(shape, x, z))
end

-- The ground's top, above the park's floor (below it under the water).
function Lagoon.height(shape: Shape, x: number, z: number): number
	local up = 0
	for _, bump in shape.bumps do
		local dx, dz = x - bump.X, z - bump.Z
		local squared = (dx * dx + dz * dz) / (bump.Radius * bump.Radius)
		if squared < 1 then
			up += bump.Height * (1 - squared) ^ 2
		end
	end
	return up - Lagoon.carve(shape, x, z)
end

-- The water's top and which water it is, or nil where the ground is dry.
function Lagoon.water(shape: Shape, x: number, z: number): (number?, Kind?)
	local T = shape.tuning
	if Lagoon.height(shape, x, z) >= T.Surface then
		return nil, nil
	end
	local L = T.Lake
	local inLake = (x - L.X) ^ 2 + (z - L.Z) ^ 2 < L.Radius * L.Radius
	return T.Surface, if inLake then "Lake" else "River"
end

-- The ground's look: mud under the water, bare ground on the shore, grass
-- everywhere else. Names of Enum.Material.
function Lagoon.material(shape: Shape, x: number, z: number): string
	local T = shape.tuning
	if Lagoon.height(shape, x, z) < T.Surface then
		return "Mud"
	end
	local R, L = T.River, T.Lake
	local nearRiver = distanceToPath(shape.river, x, z) < R.BedHalf + R.Bank + T.Shore
	local nearLake = (x - L.X) ^ 2 + (z - L.Z) ^ 2 < (L.Radius + T.Shore) ^ 2
	return if nearRiver or nearLake then "Ground" else "Grass"
end

-- Keep-out lines (Scatter) along the river and round the lake, `extra`
-- past the banks' tops and the rim.
function Lagoon.waterLines(shape: Shape, extra: number): { Scatter.Line }
	return waterLines(shape.tuning, shape.river, extra)
end

-- The lagoon's rectangle in the park's space: the area's annex.
function Lagoon.rect(area: Area): Scatter.Rect
	local annex = assert(area.Annex, "Lagoon: the area has no Annex")
	return {
		MinX = annex.X - annex.Width / 2 - area.X,
		MaxX = annex.X + annex.Width / 2 - area.X,
		MinZ = annex.Z - annex.Depth / 2 - area.Z,
		MaxZ = annex.Z + annex.Depth / 2 - area.Z,
	}
end

-- The lagoon in `area`'s annex, its grass at `floor`.
function Lagoon.world(tuning: Tuning, area: Area, floor: number): World
	return { shape = Lagoon.shape(tuning, Lagoon.rect(area)), x = area.X, z = area.Z, floor = floor }
end

-- How far the world point is under the water's top (negative above it), or
-- nil where there is no water under or over it.
function Lagoon.depthAt(world: World, x: number, y: number, z: number): number?
	local px, pz = x - world.x, z - world.z
	local rect = world.shape.rect
	if px < rect.MinX or px > rect.MaxX or pz < rect.MinZ or pz > rect.MaxZ then
		return nil
	end
	local top = Lagoon.water(world.shape, px, pz)
	return if top then world.floor + top - y else nil
end

return Lagoon
