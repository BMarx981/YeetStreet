--!strict
-- Pure proportions for the Spinosaurus car's head, in hull space (-z
-- forward), built of blocks in place of the mesh's, fierce like the T-Rex
-- car's (TRexStyle): a long narrow snout like a crocodile's, wider at its tip,
-- yellow slit eyes under low angry brows, and an open jaw lined with sharp
-- teeth that chomps. Nothing sticks up out of the top. It follows the fitted
-- mesh head, so it also fits garage previews. DinoDress.blocks builds it.
-- Also the paint its body and legs had, as blocks, for a look whose meshes
-- drop their textures.

local Style = {}

export type Bounds = { x: number, y: number, z: number, sx: number, sy: number, sz: number }

-- A block, turned `pitch` degrees about x (its front up), as DinoStyle.Block.
export type Block = {
	name: string,
	color: string, -- "skin", "stripe", "belly", "mouth", "tooth", "eye", "dark" or "foot"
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

-- The paint the mesh body's texture had, as blocks on the fitted mesh body
-- once the look drops its textures (DinoCars, Plain), all as shares of its
-- size from its middle, measured on the mesh. Its middle is a box: the top,
-- the sides and the belly are the fitted bounds' from STRIPES' front to back.
-- Each stripe is a band THICK deep over the top and down each side to
-- STRIPE_LOW: { z, width }.
local STRIPES = { { 0.025, 0.063 }, { -0.15, 0.063 } }
local STRIPE_LOW = 0.14
-- The thin stripes over its lower hips behind: { z, width, top, side } where
-- the hips' top is `top` up and their sides `side` out. Down the sides to
-- HIP_LOW.
local HIP_STRIPES = {
	{ 0.292, 0.016, 0.149, 0.382 },
	{ 0.339, 0.016, 0.109, 0.358 },
	{ 0.374, 0.016, 0.081, 0.341 },
}
local HIP_LOW = -0.2
-- The pale belly under its middle and up each side to STRIPE_LOW, from
-- BELLY_LOW: { z, length }.
local BELLY = { -0.094, 0.476 }
local BELLY_LOW = -0.47
-- Paint stands off the surface this deep, as shares of the size across it.
local THICK_Y, THICK_X = 0.03, 0.02
-- A tan foot round the bottom FOOT of each leg, FOOT_WIDE of its width and
-- round its column front to back, which leaves out the spike beside it:
-- { z, depth } as shares of the leg's depth, measured on the mesh legs.
local FOOT = 0.2
local FOOT_WIDE = 0.96
local FRONT_FOOT = { 0.08, 0.82 }
local BACK_FOOT = { -0.06, 0.8 }

-- A band over the top of the fitted mesh body at z, `width` long, the top at
-- `top` and the sides at `side`, down each side to `low` (all in studs), in
-- blocks named `name`, added to `paint`.
local function band(
	paint: { Block },
	body: Bounds,
	name: string,
	z: number,
	width: number,
	top: number,
	side: number,
	low: number
)
	local ty, tx = THICK_Y * body.sy, THICK_X * body.sx
	table.insert(paint, box(name, "stripe", body.x, top + ty / 2, z, 2 * (side + tx), ty, width))
	for _, s in { -1, 1 } do
		table.insert(paint, box(name, "stripe", body.x + s * (side + tx / 2), (top + low) / 2, z, tx, top - low, width))
	end
end

-- The stripes and pale belly painted on the mesh body, on the fitted body.
function Style.body(body: Bounds): { Block }
	local paint: { Block } = {}
	local top, side = body.y + body.sy / 2, body.sx / 2
	for _, stripe in STRIPES do
		local z, width = body.z + stripe[1] * body.sz, stripe[2] * body.sz
		band(paint, body, "Stripe", z, width, top, side, body.y + STRIPE_LOW * body.sy)
	end
	for _, stripe in HIP_STRIPES do
		local z, width = body.z + stripe[1] * body.sz, stripe[2] * body.sz
		local hipTop, hipSide = body.y + stripe[3] * body.sy, stripe[4] * body.sx
		band(paint, body, "HipStripe", z, width, hipTop, hipSide, body.y + HIP_LOW * body.sy)
	end
	local ty, tx = THICK_Y * body.sy, THICK_X * body.sx
	local z, length = body.z + BELLY[1] * body.sz, BELLY[2] * body.sz
	local bottom = body.y - body.sy / 2
	table.insert(paint, box("Belly", "belly", body.x, bottom - ty / 2, z, body.sx * 0.96, ty, length))
	local low, high = body.y + BELLY_LOW * body.sy, body.y + STRIPE_LOW * body.sy
	for _, s in { -1, 1 } do
		table.insert(
			paint,
			box("Belly", "belly", body.x + s * (side + tx / 2), (low + high) / 2, z, tx, high - low, length)
		)
	end
	return paint
end

-- The tan foot painted on a mesh leg, round the bottom of the fitted leg's
-- column, `column` ({ z, depth }).
local function foot(leg: Bounds, column: { number }): { Block }
	local height = FOOT * leg.sy
	local y = leg.y - leg.sy / 2 + height / 2
	local z, depth = leg.z + column[1] * leg.sz, column[2] * leg.sz
	return { box("Foot", "foot", leg.x, y, z, leg.sx * FOOT_WIDE, height, depth) }
end

-- The tan foot on a fitted front leg.
function Style.frontFoot(leg: Bounds): { Block }
	return foot(leg, FRONT_FOOT)
end

-- The tan foot on a fitted back leg.
function Style.backFoot(leg: Bounds): { Block }
	return foot(leg, BACK_FOOT)
end

-- The point the jaw blocks swing about, in hull space.
function Style.jawHinge(head: Bounds): { x: number, y: number, z: number }
	local k, ox, oy, oz = fit(head)
	return { x = ox, y = oy + HINGE_Y * k, z = oz + HINGE_Z * k }
end

return Style
