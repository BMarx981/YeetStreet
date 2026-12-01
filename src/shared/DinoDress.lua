--!strict
-- DinoDress (ModuleScript) -> ReplicatedStorage.DinoDress
-- Builds the code-made parts shared by the dino car looks from DinoStyle's
-- shapes, each flat triangle as two thin wedges: for now the tail that
-- replaces a mesh's own, stripes and scales over it, talons, and faces built of blocks. Parts go through the look's `place`, which puts them
-- in hull space, sets them up like the rest of the look, and parents them.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local DinoStyle = require(ReplicatedStorage.DinoStyle)

local DinoDress = {}

-- Puts a part at `at` in hull space, in damage group `group` if given.
export type Place = (part: BasePart, at: CFrame, group: string?) -> ()

local SURFACE = 0.012

-- Every dino's talons are this color.
DinoDress.TalonColor = Color3.fromRGB(130, 112, 92)

local function facet(
	a: Vector3,
	b: Vector3,
	c: Vector3,
	name: string,
	group: string,
	color: Color3,
	place: Place,
	made: { BasePart }
)
	local ab, ac, bc = b - a, c - a, c - b
	local abd, acd, bcd = ab:Dot(ab), ac:Dot(ac), bc:Dot(bc)
	if abd >= acd and abd >= bcd then
		c, a = a, c
	elseif acd >= bcd then
		a, b = b, a
	end
	ab, ac, bc = b - a, c - a, c - b
	local normal = ac:Cross(ab)
	if normal.Magnitude < 1e-6 then
		return
	end
	local right, back = normal.Unit, bc.Unit
	local up = back:Cross(right).Unit
	local height = math.abs(ab:Dot(up))
	local function wedge(length: number, at: CFrame)
		if length < 1e-6 then
			return
		end
		local part = Instance.new("WedgePart")
		part.Name = name
		part.Size = Vector3.new(SURFACE, height, length)
		part.Color = color
		part.Material = Enum.Material.SmoothPlastic
		part.TopSurface = Enum.SurfaceType.Smooth
		part.BottomSurface = Enum.SurfaceType.Smooth
		place(part, at, group)
		table.insert(made, part)
	end
	wedge(math.abs(ab:Dot(back)), CFrame.fromMatrix((a + b) / 2, right, up, back))
	wedge(math.abs(ac:Dot(back)), CFrame.fromMatrix((a + c) / 2, -right, up, -back))
end

-- A DinoStyle mesh as wedge parts named `name`, in damage group `group`.
function DinoDress.surface(
	shape: DinoStyle.Mesh,
	name: string,
	group: string,
	color: Color3,
	place: Place
): { BasePart }
	local vertices: { Vector3 } = {}
	for _, v in shape.vertices do
		table.insert(vertices, Vector3.new(v.x, v.y, v.z))
	end
	local made: { BasePart } = {}
	for _, face in shape.faces do
		facet(vertices[face[1]], vertices[face[2]], vertices[face[3]], name, group, color, place, made)
	end
	return made
end

-- The tail in place of the mesh's own (DinoStyle.tail), in damage group
-- "tail". Each part carries a TailRoot attribute, the point in hull space it
-- sways about (DinoStyle.tailSway).
function DinoDress.tail(
	tail: DinoStyle.Bounds,
	bodyWidth: number,
	shape: DinoStyle.Tail,
	color: Color3,
	place: Place
): { BasePart }
	local parts = DinoDress.surface(DinoStyle.tail(tail, bodyWidth, shape), "tail", "tail", color, place)
	local root = DinoStyle.tailRoot(tail)
	for _, part in parts do
		part:SetAttribute("TailRoot", Vector3.new(root.x, root.y, root.z))
	end
	return parts
end

-- Stripes over the top of that tail (DinoStyle.tailStripes), in damage group
-- "tail", swaying about the same TailRoot.
function DinoDress.tailStripes(
	tail: DinoStyle.Bounds,
	bodyWidth: number,
	shape: DinoStyle.Tail,
	stripes: DinoStyle.Stripes,
	color: Color3,
	place: Place
): { BasePart }
	local mesh = DinoStyle.tailStripes(tail, bodyWidth, shape, stripes)
	local parts = DinoDress.surface(mesh, "TailStripe", "tail", color, place)
	local root = DinoStyle.tailRoot(tail)
	for _, part in parts do
		part:SetAttribute("TailRoot", Vector3.new(root.x, root.y, root.z))
	end
	return parts
