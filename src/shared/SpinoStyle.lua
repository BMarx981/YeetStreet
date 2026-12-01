--!strict
-- Pure proportions for the Spinosaurus car's head, in hull space (-z
-- forward), built of blocks in place of the mesh's, fierce like the T-Rex
-- car's (TRexStyle): a long narrow snout like a crocodile's, wider at its tip,
-- yellow slit eyes under low angry brows, and an open jaw lined with sharp
-- teeth that chomps. Nothing sticks up out of the top. It follows the fitted
-- mesh head, so it also fits garage previews. DinoDress.blocks builds it.

local Style = {}

export type Bounds = { x: number, y: number, z: number, sx: number, sy: number, sz: number }

-- A block, turned `pitch` degrees about x (its front up), as DinoStyle.Block.
export type Block = {
	name: string,
	color: string, -- "skin", "stripe", "belly", "mouth", "tooth", "eye" or "dark"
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

-- The head in its own units: from the snout's tip at z -18 to the back of
-- the cranium at z 18. Its frame sits RAISE under the mesh head's top.
local LENGTH = 36
local FRONT = -18
local RAISE = 8
local HINGE_Y, HINGE_Z = -5.5, 7
local JAW_OPEN = 20 -- degrees
-- Upper fangs come out of the gum at GUM, all fangs buried ROOT deep.
local GUM = -5.7
local ROOT = 0.5

local function box(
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
	return { name = name, color = color, x = x, y = y, z = z, sx = sx, sy = sy, sz = sz, pitch = pitch or 0 }
end

-- A fang `length` long out of the gum at (x, y, z), pointing `point`.
local function fang(name: string, x: number, y: number, z: number, length: number, width: number, point: number): Block
	local block = box(name, "tooth", x, y + point * (length - ROOT) / 2, z, width * 0.8, length + ROOT, width)
	block.fang = point
	return block
end

-- Hangs a block from the open jaw's hinge.
local function jaw(block: Block): Block
	local open = -math.rad(JAW_OPEN)
	local y, z = block.y, block.z
	block.y = HINGE_Y + y * math.cos(open) - z * math.sin(open)
	block.z = HINGE_Z + y * math.sin(open) + z * math.cos(open)
	block.pitch = -JAW_OPEN
	block.jaw = true
	return block
end

local function blocks(): { Block }
	local head = {
		box("Cranium", "skin", 0, 0.5, 12, 22, 15, 12),
		box("Snout", "skin", 0, -0.5, -6, 12, 9, 24),
		box("SnoutTip", "skin", 0, 0, -15.5, 15, 10, 5),
		box("Mouth", "mouth", 0, -5.2, -5, 11, 1, 24),
		box("Stripe", "stripe", 0, 8.05, 10, 22.4, 0.3, 2.5),
		box("Stripe", "stripe", 0, 8.05, 14.5, 22.4, 0.3, 2.5),
		jaw(box("Jaw", "belly", 0, -2.25, -12.5, 11.5, 4.5, 25)),
		jaw(box("JawTip", "belly", 0, -2.5, -22.75, 14, 5, 4.5)),
		jaw(box("Tongue", "mouth", 0, 0.5, -12, 7, 1, 16)),
	}
	for _, side in { -1, 1 } do
		table.insert(head, box("Brow", "stripe", side * 10.4, 6.4, 9, 2.4, 1.6, 7, -14))
		table.insert(head, box("Eye", "eye", side * 11.1, 4.5, 10, 1, 3.5, 3.6))
		table.insert(head, box("Pupil", "dark", side * 11.5, 4.5, 10, 1, 3, 1))
		table.insert(head, box("Nostril", "dark", side * 3, 4.1, -8, 2, 1, 2.4))
		for _, z in { -12, -8.5, -5, -1.5, 2 } do
			table.insert(head, fang("Fang", side * 5.3, GUM, z, 3.5, 1.6, -1))
		end
		table.insert(head, fang("Fang", side * 6.6, GUM, -14.5, 5, 2, -1))
		table.insert(head, fang("Fang", side * 2.6, GUM, -16.8, 5.5, 2, -1))
		for _, z in { -21, -17, -13, -9, -5 } do
			table.insert(head, jaw(fang("JawFang", side * 5, 0, z, 3, 1.6, 1)))
		end
		table.insert(head, jaw(fang("JawFang", side * 6.2, 0, -23.5, 4, 1.8, 1)))
	end
	return head
end

-- The head's scale and its frame's middle in hull space.
local function fit(head: Bounds): (number, number, number, number)
	local k = head.sz / LENGTH
	return k, head.x, head.y + head.sy / 2 - RAISE * k, head.z - head.sz / 2 - FRONT * k
end

-- The head, scaled to the mesh head's length, its snout at the mesh head's
-- front and its top at the mesh head's top.
function Style.head(head: Bounds): { Block }
	local k, ox, oy, oz = fit(head)
	local built = blocks()
	for _, block in built do
		block.x, block.y, block.z = ox + block.x * k, oy + block.y * k, oz + block.z * k
		block.sx, block.sy, block.sz = block.sx * k, block.sy * k, block.sz * k
	end
	return built
end

-- The point the jaw blocks swing about, in hull space.
function Style.jawHinge(head: Bounds): { x: number, y: number, z: number }
	local k, ox, oy, oz = fit(head)
	return { x = ox, y = oy + HINGE_Y * k, z = oz + HINGE_Z * k }
end

return Style
