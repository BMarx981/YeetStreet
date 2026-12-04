--!strict
-- Undergrowth (ModuleScript) -> ReplicatedStorage.Undergrowth
-- The lagoon's plants and rocks under its jungle trees (Jungle), seen from
-- above in the park's space like Lagoon. Mossy boulders, tree ferns, cycads
-- and ferns stand on the dry ground, in that order, each kind Gap apart,
-- clear of the trunks by TrunkClear and of what is already placed, back
-- from the water, and out of any lines they are told to keep out of, such
-- as the kickers' lanes (Kickers).
-- Reeds grow along the water's edge, on ground from Wet under the water's
-- top to Dry above it. Lily pads float on water at least Shallow deep, most
-- of them on the lake. Each plant's Size is how far it reaches out. Vines
-- hang from under the crowns of a Share of the trees. All but the boulders
-- are only for looks: cars drive through them. Pure, see InputAxes. Numbers
-- are in Tuning.Dino.Lagoon.Undergrowth.

local Jungle = require("./Jungle")
local Lagoon = require("./Lagoon")
local Rng = require("./Rng")
local Scatter = require("./Scatter")

local Undergrowth = {}

export type Kind = "Boulder" | "Fern" | "TreeFern" | "Cycad" | "Reeds" | "LilyPad"

export type Kinds = {
	Count: number,
	Gap: number,
	MinSize: number,
	MaxSize: number,
}

export type Tuning = {
	Seed: number,
	TrunkClear: number,
	Boulders: Kinds,
	TreeFerns: Kinds,
	Cycads: Kinds,
	Ferns: Kinds,
	Reeds: Kinds & { Wet: number, Dry: number },
	LilyPads: Kinds & { Shallow: number },
	Vines: {
		Share: number, -- of the trees with a vine
		MinLength: number,
		MaxLength: number,
		Reach: number, -- how far out under the crown, as a share of its radius
	},
}

export type Plant = {
	Kind: Kind,
	X: number,
	Z: number,
	Size: number,
	Turn: number, -- radians
}

export type Vine = {
	Tree: number, -- which tree it hangs from
	X: number,
	Z: number,
	Top: number, -- above the floor
	Length: number,
}

-- Tries for each plant asked for at the water before giving up on the rest.
local TRIES = 30

type Circle = { x: number, z: number, r: number }

local function grow(rng: Rng.Rng, kind: Kind, K: Kinds, x: number, z: number): Plant
	return { Kind = kind, X = x, Z = z, Size = rng.range(K.MinSize, K.MaxSize), Turn = rng.range(0, 2 * math.pi) }
end

local function clearOf(circles: { Circle }, x: number, z: number): boolean
	for _, c in circles do
		if (x - c.x) ^ 2 + (z - c.z) ^ 2 < c.r * c.r then
			return false
		end
	end
	return true
end

local function inside(rect: Scatter.Rect, x: number, z: number, margin: number): boolean
	return x - margin >= rect.MinX and x + margin <= rect.MaxX and z - margin >= rect.MinZ and z + margin <= rect.MaxZ
end

