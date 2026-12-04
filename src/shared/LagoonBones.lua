--!strict
-- LagoonBones (ModuleScript) -> ReplicatedStorage.LagoonBones
-- Bones hidden around the lagoon (Lagoon), in the park's space: Ferns of
-- them under ferns, picked Gap apart in the ferns' order from a seeded
-- start; River of them on the river's bed, spread along it; and Lake of them
-- on the lake's bed, Gap apart. Each player grabs a bone once, and it is
-- back for them Respawn seconds after (ready). Pure, see InputAxes. Numbers
-- are in Tuning.Dino.Lagoon.Bones.

local Lagoon = require("./Lagoon")
local Rng = require("./Rng")
local Undergrowth = require("./Undergrowth")

local LagoonBones = {}

export type Tuning = {
	Seed: number,
	Ferns: number,
	River: number,
	Lake: number,
	Gap: number,
	Respawn: number, -- seconds
}

export type Where = "Fern" | "River" | "Lake"

export type Spot = { X: number, Z: number, Where: Where }

-- Tries for each lake bone before giving up on the rest.
local TRIES = 30

local function apart(spots: { Spot }, x: number, z: number, gap: number): boolean
	for _, spot in spots do
		if (spot.X - x) ^ 2 + (spot.Z - z) ^ 2 < gap * gap then
			return false
		end
	end
	return true
end

function LagoonBones.spots(T: Tuning, shape: Lagoon.Shape, plants: { Undergrowth.Plant }): { Spot }
	local rng = Rng.new(T.Seed)
	local spots: { Spot } = {}

	local ferns: { Undergrowth.Plant } = {}
	for _, plant in plants do
		if plant.Kind == "Fern" then
			table.insert(ferns, plant)
		end
	end
	local chosen: { Spot } = {}
	if #ferns > 0 then
		local start = rng.int(1, #ferns)
		for k = 0, #ferns - 1 do
			if #chosen >= T.Ferns then
				break
			end
			local fern = ferns[(start + k - 1) % #ferns + 1]
			if apart(chosen, fern.X, fern.Z, T.Gap) then
				table.insert(chosen, { X = fern.X, Z = fern.Z, Where = "Fern" })
			end
		end
	end
	table.move(chosen, 1, #chosen, #spots + 1, spots)

	-- Spread along the river on its bed, up to where it reaches the lake.
	local path = shape.river
	local R, L = shape.tuning.River, shape.tuning.Lake
	local dry = #path
	for i, point in path do
		if (point.X - L.X) ^ 2 + (point.Z - L.Z) ^ 2 < L.Radius * L.Radius then
			dry = i - 1
			break
		end
	end
	if dry >= 2 then
		for k = 0, T.River - 1 do
			local index = math.clamp(math.floor((k + 0.5) / T.River * (dry - 1)) + 1, 1, dry - 1)
			local a, b = path[index], path[index + 1]
			local dx, dz = b.X - a.X, b.Z - a.Z
			local length = math.max(math.sqrt(dx * dx + dz * dz), 1e-6)
			local across = rng.range(-0.6, 0.6) * R.BedHalf
			table.insert(spots, { X = a.X - dz / length * across, Z = a.Z + dx / length * across, Where = "River" })
		end
	end

	local lake: { Spot } = {}
	local tries = 0
	while #lake < T.Lake and tries < T.Lake * TRIES do
		tries += 1
		local angle, out = rng.range(0, 2 * math.pi), L.Radius * 0.7 * math.sqrt(rng.next())
		local x, z = L.X + math.cos(angle) * out, L.Z + math.sin(angle) * out
		if apart(lake, x, z, T.Gap) then
			table.insert(lake, { X = x, Z = z, Where = "Lake" })
		end
	end
	table.move(lake, 1, #lake, #spots + 1, spots)
	return spots
end

-- Whether a bone a player grabbed at `takenAt` (nil if never) is back for
-- them at `now`.
function LagoonBones.ready(takenAt: number?, now: number, T: Tuning): boolean
	return takenAt == nil or now - takenAt >= T.Respawn
end

return LagoonBones
