--!strict
-- Pure proportions for the T-Rex car, in hull space (-z forward), drawn like
-- Dino Valley's T-Rex (TRexLook) in small: its blocky head in place of the
-- mesh's, with sharp fangs and the jaw hanging open, and a tan chest and dark
-- stripes on the mesh body. The brows sit low over the eyes so nothing sticks
-- up out of the head. The head follows the fitted mesh head and the rest the
-- fitted body, so they also fit garage previews.

local Style = {}

export type Bounds = { x: number, y: number, z: number, sx: number, sy: number, sz: number }

-- A block, turned `pitch` degrees about x (its front up). A fang is two
-- wedges coming to a point: `fang` 1 points up, -1 down.
export type Piece = {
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
}

-- The park head, in TRexLook's units: from its snout's front at z -18 to the
-- back of its cranium at z 17. Its frame sits RAISE under the mesh head's top.
local LENGTH = 35
local FRONT = -18
local RAISE = 10.75
local HINGE_Y, HINGE_Z = -3, 10
local JAW_OPEN = 22 -- degrees
-- Upper fangs come out of the gum at GUM, all fangs buried ROOT deep.
local GUM = -3.7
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
): Piece
	return { name = name, color = color, x = x, y = y, z = z, sx = sx, sy = sy, sz = sz, pitch = pitch or 0 }
end

-- A fang `length` long out of the gum at (x, y, z), pointing `point`.
local function fang(name: string, x: number, y: number, z: number, length: number, width: number, point: number): Piece
	local piece = box(name, "tooth", x, y + point * (length - ROOT) / 2, z, width * 0.8, length + ROOT, width)
	piece.fang = point
	return piece
end

-- Hangs a piece from the open jaw's hinge.
local function jaw(piece: Piece): Piece
	local open = -math.rad(JAW_OPEN)
	local y, z = piece.y, piece.z
	piece.y = HINGE_Y + y * math.cos(open) - z * math.sin(open)
	piece.z = HINGE_Z + y * math.sin(open) + z * math.cos(open)
	piece.pitch = -JAW_OPEN
	return piece
end

-- The park head's blocks in its own units and frame.
local function parkHead(): { Piece }
	local pieces = {
		box("Cranium", "skin", 0, 3, 9, 22, 12, 16),
		box("Snout", "skin", 0, 1.5, -7, 18, 9, 22),
		box("Mouth", "mouth", 0, -3.2, -7, 16, 1, 20),
		box("Stripe", "stripe", 0, 9.05, 6, 22.4, 0.3, 3),
		box("Stripe", "stripe", 0, 9.05, 11, 22.4, 0.3, 3),
		jaw(box("Jaw", "belly", 0, -2.5, -14, 16, 5, 28)),
		jaw(box("Tongue", "mouth", 0, 0.3, -14, 10, 1, 18)),
	}
	for _, side in { -1, 1 } do
		table.insert(pieces, box("Brow", "stripe", side * 10.3, 8, 3.5, 2.6, 1.6, 8, -10))
		table.insert(pieces, box("Eye", "eye", side * 11.1, 6, 6, 1, 3.5, 3.5))
		table.insert(pieces, box("Pupil", "dark", side * 11.5, 6, 6, 1, 3, 1))
		table.insert(pieces, box("Nostril", "dark", side * 4.5, 6.1, -15, 2.5, 1, 2))
		for _, z in { -16, -12.5, -9, -5.5, -2 } do
			table.insert(pieces, fang("Fang", side * 8, GUM, z, 4.5, 2.2, -1))
		end
		table.insert(pieces, fang("Fang", side * 3, GUM, -16.5, 6.5, 2.6, -1))
		for _, z in { -25, -21, -17, -13, -9 } do
			table.insert(pieces, jaw(fang("JawFang", side * 6.8, 0, z, 3.5, 2, 1)))
		end
	end
	return pieces
end

-- The head, scaled to the mesh head's length, its snout at the mesh head's
-- front.
function Style.head(head: Bounds): { Piece }
	local k = head.sz / LENGTH
	local ox, oy, oz = head.x, head.y + head.sy / 2 - RAISE * k, head.z - head.sz / 2 - FRONT * k
	local pieces = parkHead()
	for _, piece in pieces do
		piece.x, piece.y, piece.z = ox + piece.x * k, oy + piece.y * k, oz + piece.z * k
		piece.sx, piece.sy, piece.sz = piece.sx * k, piece.sy * k, piece.sz * k
	end
	return pieces
end

-- The neck under the head, a tan chest and belly, and stripes over the back,
-- placed by eye on the T-Rex mesh body, as shares of its size from its middle.
function Style.body(body: Bounds): { Piece }
	local function part(
		name: string,
		color: string,
		x: number,
		y: number,
		z: number,
		sx: number,
		sy: number,
		sz: number,
		pitch: number?
	): Piece
		return box(
			name,
			color,
			body.x + x * body.sx,
			body.y + y * body.sy,
			body.z + z * body.sz,
			sx * body.sx,
			sy * body.sy,
			sz * body.sz,
			pitch
		)
	end
	local pieces = {
		part("Neck", "skin", 0, 0.469, -0.508, 0.785, 0.37, 0.28),
		part("Chest", "belly", 0, 0.16, -0.508, 0.62, 0.576, 0.018),
	}
	-- The belly runs under the chest from its front down to between the legs.
	local fy, fz = body.y - 0.099 * body.sy, body.z - 0.49 * body.sz
	local ty, tz = body.y - 0.469 * body.sy, body.z - 0.155 * body.sz
	local length = math.sqrt((fy - ty) ^ 2 + (tz - fz) ^ 2)
	local belly = box("Belly", "belly", body.x, (fy + ty) / 2, (fz + tz) / 2, 0.62 * body.sx, 0.04 * body.sy, length)
	belly.pitch = math.deg(math.atan2(fy - ty, tz - fz))
	table.insert(pieces, belly)
	for _, stripe in { { -0.367, 0.453, 0 }, { -0.208, 0.449, 0 }, { 0.25, 0.263, 15 }, { 0.392, 0.156, 18 } } do
		table.insert(pieces, part("Stripe", "stripe", 0, stripe[2], stripe[1], 1.04, 0.05, 0.067, stripe[3]))
	end
	return pieces
end

return Style
