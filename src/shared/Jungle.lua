--!strict
-- Jungle (ModuleScript) -> ReplicatedStorage.Jungle
-- The lagoon's tall jungle trees, seen from above in the park's space like
-- Lagoon. A tree line runs along the lagoon's edge with the valley (its
-- rectangle's MaxZ side), a trunk about every Line.Step studs, leaving its
-- Gaps open as the ways in. More trees are scattered over the rest of the
-- lagoon, Gap apart and Clear of the water. No trunk stands in the lines
-- it is told to keep out of, such as the kickers' lanes (Kickers). Every
-- tree's crown is a flat disc of leaves Crown across round Roof (studs above
-- the park's floor), and the crowns join into a leaf roof. inLeaves says
-- whether a point is in one, where a flying car is dragged back hard and
-- pushed down (leafAccel).
-- The server builds the trees, and every game works out the same ones from
-- the same numbers. Pure, see InputAxes. Numbers are in
-- Tuning.Dino.Lagoon.Jungle, and the leaves' push in Tuning.Leaves.

local Lagoon = require("./Lagoon")
local Rng = require("./Rng")
local Scatter = require("./Scatter")

local Jungle = {}

export type Gap = { X: number, Width: number }

export type Tuning = {
	Seed: number,
	Count: number, -- scattered trees asked for
	Gap: number, -- between scattered trees
	Edge: number, -- scattered trees stay this far in from the lagoon's edge
	Clear: number, -- trunks stay this far from the river's banks and the lake's rim
	Roof: number, -- the crowns' middle, above the floor
	RoofSpread: number, -- each crown up to this much higher or lower
	CrownThick: number,
	MinCrown: number, -- the crown's radius
	MaxCrown: number,
	MinTrunk: number, -- the trunk's width
	MaxTrunk: number,
	Line: {
		Inset: number, -- in from the lagoon's edge with the valley
		Step: number,
		Jitter: number, -- how far each trunk strays toward or away from the edge
		Gaps: { Gap },
	},
}

export type Leaves = {
	Drag: number, -- per second, how fast the leaves take the car's speed
	Sink: number, -- share of gravity they push the car down with
	Jets: number, -- share of jet push left in the leaves
}

export type Tree = {
	X: number,
	Z: number,
	Roof: number,
	Crown: number,
	Trunk: number,
	Turn: number, -- radians, how its branches and leaves are turned
	Line: boolean, -- part of the tree line
}

local function grow(rng: Rng.Rng, T: Tuning, x: number, z: number, line: boolean): Tree
	return {
		X = x,
		Z = z,
		Roof = T.Roof + rng.range(-T.RoofSpread, T.RoofSpread),
		Crown = rng.range(T.MinCrown, T.MaxCrown),
		Trunk = rng.range(T.MinTrunk, T.MaxTrunk),
		Turn = rng.range(0, math.pi / 2),
		Line = line,
	}
end

local function inGap(T: Tuning, x: number, trunk: number): boolean
	for _, gap in T.Line.Gaps do
		if math.abs(x - gap.X) - trunk / 2 < gap.Width / 2 then
			return true
		end
	end
	return false
end

local function clearOf(lines: { Scatter.Line }, x: number, z: number): boolean
	for _, line in lines do
		if Scatter.distanceTo(line, x, z) < line.Radius then
			return false
		end
	end
	return true
end

-- Every tree, the tree line's first, west to east, none in `keepOut`.
function Jungle.trees(T: Tuning, shape: Lagoon.Shape, keepOut: { Scatter.Line }?): { Tree }
	local rng = Rng.new(T.Seed)
	local rect = shape.rect
	local water = Lagoon.waterLines(shape, T.Clear + T.MaxTrunk / 2)
	for _, line in keepOut or {} do
		table.insert(water, {
			AX = line.AX,
			AZ = line.AZ,
			BX = line.BX,
			BZ = line.BZ,
			Radius = line.Radius + T.MaxTrunk / 2,
		})
	end
	local trees: { Tree } = {}

	local L = T.Line
	local lineZ = rect.MaxZ - L.Inset
	local x = rect.MinX + L.Step / 2
	while x < rect.MaxX - L.Step / 2 do
		local tree = grow(rng, T, x + rng.range(-L.Jitter, L.Jitter) / 2, lineZ + rng.range(-L.Jitter, L.Jitter), true)
		if not inGap(T, tree.X, tree.Trunk) and clearOf(water, tree.X, tree.Z) then
			table.insert(trees, tree)
		end
		x += L.Step
	end

	local scatterOut = table.clone(water)
	table.insert(scatterOut, { AX = rect.MinX, AZ = lineZ, BX = rect.MaxX, BZ = lineZ, Radius = T.Gap / 2 })
	local inner: Scatter.Rect = {
		MinX = rect.MinX + T.Edge,
		MaxX = rect.MaxX - T.Edge,
		MinZ = rect.MinZ + T.Edge,
		MaxZ = rect.MaxZ - T.Edge,
	}
	for _, spot in Scatter.points(rng, T.Count, inner, T.Gap, scatterOut) do
		table.insert(trees, grow(rng, T, spot.x, spot.z, false))
	end
	return trees
end

-- Whether a point (park space, `y` above the floor) is in a tree's leaves.
function Jungle.inLeaves(trees: { Tree }, T: Tuning, x: number, y: number, z: number): boolean
	local half = T.CrownThick / 2
	if math.abs(y - T.Roof) > T.RoofSpread + half then
		return false
	end
	for _, tree in trees do
		if math.abs(y - tree.Roof) <= half then
			local dx, dz = x - tree.X, z - tree.Z
			if dx * dx + dz * dz < tree.Crown * tree.Crown then
				return true
			end
		end
	end
	return false
end

-- The leaves' push on a car in them, as acceleration, from its velocity.
function Jungle.leafAccel(vx: number, vy: number, vz: number, gravity: number, L: Leaves): (number, number, number)
	return -L.Drag * vx, -L.Drag * vy - L.Sink * gravity, -L.Drag * vz
end

return Jungle
