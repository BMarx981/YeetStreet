--!strict
-- DinoStyle (ModuleScript) -> ReplicatedStorage.DinoStyle
-- Pure shapes shared by the dino car looks, in hull space (-z forward): a
-- tail built in place of a mesh's own, tapering to one point, and its side to
-- side sway, stripes and a row of scales across its top, and talons on toes
-- and fingers. Each look sets its tail's Tail numbers (DinoCars.Looks).

local DinoStyle = {}

export type Vec = { x: number, y: number, z: number }
export type Bounds = { x: number, y: number, z: number, sx: number, sy: number, sz: number }
export type Mesh = { vertices: { Vec }, faces: { { number } } }
-- A block in hull space, turned `pitch` degrees about x (its front up), its
-- color named. A fang is two wedges coming to a point: `fang` 1 points up, -1
-- down. A `round` block is a ball stretched to its size. A `jaw` block swings
-- on a jaw hinge, to chomp.
export type Block = {
	name: string,
	color: string,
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
export type Tail = {
	Length: number, -- how far back it reaches, in lengths of the mesh's own tail
	Width: number, -- half its width at the root, as a share of the mesh tail's width
}
-- Stripes across the top of a tail: the middle of each, At, and how long each
-- is, Band, as shares of the tail's length from its root.
export type Stripes = { At: { number }, Band: number }
-- Balls down the top of a tail: the middle of each, At, as shares of the
-- tail's length from its root, and each one's width, Size, as a share of the
-- tail's half depth there.
export type Scales = { At: { number }, Size: number }

-- Diamond cross sections and one shared point make a faceted, curved spike.
-- The section planes follow the spike's slope.
function DinoStyle.spike(root: Vec, middle: Vec, tip: Vec, width: number, depth: number): Mesh
	local vertices: { Vec } = {}
	local faces: { { number } } = {}
	local dy, dz = tip.y - root.y, tip.z - root.z
	local length = math.sqrt(dy * dy + dz * dz)
	local upY, upZ = math.abs(dz) / length, -dy * math.sign(dz) / length
	local sections = { root, middle }
	for i, center in sections do
		local scale = if i == #sections then 0.6 else 1
		for _, offset in { { width, 0 }, { 0, depth }, { -width, 0 }, { 0, -depth } } do
			table.insert(vertices, {
				x = center.x + offset[1] * scale,
				y = center.y + upY * offset[2] * scale,
				z = center.z + upZ * offset[2] * scale,
			})
		end
	end
	table.insert(vertices, tip)
	for section = 0, #sections - 2 do
		local offset = section * 4
		for i = 1, 4 do
			local a, b = offset + i, offset + i % 4 + 1
			table.insert(faces, { a, b, b + 4 })
			table.insert(faces, { a, b + 4, a + 4 })
		end
	end
	local offset = (#sections - 1) * 4
	for i = 1, 4 do
		table.insert(faces, { offset + i, offset + i % 4 + 1, #vertices })
	end
	table.insert(faces, { 1, 3, 2 })
	table.insert(faces, { 1, 4, 3 })
	return { vertices = vertices, faces = faces }
end

-- The tail's side to side swing.
DinoStyle.TailSway = {
	Degrees = 14, -- to each side
	Period = 1.8, -- seconds for one full swing there and back
}

-- The tail's angle about its root at `time` seconds, in radians.
function DinoStyle.tailSway(time: number): number
	local sway = DinoStyle.TailSway
	return math.rad(sway.Degrees) * math.sin(2 * math.pi * time / sway.Period)
end

-- Where the tail meets the body: the front of the mesh's own tail.
function DinoStyle.tailRoot(tail: Bounds): Vec
	return { x = tail.x, y = tail.y + tail.sy * 0.15, z = tail.z - tail.sz / 2 }
end

-- The spike (DinoStyle.spike) a tail is, never wider at the root than the
-- body allows: its root, bend, tip, half width, and half depth.
local function tailSpike(tail: Bounds, bodyWidth: number, shape: Tail): (Vec, Vec, Vec, number, number)
	local root = DinoStyle.tailRoot(tail)
	local width = math.min(tail.sx * shape.Width, bodyWidth * 0.3)
	local reach = tail.sz * shape.Length
	return root,
		{ x = root.x, y = root.y - reach * 0.06, z = root.z + reach * 0.55 },
		{ x = root.x, y = root.y - reach * 0.18, z = root.z + reach },
		width,
		math.min(tail.sy * 0.4, width * 0.9)
end

-- The tail in place of the mesh's own `tail`.
function DinoStyle.tail(tail: Bounds, bodyWidth: number, shape: Tail): Mesh
	return DinoStyle.spike(tailSpike(tail, bodyWidth, shape))
end

-- The middle of the tail and its size there, as a share of the root's, `u`
-- of the way from root to tip, and the way its top faces.
local function tailSection(root: Vec, middle: Vec, tip: Vec, u: number): (Vec, number, number, number)
	local dy, dz = tip.y - root.y, tip.z - root.z
	local length = math.sqrt(dy * dy + dz * dz)
	local upY, upZ = math.abs(dz) / length, -dy * math.sign(dz) / length
	local bend = (middle.z - root.z) / dz
	local from, to, t, scale
	if u <= bend then
		from, to, t = root, middle, u / bend
		scale = 1 - 0.4 * t
	else
		from, to, t = middle, tip, (u - bend) / (1 - bend)
		scale = 0.6 * (1 - t)
	end
	return {
		x = from.x + (to.x - from.x) * t,
		y = from.y + (to.y - from.y) * t,
		z = from.z + (to.z - from.z) * t,
	},
		scale,
		upY,
		upZ
end

-- Stripes stand this far out from the tail's middle, as a share of its size
-- there, so they sit just on top of its surface.
local STRIPE_LIFT = 1.08

-- A band over the top two faces of the tail at each of `stripes`, each band
-- a chevron of four faces, in the order given.
function DinoStyle.tailStripes(tail: Bounds, bodyWidth: number, shape: Tail, stripes: Stripes): Mesh
	local root, middle, tip, width, depth = tailSpike(tail, bodyWidth, shape)
	local vertices: { Vec } = {}
	local faces: { { number } } = {}
	for _, at in stripes.At do
		local first = #vertices
		for _, u in { at - stripes.Band / 2, at + stripes.Band / 2 } do
			local center, scale, upY, upZ = tailSection(root, middle, tip, u)
			local w, d = width * scale * STRIPE_LIFT, depth * scale * STRIPE_LIFT
			table.insert(vertices, { x = center.x + w, y = center.y, z = center.z })
			table.insert(vertices, { x = center.x, y = center.y + upY * d, z = center.z + upZ * d })
			table.insert(vertices, { x = center.x - w, y = center.y, z = center.z })
		end
		local right1, top1, left1 = first + 1, first + 2, first + 3
		local right2, top2, left2 = first + 4, first + 5, first + 6
		table.insert(faces, { right1, top1, top2 })
		table.insert(faces, { right1, top2, right2 })
		table.insert(faces, { left1, top2, top1 })
		table.insert(faces, { left1, left2, top2 })
	end
	return { vertices = vertices, faces = faces }
end

-- A ball on the top edge of the tail at each of `scales`, in the order given,
-- colored "scale".
function DinoStyle.tailScales(tail: Bounds, bodyWidth: number, shape: Tail, scales: Scales): { Block }
	local root, middle, tip, _, depth = tailSpike(tail, bodyWidth, shape)
	local balls: { Block } = {}
	for _, at in scales.At do
		local center, scale, upY, upZ = tailSection(root, middle, tip, at)
		local d = depth * scale
		local size = scales.Size * d
		table.insert(balls, {
			name = "Scale",
			color = "scale",
			x = center.x,
			y = center.y + upY * d,
			z = center.z + upZ * d,
			sx = size,
			sy = size,
			sz = size,
			pitch = 0,
			round = true,
		})
	end
	return balls
end

-- A talon out of the tip of a toe or finger: from its root inside it, through
-- a bend, to its tip, curving down more toward the tip, as a slim spike
-- (DinoStyle.spike) `width` and `depth` from its middle at the root. A
-- TalonShape gives each point as (x, y, z) shares of the limb's size from its
-- middle, measured on a left limb, and width and depth as shares of its width
-- and height.
export type TalonShape = { root: { number }, middle: { number }, tip: { number }, width: number, depth: number }
export type Talon = { root: Vec, middle: Vec, tip: Vec, width: number, depth: number }

-- The talon `shape` on the fitted `limb`, moved `x` shares of its width
-- toward the dino's middle, and mirrored on a right limb.
function DinoStyle.talon(limb: Bounds, shape: TalonShape, x: number): Talon
	local mirror = if limb.x < 0 then 1 else -1
	local function at(point: { number }): Vec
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

return DinoStyle
