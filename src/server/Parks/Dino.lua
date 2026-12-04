--!strict
-- Dino (ModuleScript) -> ServerScriptService.Parks.Dino
-- Dino Valley, the prehistoric park, built by ParkService into
-- workspace.Parks.Dino on top of the park's floor, which it turns to grass.
-- The brontosaurus is a ride: a car drives up its tail from the ground, over
-- its back and up its neck, and launches off the top of its head. Along the
-- path (Bronto) its skin is a flat strip down the middle, with rounded sides
-- rolling down to its edges, but only for looks: cars drive on an invisible
-- track under the flat strip, whose edges rise into lips that keep them on,
-- built from triangles between the planks' ends so they have no steps. A
-- blocky body hangs under the skin on four legs. Spots, wrinkles, scales,
-- eyes and a mouth never touch a car either. The tail's swishing tip is
-- built on each client (DinoTail). Boosters run up the track, and the skin
-- above them shows it.
--
-- The volcano in the southwest corner is a hollow cone of rocky blocks
-- (Volcano) with lava running down its sides, on a lava lake ringed by
-- boulders that only a fast car smashes through. A causeway crosses the
-- lake to the mouth of a round tube (Tunnel.volcano, Pieces.Tube) set into
-- the foot, which climbs round inside the cone and comes up through the
-- crater floor under a stepped rock dome, out onto a rock path across the
-- crater's lava to the vent, a ramp curving up to nearly straight up whose
-- pads erupt the car out over the rim. Lava is tagged Lava; it burns cars (ScoreService).
--
-- Palm trees stand about the park (Scatter), clear of the brontosaurus and
-- the volcano. A T-Rex roams among them hunting cars (DinoRex), and a
-- pterodactyl nesting on a rock spire swoops on them from above (DinoPtero).
-- Their trunks are solid; their coconuts, and invisible boxes round each
-- trunk and its fronds, are knockable props in one Shatter model, so a car
-- hitting any of them shakes all the coconuts down, a Palm tree target
-- (PropService). Mounds of dirt stand about the park, a car driving up any
-- side of one launched off its top. Bushes are scattered over the same
-- ground on their own; cars drive through them and each client rustles
-- them (BushRustle).
-- Behind the volcano, on the park's annex (Tuning.Map), is the lagoon
-- (Lagoon): ground sculpted in terrain, cut out of the map's ground tiles,
-- with a shallow river winding into a deep lake. Its water is only for
-- looks, so cars drive through the river and down under the lake. Tall
-- jungle trees (Jungle) stand in a line along its edge with the valley, with
-- gaps to drive in through, and all over it, their crowns joining into a
-- leaf roof. Trunks and branches are solid; the leaves are only for looks,
-- and each car's game drags it down in them (CarController). Shorter palms
-- stand under the roof, knockable like the valley's. Under them grows the
-- undergrowth (Undergrowth): ferns, tree ferns, cycads, reeds at the water's
-- edge, lily pads on the water and vines from the crowns, all only for
-- looks. The plants that rustle are tagged Rustles, with their foot as the
-- pivot and a Radius, and each client shakes them as cars pass (BushRustle).
-- Mossy boulders are solid, each in an invisible hit box that pays a Mossy
-- boulder target to a run crashing into it (PropService), and roots fan out
-- solid from the foot of some trees to toss cars into hops. Dirt kicker
-- ramps on the river's banks (Kickers) are launch pads for hops across it;
-- trees, palms and boulders keep out of their lanes. Three Spinosauruses
-- in swamp colors live in its water (LagoonSpinos), hunting like the
-- valley's (DinoRex) but only near the water, sunk so only their sails show
-- while they swim; start starts them like the other creatures. Two more
-- raptor packs hide in its ferns (DinoRaptors), keeping out of the water,
-- and bones lie hidden under ferns and on the river's and lake's beds, each
-- back for a player a few minutes after they grab it (DinoBones).
-- The T-Rex, the pterodactyl and the raptors are started by start whenever
-- a server starts, even when the park's parts were saved with the place.
-- Numbers are in Tuning.Dino.