end

-- Scales down the top of that tail (DinoStyle.tailScales), in damage group
-- "tail", swaying about the same TailRoot.
function DinoDress.tailScales(
	tail: DinoStyle.Bounds,
	bodyWidth: number,
	shape: DinoStyle.Tail,
	scales: DinoStyle.Scales,
	color: Color3,
	place: Place
): { BasePart }
	local balls = DinoStyle.tailScales(tail, bodyWidth, shape, scales)
	local parts = DinoDress.blocks(balls, { scale = color }, place, nil, "tail")
	local root = DinoStyle.tailRoot(tail)
	for _, part in parts do
		part:SetAttribute("TailRoot", Vector3.new(root.x, root.y, root.z))
	end
	return parts
end

local function talon(shape: DinoStyle.Talon, name: string, group: string, place: Place): { BasePart }
	local spike = DinoStyle.spike(shape.root, shape.middle, shape.tip, shape.width, shape.depth)
	return DinoDress.surface(spike, name, group, DinoDress.TalonColor, place)
end

-- A talon (DinoStyle.talon) on a toe of the leg piece `leg`. Its parts are
-- named Claw and carry a ClawLeg attribute, so they swing with that leg
-- (DinoCars.build).
function DinoDress.toeTalon(shape: DinoStyle.Talon, leg: string, place: Place): { BasePart }
	local parts = talon(shape, "Claw", leg, place)
	for _, part in parts do
		part:SetAttribute("ClawLeg", leg)
	end
	return parts
end

-- A talon (DinoStyle.talon) on a finger of the arm piece `arm`, in that arm's
-- damage group, so it flies off with it.
function DinoDress.fingerTalon(shape: DinoStyle.Talon, arm: string, place: Place): { BasePart }
	return talon(shape, "ArmClaw", arm, place)
end

-- `blocks` (DinoStyle.Block) as parts colored from `colors` by name, in
-- damage group `group` if given. Jaw blocks carry a JawHinge attribute,
-- `hinge`, the point in hull space they swing about to chomp
-- (DinoCars.jawTurn).
function DinoDress.blocks(
	blocks: { DinoStyle.Block },
	colors: { [string]: Color3 },
	place: Place,
	hinge: Vector3?,
	group: string?
): { BasePart }
	local made: { BasePart } = {}
	local function part(block: DinoStyle.Block, class: string, size: Vector3, at: CFrame)
		local built = Instance.new(class) :: BasePart
		built.Name = block.name
		built.Size = size
		built.Color = colors[block.color]
		built.Material = Enum.Material.SmoothPlastic
		built.TopSurface = Enum.SurfaceType.Smooth
		built.BottomSurface = Enum.SurfaceType.Smooth
		if block.jaw and hinge then
			built:SetAttribute("JawHinge", hinge)
		end
		if block.round then
			local ball = Instance.new("SpecialMesh")
			ball.MeshType = Enum.MeshType.Sphere
			ball.Parent = built
		end
		place(built, at, group)
		table.insert(made, built)
	end
	for _, block in blocks do
		local at = CFrame.new(block.x, block.y, block.z) * CFrame.Angles(math.rad(block.pitch), 0, 0)
		if block.fang then
			-- Two wedges back to back, their square sides meeting in the
			-- middle and their slopes running out to one point.
			local turn = if block.fang < 0 then CFrame.Angles(math.pi, 0, 0) else CFrame.identity
			for _, half in { CFrame.identity, CFrame.Angles(0, math.pi, 0) } do
				local size = Vector3.new(block.sx, block.sy, block.sz / 2)
				part(block, "WedgePart", size, at * turn * half * CFrame.new(0, 0, -block.sz / 4))
			end
		else
			part(block, "Part", Vector3.new(block.sx, block.sy, block.sz), at)
		end
	end
	return made
end

return DinoDress
