--!strict
-- BrontoStyle (ModuleScript) -> ReplicatedStorage.BrontoStyle
-- Pure proportions for the Brachiosaurus car, in hull space (-z forward),
-- made to look like Dino Valley's Brontosaurus (Parks/Dino buildFace): a
-- round head of stretched balls in place of the mesh's box, with a snout, a
-- paler jaw, a dark mouth wrapping round between them, blunt peg teeth, and
-- eyes in mounds with lids; and two rows of orange ball scales with dark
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

-- The park's head, in its own units, its snout level: 36 wide, its snout's
-- tip at z -28 and top at y 7, which sits RAISE over the mesh head's top so
-- the head covers the top of the mesh neck.
local WIDTH = 40 -- units across the mesh head
local FRONT, TOP, RAISE = -28, 7, 3

local function head(): { Block }
	local blocks = {
		ball("Snout", "skin", 0, -2, -5, 36, 18, 46),
		ball("Jaw", "jaw", 0, -9.96, -4.87, 32, 12, 42, -5),
		-- Tipped so the corners of the mouth rise into a slight smile.
		ball("Mouth", "mouth", 0, -7.5, -6, 34, 5, 44, 4),
		ball("Throat", "body", 0, -11, 9.32, 31, 19, 38, 16),
		-- The back of the skull, over the top of the mesh neck.
		ball("Crown", "skin", 0, 0, 10, 34, 16, 30),
	}
	for i = 0, 14 do
		local angle = math.rad(20 + i * 10)
		table.insert(
			blocks,
			ball("Tooth", "tooth", math.cos(angle) * 16, -6.5, -5 - math.sin(angle) * 20.5, 2.2, 3.2, 2)
		)
	end
	for _, side in { -1, 1 } do
		table.insert(blocks, ball("Nostril", "dark", side * 5, 2.9, -22, 2.6, 1.4, 3.6, -25))
		table.insert(blocks, ball("EyeMound", "body", side * 15.5, 0.87, 16.9, 10, 11, 14, 16))
		table.insert(blocks, ball("Eye", "eye", side * 18.6, 1.15, 15.9, 6.4, 6.4, 6.4))
		table.insert(blocks, ball("Pupil", "dark", side * 21.34, 1.455, 14.84, 1, 3.8, 3, 16))
		table.insert(blocks, ball("Glint", "glint", side * 21.25, 2.585, 14.53, 0.8, 0.8, 0.8))
		table.insert(blocks, ball("UpperLid", "body", side * 18.6, 3.84, 16.67, 7.8, 4.6, 8.8, 16))
		table.insert(blocks, ball("LowerLid", "body", side * 18.6, -1.83, 15.04, 7.6, 3.6, 8.6, 16))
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
