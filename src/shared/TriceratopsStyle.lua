--!strict
-- Pure proportions for the mesh triceratops, in hull space (-z forward).
-- Details follow the fitted head, so they also fit garage previews. The tail
-- is DinoStyle's. The head mesh lost the bottom of its snout when its horns
-- and eyes were split off, so a blocky beak and a lower jaw that chomps fill
-- it (DinoDress.blocks).

local Style = {}

export type Bounds = { x: number, y: number, z: number, sx: number, sy: number, sz: number }
export type Horn = { x: number, y: number, z: number, length: number, girth: number, tilt: number, splay: number }
export type Eye = { socket: Bounds, ball: Bounds, pupil: Bounds, glint: Bounds, brow: Bounds, browRoll: number }
-- A block, turned `pitch` degrees about x (its front up), as DinoStyle.Block.
export type Block = {
	name: string,
	color: string, -- "skin", "beak" or "mouth"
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

-- Where the horn mesh goes. The root is its foot, buried in the head so only
-- the taper shows; girth widens it, tilt leans its tip toward the nose and splay
-- toward +x, both in degrees.
function Style.horns(head: Bounds): { Horn }
	local horns: { Horn } = {}
	for _, side in { -1, 1 } do
		table.insert(horns, {
			x = head.x + side * head.sx * 0.08,
			y = head.y - head.sy * 0.17,
			z = head.z - head.sz * 0.02,
			length = head.sy * 0.95,
			girth = 0.82,
			tilt = 42,
			splay = side * 10,
		})
	end
	table.insert(horns, {
		x = head.x,
		y = head.y - head.sy * 0.288,
		z = head.z - head.sz * 0.356,
		length = head.sy * 0.42,
		girth = 1.6,
		tilt = 5,
		splay = 0,
	})
	return horns
end

-- Skin over the hole left by the old nose horn.
function Style.noseCap(head: Bounds): Bounds
	return {
		x = head.x,
		y = head.y - head.sy * 0.31,
		z = head.z - head.sz * 0.38,
		sx = head.sx * 0.206,
		sy = head.sy * 0.18,
		sz = head.sz * 0.225,
	}
end

-- A socket over the hole left by the old eye, then the eye on top of it.
function Style.eyes(head: Bounds): { Eye }
	local eyes: { Eye } = {}
	for _, side in { -1, 1 } do
		local x = head.x + side * head.sx * 0.115
		local y = head.y - head.sy * 0.177
		local z = head.z - head.sz * 0.207
		local socket = { x = x, y = y, z = z, sx = head.sx * 0.17, sy = head.sy * 0.22, sz = head.sz * 0.015 }
		local size = head.sy * 0.19
		local ball = { x = x, y = y, z = z - head.sz * 0.01, sx = size, sy = size, sz = size * 0.55 }
		local pupil = {
			x = x,
			y = y,
			z = ball.z - ball.sz * 0.36,
			sx = size * 0.5,
			sy = size * 0.62,
			sz = ball.sz * 0.4,
		}
		table.insert(eyes, {
			socket = socket,
			ball = ball,
			pupil = pupil,
			glint = {
				x = x + size * 0.13,
				y = y + size * 0.17,
				z = pupil.z - pupil.sz * 0.42,
				sx = size * 0.16,
				sy = size * 0.16,
				sz = size * 0.08,
			},
			brow = {
				x = x,
				y = y + socket.sy * 0.52,
				z = z - head.sz * 0.005,
				sx = socket.sx,
				sy = head.sy * 0.05,
				sz = head.sz * 0.03,
			},
			browRoll = side * 8,
		})
	end
	return eyes
end

-- The beak and jaw are measured on the car's fitted head mesh, REF, and
-- stretched from it to any other head. The jaw hangs JAW_OPEN degrees open
-- about HINGE, more than a chomp shuts it (TRexStyle.Chomp).
local REF = { x = 0, y = 1.489, z = -2.69, sx = 5.33, sy = 2.92, sz = 5.64 }
local HINGE = { y = 0.33, z = -3.15 }
local JAW_OPEN = 20

local function box(name: string, color: string, y: number, z: number, sx: number, sy: number, sz: number): Block
	return { name = name, color = color, x = 0, y = y, z = z, sx = sx, sy = sy, sz = sz, pitch = 0 }
end

-- Hangs a block, placed with the mouth shut, from the open jaw's hinge.
local function jaw(block: Block): Block
	local open = -math.rad(JAW_OPEN)
	local y, z = block.y - HINGE.y, block.z - HINGE.z
	block.y = HINGE.y + y * math.cos(open) - z * math.sin(open)
	block.z = HINGE.z + y * math.sin(open) + z * math.cos(open)
	block.pitch = -JAW_OPEN
	block.jaw = true
	return block
end

local function stretch(head: Bounds, block: Block): Block
	block.x = head.x + (block.x - REF.x) * head.sx / REF.sx
	block.y = head.y + (block.y - REF.y) * head.sy / REF.sy
	block.z = head.z + (block.z - REF.z) * head.sz / REF.sz
	block.sx, block.sy, block.sz = block.sx * head.sx / REF.sx, block.sy * head.sy / REF.sy, block.sz * head.sz / REF.sz
	return block
end

-- The bottom of the snout: skin filling it, a hooked beak at its front, a
-- dark mouth line, and the lower jaw with its own beak and a dark floor.
function Style.mouth(head: Bounds): { Block }
	local blocks = {
		box("Snout", "skin", 0.8, -4.35, 1.24, 0.8, 2.1),
		box("Beak", "beak", 0.62, -5.42, 1, 0.6, 0.5),
		box("BeakHook", "beak", 0.3, -5.58, 0.7, 0.2, 0.22),
		box("Mouth", "mouth", 0.37, -4.3, 1.2, 0.07, 2.2),
		jaw(box("Jaw", "skin", 0.17, -4.2, 1.12, 0.3, 2)),
		jaw(box("JawBeak", "beak", 0.2, -5.3, 0.86, 0.32, 0.3)),
		jaw(box("MouthFloor", "mouth", 0.335, -4.2, 1, 0.03, 1.9)),
	}
	for _, block in blocks do
		stretch(head, block)
	end
	return blocks
end

-- The point the jaw blocks swing about, in hull space.
function Style.jawHinge(head: Bounds): { x: number, y: number, z: number }
	return {
		x = head.x,
		y = head.y + (HINGE.y - REF.y) * head.sy / REF.sy,
		z = head.z + (HINGE.z - REF.z) * head.sz / REF.sz,
	}
end

return Style
