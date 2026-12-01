--!strict
local Check = require("./Check")
local Style = require("../src/shared/TRexStyle")

local HEAD = { x = 0, y = 2.6, z = -3.4, sx = 2.8, sy = 2.5, sz = 4.8 }
local BODY = { x = 0, y = 0.66, z = 0.48, sx = 2.42, sy = 2.43, sz = 5.67 }

local function named(pieces: { Style.Piece }, name: string): { Style.Piece }
	local found = {}
	for _, piece in pieces do
		if piece.name == name then
			table.insert(found, piece)
		end
	end
	return found
end

Check.test("the head fills the mesh head's length, snout forward", function()
	local head = Style.head(HEAD)
	for _, piece in head do
		Check.eq(piece.z >= HEAD.z - HEAD.sz / 2 - 1e-6, true, `{piece.name} behind the nose tip`)
		Check.eq(piece.z <= HEAD.z + HEAD.sz / 2 + 1e-6, true, `{piece.name} ahead of the head's back`)
	end
	local cranium = named(head, "Cranium")[1]
	local snout = named(head, "Snout")[1]
	Check.near(cranium.z + cranium.sz / 2, HEAD.z + HEAD.sz / 2, "cranium reaches the back")
	Check.near(snout.z - snout.sz / 2, HEAD.z - HEAD.sz / 2, "snout reaches the front")
	Check.eq(cranium.sx > snout.sx, true, "wider at the back than the snout")
end)

Check.test("nothing sticks up out of the top of the head", function()
	local cranium = named(Style.head(HEAD), "Cranium")[1]
	local top = cranium.y + cranium.sy / 2
	for _, piece in Style.head(HEAD) do
		local reach = math.abs(math.cos(math.rad(piece.pitch))) * piece.sy / 2
			+ math.abs(math.sin(math.rad(piece.pitch))) * piece.sz / 2
		Check.eq(piece.y + reach <= top + cranium.sy * 0.1, true, `{piece.name} no bump`)
	end
end)

