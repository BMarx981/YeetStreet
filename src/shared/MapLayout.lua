--!strict
-- MapLayout (ModuleScript) -> ReplicatedStorage.MapLayout
-- Where the hub and stunt parks sit on the map, seen from above. Each area is
-- a rectangle on the ground (X and Z are its center, Width runs along X and
-- Depth along Z) with an arrival point where the teleport menu puts a car.
-- Heading is the arriving car's facing in degrees: 0 faces -Z, positive turns
-- left. An area may have an Annex, a second rectangle that is part of it,
-- such as Dino Valley's lagoon. The layout itself lives in Tuning.Map. Pure,
-- see InputAxes.

local MapLayout = {}

-- "Hub" and "Park" areas are teleport stops; "Open" keeps ground clear, such
-- as the long jump's landing field.
export type Kind = "Hub" | "Park" | "Open"

export type Rect = {
	X: number,
	Z: number,
	Width: number,
	Depth: number,
}

export type Area = {
	Id: string,
	Name: string,
	Kind: Kind,
	X: number,
	Z: number,
	Width: number,
	Depth: number,
	ArriveX: number,
	ArriveZ: number,
	Heading: number,
	Annex: Rect?,
}

export type Bounds = {
	MinX: number,
	MaxX: number,
	MinZ: number,
	MaxZ: number,
}

-- The area's rectangles: its own, then its annex if it has one.
local function rects(a: Area): { Rect }
	return if a.Annex then { a :: Rect, a.Annex } else { a :: Rect }
end

local function rectsOverlap(a: Rect, b: Rect, gap: number): boolean
	local apartX = math.abs(a.X - b.X) - (a.Width + b.Width) / 2
	local apartZ = math.abs(a.Z - b.Z) - (a.Depth + b.Depth) / 2
	return apartX < gap and apartZ < gap
end

-- Whether the two areas, annexes included, come closer than `gap` studs.
function MapLayout.overlaps(a: Area, b: Area, gap: number): boolean
	for _, ra in rects(a) do
		for _, rb in rects(b) do
			if rectsOverlap(ra, rb, gap) then
				return true
			end
		end
	end
	return false
end

-- Whether the point is inside the area or its annex, or on an edge.
function MapLayout.contains(a: Area, x: number, z: number): boolean
	for _, r in rects(a) do
		if math.abs(x - r.X) <= r.Width / 2 and math.abs(z - r.Z) <= r.Depth / 2 then
			return true
		end
	end
	return false
end

-- The first area the point is in, or nil between areas.
function MapLayout.at(areas: { Area }, x: number, z: number): Area?
	for _, a in areas do
		if MapLayout.contains(a, x, z) then
			return a
		end
	end
	return nil
end

-- The teleport menu's places: every hub and park, in layout order.
function MapLayout.stops(areas: { Area }): { Area }
	local stops = {}
	for _, a in areas do
		if a.Kind ~= "Open" then
			table.insert(stops, a)
		end
	end
	return stops
end

function MapLayout.find(areas: { Area }, id: string): Area?
	for _, a in areas do
		if a.Id == id then
			return a
		end
	end
	return nil
end

local function insideRect(r: Rect, bounds: Bounds): boolean
	return r.X - r.Width / 2 >= bounds.MinX
		and r.X + r.Width / 2 <= bounds.MaxX
		and r.Z - r.Depth / 2 >= bounds.MinZ
		and r.Z + r.Depth / 2 <= bounds.MaxZ
end

-- Whether every rectangle of the area is inside `bounds`.
local function inside(a: Area, bounds: Bounds): boolean
	for _, r in rects(a) do
		if not insideRect(r, bounds) then
			return false
		end
	end
	return true
end

-- Everything wrong with the layout, one line each: repeated ids, areas
-- closer than `gap`, areas past the bounds, and arrivals outside their area.
-- An area may instead sit wholly on one of `lots`, ground built outside the
-- bounds.
function MapLayout.problems(areas: { Area }, bounds: Bounds, gap: number, lots: { Bounds }?): { string }
	local problems = {}
	local seen: { [string]: boolean } = {}
	for i, a in areas do
		if seen[a.Id] then
			table.insert(problems, `{a.Id} is used by more than one area`)
		end
		seen[a.Id] = true
		local onMap = inside(a, bounds)
		for _, lot in lots or {} do
			onMap = onMap or inside(a, lot)
		end
		if not onMap then
			table.insert(problems, `{a.Id} reaches past the edge of the map`)
		end
		if not MapLayout.contains(a, a.ArriveX, a.ArriveZ) then
			table.insert(problems, `{a.Id} has its arrival point outside the area`)
		end
		for j = i + 1, #areas do
			local b = areas[j]
			if MapLayout.overlaps(a, b, gap) then
				table.insert(problems, `{a.Id} and {b.Id} are closer than {gap} studs`)
			end
		end
	end
	return problems
end

return MapLayout