local CollectionService = game:GetService("CollectionService")
local HttpService = game:GetService("HttpService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Bronto = require(ReplicatedStorage.Bronto)
local Fingerprint = require(ReplicatedStorage.Fingerprint)
local Jungle = require(ReplicatedStorage.Jungle)
local Kickers = require(ReplicatedStorage.Kickers)
local Lagoon = require(ReplicatedStorage.Lagoon)
local LagoonBones = require(ReplicatedStorage.LagoonBones)
local LagoonSpinos = require(ReplicatedStorage.LagoonSpinos)
local MapLayout = require(ReplicatedStorage.MapLayout)
local Mound = require(ReplicatedStorage.Mound)
local Railway = require(ReplicatedStorage.Railway)
local Raptors = require(ReplicatedStorage.Raptors)
local Rng = require(ReplicatedStorage.Rng)
local Undergrowth = require(ReplicatedStorage.Undergrowth)
local Scatter = require(ReplicatedStorage.Scatter)
local Spire = require(ReplicatedStorage.Spire)
local Tuning = require(ReplicatedStorage.Tuning)
local Tunnel = require(ReplicatedStorage.Tunnel)
local Volcano = require(ReplicatedStorage.Volcano)
local CollisionGroups = require(ServerScriptService.CollisionGroups)
local CurvedWall = require(ServerScriptService.Pieces.CurvedWall)
local LaunchPad = require(ServerScriptService.Pieces.LaunchPad)
local Triangle = require(ServerScriptService.Pieces.Triangle)
local Tube = require(ServerScriptService.Pieces.Tube)
local DinoBones = require(script.Parent.DinoBones)
local DinoGrazers = require(script.Parent.DinoGrazers)
local DinoPtero = require(script.Parent.DinoPtero)
local DinoRaptors = require(script.Parent.DinoRaptors)
local DinoRex = require(script.Parent.DinoRex)

local D = Tuning.Dino
local FLOOR = Tuning.Map.FloorTop
local HULL_HEIGHT = Tuning.TestPark.SpawnHeight

local GRASS_COLOR = Color3.fromRGB(86, 125, 60)
local SKIN_COLOR = Color3.fromRGB(104, 150, 86)
local WRINKLE_COLOR = Color3.fromRGB(78, 116, 66)
local SPOT_COLOR = Color3.fromRGB(66, 98, 56)
local SCALE_COLOR = Color3.fromRGB(214, 150, 64)
local BODY_COLOR = Color3.fromRGB(88, 128, 74)
local CLAW_COLOR = Color3.fromRGB(235, 225, 200)
local JAW_COLOR = Color3.fromRGB(150, 170, 110)
local MOUTH_COLOR = Color3.fromRGB(70, 24, 28)
local IRIS_COLOR = Color3.fromRGB(196, 140, 40)
local GLINT_COLOR = Color3.new(1, 1, 1)
local DARK_COLOR = Color3.fromRGB(25, 25, 25)
local BARK_COLORS = { Color3.fromRGB(120, 88, 56), Color3.fromRGB(98, 70, 44) }
local FROND_COLORS = { Color3.fromRGB(62, 140, 52), Color3.fromRGB(80, 160, 60), Color3.fromRGB(50, 120, 46) }
local COCONUT_COLOR = Color3.fromRGB(105, 72, 40)
local DIRT_COLOR = Color3.fromRGB(110, 82, 52)
local BUSH_COLORS = { Color3.fromRGB(52, 98, 44), Color3.fromRGB(64, 112, 50), Color3.fromRGB(44, 84, 38) }
local ROCK_COLORS = { Color3.fromRGB(62, 56, 54), Color3.fromRGB(78, 68, 62), Color3.fromRGB(92, 74, 60) }
local CAUSEWAY_COLOR = Color3.fromRGB(110, 96, 84)
local LAVA_COLOR = Color3.fromRGB(255, 96, 24)
-- The lagoon: murky green water you can barely see into, and the terrain's
-- colors for its ground (Workspace.Terrain, shared by all its terrain).
local LAGOON_WATER_COLOR = Color3.fromRGB(52, 92, 72)
local LAGOON_WATER_TRANSPARENCY = 0.15
local LAGOON_GROUND_COLORS = {
	Grass = Color3.fromRGB(78, 118, 52),
	Ground = Color3.fromRGB(102, 84, 58),
	Mud = Color3.fromRGB(70, 58, 42),
}
local JUNGLE_BARK_COLORS = { Color3.fromRGB(74, 58, 42), Color3.fromRGB(88, 70, 50) }
local JUNGLE_LEAF_COLORS = { Color3.fromRGB(38, 92, 40), Color3.fromRGB(48, 108, 44), Color3.fromRGB(32, 80, 36) }
local JUNGLE_TOP_COLORS = { Color3.fromRGB(62, 128, 52), Color3.fromRGB(56, 118, 46) }
local FERN_COLORS = { Color3.fromRGB(70, 140, 56), Color3.fromRGB(86, 156, 62), Color3.fromRGB(60, 126, 50) }
local CYCAD_COLORS = { Color3.fromRGB(44, 98, 48), Color3.fromRGB(52, 110, 54) }
local CYCAD_TRUNK_COLOR = Color3.fromRGB(92, 78, 58)
local TREE_FERN_TRUNK_COLOR = Color3.fromRGB(70, 52, 38)
local REED_COLORS = { Color3.fromRGB(112, 140, 70), Color3.fromRGB(128, 150, 78) }
local CATTAIL_COLOR = Color3.fromRGB(96, 62, 36)
local LILY_PAD_COLORS = { Color3.fromRGB(58, 120, 52), Color3.fromRGB(70, 134, 58) }
local LILY_FLOWER_COLOR = Color3.fromRGB(240, 160, 200)
local VINE_COLOR = Color3.fromRGB(44, 86, 40)
local MOSS_COLOR = Color3.fromRGB(84, 104, 66)

-- Planks are this much longer than their chord so the seams stay closed.
local OVERLAP = 0.4
-- How far the body sits in from each edge of the path, so a car sliding off
-- the side drops clear instead of catching a ledge.
local BODY_INSET = 1
-- How many body blocks at the end of the head are rounded off.
local HEAD_ROUND = 5

local DinoPark = {}

-- A point in the park, `y` above the floor. Faces -Z.
local function at(area: MapLayout.Area, x: number, y: number, z: number): CFrame
	return CFrame.new(area.X + x, FLOOR + y, area.Z + z)
end

local function block(parent: Instance, name: string, size: Vector3, cframe: CFrame, color: Color3): Part
	local part = Instance.new("Part")
	part.Name = name
	part.Anchored = true
	part.Size = size
	part.CFrame = cframe
	part.Color = color
	part.Material = Enum.Material.SmoothPlastic
	part.TopSurface = Enum.SurfaceType.Smooth
	part.BottomSurface = Enum.SurfaceType.Smooth
	part.Parent = parent
	return part
end

-- A part only for looks: cars and their sensors pass through it.
local function decoration(parent: Instance, name: string, size: Vector3, cframe: CFrame, color: Color3): Part
	local part = block(parent, name, size, cframe, color)
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	return part
end

local function grassFloor(folder: Folder)
	for _, part in folder:GetChildren() do
		if part:IsA("BasePart") and part.Name == "Floor" then
			part.Color = GRASS_COLOR
			part.Material = Enum.Material.Grass
		end
	end
end

-- How far below the flat middle the rounded back's edges are, `width` across.
local function dropOf(width: number): number
	return D.Bronto.Crown.Drop * width
end

-- On the path `along` studs from the tail tip, lying on it, facing up it.
local function onPath(base: CFrame, planks: { Bronto.Plank }, along: number): CFrame
	local out, up, tilt = Bronto.pointAt(planks, along)
	return base * CFrame.new(0, up, -out) * CFrame.Angles(tilt, 0, 0)
end

local function sectionFrame(base: CFrame, section: Bronto.Section): CFrame
	return base * CFrame.new(0, section.up, -section.out) * CFrame.Angles(section.tilt, 0, 0)
end

-- Both rounded sides of the skin over one plank, a strip of the crown each.
local function buildSkinSides(parent: Instance, frame: CFrame, plank: Bronto.Plank, color: Color3): { BasePart }
	local C = D.Bronto.Crown
	local points = Bronto.crown(plank.width, C.Flat, C.Drop, C.Strips)
	local parts: { BasePart } = {}
	for _, side in { -1, 1 } do
		for k = 1, C.Strips do
			local a, b = points[k], points[k + 1]
			local across = math.sqrt((b.x - a.x) ^ 2 + (b.y - a.y) ^ 2)
			local roll = math.atan2(b.y - a.y, b.x - a.x)
			table.insert(
				parts,
				decoration(
					parent,
					"Skin",
					Vector3.new(across + OVERLAP, D.Thickness, plank.length + OVERLAP),
					frame
						* CFrame.new(side * (a.x + b.x) / 2, (a.y + b.y) / 2, 0)
						* CFrame.Angles(0, 0, side * roll)
						* CFrame.new(0, -D.Thickness / 2, 0),
					color
				)
			)
		end
	end
	return parts
end

-- Both invisible lips of the track between two sections, as triangles.
local function buildLips(parent: Instance, base: CFrame, back: Bronto.Section, front: Bronto.Section): { BasePart }
	local L = D.Bronto.Lip
	local backFrame, frontFrame = sectionFrame(base, back), sectionFrame(base, front)
	local backHeight = L.Height * Bronto.growIn(back.along, L.From, L.Grow)
	local frontHeight = L.Height * Bronto.growIn(front.along, L.From, L.Grow)
	local backPoints = Bronto.crown(back.width, L.Flat, -backHeight, L.Strips)
	local frontPoints = Bronto.crown(front.width, L.Flat, -frontHeight, L.Strips)
	local up = backFrame.UpVector + frontFrame.UpVector
	local parts: { BasePart } = {}
	for _, side in { -1, 1 } do
		local function corner(frame: CFrame, point: Bronto.CrownPoint): Vector3
			return frame:PointToWorldSpace(Vector3.new(side * point.x, point.y, 0))
		end
		for k = 1, L.Strips do
			local a, b = corner(backFrame, backPoints[k]), corner(backFrame, backPoints[k + 1])
			local c, d = corner(frontFrame, frontPoints[k]), corner(frontFrame, frontPoints[k + 1])
			for _, part in Triangle.make(parent, a, b, d, up, D.Thickness, SKIN_COLOR) do
				table.insert(parts, part)
			end
			for _, part in Triangle.make(parent, a, d, c, up, D.Thickness, SKIN_COLOR) do
				table.insert(parts, part)
			end
		end
	end
	for _, part in parts do
		part.Name = "Track"
		part.Transparency = 1
	end
	return parts
end

local function buildLeg(parent: Instance, base: CFrame, planks: { Bronto.Plank }, along: number, side: number)
	local B = D.Bronto
	local out, up = Bronto.pointAt(planks, along)
	local plank = Bronto.plankAt(planks, along)
	-- Up into the middle of the body, from the floor.
	local top = up - D.Thickness - dropOf(plank.width) - plank.depth / 2
	local x = side * (plank.width / 2 - BODY_INSET - B.LegSize / 2)
	local foot = base * CFrame.new(x, 0, -out)
	block(parent, "Leg", Vector3.new(B.LegSize, top, B.LegSize), foot * CFrame.new(0, top / 2, 0), BODY_COLOR)
	for i = -1, 1 do
		decoration(parent, "Claw", Vector3.new(5, 4, 3), foot * CFrame.new(i * 7, 2, -B.LegSize / 2 - 1.5), CLAW_COLOR)
	end
end

-- Dark patches on the flat middle, from the tail to the neck.
local function buildSpots(parent: Instance, base: CFrame, planks: { Bronto.Plank })
	local S = D.Bronto.Spots
	local random = Random.new(S.Seed)
	for _ = 1, S.Count do
		local along = random:NextNumber(S.From, S.To)
		local half = Bronto.plankAt(planks, along).width * D.Bronto.Crown.Flat / 2
		local size = math.min(random:NextNumber(S.MinSize, S.MaxSize), half)
		local x = random:NextNumber(-(half - size / 2), half - size / 2)
		decoration(
			parent,
			"Spot",
			Vector3.new(size, 0.1, size * random:NextNumber(0.6, 1)),
			onPath(base, planks, along) * CFrame.new(x, 0.06, 0) * CFrame.Angles(0, random:NextNumber(0, math.pi), 0),
			SPOT_COLOR
		)
	end
end

-- A row of round scales along each edge, from the tail to the head.
local function buildScales(parent: Instance, base: CFrame, planks: { Bronto.Plank }, headStart: number)
	local along = D.Bronto.ScaleEvery
	while along < headStart do
		local width = Bronto.plankAt(planks, along).width
		local size = math.clamp(width * 0.12, 3, 7)
		local frame = onPath(base, planks, along)
		for _, side in { -1, 1 } do
			local scale = decoration(
				parent,
				"Scale",
				Vector3.one * size,
				frame * CFrame.new(side * width / 2, -dropOf(width), 0),
				SCALE_COLOR
			)
			scale.Shape = Enum.PartType.Ball
		end
		along += D.Bronto.ScaleEvery
	end
end

-- A stretched ball, only for looks.
local function roundDecoration(parent: Instance, name: string, size: Vector3, cframe: CFrame, color: Color3): Part
	local part = decoration(parent, name, size, cframe, color)
	local mesh = Instance.new("SpecialMesh")
	mesh.MeshType = Enum.MeshType.Sphere
	mesh.Parent = part
	return part
end

-- The head past the end of the track: a snout tipped down from the neck's
-- slope, a paler jaw under it and a dark mouth wrapping round between them,
-- with blunt peg teeth, since it eats plants. Eyes in mounds at the sides of
-- the head, standing up past its edges so they show over the top of the neck
-- on the way up. All of it sits under the launch surface.
local function buildFace(parent: Instance, base: CFrame, planks: { Bronto.Plank }, headEnd: number)
	local model = Instance.new("Model")
	model.Name = "Face"
	model.Parent = parent
	local tip = onPath(base, planks, headEnd)
	local snout = tip * CFrame.new(0, -9, 2) * CFrame.Angles(math.rad(-16), 0, 0)
	local upper = snout * CFrame.new(0, -2, -5)
	local jaw = snout * CFrame.new(0, -8, 6) * CFrame.Angles(math.rad(-5), 0, 0)
	roundDecoration(model, "Snout", Vector3.new(36, 18, 46), upper, SKIN_COLOR)
	roundDecoration(model, "Jaw", Vector3.new(32, 12, 42), jaw * CFrame.new(0, -1, -11), JAW_COLOR)
	-- Tipped so the corners of the mouth rise into a slight smile.
	roundDecoration(
		model,
		"MouthInside",
		Vector3.new(34, 5, 44),
		snout * CFrame.new(0, -7.5, -6) * CFrame.Angles(math.rad(4), 0, 0),
		MOUTH_COLOR
	)
	roundDecoration(model, "Throat", Vector3.new(31, 19, 38), tip * CFrame.new(0, -17, 14), BODY_COLOR)
	for i = 0, 14 do
		local angle = math.rad(20 + i * 10)
		roundDecoration(
			model,
			"Tooth",
			Vector3.new(2.2, 3.2, 2),
			upper * CFrame.new(math.cos(angle) * 16, -4.5, -math.sin(angle) * 20.5),
			CLAW_COLOR
		)
	end
	for _, s in { -1, 1 } do
		roundDecoration(
			model,
			"Nostril",
			Vector3.new(2.6, 1.4, 3.6),
			snout * CFrame.new(s * 5, 2.9, -22) * CFrame.Angles(math.rad(-25), 0, 0),
			DARK_COLOR
		)
		roundDecoration(model, "EyeMound", Vector3.new(10, 11, 14), tip * CFrame.new(s * 15.5, -3.5, 18), BODY_COLOR)
		-- Turned a little forward, so its local X points where it looks.
		local eye = tip * CFrame.new(s * 18.6, -3.5, 17) * CFrame.Angles(0, s * math.rad(22), 0)
		decoration(model, "Eye", Vector3.one * 6.4, eye, IRIS_COLOR).Shape = Enum.PartType.Ball
		roundDecoration(model, "Pupil", Vector3.new(1, 3.8, 3), eye * CFrame.new(s * 2.95, 0, 0), DARK_COLOR)
		decoration(model, "Glint", Vector3.one * 0.8, eye * CFrame.new(s * 3.1, 1, -0.6), GLINT_COLOR).Shape =
			Enum.PartType.Ball
		roundDecoration(model, "UpperLid", Vector3.new(7.8, 4.6, 8.8), eye * CFrame.new(0, 2.8, 0), BODY_COLOR)
		roundDecoration(model, "LowerLid", Vector3.new(7.6, 3.6, 8.6), eye * CFrame.new(0, -3.1, 0), BODY_COLOR)
	end
end

-- Returns the line it stands on, for keeping trees out of its way.
local function buildBronto(parent: Instance, area: MapLayout.Area): Scatter.Line
	local B = D.Bronto
	local model = Instance.new("Model")
	model.Name = "Brontosaurus"
	model.Parent = parent

	local base = at(area, B.X, 0, B.StartZ) * CFrame.Angles(0, math.rad(B.Heading), 0)
	local respawn = base * CFrame.new(0, HULL_HEIGHT, 40)
	local planks = Bronto.planks(B.Start, B.Segments, B.Step)
	local sections = Bronto.sections(planks)
	local last = planks[#planks]
	local headEnd = last.along + last.length / 2
	local headStart = headEnd - B.Segments[#B.Segments].Length

	for i, p in planks do
		local frame = base * CFrame.new(0, p.up, -p.out) * CFrame.Angles(p.tilt, 0, 0)
		local wrinkle = p.along > B.WrinklesFrom and i % B.WrinkleEvery == 0
		local color = if wrinkle then WRINKLE_COLOR else SKIN_COLOR
		local top = frame * CFrame.new(0, -D.Thickness / 2, 0)
		local skin = buildSkinSides(model, frame, p, color)
		table.insert(
			skin,
			decoration(
				model,
				"Skin",
				Vector3.new(p.width * B.Crown.Flat + OVERLAP, D.Thickness, p.length + OVERLAP),
				top,
				color
			)
		)
		local track = buildLips(model, base, sections[i], sections[i + 1])
		local middle = block(
			model,
			"Track",
			Vector3.new(p.width * B.Lip.Flat + OVERLAP, D.Thickness, p.length + OVERLAP),
			top,
			SKIN_COLOR
		)
		middle.Material = Enum.Material.Concrete
		middle.Transparency = 1
		table.insert(track, middle)
		local speed = if p.along > headStart then B.LaunchSpeed elseif i % B.BoostEvery == 0 then B.BoostSpeed else nil
		if speed then
			for _, part in skin do
				LaunchPad.paint(part)
			end
			for _, part in track do
				LaunchPad.make(part, speed, respawn, D.PayScale, frame.LookVector)
			end
		end
		local drop = dropOf(p.width)
		-- The last few blocks shrink toward the top, rounding off the end of
		-- the head so the snout and jaw can cover it.
		local fromEnd = #planks - i
		local round = if fromEnd < HEAD_ROUND
			then math.sqrt(1 - ((HEAD_ROUND - fromEnd) / HEAD_ROUND) ^ 2 * 0.75)
			else 1
		local depth = p.depth * round
		block(
			model,
			"Body",
			Vector3.new((p.width - 2 * BODY_INSET) * round, depth, p.length + OVERLAP),
			frame * CFrame.new(0, -D.Thickness - drop - depth / 2, 0),
			BODY_COLOR
		)
	end

	for _, along in { B.Hips, B.Shoulders } do
		for _, side in { -1, 1 } do
			buildLeg(model, base, planks, along, side)
		end
	end
	buildSpots(model, base, planks)
	buildScales(model, base, planks, headStart)
	buildFace(model, base, planks, headEnd)

	-- Seen from above, from the end of the tail's tip to the head.
	local tail = base:PointToWorldSpace(Vector3.new(0, 0, B.Tail.Length))
	local head = base:PointToWorldSpace(Vector3.new(0, 0, -(last.out + last.length / 2 * math.cos(last.tilt))))
	return { AX = tail.X, AZ = tail.Z, BX = head.X, BZ = head.Z, Radius = D.Palms.BrontoClear }
end

-- Marks `part` as lava.
local function lava(part: BasePart)
	part.Color = LAVA_COLOR
	part.Material = Enum.Material.Neon
	CollectionService:AddTag(part, "Lava")
end

-- A rock box in `base`'s space, from x1 to x2, y1 to y2 and z1 to z2.
local function slab(
	parent: Instance,
	name: string,
	base: CFrame,
	x1: number,
	x2: number,
	y1: number,
	y2: number,
	z1: number,
	z2: number
)
	block(
		parent,
		name,
		Vector3.new(x2 - x1, y2 - y1, z2 - z1),
		base * CFrame.new((x1 + x2) / 2, (y1 + y2) / 2, (z1 + z2) / 2),
		ROCK_COLORS[1]
	)
end

-- How far a rock face or ledge stays from a tube's outline.
local CLEAR = 0.5
-- How high each row of a face round a tube is, and how deep each step of a
-- ledge round one.
local ROW = 2

-- The widest a tube's outline reaches either side of its middle between
-- y1 and y2 up from its ground, or nil when it misses those heights.
local function widest(section: Tunnel.Section, y1: number, y2: number): number?
	return Tunnel.halfWidth(section, math.clamp(section.middle, y1, y2))
end

-- How far either side of its middle the tube whose outline at z is
-- `sectionAt(z)` reaches, from z1 to z2 and y1 to y2 up from `ground`, plus
-- CLEAR, or nil when it is not there.
local function reachOf(
	sectionAt: (number) -> Tunnel.Section,
	ground: number,
	y1: number,
	y2: number,
	z1: number,
	z2: number
): number?
	local most: number? = nil
	for _, z in { z1, z2 } do
		local half = widest(sectionAt(z), y1 - ground, y2 - ground)
		if half and (most == nil or half > most) then
			most = half
		end
	end
	return if most then most + CLEAR else nil
end

-- A rock box from x1 to x2, left out round the tube whose middle is at x =
-- `holeX` and reaches `half` either side, if it is there.
local function slabRound(
	parent: Instance,
	name: string,
	base: CFrame,
	x1: number,
	x2: number,
	y1: number,
	y2: number,
	z1: number,
	z2: number,
	holeX: number,
	half: number?
)
	if not half then
		slab(parent, name, base, x1, x2, y1, y2, z1, z2)
		return
	end
	if holeX - half > x1 then
		slab(parent, name, base, x1, holeX - half, y1, y2, z1, z2)
	end
	if holeX + half < x2 then
		slab(parent, name, base, holeX + half, x2, y1, y2, z1, z2)
	end
end

-- A rock face in `base`'s space facing -Z, from x1 to x2 and y1 to y2, its
-- front at z, in rows ROW high, each stopping short of the tube through it
-- (its outline at z is `sectionAt(z)`, its ground at `ground`).
local function faceRound(
	parent: Instance,
	name: string,
	base: CFrame,
	x1: number,
	x2: number,
	y1: number,
	y2: number,
	z: number,
	holeX: number,
	sectionAt: (number) -> Tunnel.Section,
	ground: number
)
	local y = y1
	while y < y2 - 1e-6 do
		local top = math.min(y + ROW, y2)
		local half = reachOf(sectionAt, ground, y, top, z, z + D.Thickness)
		slabRound(parent, name, base, x1, x2, y, top, z, z + D.Thickness, holeX, half)
		y = top
	end
end

-- A rock ledge in `base`'s space, from x1 to x2 and y1 to y2, from z1 back
-- to z2, in steps ROW deep, each stopping short of the tube through it.
local function ledgeRound(
	parent: Instance,
	name: string,
	base: CFrame,
	x1: number,
	x2: number,
	y1: number,
	y2: number,
	z1: number,
	z2: number,
	holeX: number,
	sectionAt: (number) -> Tunnel.Section,
	ground: number
)
	local steps = math.max(1, math.ceil((z2 - z1) / ROW))
	for i = 1, steps do
		local from, to = z1 + (z2 - z1) * (i - 1) / steps, z1 + (z2 - z1) * i / steps
		slabRound(parent, name, base, x1, x2, y1, y2, from, to, holeX, reachOf(sectionAt, ground, y1, y2, from, to))
	end
end

-- The tube's mouth set into the cone's foot. On each tier the slot was cut
-- through (from spans[i].x1 to spans[i].x2), the blocks beside the slot
-- are rebuilt as columns at most Slot.Column wide, out to the tier's
-- outside and in to its inside. The slot itself gets a face on the tier's
-- step, where the slot's far edge meets its outside (the first tier's at
-- the mouth), fitting round the tube, and over the tier a ledge round the
-- tube back to the next tier's face, or into the uncut tier above, so
-- nothing gets in beside the tube.
local function buildCaveMouth(
	parent: Instance,
	base: CFrame,
	tiers: { Volcano.Tier },
	spans: { [number]: { x1: number, x2: number } },
	random: Random
)
	local V = D.Volcano
	local R, W = V.Climb.Radius, V.Slot.Half
	local mouth = -V.Climb.Inset
	local function sectionAt(z: number): Tunnel.Section
		return Tunnel.section(Tuning.City.Tunnels :: any, z - mouth)
	end
	local cut: { number } = {}
	for i in tiers do
		if spans[i] then
			table.insert(cut, i)
		end
	end
	table.sort(cut)
	local faces: { number } = {}
	for n, i in cut do
		faces[n] = if n == 1 then mouth else -math.sqrt(math.max(tiers[i].outer ^ 2 - (R + W) ^ 2, 0))
	end
	for n, i in cut do
		local tier = tiers[i]
		local top = tier.bottom + tier.height
		local span = spans[i]
		for _, side in { { span.x1, R - W }, { R + W, span.x2 } } do
			for _, column in Volcano.columns(side[1], side[2], V.Slot.Column) do
				local x = (column.x1 + column.x2) / 2
				local front = -math.sqrt(math.max(tier.outer ^ 2 - x ^ 2, 0))
				local back = -math.sqrt(math.max(tier.inner ^ 2 - x ^ 2, 0))
				local height = tier.height + random:NextNumber(0, V.Cone.Jitter)
				block(
					parent,
					"Rock",
					Vector3.new(column.x2 - column.x1, height, back - front),
					base * CFrame.new(x, tier.bottom + height / 2, (front + back) / 2),
					ROCK_COLORS[random:NextInteger(1, #ROCK_COLORS)]
				)
			end
		end
		faceRound(parent, "Cave", base, R - W, R + W, tier.bottom, top, faces[n], R, sectionAt, 0)
		local ledgeTo = faces[n + 1] or faces[n] + V.Cone.Shell
		ledgeRound(
			parent,
			"Cave",
			base,
			R - W,
			R + W,
			top - D.Thickness,
			top,
			faces[n] + D.Thickness,
			ledgeTo,
			R,
			sectionAt,
			0
		)
	end
end

-- The dome over the hatch where the tube comes up through the crater floor:
-- hollow, in steps DomeStep high, each as wide and deep as the tube inside
-- reaches above its bottom (Tunnel.above), the first the whole hatch. Each
-- step has a front face round the tube where it comes out, sides, a back,
-- and a ledge over the part the next step leaves; the last has a roof just
-- over the tube.
local function buildDome(parent: Instance, base: CFrame, climb: Tunnel.VolcanoTube)
	local V = D.Volcano
	local T = Tuning.City.Tunnels
	local floor, hatch = climb.floor, climb.hatch
	local rise = climb.pieces[#climb.pieces - 1]
	local round = Tunnel.section(T :: any, math.huge)
	local function sectionAt(_: number): Tunnel.Section
		return round
	end
	local top = floor + round.middle + round.outside + CLEAR + D.Thickness
	local function stepAt(y: number, first: boolean): Volcano.Rect?
		if first then
			return hatch
		end
		local reach = Tunnel.above(rise, V.Climb.Outside, y - D.Thickness - CLEAR)
		if not reach then
			return nil
		end
		return {
			x1 = math.max(reach.x1, hatch.x1),
			x2 = math.min(reach.x2, hatch.x2),
			z1 = hatch.z1,
			z2 = math.min(reach.z2, hatch.z2),
		}
	end
	local z1 = hatch.z1
	local y = floor
	local step = stepAt(y, true)
	while step and y < top - 1e-6 do
		local to = math.min(y + V.Crater.DomeStep, top)
		local nextStep = if to < top - 1e-6 then stepAt(to, false) else nil
		local x1, x2, z2 = step.x1 - 2, step.x2 + 2, step.z2 + 2
		faceRound(parent, "Dome", base, x1, x2, y, to, z1 - 2, climb.exit.x, sectionAt, floor)
		slab(parent, "Dome", base, x1, step.x1, y, to, z1, z2)
		slab(parent, "Dome", base, step.x2, x2, y, to, z1, z2)
		slab(parent, "Dome", base, step.x1, step.x2, y, to, step.z2, z2)
		-- Over this step, all but where the next one stands.
		local ledge = to - D.Thickness
		if nextStep then
			local nx1, nx2, nz2 = nextStep.x1 - 2, nextStep.x2 + 2, nextStep.z2 + 2
			if nx1 > x1 then
				slab(parent, "Dome", base, x1, nx1, ledge, to, z1 - 2, z2)
			end
			if nx2 < x2 then
				slab(parent, "Dome", base, nx2, x2, ledge, to, z1 - 2, z2)
			end
			if nz2 < z2 then
				slab(parent, "Dome", base, math.max(nx1, x1), math.min(nx2, x2), ledge, to, nz2, z2)
			end
		else
			slab(parent, "Dome", base, x1, x2, ledge, to, z1 - 2, z2)
		end
		y, step = to, nextStep
	end
end

-- The vent: a short ramp on the path Run past the tube's mouth, as wide as
-- the path, curving up to Angle degrees, painted like a pad. A launch zone
-- over it throws every car that comes out of the tube up and out over the rim
-- (Volcano.boostZone), so it can't miss and reaches nothing past it. A wreck
-- after it comes back on the causeway, facing the mouth.
local function buildVent(parent: Instance, base: CFrame, climb: Tunnel.VolcanoTube)
	local V = D.Volcano
	local E = V.Crater.Vent
	local front = base.LookVector
	local foot = base:PointToWorldSpace(Vector3.new(climb.mouth.x, climb.floor, climb.mouth.z - E.Run))
	local ramp = CurvedWall.straight(parent, CFrame.lookAt(foot, foot + front), V.Crater.PathWidth, {
		radius = E.Radius,
		endAngle = E.Angle,
		steps = E.Steps,
		thickness = D.Thickness,
		color = CAUSEWAY_COLOR,
	})
	ramp.Name = "Vent"
	local respawn = base * CFrame.new(V.Climb.Radius, HULL_HEIGHT, -V.Climb.Inset - 60) * CFrame.Angles(0, math.pi, 0)
	for _, plank in ramp:GetDescendants() do
		if plank:IsA("BasePart") then
			LaunchPad.paint(plank)
		end
	end
	local box = Volcano.boostZone(climb.mouth.x, climb.mouth.z, climb.floor, E :: any)
	local zone = Instance.new("Part")
	zone.Size = Vector3.new(box.x2 - box.x1, box.y2 - box.y1, box.z2 - box.z1)
	zone.CFrame = base * CFrame.new((box.x1 + box.x2) / 2, (box.y1 + box.y2) / 2, (box.z1 + box.z2) / 2)
	zone.Parent = ramp
	local angle = math.rad(E.Angle)
	LaunchPad.zone(
		zone,
		E.LaunchSpeed,
		respawn,
		D.PayScale,
		base:VectorToWorldSpace(Vector3.new(0, math.sin(angle), -math.cos(angle))),
		base:PointToWorldSpace(Vector3.new(0, climb.floor, 0))
	)
end

-- The crater floor at the tube's floor: lava strips, a rock path from the
-- tube's exit to the front wall with the vent on it, and the dome over the
-- hatch where the tube comes up. The floor reaches into the tier it is
-- level with.
local function buildCrater(parent: Instance, base: CFrame, climb: Tunnel.VolcanoTube, tiers: { Volcano.Tier })
	local V = D.Volcano
	local C = V.Crater
	local floor = climb.floor
	local radius = tiers[1].inner
	for _, tier in tiers do
		if tier.bottom <= floor then
			radius = tier.inner
		end
	end
	local hatch = climb.hatch
	local path: Volcano.Rect = {
		x1 = climb.exit.x - C.PathWidth / 2,
		x2 = climb.exit.x + C.PathWidth / 2,
		z1 = -radius - 1,
		z2 = climb.exit.z,
	}
	for _, piece in Volcano.floor(radius, C.StripWidth, hatch, path) do
		local part = block(
			parent,
			if piece.rock then "Path" else "CraterLava",
			Vector3.new(piece.x2 - piece.x1, D.Thickness, piece.z2 - piece.z1),
			base * CFrame.new((piece.x1 + piece.x2) / 2, floor - D.Thickness / 2, (piece.z1 + piece.z2) / 2),
			CAUSEWAY_COLOR
		)
		if not piece.rock then
			lava(part)
		end
	end

	buildDome(parent, base, climb)
	buildVent(parent, base, climb)
end

-- Boulders round the lake's outside edge, each a knockable prop that only a
-- car faster than BreakSpeed smashes (PropService). Side by side with their
-- inside corners on the edge, so none overlap, as a knocked one would be
-- shoved out by its neighbours, and the gaps are far too thin for a car.
-- None across the causeway.
local function buildBoulders(parent: Instance, base: CFrame, random: Random)
	local V = D.Volcano
	local B = V.Boulders
	local inner = V.Lake.Radius
	local count = math.ceil(2 * math.pi * inner / B.Width)
	local half = math.pi / count
	local width = 2 * inner * math.sin(half) - 0.05
	local middle = inner * math.cos(half) + B.Depth / 2
	local causeway: Volcano.Slot = { X = V.Climb.Radius, Half = V.Causeway.Width / 2, Top = 1 }
	local ground: Volcano.Tier = { bottom = 0, height = 0, outer = inner + B.Depth, inner = inner }
	for k = 1, count do
		local yaw = (k - 1) * 2 * half
		local b: Volcano.Block = {
			yaw = yaw,
			x = middle * math.sin(yaw),
			z = middle * math.cos(yaw),
			width = width,
			depth = B.Depth,
		}
		if not Volcano.inSlot(b, ground, causeway) then
			local height = random:NextNumber(B.MinHeight, B.MaxHeight)
			local boulder = block(
				parent,
				"Boulder",
				Vector3.new(width, height, B.Depth),
				base * CFrame.new(b.x, height / 2, b.z) * CFrame.Angles(0, yaw, 0),
				ROCK_COLORS[random:NextInteger(1, #ROCK_COLORS)]
			)
			boulder:SetAttribute("BreakSpeed", B.BreakSpeed)
			boulder:SetAttribute("ResetTime", B.ResetTime)
			CollectionService:AddTag(boulder, "Knockable")
		end
	end
end

-- Returns the circle it stands in, lava lake and all, for keeping trees out.
local function buildVolcano(parent: Instance, area: MapLayout.Area): Scatter.Line
	local V = D.Volcano
	local model = Instance.new("Model")
	model.Name = "Volcano"

	local base = at(area, V.X, 0, V.Z) * CFrame.Angles(0, math.rad(V.Heading), 0)
	local random = Random.new(V.Seed)
	local climb = Tunnel.volcano(V.Climb :: any, Tuning.City.Tunnels :: any)
	if climb.warning then
		warn(`Dino: {climb.warning}`)
	end
	local slot: Volcano.Slot = { X = V.Climb.Radius, Half = V.Slot.Half, Top = V.Slot.Top }
	-- How far across the blocks left out for the slot reach, on each tier.
	local spans: { [number]: { x1: number, x2: number } } = {}
	-- In front of the vent, the crater wall above the floor is only
	-- Breach.Shell thick, so it stands back from a car erupting off it: a
	-- wedge Breach.Half degrees either side of where the vent's line meets
	-- the rim.
	local rim = V.Cone.TopRadius - V.Cone.Shell
	local ventX = climb.mouth.x
	local breach = math.atan2(ventX, -math.sqrt(math.max(rim ^ 2 - ventX ^ 2, 0)))
	local tiers = Volcano.tiers(V.Cone)
	for i, tier in tiers do
		local blocks = Volcano.ring(tier.outer, tier.inner, V.Cone.BlockWidth)
		local thin = if tier.bottom >= climb.floor
			then Volcano.ring(tier.outer, tier.outer - V.Breach.Shell, V.Cone.BlockWidth)
			else nil
		-- The block each river runs down, if it reaches this tier.
		local rivers: { [number]: boolean } = {}
		for _, river in V.Rivers do
			if i > #tiers - river.Down then
				rivers[math.round(math.rad(river.Yaw) / (2 * math.pi) * #blocks) % #blocks + 1] = true
			end
		end
		for k, b in blocks do
			if thin and Volcano.inWedge(b, breach, math.rad(V.Breach.Half)) then
				b = thin[k]
			end
			if Volcano.inSlot(b, tier, slot) then
				local from, to = Volcano.spanX(b)
				local span = spans[i] or { x1 = math.huge, x2 = -math.huge }
				span.x1, span.x2 = math.min(span.x1, from), math.max(span.x2, to)
				spans[i] = span
			else
				local height = tier.height + random:NextNumber(0, V.Cone.Jitter)
				local rock = block(
					model,
					"Rock",
					Vector3.new(b.width, height, b.depth),
					base * CFrame.new(b.x, tier.bottom + height / 2, b.z) * CFrame.Angles(0, b.yaw, 0),
					ROCK_COLORS[random:NextInteger(1, #ROCK_COLORS)]
				)
				if rivers[k] then
					lava(rock)
				end
			end
		end
	end

	local R = V.Climb.Radius
	if V.Climb.Inset > math.sqrt(V.Cone.BaseRadius ^ 2 - (R + V.Slot.Half) ^ 2) + 0.5 then
		warn("Dino: the volcano's mouth stands out in front of the cone; lower Climb.Inset")
	end
	Tube.build(model, base, climb.pieces, V.Climb.SliceAngle, Tuning.City.Tunnels)
	buildCaveMouth(model, base, tiers, spans, random)
	buildCrater(model, base, climb, tiers)

	-- The lake round the foot, tucked under the bottom tier, and the
	-- causeway across it to the mouth. Both lie on the floor: cars drive on
	-- the floor under them, but CarSensor's rays find them. No lava lies
	-- under the causeway or the mouth: the lake's pieces across it are left
	-- out, and strips of lava fill in either side of it.
	local inner = V.Cone.BaseRadius - V.Cone.Shell / 2
	local half = V.Causeway.Width / 2
	local band: Volcano.Slot = { X = R, Half = half, Top = 1 }
	local ground: Volcano.Tier = { bottom = 0, height = 0, outer = V.Lake.Radius, inner = inner }
	local gapX1, gapX2 = math.huge, -math.huge
	local function lakePiece(size: Vector3, cframe: CFrame)
		local part = decoration(model, "LakeLava", size, cframe, LAVA_COLOR)
		lava(part)
		part.CanQuery = true
	end
	for _, b in Volcano.ring(V.Lake.Radius, inner, V.Lake.BlockWidth) do
		if Volcano.inSlot(b, ground, band) then
			local from, to = Volcano.spanX(b)
			gapX1, gapX2 = math.min(gapX1, from), math.max(gapX2, to)
		else
			lakePiece(Vector3.new(b.width, 0.4, b.depth), base * CFrame.new(b.x, 0.1, b.z) * CFrame.Angles(0, b.yaw, 0))
		end
	end
	for _, side in { { gapX1, R - half }, { R + half, gapX2 } } do
		for _, column in Volcano.columns(side[1], side[2], V.Slot.Column) do
			local x = (column.x1 + column.x2) / 2
			local near = -math.sqrt(math.max(inner ^ 2 - x ^ 2, 0))
			local far = -math.sqrt(math.max(V.Lake.Radius ^ 2 - x ^ 2, 0))
			lakePiece(Vector3.new(column.x2 - column.x1, 0.4, near - far), base * CFrame.new(x, 0.1, (near + far) / 2))
		end
	end
	local near = V.Climb.Inset
	local far = V.Lake.Radius + 20
	local causeway = decoration(
		model,
		"Causeway",
		Vector3.new(V.Causeway.Width, 0.4, far - near),
		base * CFrame.new(R, 0.2, -(near + far) / 2),
		CAUSEWAY_COLOR
	)
	causeway.CanQuery = true
	buildBoulders(model, base, random)
	model.Parent = parent

	local middle = base.Position
	return {
		AX = middle.X,
		AZ = middle.Z,
		BX = middle.X,
		BZ = middle.Z,
		Radius = V.Lake.Radius + D.Palms.VolcanoClear,
	}
end

-- A knockable part of a palm tree: hitting it shakes down the coconuts.
local function knockable(part: BasePart)
	local P = D.Palms
	part:SetAttribute("Target", "Palm tree")
	part:SetAttribute("ResetTime", P.ResetTime)
	part:SetAttribute("CarSpeedShare", 0)
	CollectionService:AddTag(part, "Knockable")
end

-- An invisible box that counts as hitting the tree.
local function hitBox(parent: Instance, size: Vector3, cframe: CFrame)
	local box = block(parent, "HitBox", size, cframe, BODY_COLOR)
	box.Transparency = 1
	box.CanCollide = false
	box.CanQuery = false
	knockable(box)
	box:SetAttribute("Trigger", true)
end

-- How high halfway up the brontosaurus's neck is: halfway between the
-- heights of the path where the neck starts and where it ends.
local function neckMiddle(): number
	local B = D.Bronto
	local planks = Bronto.planks(B.Start, B.Segments, B.Step)
	local from = 0
	for i = 1, D.Palms.Neck - 1 do
		from += B.Segments[i].Length
	end
	local _, bottom = Bronto.pointAt(planks, from)
	local _, top = Bronto.pointAt(planks, from + B.Segments[D.Palms.Neck].Length)
	return (bottom + top) / 2
end

-- A palm at world (x, z), its foot `floor` high (the park's floor if not given).
local function buildPalm(parent: Instance, x: number, z: number, rng: Rng.Rng, minHeight: number, floor: number?)
	local P = D.Palms
	local model = Instance.new("Model")
	model.Name = "PalmTree"
	model:SetAttribute("Shatter", true)

	local height = minHeight + rng.range(0, P.Spread)
	local heading = rng.range(0, 2 * math.pi)
	local lean = Vector3.new(math.cos(heading), 0, math.sin(heading)) * P.Lean * rng.range(0.3, 1)
	local ground = Vector3.new(x, floor or FLOOR, z)
	-- Up the trunk, bending over more toward the top.
	local function trunkAt(t: number): Vector3
		return ground + Vector3.new(0, height * t, 0) + lean * t * t
	end

	for i = 1, P.TrunkSegments do
		local from, to = trunkAt((i - 1) / P.TrunkSegments), trunkAt(i / P.TrunkSegments)
		local size = P.TrunkSize * (1 - 0.3 * i / P.TrunkSegments)
		local segment = block(
			model,
			"Trunk",
			Vector3.new(size, size, (to - from).Magnitude + 0.6),
			CFrame.lookAt((from + to) / 2, to),
			BARK_COLORS[i % 2 + 1]
		)
		segment.Material = Enum.Material.Wood
		segment.CollisionGroup = CollisionGroups.Trunks
	end

	local top = trunkAt(1)
	local tuft = P.TrunkSize * 1.25
	decoration(model, "Tuft", Vector3.new(tuft, 3, tuft), CFrame.new(top), FROND_COLORS[1])
	for j = 1, P.Fronds do
		local angle = (j + rng.range(-0.3, 0.3)) * 2 * math.pi / P.Fronds
		local out = Vector3.new(math.cos(angle), 0, math.sin(angle))
		local color = FROND_COLORS[rng.int(1, #FROND_COLORS)]
		-- Out and a little up, then drooping down.
		local bend = top + out * P.FrondLength * 0.5 + Vector3.new(0, 2, 0)
		local tip = bend + out * P.FrondLength * 0.5 - Vector3.new(0, P.FrondLength * 0.4, 0)
		for _, piece in { { top, bend, P.FrondLength * 0.18 }, { bend, tip, P.FrondLength * 0.14 } } do
			local from, to, width = piece[1] :: Vector3, piece[2] :: Vector3, piece[3] :: number
			decoration(
				model,
				"Frond",
				Vector3.new(width, 0.5, (to - from).Magnitude + 0.5),
				CFrame.lookAt((from + to) / 2, to),
				color
			)
		end
	end

	-- In a ring round the trunk just under the fronds, clear of the trunk's
	-- corners, so none starts inside it and gets shoved out when it drops.
	local hang = trunkAt(1 - 2 / height)
	local ring = 0.7 * P.TrunkSize * 0.75 + P.CoconutSize / 2 + 0.8
	for k = 1, P.Coconuts do
		local angle = k * 2 * math.pi / P.Coconuts
		local offset = Vector3.new(math.cos(angle) * ring, 0, math.sin(angle) * ring)
		local coconut = block(model, "Coconut", Vector3.one * P.CoconutSize, CFrame.new(hang + offset), COCONUT_COLOR)
		coconut.Shape = Enum.PartType.Ball
		knockable(coconut)
		-- They land round the car in the same ring they hang in.
		coconut:SetAttribute("FallOnCar", true)
		coconut:SetAttribute("FallOffset", offset)
		coconut:SetAttribute("RollSpeed", P.RollSpeed)
	end

	local reach = P.FrondLength * 0.9
	hitBox(model, Vector3.new(P.Hit + lean.Magnitude, height, P.Hit + lean.Magnitude), CFrame.new((ground + top) / 2))
	hitBox(
		model,
		Vector3.new(2 * reach, P.FrondLength * 0.6, 2 * reach),
		CFrame.new(top - Vector3.new(0, P.FrondLength * 0.15, 0))
	)
	model.Parent = parent
end

-- Adds the arrival point to `keepOut` and returns the rectangle the trees
-- stand in, and where they stand.
local function buildPalms(
	parent: Instance,
	area: MapLayout.Area,
	keepOut: { Scatter.Line }
): (Scatter.Rect, { Scatter.Point })
	local P = D.Palms
	local folder = Instance.new("Folder")
	folder.Name = "PalmTrees"
	folder.Parent = parent
	local rng = Rng.new(P.Seed)
	local rect: Scatter.Rect = {
		MinX = area.X - area.Width / 2 + P.Edge,
		MaxX = area.X + area.Width / 2 - P.Edge,
		MinZ = area.Z - area.Depth / 2 + P.Edge,
		MaxZ = area.Z + area.Depth / 2 - P.Edge,
	}
	local arrival: Scatter.Line = {
		AX = area.ArriveX,
		AZ = area.ArriveZ,
		BX = area.ArriveX,
		BZ = area.ArriveZ,
		Radius = P.ArrivalClear,
	}
	table.insert(keepOut, arrival)
	local spots = Scatter.points(rng, P.Count, rect, P.Gap, keepOut)
	local minHeight = neckMiddle()
	for _, spot in spots do
		buildPalm(folder, spot.x, spot.z, rng, minHeight)
	end
	return rect, spots
end

-- One side of a band of a mound, from inner points a, b to outer
-- points c, d (c outside b, d outside a), in dirt. A straight side is a
-- flat rectangle, one part; round a corner it is two triangles, or one where
-- the inner points meet at the top's corner.
local function moundPiece(parent: Instance, a: Vector3, b: Vector3, c: Vector3, d: Vector3)
	local thickness = D.Thickness
	local pieces: { BasePart } = {}
	if (b - a).Magnitude < 1e-3 then
		pieces = Triangle.make(parent, a, c, d, Vector3.yAxis, thickness, DIRT_COLOR)
	elseif
		math.abs((b - a).Magnitude - (c - d).Magnitude) < 1e-3 and math.abs((b - a).Unit:Dot((d - a).Unit)) < 1e-3
	then
		local along, out = b - a, d - a
		local up = along:Cross(out).Unit
		if up.Y < 0 then
			up = -up
		end
		local part = block(
			parent,
			"Mound",
			Vector3.new(along.Magnitude, thickness, out.Magnitude),
			CFrame.fromMatrix((a + b + c + d) / 4 - up * thickness / 2, along.Unit, up),
			DIRT_COLOR
		)
		pieces = { part }
	else
		pieces = Triangle.make(parent, a, b, c, Vector3.yAxis, thickness, DIRT_COLOR)
		for _, wedge in Triangle.make(parent, a, c, d, Vector3.yAxis, thickness, DIRT_COLOR) do
			table.insert(pieces, wedge)
		end
	end
	for _, piece in pieces do
		piece.Name = "Mound"
		piece.Material = Enum.Material.Ground
	end
end

-- A mound of dirt that eases up from the grass on every side to a flat top
-- (Mound), in a frame on the grass under its middle, its top running along
-- z. The top is an any-way launch pad, its yellow edges saying so. Returns
-- the line down its middle, Clear past the mound.
local function buildMound(parent: Instance, x: number, z: number, heading: number): Scatter.Line
	local M = D.Mounds
	local model = Instance.new("Model")
	model.Name = "DirtMound"
	local frame = CFrame.new(x, FLOOR, z) * CFrame.Angles(0, heading, 0)
	local half, halfLength = M.TopWidth / 2, M.TopLength / 2

	local respawn = frame * CFrame.new(0, HULL_HEIGHT, halfLength + M.Spread + M.Approach)
	local pad = block(
		model,
		"LaunchPad",
		Vector3.new(M.TopWidth, 0.4, M.TopLength),
		frame * CFrame.new(0, M.Top - 0.2, 0),
		DIRT_COLOR
	)
	LaunchPad.anyWay(pad, M.LaunchSpeed, M.LaunchPitch, respawn, D.PayScale)
	pad.Color = DIRT_COLOR
	pad.Material = Enum.Material.Ground

	local rings = {}
	for i = 0, M.Rings do
		local height = Mound.height(i, M.Rings, M.Top)
		local ring = {}
		for _, p in Mound.ring(half, halfLength, M.Spread * i / M.Rings, M.CornerSteps) do
			table.insert(ring, frame:PointToWorldSpace(Vector3.new(p.x, height, p.z)))
		end
		rings[i] = ring
	end
	for i = 0, M.Rings - 1 do
		local inner, outer = rings[i], rings[i + 1]
		for j = 1, #inner do
			local k = j % #inner + 1
			moundPiece(model, inner[j], inner[k], outer[k], outer[j])
		end
	end

	local top = frame * CFrame.new(0, M.Top, 0)
	for _, s in { -1, 1 } do
		LaunchPad.paint(
			decoration(
				model,
				"Edge",
				Vector3.new(1, 0.1, M.TopLength),
				top * CFrame.new(s * (half - 0.5), 0.05, 0),
				DIRT_COLOR
			)
		)
		LaunchPad.paint(
			decoration(
				model,
				"Edge",
				Vector3.new(M.TopWidth, 0.1, 1),
				top * CFrame.new(0, 0.05, s * (halfLength - 0.5)),
				DIRT_COLOR
			)
		)
	end
	model.Parent = parent

	local front, back =
		frame:PointToWorldSpace(Vector3.new(0, 0, -halfLength)), frame:PointToWorldSpace(Vector3.new(0, 0, halfLength))
	return { AX = front.X, AZ = front.Z, BX = back.X, BZ = back.Z, Radius = half + M.Spread + M.Clear }
end

-- The dirt mounds, scattered with their own seed clear of everything built
-- so far and of the palms. Adds each to `keepOut`, and returns them as cover
-- for the raptors.
local function buildMounds(
	parent: Instance,
	rect: Scatter.Rect,
	keepOut: { Scatter.Line },
	palms: { Scatter.Point }
): { Raptors.Cover }
	local M = D.Mounds
	local folder = Instance.new("Folder")
	folder.Name = "DirtMounds"
	folder.Parent = parent
	local clear: { Scatter.Line } = {}
	for _, line in keepOut do
		table.insert(clear, { AX = line.AX, AZ = line.AZ, BX = line.BX, BZ = line.BZ, Radius = line.Radius + M.Room })
	end
	for _, palm in palms do
		table.insert(clear, { AX = palm.x, AZ = palm.z, BX = palm.x, BZ = palm.z, Radius = M.Room + M.PalmClear })
	end
	local random = Random.new(M.Seed)
	local covers: { Raptors.Cover } = {}
	for _, spot in Scatter.points(Rng.new(M.Seed), M.Count, rect, M.Gap, clear) do
		local heading = random:NextNumber(0, 2 * math.pi)
		table.insert(keepOut, buildMound(folder, spot.x, spot.z, heading))
		table.insert(covers, {
			x = spot.x,
			z = spot.z,
			heading = heading,
			halfX = M.TopWidth / 2 + M.Spread,
			halfZ = M.TopLength / 2 + M.Spread,
			bush = false,
		})
	end
	return covers
end

-- A bush of leafy balls: a big one in the middle and a ring round it, all
-- sunk into the grass so the top is `height` up and the ring reaches `width`
-- across. Pivots at its foot; Radius says how far out it reaches, and it
-- returns that.
local function buildBush(parent: Instance, x: number, z: number, random: Random): number
	local B = D.Bushes
	local model = Instance.new("Model")
	model.Name = "Bush"
	-- Streams in whole, so a client never rustles half a bush.
	model.ModelStreamingMode = Enum.ModelStreamingMode.Atomic
	local width = random:NextNumber(B.MinWidth, B.MaxWidth)
	local height = random:NextNumber(B.MinHeight, B.MaxHeight)
	local foot = CFrame.new(x, FLOOR, z) * CFrame.Angles(0, random:NextNumber(0, 2 * math.pi), 0)
	local function blob(size: number, out: number, angle: number, top: number)
		local ball = decoration(
			model,
			"Leaves",
			Vector3.one * size,
			foot * CFrame.Angles(0, angle, 0) * CFrame.new(out, top - size / 2, 0),
			BUSH_COLORS[random:NextInteger(1, #BUSH_COLORS)]
		)
		ball.Shape = Enum.PartType.Ball
		ball.Material = Enum.Material.LeafyGrass
	end
	blob(height * 1.3, 0, 0, height)
	local ring = B.Blobs - 1
	for k = 1, ring do
		local size = height * random:NextNumber(0.8, 1)
		blob(size, (width - size) / 2, (k + random:NextNumber(-0.2, 0.2)) * 2 * math.pi / ring, height * 0.8)
	end
	model.WorldPivot = foot
	model:SetAttribute("Radius", width / 2)
	model.Parent = parent
	return width / 2
end

-- As many bushes as palm trees, over the same ground with their own seed.
-- Adds them to `covers` for the raptors.
local function buildBushes(parent: Instance, rect: Scatter.Rect, keepOut: { Scatter.Line }, covers: { Raptors.Cover })
	local B = D.Bushes
	local folder = Instance.new("Folder")
	folder.Name = "Bushes"
	folder.Parent = parent
	local random = Random.new(B.Seed)
	for _, spot in Scatter.points(Rng.new(B.Seed), D.Palms.Count, rect, B.Gap, keepOut) do
		local radius = buildBush(folder, spot.x, spot.z, random)
		table.insert(covers, { x = spot.x, z = spot.z, heading = 0, halfX = radius, halfZ = radius, bush = true })
	end
end

-- The T-Rex roams wherever the trees may stand (DinoRex runs it).
local function buildRex(parent: Instance, area: MapLayout.Area, rect: Scatter.Rect, keepOut: { Scatter.Line })
	local R = D.Rex
	local model = Instance.new("Model")
	model.Name = "TRex"
	-- Persistent, so streaming never takes it from a client.
	model.ModelStreamingMode = Enum.ModelStreamingMode.Persistent
	model.Parent = parent
	local territory = { rect = rect, keepOut = keepOut, floor = FLOOR }
	DinoRex.start(model, territory, area.X + R.X, area.Z + R.Z, math.rad(R.Heading))
end

-- One plank of the spire's ledge, between two lines across it (a0 to b0, a1
-- to b1), lying with its top on them.
local function ledgePlank(parent: Instance, a0: Vector3, b0: Vector3, a1: Vector3, b1: Vector3)
	local thickness = D.Ptero.Spire.Ledge.Thickness
	local normal = (b1 - a0):Cross(b0 - a1).Unit
	if normal.Y < 0 then
		normal = -normal
	end
	local along = (a1 + b1 - a0 - b0) / 2
	local forward = (along - normal * along:Dot(normal)).Unit
	local plank = block(
		parent,
		"Plank",
		Vector3.new(
			math.max((b0 - a0).Magnitude, (b1 - a1).Magnitude) + OVERLAP,
			thickness,
			math.max((a1 - a0).Magnitude, (b1 - b0).Magnitude) + OVERLAP
		),
		CFrame.fromMatrix((a0 + b0 + a1 + b1) / 4 - normal * thickness / 2, normal:Cross(forward), normal, forward),
		CAUSEWAY_COLOR
	)
	plank.Material = Enum.Material.Concrete
end

-- The narrow ledge winding up the spire from the ground to the top, with an
-- open edge the whole way, and the flat platform it comes up onto (Spire).
local function buildLedge(parent: Instance, base: CFrame, top: number)
	local S = D.Ptero.Spire
	local shape: Spire.Shape = S :: any
	local model = Instance.new("Model")
	model.Name = "Ledge"
	local function point(radius: number, along: number): Vector3
		local x, y, z = Spire.point(shape, top, radius, along)
		return base:PointToWorldSpace(Vector3.new(x, y, z))
	end
	-- Planks from `from` to `to` radians round, across `rowsAt`'s rows.
	local function deck(from: number, to: number, rowsAt: (along: number) -> { number })
		local steps = math.ceil((to - from) / (2 * math.pi) * S.Ledge.StepsPerTurn)
		for i = 1, steps do
			local a0, a1 = from + (to - from) * (i - 1) / steps, from + (to - from) * i / steps
			local rows0, rows1 = rowsAt(a0), rowsAt(a1)
			for j = 1, #rows0 - 1 do
				ledgePlank(
					model,
					point(rows0[j], a0),
					point(rows0[j + 1], a0),
					point(rows1[j], a1),
					point(rows1[j + 1], a1)
				)
			end
		end
	end
	local climb = Spire.climbSweep(shape, top)
	deck(0, climb, function(along: number): { number }
		return Spire.rowsAt(shape, top, along)
	end)
	deck(climb, Spire.sweep(shape, top), function(): { number }
		return Spire.platformRows(shape)
	end)
	model.Parent = parent
end

-- The pterodactyl's rock spire, tiers of turned blocks narrowing to a nest
-- of sticks, with a ledge up it. Adds the circle round its foot to `keepOut`,
-- and returns where the pterodactyl stands on it, facing Heading.
local function buildSpire(parent: Instance, area: MapLayout.Area, keepOut: { Scatter.Line }): CFrame
	local P = D.Ptero
	local S = P.Spire
	local model = Instance.new("Model")
	model.Name = "Spire"
	local random = Random.new(P.Seed)
	local base = at(area, P.X, 0, P.Z)
	local tierHeight = S.Height / S.Tiers
	for k = 0, S.Tiers - 1 do
		local width = S.BaseWidth + (S.TopWidth - S.BaseWidth) * k / (S.Tiers - 1)
		local yaw = math.rad(random:NextNumber(-S.Twist, S.Twist))
		block(
			model,
			"Rock",
			Vector3.new(width, tierHeight + OVERLAP, width),
			base * CFrame.new(0, (k + 0.5) * tierHeight, 0) * CFrame.Angles(0, yaw, 0),
			ROCK_COLORS[random:NextInteger(1, #ROCK_COLORS)]
		)
	end
	local top = S.Height + OVERLAP / 2
	-- A hair over the rock, so the platform never flickers against its top.
	buildLedge(model, base, top + 0.05)
	for k = 1, S.NestSticks do
		local yaw = k * math.pi / S.NestSticks
		local tilt = math.rad(if k % 2 == 0 then 6 else -6)
		decoration(
			model,
			"Stick",
			Vector3.new(3, 3, S.NestWidth),
			base * CFrame.new(0, top + 1.5, 0) * CFrame.Angles(0, yaw, 0) * CFrame.Angles(tilt, 0, 0),
			BARK_COLORS[k % #BARK_COLORS + 1]
		)
	end
	model.Parent = parent
	local foot = base.Position
	table.insert(keepOut, {
		AX = foot.X,
		AZ = foot.Z,
		BX = foot.X,
		BZ = foot.Z,
		Radius = S.BaseWidth / 2 * math.sqrt(2) + S.Clear,
	})
	return CFrame.new(base.Position + Vector3.new(0, top, 0)) * CFrame.Angles(0, math.rad(P.Heading), 0)
end

-- The raptor packs hide among `covers` on the same ground as the T-Rex,
-- each starting beside a mound but the last, which starts in a bush
-- (DinoRaptors runs them).
-- They stand on the floor and the mounds.
local function buildRaptors(
	parent: Instance,
	rect: Scatter.Rect,
	keepOut: { Scatter.Line },
	covers: { Raptors.Cover }
): Model
	local model = Instance.new("Model")
	model.Name = "Raptors"
	-- Persistent, so streaming never takes them from a client.
	model.ModelStreamingMode = Enum.ModelStreamingMode.Persistent
	model.Parent = parent
	local mounds, bushes = {}, {}
	for _, cover in covers do
		table.insert(if cover.bush then bushes else mounds, cover)
	end
	local starts = {}
	for p = 1, D.Raptors.Packs do
		local bush = bushes[1]
		local cover = if p == D.Raptors.Packs and bush then bush else mounds[p]
		if cover then
			local out = if cover.bush then 0 else cover.halfX + D.Raptors.HideGap
			table.insert(starts, Vector3.new(cover.x + out, FLOOR, cover.z))
		end
	end
	local ground: { Instance } = { parent:FindFirstChild("DirtMounds") :: Instance }
	for _, part in parent:GetChildren() do
		if part:IsA("BasePart") and part.Name == "Floor" then
			table.insert(ground, part)
		end
	end
	DinoRaptors.start(model, { rect = rect, keepOut = keepOut }, covers, starts, ground, FLOOR)
	return model
end

-- The plant eater NPCs roam the same ground as the T-Rex (DinoGrazers runs
-- each).
local function buildGrazers(parent: Instance, area: MapLayout.Area, rect: Scatter.Rect, keepOut: { Scatter.Line })
	local folder = Instance.new("Folder")
	folder.Name = "Grazers"
	folder.Parent = parent
	local territory = { rect = rect, keepOut = keepOut, floor = FLOOR }
	for _, entry in D.Grazers.Herd do
		local model = Instance.new("Model")
		model.Name = entry.Look
		-- Persistent, so streaming never takes it from a client.
		model.ModelStreamingMode = Enum.ModelStreamingMode.Persistent
		model:SetAttribute("Scale", entry.Scale or D.Grazers.Scale)
		model.Parent = folder
		local brain = table.clone(D.Grazers) :: any
		for name, value in (entry :: any).Brain or {} do
			brain[name] = value
		end
		DinoGrazers.start(
			model,
			territory,
			entry.Look,
			area.X + entry.X,
			area.Z + entry.Z,
			math.rad(entry.Heading),
			entry.Seed,
			entry.Hit,
			brain
		)
	end
end

-- The Spinosaurus NPC hunts over the same ground as the T-Rex, the same way
-- (DinoRex runs it with its own numbers). Each client draws it as its dino
-- car (DinoNpcLook), following its Head from HeadRest.
local function buildSpino(parent: Instance, area: MapLayout.Area, rect: Scatter.Rect, keepOut: { Scatter.Line })
	local S = D.Spino
	local model = Instance.new("Model")
	model.Name = "Spinosaurus"
	-- Persistent, so streaming never takes it from a client.
	model.ModelStreamingMode = Enum.ModelStreamingMode.Persistent
	model:SetAttribute("Look", "Spinosaurus")
	model:SetAttribute("HeadRest", S.Head.Rest)
	model.Parent = parent
	local territory = { rect = rect, keepOut = keepOut, floor = FLOOR }
	DinoRex.start(
		model,
		territory,
		area.X + S.X,
		area.Z + S.Z,
		math.rad(S.Heading),
		{ tuning = S :: any, name = "Spinosaurus", hit = S.Hit }
	)
	CollectionService:AddTag(model, "DinoNpc")
end

-- The pterodactyl hunts over the same ground as the T-Rex (DinoPtero runs
-- it).
local function buildPtero(parent: Instance, rect: Scatter.Rect, keepOut: { Scatter.Line }, perch: CFrame)
	local model = Instance.new("Model")
	model.Name = "Pterodactyl"
	-- Persistent, so streaming never takes it from a client.
	model.ModelStreamingMode = Enum.ModelStreamingMode.Persistent
	model.Parent = parent
	local territory = { rect = rect, keepOut = keepOut, floor = FLOOR }
	DinoPtero.start(model, territory, perch)
end

-- Cuts the lagoon (world, seen from above) out of TestPark's ground tiles,
-- leaving the pieces around it, so the terrain shows through.
local function cutLagoonGround(hole: Railway.Rect)
	local testPark = workspace:FindFirstChild("TestPark")
	local ground = testPark and testPark:FindFirstChild("Ground")
	if not ground then
		warn("Dino: no TestPark.Ground found; the lagoon's ground tiles were not cut")
		return
	end
	for _, part in ground:GetChildren() do
		if not part:IsA("BasePart") then
			continue
		end
		local p, s = part.Position, part.Size
		local rect = { x1 = p.X - s.X / 2, x2 = p.X + s.X / 2, z1 = p.Z - s.Z / 2, z2 = p.Z + s.Z / 2 }
		local pieces = Railway.cut(rect, { hole })
		if #pieces == 1 and pieces[1] == rect then
			continue
		end
		for _, piece in pieces do
			local copy = part:Clone()
			copy.Size = Vector3.new(piece.x2 - piece.x1, s.Y, piece.z2 - piece.z1)
			copy.CFrame = CFrame.new((piece.x1 + piece.x2) / 2, p.Y, (piece.z1 + piece.z2) / 2)
			copy.Parent = part.Parent
		end
		part:Destroy()
	end
end

-- Sculpts the lagoon's ground in terrain, filling its whole rectangle from
-- under the lake's bed up to its bumps. Each voxel column is filled
-- up to the ground's height there. Roblox puts the surface half a voxel
-- above the column's full voxels, plus a voxel times the fill of the one on
-- top (measured in Studio), so each voxel is filled from half a voxel up. A
-- chunk at a time, waiting between them.
local VOXEL = 4
local LAGOON_CHUNK = 64 -- voxels along each side of a chunk
local LAGOON_TUCK = -0.5 -- the terrain's top past the lagoon's edge, under the floor
local LAGOON_TUCK_WIDTH = 4 * VOXEL
local function sculptLagoon(area: MapLayout.Area, shape: Lagoon.Shape, rect: Scatter.Rect)
	local L, B = D.Lagoon, D.Lagoon.Bumps
	local terrain = workspace.Terrain
	for name, color in LAGOON_GROUND_COLORS do
		terrain:SetMaterialColor((Enum.Material :: any)[name], color)
	end
	local bottom = math.floor((FLOOR - L.Lake.Depth - VOXEL) / VOXEL) * VOXEL
	-- Bumps can overlap, so leave room for two on top of each other.
	local top = math.ceil((FLOOR + 2 * B.MaxHeight + VOXEL) / VOXEL) * VOXEL
	-- A few voxels past the rectangle all round, just under the floor and
	-- tiles beside it, so the terrain doesn't round off down at its edge, and
	-- far off, where it is drawn coarser, no sky shows through at the seam.
	local x0 = math.floor((area.X + rect.MinX) / VOXEL) * VOXEL - LAGOON_TUCK_WIDTH
	local x1 = math.ceil((area.X + rect.MaxX) / VOXEL) * VOXEL + LAGOON_TUCK_WIDTH
	local z0 = math.floor((area.Z + rect.MinZ) / VOXEL) * VOXEL - LAGOON_TUCK_WIDTH
	local z1 = math.ceil((area.Z + rect.MaxZ) / VOXEL) * VOXEL + LAGOON_TUCK_WIDTH
	local layers = (top - bottom) / VOXEL
	for cx = x0, x1 - 1, LAGOON_CHUNK * VOXEL do
		for cz = z0, z1 - 1, LAGOON_CHUNK * VOXEL do
			local across = math.min(LAGOON_CHUNK, (x1 - cx) / VOXEL)
			local along = math.min(LAGOON_CHUNK, (z1 - cz) / VOXEL)
			local materials, occupancy = {}, {}
			for i = 1, across do
				materials[i], occupancy[i] = {}, {}
				for j = 1, layers do
					materials[i][j], occupancy[i][j] = {}, {}
				end
				for k = 1, along do
					-- The column's middle, in the park's space.
					local x = cx + (i - 0.5) * VOXEL - area.X
					local z = cz + (k - 0.5) * VOXEL - area.Z
					local inside = x > rect.MinX and x < rect.MaxX and z > rect.MinZ and z < rect.MaxZ
					local surface = if inside then FLOOR + Lagoon.height(shape, x, z) else LAGOON_TUCK
					local material = if inside
						then (Enum.Material :: any)[Lagoon.material(shape, x, z)]
						else Enum.Material.Grass
					for j = 1, layers do
						local filled = math.clamp((surface - (bottom + (j - 1) * VOXEL)) / VOXEL - 0.5, 0, 1)
						materials[i][j][k] = if filled > 0 then material else Enum.Material.Air
						occupancy[i][j][k] = filled
					end
				end
			end
			local region =
				Region3.new(Vector3.new(cx, bottom, cz), Vector3.new(cx + across * VOXEL, top, cz + along * VOXEL))
			terrain:WriteVoxels(region, VOXEL, materials, occupancy)
			task.wait()
		end
	end
end

-- Murky water, only for looks: cars drive into it and under it.
local function water(part: BasePart)
	part.Color = LAGOON_WATER_COLOR
	part.Transparency = LAGOON_WATER_TRANSPARENCY
	part.Material = Enum.Material.SmoothPlastic
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.CastShadow = false
end

-- The water's top: one round slab over the lake, and a strip of flat
-- triangles along the river as wide as its banks, ending at the lake's rim
-- a little lower, so any sliver where the two meet shows the lake's. The
-- ground hides the strip's edges.
local WATER_THICKNESS = 0.1 -- thin, so the wedges' sides barely show through the water
local RIVER_UNDER_LAKE = 0.1
local function buildLagoonWater(parent: Instance, area: MapLayout.Area, shape: Lagoon.Shape)
	local L, R = D.Lagoon, D.Lagoon.River
	local model = Instance.new("Model")
	model.Name = "Water"

	local lake = Instance.new("Part")
	lake.Name = "Lake"
	lake.Anchored = true
	lake.Shape = Enum.PartType.Cylinder
	lake.Size = Vector3.new(WATER_THICKNESS, 2 * L.Lake.Radius, 2 * L.Lake.Radius)
	lake.CFrame = at(area, L.Lake.X, L.Surface - WATER_THICKNESS / 2, L.Lake.Z) * CFrame.Angles(0, 0, math.rad(90))
	water(lake)
	lake.Parent = model

	local half = R.BedHalf + R.Bank
	-- The river's path up to where it meets the lake, cut where the strip's
	-- end corners land on the lake's rim, so the two hardly overlap.
	local L0 = L.Lake
	local stop = math.sqrt(L0.Radius ^ 2 - half ^ 2)
	local function fromLake(p: Lagoon.Point): number
		return math.sqrt((p.X - L0.X) ^ 2 + (p.Z - L0.Z) ^ 2)
	end
	local path: { Lagoon.Point } = {}
	for i, p in shape.river do
		if fromLake(p) >= stop then
			table.insert(path, p)
			continue
		end
		local a = shape.river[i - 1]
		if a then
			-- Halve the step until the crossing is found closely enough.
			local outside, inside = 0, 1
			for _ = 1, 20 do
				local t = (outside + inside) / 2
				local q = { X = a.X + (p.X - a.X) * t, Z = a.Z + (p.Z - a.Z) * t }
				if fromLake(q) >= stop then
					outside = t
				else
					inside = t
				end
			end
			table.insert(path, { X = a.X + (p.X - a.X) * outside, Z = a.Z + (p.Z - a.Z) * outside })
		end
		break
	end
	local function edges(i: number): (Vector3, Vector3)
		local before, after = path[math.max(i - 1, 1)], path[math.min(i + 1, #path)]
		local dx, dz = after.X - before.X, after.Z - before.Z
		local length = math.sqrt(dx * dx + dz * dz)
		local nx, nz = -dz / length * half, dx / length * half
		local y = L.Surface - RIVER_UNDER_LAKE
		return at(area, path[i].X + nx, y, path[i].Z + nz).Position,
			at(area, path[i].X - nx, y, path[i].Z - nz).Position
	end
	for i = 1, #path - 1 do
		local left0, right0 = edges(i)
		local left1, right1 = edges(i + 1)
		for _, wedge in Triangle.make(model, left0, right0, right1, Vector3.yAxis, WATER_THICKNESS, LAGOON_WATER_COLOR) do
			water(wedge)
		end
		for _, wedge in Triangle.make(model, left0, right1, left1, Vector3.yAxis, WATER_THICKNESS, LAGOON_WATER_COLOR) do
			water(wedge)
		end
	end
	model.Parent = parent
end

-- How far a jungle tree's trunk sinks into the ground, so its foot never
-- shows on a bump's slope.
local TRUNK_SINK = 3
local TRUNK_SEGMENTS = 3
local BRANCHES = 3
local BRANCH_FROM = 0.6 -- how far up the trunk the branches start

-- One jungle tree, the `index`th: a tapering trunk up into its crown, solid
-- branches reaching out and up under the leaves, and the leaves, three flat
-- squares turned a third of a right angle apart, so seen from below they
-- make a rough circle Crown across, with a smaller layer on top.
local function buildJungleTree(
	parent: Instance,
	area: MapLayout.Area,
	shape: Lagoon.Shape,
	tree: Jungle.Tree,
	index: number
)
	local J = D.Lagoon.Jungle
	local model = Instance.new("Model")
	model.Name = "JungleTree"
	local x, z = area.X + tree.X, area.Z + tree.Z
	local ground = FLOOR + Lagoon.height(shape, tree.X, tree.Z) - TRUNK_SINK
	local top = FLOOR + tree.Roof
	local crownBottom = top - J.CrownThick / 2
	local turn = CFrame.Angles(0, tree.Turn, 0)

	for i = 1, TRUNK_SEGMENTS do
		local y0 = ground + (top - ground) * (i - 1) / TRUNK_SEGMENTS
		local y1 = ground + (top - ground) * i / TRUNK_SEGMENTS
		local width = tree.Trunk * (1 - 0.25 * (i - 1) / TRUNK_SEGMENTS)
		local segment = block(
			model,
			"Trunk",
			Vector3.new(width, y1 - y0 + 0.5, width),
			CFrame.new(x, (y0 + y1) / 2, z) * turn,
			JUNGLE_BARK_COLORS[(index + i) % #JUNGLE_BARK_COLORS + 1]
		)
		segment.Material = Enum.Material.Wood
		segment.CollisionGroup = CollisionGroups.Trunks
	end

	local from = Vector3.new(x, ground + (top - ground) * BRANCH_FROM, z)
	local width = tree.Trunk * 0.4
	for k = 1, BRANCHES do
		local angle = tree.Turn + k * 2 * math.pi / BRANCHES
		local to = Vector3.new(x, crownBottom + 2, z)
			+ Vector3.new(math.cos(angle), 0, math.sin(angle)) * tree.Crown * 0.55
		local branch = block(
			model,
			"Branch",
			Vector3.new(width, width, (to - from).Magnitude + width),
			CFrame.lookAt((from + to) / 2, to),
			JUNGLE_BARK_COLORS[(index + k) % #JUNGLE_BARK_COLORS + 1]
		)
		branch.Material = Enum.Material.Wood
		branch.CollisionGroup = CollisionGroups.Trunks
	end

	local side = 1.6 * tree.Crown
	local lower = J.CrownThick * 0.75
	for k = 0, 2 do
		decoration(
			model,
			"Leaves",
			Vector3.new(side, lower, side),
			CFrame.new(x, crownBottom + lower / 2, z) * turn * CFrame.Angles(0, k * math.pi / 6, 0),
			JUNGLE_LEAF_COLORS[(index + k) % #JUNGLE_LEAF_COLORS + 1]
		)
	end
	local upper = J.CrownThick - lower + 1
	for k = 0, 1 do
		decoration(
			model,
			"Leaves",
			Vector3.new(1.1 * tree.Crown, upper, 1.1 * tree.Crown),
			CFrame.new(x, top + J.CrownThick / 2 - upper / 2, z)
				* turn
				* CFrame.Angles(0, math.pi / 12 + k * math.pi / 4, 0),
			JUNGLE_TOP_COLORS[(index + k) % #JUNGLE_TOP_COLORS + 1]
		)
	end
	model.Parent = parent
end

-- A plant of the undergrowth: only for looks, casting no shadow.
local function leaf(parent: Instance, name: string, size: Vector3, cframe: CFrame, color: Color3): Part
	local part = decoration(parent, name, size, cframe, color)
	part.CastShadow = false
	return part
end

-- A flat blade from `from` to `to`, `width` wide.
local function blade(parent: Instance, name: string, from: Vector3, to: Vector3, width: number, color: Color3): Part
	return leaf(parent, name, Vector3.new(width, 0.3, (to - from).Magnitude), CFrame.lookAt((from + to) / 2, to), color)
end

-- Blades round `center`, each `length` long, tilted `rise` (radians) up
-- from level, starting `turn` round.
local function rosette(
	parent: Instance,
	center: Vector3,
	count: number,
	length: number,
	width: number,
	rise: number,
	turn: number,
	colors: { Color3 }
)
	for k = 1, count do
		local angle = turn + k * 2 * math.pi / count
		local out = Vector3.new(math.cos(angle), 0, math.sin(angle)) * math.cos(rise) + Vector3.yAxis * math.sin(rise)
		blade(parent, "Frond", center, center + out * length, width, colors[k % #colors + 1])
	end
end

local FERN_FRONDS = 6
local TREE_FERN_FRONDS = 6
local CYCAD_FRONDS = 7
local REED_STALKS = 4

-- One plant at `base` (its foot, on the ground or the water).
local function buildPlant(parent: Instance, plant: Undergrowth.Plant, base: Vector3, random: Random)
	local s = plant.Size
	if plant.Kind == "Boulder" then
		local model = Instance.new("Model")
		model.Name = "MossyBoulder"
		-- Three chunks, each turned every way and sunk, round a middle one
		-- grown over with moss.
		local out = Vector3.new(math.cos(plant.Turn), 0, math.sin(plant.Turn))
		local chunks = {
			{ Vector3.new(1.6, 1.2, 1.3), Vector3.new(0, 0.3, 0) },
			{ Vector3.new(1.2, 1.0, 1.1), out * 0.7 + Vector3.new(0, 0.15, 0) },
			{ Vector3.new(0.9, 0.8, 0.9), -out * 0.6 + Vector3.new(0.3, 0.1, 0.3) },
		}
		for i, chunk in chunks do
			local turn = CFrame.Angles(
				random:NextNumber(-0.6, 0.6),
				random:NextNumber(0, 2 * math.pi),
				random:NextNumber(-0.6, 0.6)
			)
			local rock = block(
				model,
				"Rock",
				chunk[1] * s,
				CFrame.new(base + chunk[2] * s) * turn,
				if i == 1 then MOSS_COLOR else ROCK_COLORS[random:NextInteger(1, #ROCK_COLORS)]
			)
			rock.Material = Enum.Material.Slate
		end
		local hit = block(
			model,
			"HitBox",
			Vector3.new(2.6 * s, 1.4 * s, 2.6 * s),
			CFrame.new(base + Vector3.new(0, 0.4 * s, 0)),
			MOSS_COLOR
		)
		hit.Transparency = 1
		hit.CanCollide = false
		hit.CanQuery = false
		hit:SetAttribute("Target", "Mossy boulder")
		hit:SetAttribute("ResetTime", D.Palms.ResetTime)
		hit:SetAttribute("CarSpeedShare", 0)
		hit:SetAttribute("Trigger", true)
		CollectionService:AddTag(hit, "Knockable")
		model.Parent = parent
		return
	end
	if plant.Kind == "LilyPad" then
		local pad = leaf(
			parent,
			"LilyPad",
			Vector3.new(0.2, 2 * s, 2 * s),
			CFrame.new(base + Vector3.new(0, 0.1, 0)) * CFrame.Angles(0, 0, math.rad(90)),
			LILY_PAD_COLORS[random:NextInteger(1, #LILY_PAD_COLORS)]
		)
		pad.Shape = Enum.PartType.Cylinder
		if random:NextNumber() < 0.25 then
			leaf(
				parent,
				"Flower",
				Vector3.new(1.2, 0.8, 1.2),
				CFrame.new(base + Vector3.new(0, 0.6, 0)),
				LILY_FLOWER_COLOR
			)
		end
		return
	end

	local model = Instance.new("Model")
	model.Name = plant.Kind
	-- Streams in whole, so a client never rustles half a plant.
	model.ModelStreamingMode = Enum.ModelStreamingMode.Atomic
	local turn = plant.Turn
	if plant.Kind == "Fern" then
		rosette(model, base, FERN_FRONDS, s, 0.35 * s, math.rad(28), turn, FERN_COLORS)
	elseif plant.Kind == "TreeFern" then
		local height = 2.2 * s
		local trunk = leaf(
			model,
			"Trunk",
			Vector3.new(1.8, height, 1.8),
			CFrame.new(base + Vector3.new(0, height / 2, 0)),
			TREE_FERN_TRUNK_COLOR
		)
		trunk.Material = Enum.Material.Wood
		rosette(
			model,
			base + Vector3.new(0, height, 0),
			TREE_FERN_FRONDS,
			1.3 * s,
			0.32 * s,
			math.rad(-20),
			turn,
			FERN_COLORS
		)
	elseif plant.Kind == "Cycad" then
		local height = 0.5 * s
		local trunk = leaf(
			model,
			"Trunk",
			Vector3.new(2.5, height, 2.5),
			CFrame.new(base + Vector3.new(0, height / 2, 0)) * CFrame.Angles(0, turn, 0),
			CYCAD_TRUNK_COLOR
		)
		trunk.Material = Enum.Material.Slate
		rosette(model, base + Vector3.new(0, height, 0), CYCAD_FRONDS, s, 0.22 * s, math.rad(45), turn, CYCAD_COLORS)
	else
		for k = 1, REED_STALKS do
			local angle = turn + k * 2 * math.pi / REED_STALKS
			local foot = base + Vector3.new(math.cos(angle), 0, math.sin(angle)) * random:NextNumber(0.3, 1.2)
			local height = 2 * s * random:NextNumber(0.8, 1.1)
			local lean = Vector3.new(math.cos(angle), 0, math.sin(angle)) * random:NextNumber(0.3, 1.2)
			local top = foot + Vector3.new(0, height, 0) + lean
			blade(model, "Stalk", foot, top, 0.3, REED_COLORS[k % #REED_COLORS + 1])
			if k <= 2 then
				leaf(
					model,
					"Cattail",
					Vector3.new(0.7, 1.6, 0.7),
					CFrame.lookAt(top, top + (top - foot)) * CFrame.Angles(math.rad(90), 0, 0),
					CATTAIL_COLOR
				)
			end
		end
	end
	model.WorldPivot = CFrame.new(base)
	model:SetAttribute("Radius", s)
	CollectionService:AddTag(model, "Rustles")
	model.Parent = parent
end

-- The undergrowth (Undergrowth): every plant on the ground or the water,
-- and vines hanging from under the crowns of `trees`.
local function buildUndergrowth(
	parent: Instance,
	area: MapLayout.Area,
	shape: Lagoon.Shape,
	trees: { Jungle.Tree },
	lanes: { Scatter.Line }
)
	local U = D.Lagoon.Undergrowth
	local folder = Instance.new("Folder")
	folder.Name = "Undergrowth"
	local random = Random.new(U.Seed)
	local surface = FLOOR + D.Lagoon.Surface
	for _, plant in Undergrowth.plants(U :: any, shape, trees, lanes) do
		local y = if plant.Kind == "LilyPad" then surface else FLOOR + Lagoon.height(shape, plant.X, plant.Z)
		buildPlant(folder, plant, Vector3.new(area.X + plant.X, y, area.Z + plant.Z), random)
	end
	for _, vine in Undergrowth.vines(U :: any, trees, D.Lagoon.Jungle.CrownThick) do
		local top = Vector3.new(area.X + vine.X, FLOOR + vine.Top, area.Z + vine.Z)
		leaf(
			folder,
			"Vine",
			Vector3.new(0.4, vine.Length, 0.4),
			CFrame.new(top - Vector3.new(0, vine.Length / 2, 0)),
			VINE_COLOR
		)
	end
	folder.Parent = parent
end

-- Roots fanning out from the foot of some of the scattered trees, half
-- sunk and rising toward the trunk, none reaching into a kicker's lane.
local function buildRoots(
	parent: Instance,
	area: MapLayout.Area,
	shape: Lagoon.Shape,
	trees: { Jungle.Tree },
	lanes: { Scatter.Line }
)
	local R = D.Lagoon.Roots
	local folder = Instance.new("Folder")
	folder.Name = "Roots"
	local random = Random.new(D.Lagoon.Jungle.Seed)
	for index, tree in trees do
		if tree.Line or random:NextNumber() >= R.Share then
			continue
		end
		for k = 1, R.Count do
			local angle = tree.Turn + math.pi / 3 + (k + random:NextNumber(-0.25, 0.25)) * 2 * math.pi / R.Count
			local length = random:NextNumber(R.MinLength, R.MaxLength)
			local dx, dz = math.cos(angle), math.sin(angle)
			local x0, z0 = tree.X + dx * tree.Trunk * 0.4, tree.Z + dz * tree.Trunk * 0.4
			local x1, z1 = x0 + dx * length, z0 + dz * length
			local inLane = false
			for _, lane in lanes do
				if Scatter.distanceTo(lane, x1, z1) < lane.Radius then
					inLane = true
				end
			end
			if inLane then
				continue
			end
			local from = Vector3.new(area.X + x0, FLOOR + Lagoon.height(shape, x0, z0) + R.Thick * 0.6, area.Z + z0)
			local to = Vector3.new(area.X + x1, FLOOR + Lagoon.height(shape, x1, z1) - R.Thick * 0.3, area.Z + z1)
			local root = block(
				folder,
				"Root",
				Vector3.new((to - from).Magnitude, R.Thick, R.Thick),
				CFrame.lookAt((from + to) / 2, to) * CFrame.Angles(0, math.pi / 2, 0),
				JUNGLE_BARK_COLORS[(index + k) % #JUNGLE_BARK_COLORS + 1]
			)
			root.Shape = Enum.PartType.Cylinder
			root.Material = Enum.Material.Wood
			root.CollisionGroup = CollisionGroups.Trunks
		end
	end
	folder.Parent = parent
end

-- A dirt kicker ramp (Kickers): one solid block whose top rises from the
-- ground at its foot to its lip, a launch pad pushing a car up the slope,
-- with yellow edges like the valley's mounds. A reset puts the car back
-- behind it.
local function buildKicker(parent: Instance, area: MapLayout.Area, shape: Lagoon.Shape, kicker: Kickers.Kicker)
	local K = D.Lagoon.Kickers
	local rise = math.rad(K.Rise)
	local dir = Vector3.new(math.cos(kicker.Heading), 0, math.sin(kicker.Heading))
	local slope = dir * math.cos(rise) + Vector3.yAxis * math.sin(rise)
	local foot = Kickers.foot(kicker, K :: any)
	local ground = FLOOR + Lagoon.height(shape, foot.X, foot.Z)
	local footTop = Vector3.new(area.X + foot.X, ground, area.Z + foot.Z)
	local top = CFrame.lookAt(footTop + slope * K.Length / 2, footTop + slope * K.Length)
	local model = Instance.new("Model")
	model.Name = "Kicker"
	local respawn =
		CFrame.lookAt(footTop - dir * 20 + Vector3.new(0, HULL_HEIGHT, 0), footTop + Vector3.new(0, HULL_HEIGHT, 0))
	local ramp = block(
		model,
		"LaunchPad",
		Vector3.new(K.Width, K.Thick, K.Length),
		top * CFrame.new(0, -K.Thick / 2, 0),
		DIRT_COLOR
	)
	LaunchPad.make(ramp, K.Speed, respawn, D.PayScale)
	-- Every hop flies the same path, landing in the lane.
	ramp:SetAttribute("LaunchExact", true)
	ramp.Color = DIRT_COLOR
	ramp.Material = Enum.Material.Ground
	for _, side in { -1, 1 } do
		LaunchPad.paint(
			decoration(
				model,
				"Edge",
				Vector3.new(1, 0.1, K.Length),
				top * CFrame.new(side * (K.Width / 2 - 0.5), 0.05, 0),
				DIRT_COLOR
			)
		)
	end
	LaunchPad.paint(
		decoration(
			model,
			"Edge",
			Vector3.new(K.Width, 0.1, 1),
			top * CFrame.new(0, 0.05, -(K.Length / 2 - 0.5)),
			DIRT_COLOR
		)
	)
	model.Parent = parent
end

-- The lagoon's jungle: its tall trees (Jungle) with roots, shorter palms
-- under the leaf roof, clear of the trees and the water, the undergrowth and
-- boulders, and the kickers over the river, whose lanes all of them keep
-- out of.
local function buildJungle(parent: Instance, area: MapLayout.Area, shape: Lagoon.Shape)
	local J, P = D.Lagoon.Jungle, D.Lagoon.Palms
	local model = Instance.new("Model")
	model.Name = "Jungle"
	local kickers = Kickers.place(D.Lagoon.Kickers :: any, shape)
	local lanes = Kickers.lanes(kickers)
	local trees = Jungle.trees(J :: any, shape, lanes)
	for index, tree in trees do
		buildJungleTree(model, area, shape, tree, index)
	end
	buildRoots(model, area, shape, trees, lanes)
	local kickerFolder = Instance.new("Folder")
	kickerFolder.Name = "Kickers"
	for _, kicker in kickers do
		buildKicker(kickerFolder, area, shape, kicker)
	end
	kickerFolder.Parent = model

	local keepOut = Lagoon.waterLines(shape, P.Clear + D.Palms.TrunkSize / 2)
	for _, tree in trees do
		table.insert(keepOut, { AX = tree.X, AZ = tree.Z, BX = tree.X, BZ = tree.Z, Radius = P.TreeClear })
	end
	for _, lane in lanes do
		table.insert(keepOut, {
			AX = lane.AX,
			AZ = lane.AZ,
			BX = lane.BX,
			BZ = lane.BZ,
			Radius = lane.Radius + D.Palms.TrunkSize / 2,
		})
	end
	local rect = shape.rect
	local edge = D.Palms.TrunkSize + J.Line.Inset + J.MaxTrunk
	local inner: Scatter.Rect = {
		MinX = rect.MinX + edge,
		MaxX = rect.MaxX - edge,
		MinZ = rect.MinZ + edge,
		MaxZ = rect.MaxZ - edge,
	}
	local rng = Rng.new(P.Seed)
	local palms = Instance.new("Folder")
	palms.Name = "PalmTrees"
	for _, spot in Scatter.points(rng, P.Count, inner, P.Gap, keepOut) do
		local floor = FLOOR + Lagoon.height(shape, spot.x, spot.z) - 1
		buildPalm(palms, area.X + spot.x, area.Z + spot.z, rng, P.MinHeight, floor)
	end
	palms.Parent = model
	buildUndergrowth(model, area, shape, trees, lanes)
	model.Parent = parent
end

-- The lagoon behind the volcano: its ground cut out of the map's tiles and
-- sculpted in terrain, its water, and its jungle. Terrain is not in the
-- park's folder, so a thaw leaves it.
local function buildLagoon(folder: Folder, area: MapLayout.Area)
	local rect = Lagoon.rect(area)
	local shape = Lagoon.shape(D.Lagoon :: any, rect)
	cutLagoonGround({
		x1 = area.X + rect.MinX,
		x2 = area.X + rect.MaxX,
		z1 = area.Z + rect.MinZ,
		z2 = area.Z + rect.MaxZ,
	})
	sculptLagoon(area, shape, rect)
	local model = Instance.new("Model")
	model.Name = "Lagoon"
	buildLagoonWater(model, area, shape)
	buildJungle(model, area, shape)
	model.Parent = folder
end

-- The lagoon's shape and its plants, where buildJungle put them, worked out
-- again from the same numbers.
local function lagoonPlants(area: MapLayout.Area): (Lagoon.Shape, { Undergrowth.Plant })
	local shape = Lagoon.shape(D.Lagoon :: any, Lagoon.rect(area))
	local lanes = Kickers.lanes(Kickers.place(D.Lagoon.Kickers :: any, shape))
	local trees = Jungle.trees(D.Lagoon.Jungle :: any, shape, lanes)
	return shape, Undergrowth.plants(D.Lagoon.Undergrowth :: any, shape, trees, lanes)
end

-- The lagoon's raptor packs, in the valley's Raptors model after its packs:
-- each starts in the fern nearest its Start, hides in the ferns, roams the
-- lagoon, and keeps out of the water.
local function buildLagoonRaptors(model: Model, area: MapLayout.Area)
	local LR = D.Lagoon.Raptors
	local shape, plants = lagoonPlants(area)
	local covers: { Raptors.Cover } = {}
	for _, plant in plants do
		if plant.Kind == "Fern" then
			table.insert(covers, {
				x = area.X + plant.X,
				z = area.Z + plant.Z,
				heading = 0,
				halfX = plant.Size,
				halfZ = plant.Size,
				bush = true,
			})
		end
	end
	local starts = {}
	for _, spot in LR.Starts do
		local x, z = area.X + spot.X, area.Z + spot.Z
		local best, bestDistance = nil, math.huge
		for _, cover in covers do
			local distance = (cover.x - x) ^ 2 + (cover.z - z) ^ 2
			if distance < bestDistance then
				best, bestDistance = cover, distance
			end
		end
		if best then
			table.insert(starts, Vector3.new(best.x, FLOOR, best.z))
		end
	end
	local rect = shape.rect
	local keepOut = {}
	for _, line in Lagoon.waterLines(shape, 0) do
		table.insert(keepOut, {
			AX = line.AX + area.X,
			AZ = line.AZ + area.Z,
			BX = line.BX + area.X,
			BZ = line.BZ + area.Z,
			Radius = line.Radius,
		})
	end
	DinoRaptors.start(model, {
		rect = {
			MinX = rect.MinX + area.X,
			MaxX = rect.MaxX + area.X,
			MinZ = rect.MinZ + area.Z,
			MaxZ = rect.MaxZ + area.Z,
		},
		keepOut = keepOut,
	}, covers, starts, { workspace.Terrain }, FLOOR, D.Raptors.Packs + 1)
end

-- The lagoon's hidden bones (LagoonBones, DinoBones), each on the ground
-- or the bed under it.
local function buildLagoonBones(parent: Instance, area: MapLayout.Area)
	local shape, plants = lagoonPlants(area)
	local spots = {}
	for _, spot in LagoonBones.spots(D.Lagoon.Bones :: any, shape, plants) do
		table.insert(spots, { X = area.X + spot.X, Z = area.Z + spot.Z, Where = spot.Where })
	end
	local rect = shape.rect
	DinoBones.start(parent, spots, function(x: number, z: number): number
		return FLOOR + Lagoon.height(shape, x - area.X, z - area.Z)
	end, {
		MinX = rect.MinX + area.X,
		MaxX = rect.MaxX + area.X,
		MinZ = rect.MinZ + area.Z,
		MaxZ = rect.MaxZ + area.Z,
	})
end

-- The lagoon's Spinosauruses (LagoonSpinos), hunting with the valley
-- Spinosaurus's numbers, each in its own colors (DinoNpcLook).
local function buildLagoonSpinos(parent: Instance, area: MapLayout.Area)
	local S, LS = D.Spino, D.Lagoon.Spinos
	local shape = Lagoon.shape(D.Lagoon :: any, Lagoon.rect(area))
	local territory = LagoonSpinos.territory(shape, LS :: any, area, FLOOR)
	local function height(x: number, z: number): number
		return FLOOR + LagoonSpinos.hips(shape, LS :: any, x - area.X, z - area.Z)
	end
	for i, spec in LS.List do
		local model = Instance.new("Model")
		model.Name = `LagoonSpino{i}`
		-- Persistent, so streaming never takes it from a client.
		model.ModelStreamingMode = Enum.ModelStreamingMode.Persistent
		model:SetAttribute("Look", "Spinosaurus")
		model:SetAttribute("HeadRest", S.Head.Rest)
		for _, key in { "Skin", "Stripe", "Belly", "Sail" } do
			model:SetAttribute(key, (spec :: any)[key])
		end
		model.Parent = parent
		DinoRex.start(
			model,
			territory :: any,
			area.X + spec.X,
			area.Z + spec.Z,
			math.rad(spec.Heading),
			{ tuning = S :: any, name = "Spinosaurus", height = height, rise = LS.Rise }
		)
		CollectionService:AddTag(model, "DinoNpc")
	end
end

-- What the creatures need to know of the park, worked out as it is built
-- and kept on its folder as the Layout attribute (JSON), so they can start
-- in a park saved with the place too: the ground the trees may stand on,
-- what to keep out of (the raptors' list leaves out the mounds), where they
-- may hide, and the pterodactyl's perch (a CFrame's components).
type Layout = {
	trees: Scatter.Rect,
	keepOut: { Scatter.Line },
	raptorKeepOut: { Scatter.Line },
	covers: { Raptors.Cover },
	perch: { number },
}

function DinoPark.build(folder: Folder, area: MapLayout.Area)
	grassFloor(folder)
	local bronto = buildBronto(folder, area)
	local volcano = buildVolcano(folder, area)
	local keepOut = { bronto, volcano }
	local trees, palms = buildPalms(folder, area, keepOut)
	-- After the palms, so the spire stands in a gap without moving a tree.
	local perch = buildSpire(folder, area, keepOut)
	-- The raptors keep out of all of these, but not the mounds.
	local raptorKeepOut = table.clone(keepOut)
	local covers = buildMounds(folder, trees, keepOut, palms)
	buildBushes(folder, trees, keepOut, covers)
	buildLagoon(folder, area)
	local layout: Layout = {
		trees = trees,
		keepOut = keepOut,
		raptorKeepOut = raptorKeepOut,
		covers = covers,
		perch = { perch:GetComponents() },
	}
	folder:SetAttribute("Layout", HttpService:JSONEncode(layout))
end

-- The creatures, for a park just built or saved with the place, from its
-- Layout.
function DinoPark.start(folder: Folder, area: MapLayout.Area)
	local json = folder:GetAttribute("Layout")
	if typeof(json) ~= "string" then
		warn("Dino: the park has no Layout, so its creatures cannot start")
		return
	end
	local layout: Layout = HttpService:JSONDecode(json)
	buildRex(folder, area, layout.trees, layout.keepOut)
	buildPtero(folder, layout.trees, layout.keepOut, CFrame.new(table.unpack(layout.perch)))
	local raptors = buildRaptors(folder, layout.trees, layout.raptorKeepOut, layout.covers)
	buildGrazers(folder, area, layout.trees, layout.keepOut)
	buildSpino(folder, area, layout.trees, layout.keepOut)
	buildLagoonSpinos(folder, area)
	buildLagoonRaptors(raptors, area)
	buildLagoonBones(folder, area)
end

-- Pieces a saved park can have rebuilt in place (ParkFreeze.patch).
DinoPark.patches = {
	Bronto = function(folder: Folder, area: MapLayout.Area)
		local old = folder:FindFirstChild("Brontosaurus")
		if old then
			old:Destroy()
		end
		local line = buildBronto(folder, area)
		local json = folder:GetAttribute("Layout")
		if typeof(json) == "string" then
			local layout: Layout = HttpService:JSONDecode(json)
			layout.keepOut[1] = line
			layout.raptorKeepOut[1] = line
			folder:SetAttribute("Layout", HttpService:JSONEncode(layout))
		end
	end,
	Vent = function(folder: Folder, area: MapLayout.Area)
		local V = D.Volcano
		local model = folder:FindFirstChild("Volcano", true)
		assert(model, "Dino: the saved park has no Volcano")
		local old = model:FindFirstChild("Vent")
		if old then
			old:Destroy()
		end
		local base = at(area, V.X, 0, V.Z) * CFrame.Angles(0, math.rad(V.Heading), 0)
		buildVent(model, base, Tunnel.volcano(V.Climb :: any, Tuning.City.Tunnels :: any))
	end,
	-- The trees stand where they did, as long as the brontosaurus and the
	-- volcano (the first two keep-outs) have not moved.
	Palms = function(folder: Folder, area: MapLayout.Area)
		local json = folder:GetAttribute("Layout")
		assert(typeof(json) == "string", "Dino: the saved park has no Layout")
		local layout: Layout = HttpService:JSONDecode(json)
		local old = folder:FindFirstChild("PalmTrees")
		if old then
			old:Destroy()
		end
		buildPalms(folder, area, { layout.keepOut[1], layout.keepOut[2] })
	end,
	-- Sculpts the lagoon's terrain again over the whole annex, and rebuilds
	-- its water.
	Lagoon = function(folder: Folder, area: MapLayout.Area)
		local old = folder:FindFirstChild("Lagoon")
		if old then
			old:Destroy()
		end
		buildLagoon(folder, area)
	end,
	-- Plants the lagoon's jungle again, leaving its ground and water.
	Jungle = function(folder: Folder, area: MapLayout.Area)
		local lagoon = folder:FindFirstChild("Lagoon")
		assert(lagoon, "Dino: the saved park has no Lagoon")
		local old = lagoon:FindFirstChild("Jungle")
		if old then
			old:Destroy()
		end
		buildJungle(lagoon, area, Lagoon.shape(D.Lagoon :: any, Lagoon.rect(area)))
	end,
}

-- The tuning the parts are built from: all of Tuning.Dino but the numbers
-- only used while the game runs: the T-Rex's, the raptors', the plant
-- eaters', the Spinosauruses', and the volcano's
-- camera, smoke and eruption, drawn on each client.
function DinoPark.fingerprint(): string
	return Fingerprint.of(D :: any, {
		"Rex",
		"Raptors",
		"Grazers",
		"Spino",
		"Lagoon.Spinos",
		"Lagoon.Raptors",
		"Lagoon.Bones",
		"Volcano.Watch",
		"Volcano.Smoke",
		"Volcano.Eruption",
	})
end

return DinoPark
