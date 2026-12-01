--!strict
-- Pure proportions for the T-Rex car, in hull space (-z forward), drawn like
-- Dino Valley's T-Rex (TRexLook) in small: its blocky head in place of the
-- mesh's, with sharp fangs and the jaw hanging open, and a tan chest, a smooth
-- back over the mesh's studs, and dark stripes on the mesh body. The brows sit
-- low over the eyes so nothing sticks up out of the head. The head follows the fitted mesh head and the rest the
-- fitted body, so they also fit garage previews.

local Style = {}

export type Bounds = { x: number, y: number, z: number, sx: number, sy: number, sz: number }

-- A block, turned `pitch` degrees about x (its front up). A fang is two
-- wedges coming to a point: `fang` 1 points up, -1 down. A `jaw` piece swings
-- on the jaw hinge (Style.jawHinge).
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
	jaw: boolean?,
}

-- The park head, in TRexLook's units: from its snout's front at z -18 to the
-- back of its cranium at z 17. Its frame sits RAISE under the mesh head's top.
local LENGTH = 35
local FRONT = -18
local RAISE = 10.75
local HINGE_Y, HINGE_Z = -3, 10
local JAW_OPEN = 22 -- degrees
-- Chomping while it runs (Style.jawTurn): Degrees is how far a full chomp
-- shuts the jaw from its open rest, short of the JAW_OPEN that closes it.
Style.Chomp = {
	Degrees = 18,
}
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
	piece.jaw = true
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

-- The park head's scale and its frame's middle in hull space.
local function fit(head: Bounds): (number, number, number, number)
	local k = head.sz / LENGTH
	return k, head.x, head.y + head.sy / 2 - RAISE * k, head.z - head.sz / 2 - FRONT * k
end

-- The head, scaled to the mesh head's length, its snout at the mesh head's
-- front.
function Style.head(head: Bounds): { Piece }
	local k, ox, oy, oz = fit(head)
	local pieces = parkHead()
	for _, piece in pieces do
		piece.x, piece.y, piece.z = ox + piece.x * k, oy + piece.y * k, oz + piece.z * k
		piece.sx, piece.sy, piece.sz = piece.sx * k, piece.sy * k, piece.sz * k
	end
	return pieces
end

-- The point the jaw pieces swing about, in hull space.
function Style.jawHinge(head: Bounds): { x: number, y: number, z: number }
	local k, ox, oy, oz = fit(head)
	return { x = ox, y = oy + HINGE_Y * k, z = oz + HINGE_Z * k }
end

-- How far the jaw has turned shut from its open rest, in radians (front up),
-- at a running leg's `phase` (DinoLegs), one chomp a step. `amount` is how
-- big the legs swing from 0 to 1: still or flying it hangs open.
function Style.jawTurn(amount: number, phase: number): number
	return math.rad(Style.Chomp.Degrees) * math.clamp(amount, 0, 1) * (0.5 - 0.5 * math.cos(phase))
end

-- Dark stripes down the tail, like the park T-Rex's one on each tail block
-- (DinoStyle.tailStripes).
Style.TailStripes = {
	At = { 0.08, 0.25, 0.42, 0.59, 0.76 },
	Band = 0.07,
}

-- The bottom of the back plate, from the shoulders to the tail, as (z, y)
-- shares of the body's size from its middle, measured just over the studs
-- on the T-Rex mesh body's back.
local BACK = { { -0.499, 0.502 }, { -0.102, 0.502 }, { 0.145, 0.412 }, { 0.427, 0.243 }, { 0.506, 0.119 } }
local BACK_THICK = 0.06
-- Where the stripes cross the back, as z shares.
local STRIPES = { -0.367, -0.208, 0.25, 0.392 }

