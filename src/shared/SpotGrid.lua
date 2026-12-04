--!strict
-- SpotGrid (ModuleScript) -> ReplicatedStorage.SpotGrid
-- Things on the map seen from above, filed by square cells Cell studs
-- across, so what is near a point is found without looking at everything,
-- such as the plants round a car (BushRustle). Pure, see InputAxes.

local SpotGrid = {}

export type Grid = {
	cell: number,
	cells: { [string]: { [any]: boolean } },
	at: { [any]: string }, -- each thing's cell
}

function SpotGrid.new(cell: number): Grid
	return { cell = cell, cells = {}, at = {} }
end

local function key(i: number, k: number): string
	return `{i},{k}`
end

local function cellOf(grid: Grid, x: number, z: number): (number, number)
	return math.floor(x / grid.cell), math.floor(z / grid.cell)
end

-- Files `thing` at (x, z), moving it if it was filed already.
function SpotGrid.add(grid: Grid, thing: any, x: number, z: number)
	SpotGrid.remove(grid, thing)
	local id = key(cellOf(grid, x, z))
	local cell = grid.cells[id]
	if not cell then
		cell = {}
		grid.cells[id] = cell
	end
	cell[thing] = true
	grid.at[thing] = id
end

function SpotGrid.remove(grid: Grid, thing: any)
	local id = grid.at[thing]
	if not id then
		return
	end
	grid.at[thing] = nil
	local cell = grid.cells[id]
	cell[thing] = nil
	if next(cell) == nil then
		grid.cells[id] = nil
	end
end

-- Everything filed in the cells within `reach` of (x, z): all within reach,
-- and some a little past it.
function SpotGrid.near(grid: Grid, x: number, z: number, reach: number): { any }
	local found = {}
	local i0, k0 = cellOf(grid, x - reach, z - reach)
	local i1, k1 = cellOf(grid, x + reach, z + reach)
	for i = i0, i1 do
		for k = k0, k1 do
			local cell = grid.cells[key(i, k)]
			if cell then
				for thing in cell do
					table.insert(found, thing)
				end
			end
		end
	end
	return found
end

return SpotGrid