-- A point along the river, `across` from its middle line (either side).
local function alongRiver(rng: Rng.Rng, shape: Lagoon.Shape, across: number): (number, number)
	local path = shape.river
	local i = rng.int(1, #path - 1)
	local a, b = path[i], path[i + 1]
	local t = rng.next()
	local dx, dz = b.X - a.X, b.Z - a.Z
	local length = math.max(math.sqrt(dx * dx + dz * dz), 1e-6)
	local side = if rng.next() < 0.5 then -1 else 1
	return a.X + dx * t - dz / length * across * side, a.Z + dz * t + dx / length * across * side
end

-- Plants at the water: up to K.Count spots from `pick` that `fits`, Gap
-- apart and clear of `taken`.
local function atWater(
	rng: Rng.Rng,
	kind: Kind,
	K: Kinds,
	shape: Lagoon.Shape,
	taken: { Circle },
	pick: () -> (number, number),
	fits: (number, number) -> boolean,
	plants: { Plant }
)
	local placed: { Circle } = {}
	local tries = 0
	while #placed < K.Count and tries < K.Count * TRIES do
		tries += 1
		local x, z = pick()
		if inside(shape.rect, x, z, K.MaxSize) and fits(x, z) and clearOf(taken, x, z) and clearOf(placed, x, z) then
			table.insert(placed, { x = x, z = z, r = K.Gap })
			table.insert(plants, grow(rng, kind, K, x, z))
		end
	end
end

-- Every plant and boulder but the vines, none on the dry ground in `keepOut`.
function Undergrowth.plants(
	T: Tuning,
	shape: Lagoon.Shape,
	trees: { Jungle.Tree },
	keepOut: { Scatter.Line }?
): { Plant }
	local rng = Rng.new(T.Seed)
	local rect = shape.rect
	local plants: { Plant } = {}
	local trunks: { Circle } = {}
	for _, tree in trees do
		table.insert(trunks, { x = tree.X, z = tree.Z, r = tree.Trunk / 2 + T.TrunkClear })
	end

	local taken = table.clone(trunks)
	for _, entry in
		{ { "Boulder", T.Boulders }, { "TreeFern", T.TreeFerns }, { "Cycad", T.Cycads }, { "Fern", T.Ferns } }
	do
		local kind, K = entry[1] :: Kind, entry[2] :: Kinds
		local out = Lagoon.waterLines(shape, K.MaxSize)
		for _, c in taken do
			table.insert(out, { AX = c.x, AZ = c.z, BX = c.x, BZ = c.z, Radius = c.r })
		end
		for _, line in keepOut or {} do
			table.insert(out, {
				AX = line.AX,
				AZ = line.AZ,
				BX = line.BX,
				BZ = line.BZ,
				Radius = line.Radius + K.MaxSize,
			})
		end
		local inner: Scatter.Rect = {
			MinX = rect.MinX + K.MaxSize,
			MaxX = rect.MaxX - K.MaxSize,
			MinZ = rect.MinZ + K.MaxSize,
			MaxZ = rect.MaxZ - K.MaxSize,
		}
		local placed: { Circle } = {}
		for _, spot in Scatter.points(rng, K.Count, inner, K.Gap, out) do
			local plant = grow(rng, kind, K, spot.x, spot.z)
			table.insert(plants, plant)
			-- Nothing grows inside a boulder; plants may overlap a little.
			table.insert(
				placed,
				{ x = plant.X, z = plant.Z, r = if kind == "Boulder" then plant.Size else plant.Size / 2 }
			)
		end
		table.move(placed, 1, #placed, #taken + 1, taken)
	end

	local surface = shape.tuning.Surface
	local R, L = shape.tuning.River, shape.tuning.Lake
	local Reeds = T.Reeds
	atWater(rng, "Reeds", Reeds, shape, trunks, function()
		if rng.next() < 0.5 then
			return alongRiver(rng, shape, rng.range(R.BedHalf, R.BedHalf + R.Bank + 2))
		end
		local angle, out = rng.range(0, 2 * math.pi), L.Radius * rng.range(0.95, 1.02)
		return L.X + math.cos(angle) * out, L.Z + math.sin(angle) * out
	end, function(x: number, z: number): boolean
		local ground = Lagoon.height(shape, x, z)
		return ground >= surface - Reeds.Wet and ground <= surface + Reeds.Dry
	end, plants)

	local Pads = T.LilyPads
	atWater(rng, "LilyPad", Pads, shape, {}, function()
		if rng.next() < 0.7 then
			local angle, out = rng.range(0, 2 * math.pi), L.Radius * 0.95 * math.sqrt(rng.next())
			return L.X + math.cos(angle) * out, L.Z + math.sin(angle) * out
		end
		return alongRiver(rng, shape, rng.range(0, R.BedHalf))
	end, function(x: number, z: number): boolean
		local top = Lagoon.water(shape, x, z)
		return top ~= nil and top - Lagoon.height(shape, x, z) >= Pads.Shallow
	end, plants)

	return plants
end

-- Vines hanging from under the crowns, which are `crownThick` thick.
function Undergrowth.vines(T: Tuning, trees: { Jungle.Tree }, crownThick: number): { Vine }
	local V = T.Vines
	local rng = Rng.new(T.Seed + 1)
	local vines: { Vine } = {}
	for index, tree in trees do
		if rng.next() < V.Share then
			local angle = rng.range(0, 2 * math.pi)
			local out = tree.Crown * V.Reach * math.sqrt(rng.next())
			table.insert(vines, {
				Tree = index,
				X = tree.X + math.cos(angle) * out,
				Z = tree.Z + math.sin(angle) * out,
				Top = tree.Roof - crownThick / 2,
				Length = rng.range(V.MinLength, V.MaxLength),
			})
		end
	end
	return vines
end

return Undergrowth