-- The neck under the head, a tan chest and belly, a plate over the studs on
-- the back, and stripes across it, placed by eye on the T-Rex mesh body, as
-- shares of its size from its middle.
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
	-- The back plate's slabs lie just over the mesh's studs, from one point
	-- of BACK to the next, each a little longer so they overlap.
	local thick = BACK_THICK * body.sy
	local plates: { Piece } = {}
	for i = 1, #BACK - 1 do
		local ay, az = body.y + BACK[i][2] * body.sy, body.z + BACK[i][1] * body.sz
		local by, bz = body.y + BACK[i + 1][2] * body.sy, body.z + BACK[i + 1][1] * body.sz
		local pitch = math.atan2(ay - by, bz - az)
		local span = math.sqrt((ay - by) ^ 2 + (bz - az) ^ 2) + thick
		local y = (ay + by) / 2 + math.cos(pitch) * thick / 2
		local z = (az + bz) / 2 + math.sin(pitch) * thick / 2
		local plate = box("Back", "skin", body.x, y, z, 0.96 * body.sx, thick, span, math.deg(pitch))
		table.insert(plates, plate)
		table.insert(pieces, plate)
	end
	-- Stripes lie on the plate's top, half sunk in.
	for _, share in STRIPES do
		local z = body.z + share * body.sz
		for _, plate in plates do
			if math.abs(z - plate.z) <= plate.sz / 2 then
				local pitch = math.rad(plate.pitch)
				local y = plate.y + (plate.z - z) * math.tan(pitch) + thick / 2 / math.cos(pitch)
				table.insert(
					pieces,
					box("Stripe", "stripe", body.x, y, z, 1.04 * body.sx, 0.05 * body.sy, 0.067 * body.sz, plate.pitch)
				)
				break
			end
		end
	end
	return pieces
end

-- A talon out of the tip of each of the mesh's toes and fingers, whose own
-- claws were painted on its texture: from its root inside the toe or finger,
-- through a bend, to its tip, curving down more toward the tip, as a slim
-- faceted spike (DinoStyle.spike) `width` and `depth` from its middle at the
-- root. Measured on the T-Rex mesh's left leg and arm as shares of the limb's
-- size from its middle, (x, y, z) for each point, and mirrored for the right.
export type Talon = {
	root: { x: number, y: number, z: number },
	middle: { x: number, y: number, z: number },
	tip: { x: number, y: number, z: number },
	width: number,
	depth: number,
}

type Shape = { root: { number }, middle: { number }, tip: { number }, width: number, depth: number }

local TOE: Shape = {
	root = { 0, -0.401, -0.407 },
	middle = { 0, -0.415, -0.526 },
	tip = { 0, -0.472, -0.632 },
	width = 0.102, -- share of the leg's width
	depth = 0.043, -- share of its height
}
local TOES = { -0.343, 0.285 } -- x shares, the outer toe first
-- Two on each hand, side by side in its tapered end, following its line
-- forward and a little down, and splaying apart toward their tips.
local FINGERS: { Shape } = {
	{
		root = { -0.17, -0.28, -0.317 },
		middle = { -0.189, -0.371, -0.476 },
		tip = { -0.226, -0.523, -0.595 },
		width = 0.085,
		depth = 0.061,
	},
	{
		root = { 0.075, -0.28, -0.317 },
		middle = { 0.09, -0.371, -0.476 },
		tip = { 0.132, -0.523, -0.595 },
		width = 0.085,
		depth = 0.061,
	},
}

local function talon(limb: Bounds, shape: Shape, x: number): Talon
	local mirror = if limb.x < 0 then 1 else -1
	local function at(point: { number })
		return {
			x = limb.x + mirror * (point[1] + x) * limb.sx,
			y = limb.y + point[2] * limb.sy,
			z = limb.z + point[3] * limb.sz,
		}
	end
	return {
		root = at(shape.root),
		middle = at(shape.middle),
		tip = at(shape.tip),
		width = shape.width * limb.sx,
		depth = shape.depth * limb.sy,
	}
end

-- A talon on each toe of the fitted leg.
function Style.footClaws(leg: Bounds): { Talon }
	local talons = {}
	for _, x in TOES do
		table.insert(talons, talon(leg, TOE, x))
	end
	return talons
end

-- The two talons at the end of the fitted arm's hand.
function Style.armClaws(arm: Bounds): { Talon }
	local talons = {}
	for _, finger in FINGERS do
		table.insert(talons, talon(arm, finger, 0))
	end
	return talons
end

return Style
