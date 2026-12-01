--!strict
local Check = require("./Check")
local Style = require("../src/shared/SpinoStyle")

-- The Spinosaurus mesh's head, fitted.
local HEAD = { x = 0, y = 1.5, z = -4.05, sx = 3.48, sy = 1.48, sz = 3.67 }

local function named(blocks: { Style.Block }, name: string): { Style.Block }
	local found = {}
	for _, block in blocks do
		if block.name == name then
			table.insert(found, block)
		end
	end
	return found
end

Check.test("the head fills the mesh head's length, snout forward", function()
	local head = Style.head(HEAD)
	for _, block in head do
		Check.eq(block.z >= HEAD.z - HEAD.sz / 2 - 1e-6, true, `{block.name} behind the snout's tip`)
		Check.eq(block.z <= HEAD.z + HEAD.sz / 2 + 1e-6, true, `{block.name} ahead of the head's back`)
	end
	local cranium = named(head, "Cranium")[1]
	local snout = named(head, "Snout")[1]
	Check.near(cranium.z + cranium.sz / 2, HEAD.z + HEAD.sz / 2, "cranium reaches the back")
	Check.near(snout.z - snout.sz / 2, HEAD.z - HEAD.sz / 2, "snout reaches the front")
	Check.near(cranium.y + cranium.sy / 2, HEAD.y + HEAD.sy / 2, "cranium as high as the mesh head")
end)

Check.test("a long narrow snout that widens at its tip, like a spinosaurus's", function()
	local head = Style.head(HEAD)
	local cranium = named(head, "Cranium")[1]
	local snout = named(head, "Snout")[1]
	local tip = named(head, "SnoutTip")[1]
	Check.eq(snout.sz > cranium.sz * 1.5, true, "long")
	Check.eq(snout.sx < cranium.sx * 0.7, true, "narrow")
	Check.eq(tip.sx > snout.sx, true, "wider at the tip")
	Check.near(tip.z - tip.sz / 2, snout.z - snout.sz / 2, "at the front")
end)

Check.test("nothing sticks up out of the top of the head", function()
	local head = Style.head(HEAD)
	local cranium = named(head, "Cranium")[1]
	local top = cranium.y + cranium.sy / 2
	for _, block in head do
		local reach = math.abs(math.cos(math.rad(block.pitch))) * block.sy / 2
			+ math.abs(math.sin(math.rad(block.pitch))) * block.sz / 2
		Check.eq(block.y + reach <= top + cranium.sy * 0.1, true, `{block.name} no bump`)
	end
end)

Check.test("rows of sharp teeth: upper fangs point down, lower fangs point up", function()
	local head = Style.head(HEAD)
	local upper = named(head, "Fang")
	local lower = named(head, "JawFang")
	Check.eq(#upper >= 10, true, "a full upper row")
	Check.eq(#lower >= 10, true, "a full lower row")
	local snout = named(head, "Snout")[1]
	for _, fang in upper do
		Check.eq(fang.fang, -1)
		Check.eq(fang.y < snout.y - snout.sy / 2, true, "hangs below the snout")
	end
	for _, fang in lower do
		Check.eq(fang.fang, 1)
	end
	local longest, front = 0, upper[1]
	for _, fang in upper do
		longest = math.max(longest, fang.sy)
		if fang.z < front.z then
			front = fang
		end
	end
	Check.near(front.sy, longest, "the front fangs are the biggest")
end)

Check.test("the jaw hangs open and swings on the hinge", function()
	local head = Style.head(HEAD)
	local hinge = Style.jawHinge(HEAD)
	Check.near(hinge.x, HEAD.x, "hinge on the center line")
	local jaw = named(head, "Jaw")[1]
	Check.eq(jaw.pitch < 0, true, "front of the jaw tipped down")
	Check.eq(jaw.y < named(head, "Mouth")[1].y, true)
	local swinging = {}
	for _, block in head do
		if block.jaw then
			swinging[block.name] = true
			Check.eq(block.z < hinge.z, true, `{block.name} in front of the hinge`)
		end
	end
	Check.eq(swinging.Jaw, true)
	Check.eq(swinging.JawTip, true)
	Check.eq(swinging.Tongue, true)
	Check.eq(swinging.JawFang, true)
	Check.eq(swinging.Fang, nil, "upper fangs stay on the snout")
	Check.eq(swinging.Snout, nil)
end)

Check.test("fierce eyes on the sides of the head under low, angry brows", function()
	local head = Style.head(HEAD)
	local cranium = named(head, "Cranium")[1]
	local eyes = named(head, "Eye")
	Check.eq(#eyes, 2)
	for _, eye in eyes do
		Check.eq(math.abs(eye.x - HEAD.x) >= cranium.sx / 2, true, "on the side")
		Check.eq(eye.y > cranium.y, true, "high on the head")
	end
	for _, brow in named(head, "Brow") do
		Check.eq(brow.pitch < 0, true, "slanted down toward the snout")
		Check.eq(brow.y > eyes[1].y, true, "over the eye")
	end
	for _, pupil in named(head, "Pupil") do
		Check.eq(pupil.sy > pupil.sz * 2, true, "a slit")
	end
end)

Check.test("the head is mirrored left to right", function()
	local head = Style.head(HEAD)
	for _, block in head do
		if math.abs(block.x - HEAD.x) > 1e-6 then
			local mirrored = false
			for _, other in head do
				if
					other.name == block.name
					and math.abs((other.x - HEAD.x) + (block.x - HEAD.x)) < 1e-6
					and math.abs(other.y - block.y) < 1e-6
					and math.abs(other.z - block.z) < 1e-6
				then
					mirrored = true
				end
			end
			Check.eq(mirrored, true, `{block.name} has a mirror`)
		end
	end
end)

Check.test("the head scales with the mesh head", function()
	local small = Style.head(HEAD)
	local big = Style.head({ x = 0, y = 1.5, z = -4.05, sx = 6.96, sy = 2.96, sz = 7.34 })
	Check.eq(#small, #big)
	Check.near(big[1].sx, small[1].sx * 2)
end)

Check.finish("SpinoStyle")
