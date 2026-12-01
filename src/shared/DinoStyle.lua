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
	-- A box root the size of the body where the tail starts, so its edges
	-- carry on from the body's: Width of the body's width across, Height of
	-- the mesh tail's height above and below its middle, which sits Lift of
	-- that height above the plain root.
	Root: { Width: number, Height: number, Lift: number }?,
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

-- A tail is lofted through rings of eight points round its middle line:
-- right, top right, top, top left, left, bottom left, bottom, bottom right.
-- At its root the ring is the Root box, or without one a diamond; halfway
-- back it is a diamond 0.6 the size of the plain root's; then it closes to
-- one point at the tip. A diamond ring's in-between points sit halfway
-- along its edges. Each ring's plane follows the slope from root to tip.
type Ring = { Vec }

local function ring(center: Vec, halfWidth: number, halfDepth: number, corner: number, upY: number, upZ: number): Ring
	local points: Ring = {}
	for _, offset in
		{
			{ 1, 0 },
			{ corner, corner },
			{ 0, 1 },
			{ -corner, corner },
			{ -1, 0 },
			{ -corner, -corner },
			{ 0, -1 },
			{ corner, -corner },
		}
	do
		local up = offset[2] * halfDepth
		table.insert(points, {
			x = center.x + offset[1] * halfWidth,
			y = center.y + upY * up,
			z = center.z + upZ * up,
		})
	end
	return points
end

local function lerp(a: Vec, b: Vec, t: number): Vec
	return { x = a.x + (b.x - a.x) * t, y = a.y + (b.y - a.y) * t, z = a.z + (b.z - a.z) * t }
end

type Loft = { rootCenter: Vec, rootRing: Ring, middle: Vec, middleRing: Ring, tip: Vec, bend: number }

-- The rings a tail is lofted through. The plain root is never wider than the
-- body allows.
local function tailLoft(tail: Bounds, bodyWidth: number, shape: Tail): Loft
	local root = DinoStyle.tailRoot(tail)
	local width = math.min(tail.sx * shape.Width, bodyWidth * 0.3)
	local depth = math.min(tail.sy * 0.4, width * 0.9)
	local reach = tail.sz * shape.Length
	local middle = { x = root.x, y = root.y - reach * 0.06, z = root.z + reach * 0.55 }
	local tip = { x = root.x, y = root.y - reach * 0.18, z = root.z + reach }
	local dy, dz = tip.y - root.y, tip.z - root.z
	local length = math.sqrt(dy * dy + dz * dz)
	local upY, upZ = math.abs(dz) / length, -dy * math.sign(dz) / length
	local box = shape.Root
	local rootCenter = if box then { x = root.x, y = root.y + box.Lift * tail.sy, z = root.z } else root
	local rootRing = if box
		then ring(rootCenter, bodyWidth * box.Width / 2, tail.sy * box.Height, 1, upY, upZ)
		else ring(root, width, depth, 0.5, upY, upZ)
	return {
		rootCenter = rootCenter,
		rootRing = rootRing,
		middle = middle,
		middleRing = ring(middle, width * 0.6, depth * 0.6, 0.5, upY, upZ),
		tip = tip,
		bend = 0.55,
	}
end

-- The tail's middle and ring `u` of the way from root to tip.
local function tailSection(loft: Loft, u: number): (Vec, Ring)
	local points: Ring = {}
	if u <= loft.bend then
		local t = u / loft.bend
		for i, point in loft.rootRing do
			points[i] = lerp(point, loft.middleRing[i], t)
		end
		return lerp(loft.rootCenter, loft.middle, t), points
	end
	local t = (u - loft.bend) / (1 - loft.bend)
	for i, point in loft.middleRing do
		points[i] = lerp(point, loft.tip, t)
	end
	return lerp(loft.middle, loft.tip, t), points
end

-- The tail in place of the mesh's own `tail`: a closed surface, its root
-- capped by triangles round the root ring's middle.
function DinoStyle.tail(tail: Bounds, bodyWidth: number, shape: Tail): Mesh
	local loft = tailLoft(tail, bodyWidth, shape)
	local vertices: { Vec } = {}
	local faces: { { number } } = {}
	for _, point in loft.rootRing do
		table.insert(vertices, point)
	end
	for _, point in loft.middleRing do
		table.insert(vertices, point)
	end
	table.insert(vertices, loft.rootCenter)
	table.insert(vertices, loft.tip)
	local cap, tip = 17, 18
	for i = 1, 8 do
		local a, b = i, i % 8 + 1
		table.insert(faces, { a, b, b + 8 })
		table.insert(faces, { a, b + 8, a + 8 })
		table.insert(faces, { a + 8, b + 8, tip })
		table.insert(faces, { b, a, cap })
	end
	return { vertices = vertices, faces = faces }
end

-- Stripes stand this far out from the tail's middle, as a share of its size
-- there, so they sit just on top of its surface.
local STRIPE_LIFT = 1.08

-- A band over the top half of the tail at each of `stripes`, from its right
-- side over the top to its left, in the order given.
function DinoStyle.tailStripes(tail: Bounds, bodyWidth: number, shape: Tail, stripes: Stripes): Mesh
	local loft = tailLoft(tail, bodyWidth, shape)
	local vertices: { Vec } = {}
	local faces: { { number } } = {}
	for _, at in stripes.At do
		local first = #vertices
		for _, u in { at - stripes.Band / 2, at + stripes.Band / 2 } do
			local center, points = tailSection(loft, u)
			for i = 1, 5 do
				table.insert(vertices, lerp(center, points[i], STRIPE_LIFT))
			end
		end
		for j = 1, 4 do
			local a, b = first + j, first + j + 1
			table.insert(faces, { a, b, b + 5 })
			table.insert(faces, { a, b + 5, a + 5 })
		end
	end
	return { vertices = vertices, faces = faces }
end

-- A ball on the top edge of the tail at each of `scales`, in the order given,
-- colored "scale".
function DinoStyle.tailScales(tail: Bounds, bodyWidth: number, shape: Tail, scales: Scales): { Block }
	local loft = tailLoft(tail, bodyWidth, shape)
	local balls: { Block } = {}
	for _, at in scales.At do
		local center, points = tailSection(loft, at)
		local top = points[3]
		local d = math.sqrt((top.x - center.x) ^ 2 + (top.y - center.y) ^ 2 + (top.z - center.z) ^ 2)
		local size = scales.Size * d
		table.insert(balls, {
			name = "Scale",
			color = "scale",
			x = top.x,
			y = top.y,
			z = top.z,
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
