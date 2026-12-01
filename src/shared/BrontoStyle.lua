--!strict
-- BrontoStyle (ModuleScript) -> ReplicatedStorage.BrontoStyle
-- Pure proportions for the Brachiosaurus car, in hull space (-z forward),
-- made to look like Dino Valley's Brontosaurus (Parks/Dino buildFace): a
-- blocky head in place of the mesh's box, with the park head's snout, paler
-- jaw, dark mouth wrapping round between them, blunt peg teeth, and eyes in
-- mounds with lids; and two rows of orange ball scales with dark
-- spots between them down its back and up the back of its neck. Its tail's
-- scales are DinoStyle.tailScales. Each follows its fitted mesh piece, so it
-- also fits garage previews. DinoDress.blocks builds them.

local Style = {}

export type Bounds = { x: number, y: number, z: number, sx: number, sy: number, sz: number }

-- A block, turned `pitch` degrees about x (its front up), as DinoStyle.Block.
export type Block = {
	name: string,
	color: string, -- "skin", "body", "jaw", "mouth", "tooth", "eye", "glint", "dark", "scale" or "spot"
	x: number,
	y: number,
	z: number,
	sx: number,
	sy: number,
	sz: number,
	pitch: number,
	fang: number?,
	jaw: boolean?,
	round: boolean?,
}

local function box(
	name: string,
	color: string,
	x: number,
	y: number,
	z: number,
	sx: number,
	sy: number,
	sz: number
): Block
	return { name = name, color = color, x = x, y = y, z = z, sx = sx, sy = sy, sz = sz, pitch = 0 }
end

local function ball(
	name: string,
	color: string,
	x: number,
	y: number,
	z: number,
	sx: number,
	sy: number,
	sz: number,
	pitch: number?
): Block
	return {
		name = name,
		color = color,
		x = x,
		y = y,
		z = z,
		sx = sx,
		sy = sy,
		sz = sz,
		pitch = pitch or 0,
		round = true,
	}
end

-- The head in its own units: 36 wide, its snout's tip at z -28 and top at
-- y 7, which sits RAISE over the mesh head's top so the head covers the top
-- of the mesh neck.
local WIDTH = 40 -- units across the mesh head
local FRONT, TOP, RAISE = -28, 7, 3

local function head(): { Block }
	local blocks = {
		box("Snout", "skin", 0, 0, -8, 36, 14, 40),
		-- A forehead a step over the snout.
		box("Cranium", "skin", 0, 1, 13, 36, 16, 20),
		box("Mouth", "mouth", 0, -8.25, -8, 34, 2.5, 38),
		box("Jaw", "jaw", 0, -12.5, -7, 33, 6, 38),
		box("Throat", "body", 0, -12, 14, 32, 14, 20),
	}
	-- Teeth stick out of the dark mouth, across its front and down its sides.
	for _, x in { -12, -6, 0, 6, 12 } do
		table.insert(blocks, box("Tooth", "tooth", x, -8.25, -26.75, 2.5, 2.5, 2.5))
	end
	for _, side in { -1, 1 } do
		for _, z in { -21, -15.5, -10, -4.5, 1 } do
			table.insert(blocks, box("Tooth", "tooth", side * 16.5, -8.25, z, 2.5, 2.5, 2.5))
		end
		table.insert(blocks, box("Nostril", "dark", side * 6, 7.3, -23, 3, 1, 3))
		table.insert(blocks, box("EyeMound", "body", side * 17, 2, 14, 6, 12, 12))
		table.insert(blocks, box("Eye", "eye", side * 19.6, 2, 13, 1.6, 6, 6))
		table.insert(blocks, box("Pupil", "dark", side * 20.5, 1.8, 12.4, 0.6, 4, 2.4))
		table.insert(blocks, box("Glint", "glint", side * 20.6, 3.6, 11.3, 0.6, 1.2, 1.2))
		-- Heavy lids, sleepy like the park's.
		table.insert(blocks, box("UpperLid", "body", side * 18.3, 6, 13.5, 6.4, 2.4, 7.6))
		table.insert(blocks, box("LowerLid", "body", side * 18.3, -1.4, 13.5, 6.4, 1.6, 7.6))
	end
	return blocks
end

-- The head, scaled to the mesh head's width, its snout at the mesh head's
-- front, a little over its top.
function Style.head(mesh: Bounds): { Block }
	local k = mesh.sx / WIDTH
	local ox = mesh.x
	local oy = mesh.y + mesh.sy / 2 + (RAISE - TOP) * k
	local oz = mesh.z - mesh.sz / 2 - FRONT * k
	local blocks = head()
	for _, block in blocks do
		block.x, block.y, block.z = ox + block.x * k, oy + block.y * k, oz + block.z * k
		block.sx, block.sy, block.sz = block.sx * k, block.sy * k, block.sz * k
	end
	return blocks
end

