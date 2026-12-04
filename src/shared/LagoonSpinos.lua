--!strict
-- LagoonSpinos (ModuleScript) -> ReplicatedStorage.LagoonSpinos
-- Where the lagoon's Spinosauruses live (Lagoon): they hunt like the
-- valley's (Rex), but only in a zone, the river and the lake out to Bank
-- past the banks' tops and the rim, so they come out after a car near the
-- water, and they roam only at home in the water, HomeIn inside the banks'
-- tops and the rim, so they go back once it gets away. In the water their
-- feet sink Sink under its top, so only their sails show; out of it they
-- stand on the ground. Pure, see InputAxes. Numbers are in
-- Tuning.Dino.Lagoon.Spinos.

local Lagoon = require("./Lagoon")
local Scatter = require("./Scatter")

local LagoonSpinos = {}

export type Tuning = {
	Bank: number,
	HomeIn: number,
	Sink: number,
}

-- Shaped like Rex.Territory, in world studs.
export type Territory = {
	rect: Scatter.Rect,
	keepOut: { Scatter.Line },
	floor: number,
	zone: { Scatter.Line },
	home: { Scatter.Line },
}

local function shifted(lines: { Scatter.Line }, x: number, z: number): { Scatter.Line }
	local moved: { Scatter.Line } = {}
	for _, line in lines do
		table.insert(moved, {
			AX = line.AX + x,
			AZ = line.AZ + z,
			BX = line.BX + x,
			BZ = line.BZ + z,
			Radius = line.Radius,
		})
	end
	return moved
end

-- Their territory in the world, the park's middle at `area`'s X and Z, its
-- floor's top at `floor`.
function LagoonSpinos.territory(
	shape: Lagoon.Shape,
	T: Tuning,
	area: { X: number, Z: number },
	floor: number
): Territory
	local rect = shape.rect
	return {
		rect = {
			MinX = rect.MinX + area.X,
			MaxX = rect.MaxX + area.X,
			MinZ = rect.MinZ + area.Z,
			MaxZ = rect.MaxZ + area.Z,
		},
		keepOut = {},
		floor = floor,
		zone = shifted(Lagoon.waterLines(shape, T.Bank), area.X, area.Z),
		home = shifted(Lagoon.waterLines(shape, -T.HomeIn), area.X, area.Z),
	}
end

-- Where its feet go at x, z (the park's space), above the floor: Sink under
-- the water's top in the water, on the ground out of it.
function LagoonSpinos.hips(shape: Lagoon.Shape, T: Tuning, x: number, z: number): number
	local top = Lagoon.water(shape, x, z)
	if top then
		return top - T.Sink
	end
	return Lagoon.height(shape, x, z)
end

return LagoonSpinos
