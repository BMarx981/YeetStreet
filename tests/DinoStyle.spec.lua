--!strict
local Check = require("./Check")
local DinoStyle = require("../src/shared/DinoStyle")

local TAIL = { x = 0, y = 0.3, z = 4.5, sx = 2.1, sy = 1.1, sz = 3.2 }

local function widthAt(mesh: DinoStyle.Mesh, z: number): number
	local minX, maxX = math.huge, -math.huge
	for _, v in mesh.vertices do
		if math.abs(v.z - z) < 0.6 then
			minX, maxX = math.min(minX, v.x), math.max(maxX, v.x)
		end
	end
	return maxX - minX
end

Check.test("the tail tapers from its root to one point at the back", function()
	local mesh = DinoStyle.tail(TAIL, 4, { Length = 2, Width = 0.4 })
	local root = DinoStyle.tailRoot(TAIL)
	local tip = mesh.vertices[#mesh.vertices]
	Check.near(tip.z, root.z + TAIL.sz * 2, "reaches back Length tails")
	Check.near(tip.x, TAIL.x, "tip on the center line")
	local count = 0
	for _, v in mesh.vertices do
		if math.abs(v.z - tip.z) < 1e-6 and math.abs(v.y - tip.y) < 1e-6 then
			count += 1
		end
	end
	Check.eq(count, 1, "a single tip, not a blunt end")
	local rootWidth = widthAt(mesh, root.z)
	local middleWidth = widthAt(mesh, root.z + TAIL.sz * 2 * 0.55)
	Check.eq(middleWidth < rootWidth, true, "narrower halfway back")
end)

Check.test("Width sets the root's width as a share of the mesh tail's", function()
	local slim = DinoStyle.tail(TAIL, 10, { Length = 1, Width = 0.25 })
	local wide = DinoStyle.tail(TAIL, 10, { Length = 1, Width = 0.4 })
	local root = DinoStyle.tailRoot(TAIL).z
	Check.near(widthAt(slim, root), TAIL.sx * 0.25 * 2)
	Check.near(widthAt(wide, root), TAIL.sx * 0.4 * 2)
end)

Check.test("the root is never wider than the body allows", function()
	local mesh = DinoStyle.tail(TAIL, 2, { Length = 1, Width = 0.4 })
	Check.near(widthAt(mesh, DinoStyle.tailRoot(TAIL).z), 2 * 0.3 * 2)
end)

Check.test("the tail starts at the front of the mesh's tail, where it meets the body", function()
	local mesh = DinoStyle.tail(TAIL, 4, { Length = 2, Width = 0.4 })
	local root = DinoStyle.tailRoot(TAIL)
	Check.near(root.z, TAIL.z - TAIL.sz / 2)
	Check.near(mesh.vertices[1].z, root.z)
end)

-- A tail whose root is a box the size of the body's back where they meet.
local BOXED = { Length = 2, Width = 0.4, Root = { Width = 0.9, Height = 0.5, Lift = 0.1 } }

Check.test("a Root starts the tail as a box the size of the body there", function()
	local mesh = DinoStyle.tail(TAIL, 4, BOXED)
	local root = DinoStyle.tailRoot(TAIL)
	Check.near(widthAt(mesh, root.z), 4 * 0.9, "Root.Width of the body's width across")
	local high, low = mesh.vertices[1], mesh.vertices[1]
	local corners = 0
	for _, v in mesh.vertices do
		if math.abs(v.z - root.z) < 0.6 then
			high = if v.y > high.y then v else high
			low = if v.y < low.y then v else low
		end
	end
	local top = high.y
	-- The box leans back a little with the tail's slope, so measure along it.
	local across = math.sqrt((high.y - low.y) ^ 2 + (high.z - low.z) ^ 2)
	Check.near(across, 2 * 0.5 * TAIL.sy, "Root.Height of the mesh tail's height, both ways")
	Check.near((high.y + low.y) / 2, root.y + 0.1 * TAIL.sy, "lifted Root.Lift of it")
	for _, v in mesh.vertices do
		if math.abs(math.abs(v.x - root.x) - 4 * 0.9 / 2) < 1e-6 and math.abs(v.y - top) < 0.01 then
			corners += 1
		end
	end
	Check.eq(corners, 2, "square top corners, not a diamond")
end)

Check.test("a boxed tail still tapers to the same point", function()
	local boxed = DinoStyle.tail(TAIL, 4, BOXED)
	local plain = DinoStyle.tail(TAIL, 4, { Length = 2, Width = 0.4 })
	local a, b = boxed.vertices[#boxed.vertices], plain.vertices[#plain.vertices]
	Check.near(a.x, b.x, "tip x")
	Check.near(a.y, b.y, "tip y")
	Check.near(a.z, b.z, "tip z")
	local root = DinoStyle.tailRoot(TAIL)
	Check.near(
		widthAt(boxed, root.z + TAIL.sz * 2 * 0.55),
		widthAt(plain, root.z + TAIL.sz * 2 * 0.55),
		"same halfway back"
	)
end)

Check.test("the tail sways to both sides and repeats, within its angle", function()
	local period = DinoStyle.TailSway.Period
	local most = math.rad(DinoStyle.TailSway.Degrees)
	Check.near(DinoStyle.tailSway(0), 0, "starts centered")
	Check.near(DinoStyle.tailSway(period / 4), most, "full swing one way")
	Check.near(DinoStyle.tailSway(period * 3 / 4), -most, "full swing the other way")
	Check.near(DinoStyle.tailSway(1.3), DinoStyle.tailSway(1.3 + period), "repeats")
end)

Check.test("every tail has a closed surface without zero-area faces", function()
	for _, mesh in
		{
			DinoStyle.tail(TAIL, 6, { Length = 2, Width = 0.28 }),
			DinoStyle.tail(TAIL, 4, { Length = 2, Width = 0.4 }),
			DinoStyle.tail(TAIL, 4, BOXED),
		}
	do
		local edges: { [string]: number } = {}
		for _, face in mesh.faces do
			local a, b, c = mesh.vertices[face[1]], mesh.vertices[face[2]], mesh.vertices[face[3]]
			local ux, uy, uz = b.x - a.x, b.y - a.y, b.z - a.z
			local vx, vy, vz = c.x - a.x, c.y - a.y, c.z - a.z
			local area = (uy * vz - uz * vy) ^ 2 + (uz * vx - ux * vz) ^ 2 + (ux * vy - uy * vx) ^ 2
			Check.eq(area > 1e-10, true, "nonzero area")
			for i = 1, 3 do
				local p, q = face[i], face[i % 3 + 1]
				local key = `{math.min(p, q)},{math.max(p, q)}`
				edges[key] = (edges[key] or 0) + 1
			end
		end
		for _, count in edges do
			Check.eq(count, 2, "each edge belongs to two faces")
		end
	end
end)

local SHAPE = { Length = 2, Width = 0.4 }
local STRIPES = { At = { 0.04, 0.3, 0.6, 0.85 }, Band = 0.08 }

-- The vertices of each stripe, eight faces to a stripe.
local function stripesOf(mesh: DinoStyle.Mesh): { { DinoStyle.Vec } }
	local stripes = {}
	for i, face in mesh.faces do
		local k = (i - 1) // 8 + 1
		stripes[k] = stripes[k] or {}
		for _, v in face do
			table.insert(stripes[k], mesh.vertices[v])
		end
	end
	return stripes
end

Check.test("one chevron stripe across the top of the tail at each spot", function()
	local mesh = DinoStyle.tailStripes(TAIL, 4, SHAPE, STRIPES)
	Check.eq(#mesh.faces, #STRIPES.At * 8)
	local root = DinoStyle.tailRoot(TAIL)
	local reach = TAIL.sz * SHAPE.Length
	for k, stripe in stripesOf(mesh) do
		local from = root.z + reach * (STRIPES.At[k] - STRIPES.Band / 2)
		local to = root.z + reach * (STRIPES.At[k] + STRIPES.Band / 2)
		local top, side = -math.huge, math.huge
		for _, v in stripe do
			-- The top edge leans back with the tail's slope, like its sections.
			Check.eq(v.z >= from - TAIL.sy * 0.1 and v.z <= to + TAIL.sy * 0.1, true, "within its band")
			if math.abs(v.x - root.x) < 1e-6 then
				top = math.max(top, v.y)
			else
				side = math.min(side, v.y)
			end
		end
		Check.eq(top > side, true, "peaked over the top, down the sides")
	end
end)

Check.test("tail stripes are mirrored and narrow toward the tip", function()
	local mesh = DinoStyle.tailStripes(TAIL, 4, SHAPE, STRIPES)
	local root = DinoStyle.tailRoot(TAIL)
	local last = math.huge
	for _, stripe in stripesOf(mesh) do
		local left, right = 0, 0
		for _, v in stripe do
			left, right = math.min(left, v.x - root.x), math.max(right, v.x - root.x)
		end
		Check.near(left, -right, "mirrored")
		Check.eq(right < last, true, "narrower than the stripe before")
		last = right
	end
end)

Check.test("tail stripes stand just outside the tail's surface", function()
	local tail = DinoStyle.tail(TAIL, 4, SHAPE)
	local stripes = DinoStyle.tailStripes(TAIL, 4, SHAPE, { At = { STRIPES.Band / 2 }, Band = STRIPES.Band })
	local root = DinoStyle.tailRoot(TAIL)
	local tailWidth = widthAt(tail, root.z)
	local stripeWidth = 0
	for _, v in stripes.vertices do
		if math.abs(v.z - root.z) < 1e-6 then
			stripeWidth = math.max(stripeWidth, 2 * math.abs(v.x - root.x))
		end
	end
	Check.eq(stripeWidth > tailWidth, true, "wider than the tail")
	Check.eq(stripeWidth < tailWidth * 1.2, true, "but only just")
end)

Check.test("stripes on a boxed tail stand just outside its box", function()
	local tail = DinoStyle.tail(TAIL, 4, BOXED)
	local stripes = DinoStyle.tailStripes(TAIL, 4, BOXED, { At = { 0.01 }, Band = 0.02 })
	local root = DinoStyle.tailRoot(TAIL)
	local tailTop, stripeTop = -math.huge, -math.huge
	local tailWidth, stripeWidth = widthAt(tail, root.z), widthAt(stripes, root.z)
	for _, v in tail.vertices do
		if math.abs(v.z - root.z) < 0.6 then
			tailTop = math.max(tailTop, v.y)
		end
	end
	for _, v in stripes.vertices do
		stripeTop = math.max(stripeTop, v.y)
	end
	Check.eq(stripeWidth > tailWidth and stripeWidth < tailWidth * 1.2, true, "just wider than the box")
	Check.eq(stripeTop > tailTop and stripeTop < tailTop + TAIL.sy * 0.2, true, "just over its top")
end)

local SCALES = { At = { 0.1, 0.3, 0.5 }, Size = 0.8 }

Check.test("a row of round scales along the top of the tail, smaller toward the tip", function()
	local scales = DinoStyle.tailScales(TAIL, 4, SHAPE, SCALES)
	Check.eq(#scales, #SCALES.At)
	local root = DinoStyle.tailRoot(TAIL)
	local reach = TAIL.sz * SHAPE.Length
	local last = math.huge
	for k, scale in scales do
		Check.eq(scale.round, true, "round")
		Check.eq(scale.color, "scale")
		Check.near(scale.x, root.x, "down the middle")
		Check.near(scale.sx, scale.sy, "a ball")
		Check.near(scale.sx, scale.sz, "a ball")
		Check.eq(scale.sx < last, true, "smaller than the one before")
		last = scale.sx
		-- On the ridge: as high as a stripe's peak there, less its lift.
		local peak = -math.huge
		local stripe = DinoStyle.tailStripes(TAIL, 4, SHAPE, { At = { SCALES.At[k] }, Band = 0 })
		for _, v in stripe.vertices do
			peak = math.max(peak, v.y)
		end
		Check.eq(scale.y < peak and scale.y > peak - TAIL.sy * 0.2, true, "on the top")
		Check.near(scale.z, root.z + reach * SCALES.At[k], "at its spot", TAIL.sy * 0.1)
	end
end)

Check.test("the first tail scale is Size of the root's depth across", function()
	local scales = DinoStyle.tailScales(TAIL, 4, SHAPE, { At = { 0 }, Size = 0.8 })
	-- The root's half depth: min(sy * 0.4, half width * 0.9) = min(0.44, 0.756).
	Check.near(scales[1].sx, 0.8 * 0.44)
end)

local LIMB = { x = -1.5, y = -0.8, z = -1.2, sx = 1.6, sy = 2.4, sz = 2 }
local TALON = {
	root = { 0.1, -0.4, -0.3 },
	middle = { 0.1, -0.42, -0.4 },
	tip = { 0.1, -0.48, -0.55 },
	width = 0.08,
	depth = 0.05,
}

Check.test("a talon is placed by shares of its limb's size from its middle", function()
	local talon = DinoStyle.talon(LIMB, TALON, 0)
	Check.near(talon.root.x, LIMB.x + 0.1 * LIMB.sx)
	Check.near(talon.root.y, LIMB.y - 0.4 * LIMB.sy)
	Check.near(talon.tip.z, LIMB.z - 0.55 * LIMB.sz)
	Check.near(talon.width, 0.08 * LIMB.sx)
	Check.near(talon.depth, 0.05 * LIMB.sy)
	Check.near(DinoStyle.talon(LIMB, TALON, 0.2).root.x, talon.root.x + 0.2 * LIMB.sx, "x moves it across")
end)

Check.test("a right limb's talon mirrors the left's", function()
	local left = DinoStyle.talon(LIMB, TALON, 0.2)
	local right =
		DinoStyle.talon({ x = -LIMB.x, y = LIMB.y, z = LIMB.z, sx = LIMB.sx, sy = LIMB.sy, sz = LIMB.sz }, TALON, 0.2)
	for _, point in { "root", "middle", "tip" } do
		Check.near(right[point].x, -left[point].x)
		Check.near(right[point].y, left[point].y)
		Check.near(right[point].z, left[point].z)
	end
end)

Check.finish("DinoStyle")
