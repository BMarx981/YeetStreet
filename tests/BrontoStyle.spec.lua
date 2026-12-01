--!strict
local Check = require("./Check")
local Style = require("../src/shared/BrontoStyle")

-- The Brachiosaurus mesh's pieces, fitted.
local HEAD = { x = 0, y = 5.39, z = -5.32, sx = 2.28, sy = 1.32, sz = 1.45 }
local BODY = { x = 0, y = 1.008, z = 0.675, sx = 3.8, sy = 2.94, sz = 6.75 }
local NECK = { x = 0, y = 3.643, z = -3.635, sx = 2.32, sy = 4.83, sz = 2.83 }

local function named(blocks: { Style.Block }, name: string): { Style.Block }
	local found = {}
	for _, block in blocks do
		if block.name == name then
			table.insert(found, block)
		end
	end
	return found
end

local function mirrored(blocks: { Style.Block }, middle: number)
	for _, block in blocks do
		if math.abs(block.x - middle) > 1e-6 then
			local found = false
			for _, other in blocks do
				if
					other.name == block.name
					and math.abs((other.x - middle) + (block.x - middle)) < 1e-6
					and math.abs(other.y - block.y) < 1e-6
					and math.abs(other.z - block.z) < 1e-6
				then
					found = true
				end
			end
			Check.eq(found, true, `{block.name} has a mirror`)
		end
	end
end

Check.test("the snout reaches the mesh head's front, a little over its top", function()
	local head = Style.head(HEAD)
	local snout = named(head, "Snout")[1]
	Check.near(snout.z - snout.sz / 2, HEAD.z - HEAD.sz / 2, "front")
	local over = snout.y + snout.sy / 2 - (HEAD.y + HEAD.sy / 2)
	Check.eq(over > 0 and over < HEAD.sy * 0.15, true, "just over the top")
	Check.near(snout.sx, HEAD.sx * 0.9, "nearly as wide as the mesh head")
end)

Check.test("a blocky head with the park's parts: snout, paler jaw, dark mouth and throat", function()
	local head = Style.head(HEAD)
	for _, name in { "Snout", "Cranium", "Jaw", "Mouth", "Throat" } do
		Check.eq(#named(head, name), 1, name)
	end
	for _, block in head do
		Check.eq(block.round, nil, `{block.name} is a block`)
		Check.eq(block.jaw, nil, `{block.name} doesn't chomp`)
	end
	local snout, jaw = named(head, "Snout")[1], named(head, "Jaw")[1]
	Check.eq(jaw.y < snout.y, true, "jaw under the snout")
	Check.eq(jaw.color, "jaw")
	Check.eq(named(head, "Mouth")[1].color, "mouth")
end)

Check.test("blunt peg teeth round the front of the mouth, showing past it", function()
	local head = Style.head(HEAD)
	local teeth = named(head, "Tooth")
	local snout = named(head, "Snout")[1]
	local mouth = named(head, "Mouth")[1]
	local cranium = named(head, "Cranium")[1]
	Check.eq(#teeth, 15)
	for _, tooth in teeth do
		Check.eq(tooth.fang, nil, "not pointed")
		Check.eq(tooth.sy < tooth.sx * 2, true, "short")
		Check.eq(tooth.y < snout.y - snout.sy / 2, true, "under the snout")
		Check.eq(tooth.z < cranium.z - cranium.sz / 2, true, "in front of the cranium")
		local front = tooth.z - tooth.sz / 2 < mouth.z - mouth.sz / 2
		local side = math.abs(tooth.x - HEAD.x) + tooth.sx / 2 > mouth.sx / 2
		Check.eq(front or side, true, "sticks out of the mouth")
	end
end)

Check.test("eyes in mounds at the back of the head, standing out past the snout", function()
	local head = Style.head(HEAD)
	local snout = named(head, "Snout")[1]
	local eyes = named(head, "Eye")
	Check.eq(#eyes, 2)
	for _, eye in eyes do
		Check.eq(math.abs(eye.x - HEAD.x) > snout.sx / 2 - eye.sx / 2, true, "out at the side")
		Check.eq(eye.z > snout.z, true, "behind the snout's middle")
		Check.eq(eye.color, "eye")
	end
	Check.eq(#named(head, "EyeMound"), 2)
	Check.eq(#named(head, "UpperLid"), 2)
	Check.eq(#named(head, "LowerLid"), 2)
	Check.eq(#named(head, "Pupil"), 2)
	Check.eq(#named(head, "Glint"), 2)
	Check.eq(#named(head, "Nostril"), 2)
end)

Check.test("the head is mirrored and scales with the mesh head", function()
	local head = Style.head(HEAD)
	mirrored(head, HEAD.x)
	local big = Style.head({ x = 0, y = 5.39, z = -5.32, sx = 4.56, sy = 2.64, sz = 2.9 })
	Check.eq(#big, #head)
	Check.near(big[1].sx, head[1].sx * 2)
end)

Check.test("two rows of orange scales down the back, on its top", function()
	local back = Style.body(BODY)
	local scales = named(back, "Scale")
	Check.eq(#scales >= 16, true, "two long rows")
	mirrored(scales, BODY.x)
	local top = BODY.y + BODY.sy / 2
	local front, rear = math.huge, -math.huge
	for _, scale in scales do
		Check.eq(scale.round, true)
		Check.eq(scale.color, "scale")
		Check.eq(scale.y <= top + scale.sy / 2 + 1e-6, true, "no higher than the back")
		Check.eq(scale.y > BODY.y, true, "on the top half")
		front, rear = math.min(front, scale.z), math.max(rear, scale.z)
	end
	Check.eq(rear - front > BODY.sz * 0.7, true, "most of the back's length")
end)

Check.test("flat dark spots lie on the back between the rows", function()
	local back = Style.body(BODY)
	local spots = named(back, "Spot")
	local row = math.huge
	for _, scale in named(back, "Scale") do
		row = math.min(row, math.abs(scale.x - BODY.x))
	end
	Check.eq(#spots >= 5, true)
	for _, spot in spots do
		Check.eq(spot.color, "spot")
		Check.eq(spot.sy < spot.sx / 5, true, "flat")
		Check.eq(math.abs(spot.x - BODY.x) + spot.sx / 2 < row, true, "between the rows")
		Check.eq(spot.y > BODY.y, true, "on top")
	end
end)

Check.test("scales and spots climb the back of the neck", function()
	local neck = Style.neck(NECK)
	local scales = named(neck, "Scale")
	Check.eq(#scales >= 8, true)
	Check.eq(#named(neck, "Spot") >= 2, true)
	mirrored(scales, NECK.x)
	for _, block in neck do
		Check.eq(block.z > NECK.z, true, `{block.name} on the back half`)
		Check.eq(block.z < NECK.z + NECK.sz / 2 + block.sz, true, `{block.name} near the back`)
		Check.eq(math.abs(block.y - NECK.y) < NECK.sy / 2, true, `{block.name} within its height`)
	end
	for _, spot in named(neck, "Spot") do
		Check.eq(spot.pitch > 45, true, "lying on the steep back")
	end
end)

Check.test("the tail's scales go down its middle, smaller than the back's", function()
	Check.eq(#Style.TailScales.At >= 4, true)
	Check.eq(Style.TailScales.Size > 0, true)
end)

Check.finish("BrontoStyle")