Check.test("rows of sharp teeth: upper fangs point down, lower fangs point up", function()
	local upper = named(Style.head(HEAD), "Fang")
	local lower = named(Style.head(HEAD), "JawFang")
	Check.eq(#upper >= 10, true, "a full upper row")
	Check.eq(#lower >= 10, true, "a full lower row")
	local snout = named(Style.head(HEAD), "Snout")[1]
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

Check.test("the jaw hangs open so the teeth show", function()
	local jaw = named(Style.head(HEAD), "Jaw")[1]
	Check.eq(jaw.pitch < 0, true, "front of the jaw tipped down")
	local roof = named(Style.head(HEAD), "Mouth")[1]
	Check.eq(jaw.y < roof.y, true)
end)

Check.test("the head is mirrored left to right", function()
	local head = Style.head(HEAD)
	for _, piece in head do
		if math.abs(piece.x - HEAD.x) > 1e-6 then
			local mirrored = false
			for _, other in head do
				if
					other.name == piece.name
					and math.abs((other.x - HEAD.x) + (piece.x - HEAD.x)) < 1e-6
					and math.abs(other.y - piece.y) < 1e-6
					and math.abs(other.z - piece.z) < 1e-6
				then
					mirrored = true
				end
			end
			Check.eq(mirrored, true, `{piece.name} has a mirror`)
		end
	end
end)

Check.test("the head scales with the mesh head", function()
	local small = Style.head(HEAD)
	local big = Style.head({ x = 0, y = 2.6, z = -3.4, sx = 5.6, sy = 5, sz = 9.6 })
	Check.eq(#small, #big)
	Check.near(big[1].sx, small[1].sx * 2)
end)

Check.test("the body gets a neck, a tan chest and belly, and stripes over its back", function()
	local body = Style.body(BODY)
	local top = BODY.y + BODY.sy / 2
	local front = BODY.z - BODY.sz / 2
	local stripes = named(body, "Stripe")
	Check.eq(#stripes >= 4, true)
	for _, stripe in stripes do
		Check.eq(stripe.color, "stripe")
		Check.eq(math.abs(stripe.y - top) < BODY.sy * 0.35, true, "on the back")
		Check.eq(stripe.sx > BODY.sx, true, "wraps the whole back")
		Check.eq(stripe.pitch >= 0, true, "follows the back sloping down to the tail")
	end
	local chest = named(body, "Chest")[1]
	Check.eq(chest.color, "belly")
	Check.eq(chest.z < front, true, "on the front of the chest")
	local neck = named(body, "Neck")[1]
	Check.eq(neck.color, "skin")
	Check.eq(neck.z < BODY.z, true)
end)

Check.test("the lower jaw, tongue, and lower fangs swing on the jaw hinge", function()
	local hinge = Style.jawHinge(HEAD)
	Check.near(hinge.x, HEAD.x, "hinge on the center line")
	Check.eq(math.abs(hinge.z - HEAD.z) < HEAD.sz / 2, true, "hinge inside the head")
	local swinging = {}
	for _, piece in Style.head(HEAD) do
		if piece.jaw then
			swinging[piece.name] = true
			Check.eq(piece.z < hinge.z, true, `{piece.name} in front of the hinge`)
		end
	end
	Check.eq(swinging.Jaw, true)
	Check.eq(swinging.Tongue, true)
	Check.eq(swinging.JawFang, true)
	Check.eq(swinging.Fang, nil, "upper fangs stay on the snout")
	Check.eq(swinging.Snout, nil)
end)

Check.test("the jaw chomps shut with each step and hangs open when it stops", function()
	Check.near(Style.jawTurn(0, math.pi), 0, "stopped or flying: stays open")
	Check.near(Style.jawTurn(1, 0), 0, "open at the start of a chomp")
	local shut = Style.jawTurn(1, math.pi)
	Check.near(shut, math.rad(Style.Chomp.Degrees), "shut halfway through")
	Check.eq(shut > 0, true, "closes, front up")
	Check.eq(shut < math.rad(22), true, "never past the closed jaw")
	Check.near(Style.jawTurn(0.5, math.pi), shut / 2, "smaller chomps going slowly")
	Check.near(Style.jawTurn(3, math.pi), shut, "no bigger than a full chomp")
	for phase = -7, 7, 0.5 do
		Check.eq(Style.jawTurn(1, phase) >= 0, true, "never opens wider than its rest")
	end
end)

-- Where a slab's top is at `z`, along its pitch.
local function topAt(piece: Style.Piece, z: number): number
	local slope = math.tan(math.rad(piece.pitch))
	return piece.y + (piece.z - z) * slope + piece.sy / 2 / math.cos(math.rad(piece.pitch))
end

Check.test("a smooth plate covers the back from the shoulders to the tail", function()
	local plates = named(Style.body(BODY), "Back")
	Check.eq(#plates >= 3, true)
	local front = BODY.z - BODY.sz / 2
	local first, last = plates[1], plates[#plates]
	Check.eq(first.z - first.sz / 2 <= front + 0.01, true, "starts at the shoulders")
	Check.eq(last.z + last.sz / 2 >= BODY.z + BODY.sz * 0.45, true, "runs back to the tail")
	for i, plate in plates do
		Check.eq(plate.color, "skin")
		Check.eq(plate.sx < BODY.sx, true, "inside the body's sides")
		Check.eq(plate.y > BODY.y + BODY.sy * 0.1, true, "on top")
		if i > 1 then
			local before = plates[i - 1]
			Check.eq(plate.z - plate.sz / 2 <= before.z + before.sz / 2, true, "no gap between plates")
			Check.eq(plate.pitch >= before.pitch - 1e-6, true, "slopes down more toward the tail")
		end
	end
end)

Check.test("the stripes lie on top of the back plate", function()
	local body = Style.body(BODY)
	for _, stripe in named(body, "Stripe") do
		local under: Style.Piece? = nil
		for _, plate in named(body, "Back") do
			if math.abs(stripe.z - plate.z) <= plate.sz / 2 then
				under = plate
			end
		end
		assert(under, "a plate under each stripe")
		Check.near(stripe.pitch, under.pitch, "follows the plate")
		Check.near(stripe.y, topAt(under, stripe.z), "sits on the plate's top", 0.01)
	end
end)

Check.finish("TRexStyle")