-- The top of the back down the mesh body, measured a third of the way out
-- from its middle, front to back: (z, y) as shares of its size from its middle.
local BACK = {
	{ -0.411, 0.436 },
	{ -0.278, 0.501 },
	{ 0.033, 0.497 },
	{ 0.167, 0.395 },
	{ 0.256, 0.29 },
	{ 0.344, 0.164 },
	{ 0.433, 0.024 },
}
local ROW = 0.25 -- each row of scales out from the middle, as a share of the width
local SCALE = 0.085 -- a back scale's width, as a share of the body's
local SCALES = 12 -- in each row
local THIN = 0.012 -- a spot's thickness, as a share of the piece's height
-- Spots between the rows: (x, z) as shares of the body's size from its
-- middle, then width and length as shares of its width and length.
local SPOTS = {
	{ 0.1, -0.3, 0.18, 0.12 },
	{ -0.12, -0.2, 0.14, 0.1 },
	{ 0.02, -0.08, 0.2, 0.14 },
	{ -0.1, 0.05, 0.16, 0.1 },
	{ 0.12, 0.12, 0.13, 0.1 },
	{ -0.04, 0.22, 0.17, 0.11 },
	{ 0.09, 0.32, 0.12, 0.08 },
}

-- The back's height at `z`, and its pitch there in degrees, front up.
local function backAt(body: Bounds, z: number): (number, number)
	local share = (z - body.z) / body.sz
	local i = 1
	while i < #BACK - 1 and share > BACK[i + 1][1] do
		i += 1
	end
	local a, b = BACK[i], BACK[i + 1]
	local t = (share - a[1]) / (b[1] - a[1])
	local y = body.y + (a[2] + (b[2] - a[2]) * t) * body.sy
	local rise = (a[2] - b[2]) * body.sy
	local run = (b[1] - a[1]) * body.sz
	return y, math.deg(math.atan2(rise, run))
end

-- A flat spot lying on a surface at (x, y, z) that tips `pitch` degrees.
local function spot(x: number, y: number, z: number, sx: number, sz: number, thin: number, pitch: number): Block
	local p = math.rad(pitch)
	return {
		name = "Spot",
		color = "spot",
		x = x,
		y = y + math.cos(p) * thin * 0.3,
		z = z + math.sin(p) * thin * 0.3,
		sx = sx,
		sy = thin,
		sz = sz,
		pitch = pitch,
	}
end

-- Scales and spots on the back of the fitted mesh body.
function Style.body(body: Bounds): { Block }
	local blocks: { Block } = {}
	local size = SCALE * body.sx
	local first, last = BACK[1][1] + 0.01, BACK[#BACK][1] - 0.01
	for i = 0, SCALES - 1 do
		local z = body.z + (first + (last - first) * i / (SCALES - 1)) * body.sz
		local y = backAt(body, z)
		for _, side in { -1, 1 } do
			table.insert(blocks, ball("Scale", "scale", body.x + side * ROW * body.sx, y, z, size, size, size))
		end
	end
	for _, s in SPOTS do
		local z = body.z + s[2] * body.sz
		local y, pitch = backAt(body, z)
		table.insert(blocks, spot(body.x + s[1] * body.sx, y, z, s[3] * body.sx, s[4] * body.sz, THIN * body.sy, pitch))
	end
	return blocks
end

-- The back of the mesh neck, bottom to top: (y, z) as shares of its size
-- from its middle. Scales stop at NECK_TOP of the way up, under the head.
local NECK_FROM, NECK_TO = { -0.216, 0.443 }, { 0.447, 0.065 }
local NECK_TOP = 0.75
local NECK_SCALES = 6 -- in each row
local NECK_SCALE = 0.11 -- a neck scale's width, as a share of the neck's
-- Spots up the middle: how far up, x as a share of the width, then width and
-- length as shares of the neck's width and height.
local NECK_SPOTS = {
	{ 0.15, 0.05, 0.22, 0.07 },
	{ 0.4, -0.06, 0.18, 0.06 },
	{ 0.62, 0.04, 0.2, 0.06 },
}

-- Scales and spots up the back of the fitted mesh neck.
function Style.neck(neck: Bounds): { Block }
	local blocks: { Block } = {}
	local function at(t: number): (number, number)
		local y = NECK_FROM[1] + (NECK_TO[1] - NECK_FROM[1]) * t
		local z = NECK_FROM[2] + (NECK_TO[2] - NECK_FROM[2]) * t
		return neck.y + y * neck.sy, neck.z + z * neck.sz
	end
	local rise = (NECK_TO[1] - NECK_FROM[1]) * neck.sy
	local run = (NECK_FROM[2] - NECK_TO[2]) * neck.sz
	local pitch = math.deg(math.atan2(rise, run))
	local size = NECK_SCALE * neck.sx
	for i = 0, NECK_SCALES - 1 do
		local y, z = at(0.04 + (NECK_TOP - 0.04) * i / (NECK_SCALES - 1))
		for _, side in { -1, 1 } do
			table.insert(blocks, ball("Scale", "scale", neck.x + side * ROW * neck.sx, y, z, size, size, size))
		end
	end
	for _, s in NECK_SPOTS do
		local y, z = at(s[1])
		table.insert(blocks, spot(neck.x + s[2] * neck.sx, y, z, s[3] * neck.sx, s[4] * neck.sy, THIN * neck.sy, pitch))
	end
	return blocks
end

-- The row of scales down the top of its tail (DinoStyle.tailScales).
Style.TailScales = { At = { 0.06, 0.16, 0.26, 0.36, 0.46, 0.56 }, Size = 0.75 }

return Style
