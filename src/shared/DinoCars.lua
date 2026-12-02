--!strict
-- DinoCars (ModuleScript) -> ReplicatedStorage.DinoCars
-- The fixed looks of the Tier "Dino" ladder cars: chunky low-poly dinosaurs
-- with the driver riding on their backs. A look is named by the ladder car's
-- Look, and its meshes live in the place file as a Model at
-- ReplicatedStorage.<Look>Mesh, because Rojo can't hold meshes. See
-- VelociraptorCar for how those Models are laid out.
--
-- Fit and Lift put a dino's feet on the ground and its back near the driver's
-- seat. A look with Tail swaps the mesh's own tail for one DinoDress builds,
-- tapering to a point and swaying, with TailStripes across it and
-- TailScales down it if it has them, Talons puts talons on its feet, and a
-- look with Face swaps the mesh's head for one built of blocks, in damage
-- group "head". Marks adds blocks on mesh pieces, in each piece's damage
-- group, riding a leg piece's swing, and a Plain look's mesh pieces lose
-- their texture for its Skin, but for those in KeepTexture. Parts come out
-- anchored, with no collisions, touches, or mass, like CarParts. Leg parts, and the claws that ride on them, carry the attributes
-- DinoLeg, the leg's name, and LegHip, the point in hull space it swings about.
-- A claw rides on the leg its ClawLeg attribute names, or else on the leg on
-- its side.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local VelociraptorCar = require(ReplicatedStorage.VelociraptorCar)
local TriceratopsCar = require(ReplicatedStorage.TriceratopsCar)
local TRexCar = require(ReplicatedStorage.TRexCar)
local TRexStyle = require(ReplicatedStorage.TRexStyle)
local SpinoStyle = require(ReplicatedStorage.SpinoStyle)
local BrontoStyle = require(ReplicatedStorage.BrontoStyle)
local DinoStyle = require(ReplicatedStorage.DinoStyle)
local DinoDress = require(ReplicatedStorage.DinoDress)
local DinoLegs = require(ReplicatedStorage.DinoLegs)

local DinoCars = {}

export type Look = {
	Fit: Vector3, -- stretch from the raw mesh
	Lift: number, -- studs the stretched mesh sits above the hull's center
	jetCFrame: CFrame, -- where the jet flame comes from
	jetSize: Vector3,
	BreakOrder: { string }, -- the pieces that fly off in a crash, first to last (AxolotlMoves.Breaks)
	Tail: DinoStyle.Tail?, -- a built tail in place of the mesh's own
	Skin: Color3?, -- color of built parts; a mesh part's Color is grey, its paint is in the texture
	TailStripes: DinoStyle.Stripes?, -- stripes across the built tail
	StripeColor: Color3?,
	TailScales: DinoStyle.Scales?, -- balls down the built tail
	ScaleColor: Color3?,
	Talons: { Talons }?, -- talons out of the feet
	Face: Face?, -- a head of blocks in place of the mesh's
	Marks: Marks?, -- blocks on mesh pieces
	Plain: boolean?, -- mesh pieces lose their texture for Skin
	KeepTexture: { [string]: boolean }?, -- mesh pieces that keep theirs though Plain
}
-- A head of blocks (DinoDress.blocks): its blocks and jaw hinge, if it
-- chomps, from the fitted mesh head, and their colors by name.
export type Face = {
	blocks: (DinoStyle.Bounds) -> { DinoStyle.Block },
	jawHinge: ((DinoStyle.Bounds) -> DinoStyle.Vec)?,
	Colors: { [string]: Color3 },
}
-- Blocks (DinoDress.blocks) on each mesh piece named in On, from that fitted
-- piece, and their colors by name.
export type Marks = {
	On: { [string]: (DinoStyle.Bounds) -> { DinoStyle.Block } },
	Colors: { [string]: Color3 },
}
-- A talon (DinoStyle.talon) on each leg piece in Legs, at each x share in At.
export type Talons = { Legs: { string }, Shape: DinoStyle.TalonShape, At: { number } }

local JET_SIZE = VelociraptorCar.jetSize
-- Dark blue with light blue stripes: the mesh's own paint the other way
-- round, so its body and legs drop their textures for blocks (SpinoStyle).
local SPINO_SKIN = Color3.fromRGB(34, 84, 150)
local SPINO_STRIPE = Color3.fromRGB(102, 200, 186)
local SPINO_BELLY = Color3.fromRGB(205, 238, 232)
local SPINO_PAINT = { stripe = SPINO_STRIPE, belly = SPINO_BELLY, foot = Color3.fromRGB(178, 138, 98) }
local JET_TURN = CFrame.Angles(0, math.rad(90), 0)
-- Dino Valley's Brontosaurus's colors (Parks/Dino).
local BRONTO = {
	skin = Color3.fromRGB(104, 150, 86),
	body = Color3.fromRGB(88, 128, 74),
	jaw = Color3.fromRGB(150, 170, 110),
	mouth = Color3.fromRGB(70, 24, 28),
	tooth = Color3.fromRGB(235, 225, 200),
	eye = Color3.fromRGB(196, 140, 40),
	glint = Color3.new(1, 1, 1),
	dark = Color3.fromRGB(25, 25, 25),
	scale = Color3.fromRGB(214, 150, 64),
	spot = Color3.fromRGB(66, 98, 56),
}

DinoCars.Looks = {
	Velociraptor = {
		Fit = VelociraptorCar.Fit,
		Lift = VelociraptorCar.Lift,
		jetCFrame = VelociraptorCar.jetCFrame,
		jetSize = JET_SIZE,
		BreakOrder = VelociraptorCar.BreakOrder,
	},
	Triceratops = {
		Fit = Vector3.new(1.7, 1.1, 2.1),
		Lift = 0.475,
		jetCFrame = CFrame.new(0, 0.2, 3.75) * JET_TURN,
		jetSize = JET_SIZE,
		BreakOrder = { "tail", "backrightleg", "head" },
		Tail = { Length = 2, Width = 0.28, Root = { Width = 1, Height = 0.41, Lift = 0.19 } },
	},
	Brachiosaurus = {
		Fit = Vector3.new(1.5, 0.9, 1.1),
		Lift = 2.03,
		jetCFrame = CFrame.new(0, 1, 4.05) * JET_TURN,
		jetSize = JET_SIZE,
		BreakOrder = { "tail", "head", "neck" },
		Tail = { Length = 2, Width = 0.4, Root = { Width = 0.63, Height = 0.73, Lift = 0.3 } },
		Skin = BRONTO.skin,
		Plain = true,
		TailScales = BrontoStyle.TailScales,
		ScaleColor = BRONTO.scale,
		Face = { blocks = BrontoStyle.head, Colors = BRONTO },
		Marks = { On = { body = BrontoStyle.body, neck = BrontoStyle.neck }, Colors = BRONTO },
		-- Three short ones on each foot, out of the bottom of its flat front,
		-- measured on the mesh's front left leg.
		Talons = {
			{
				Legs = { "frontleftleg", "frontrightleg", "backleftleg", "backrightleg" },
				Shape = {
					root = { 0, -0.44, -0.33 },
					middle = { 0, -0.45, -0.44 },
					tip = { 0, -0.49, -0.52 },
					width = 0.09,
					depth = 0.04,
				},
				At = { -0.3, 0, 0.3 },
			},
		},
	},
	Spinosaurus = {
		Fit = Vector3.new(1.9, 0.9, 1.55),
		Lift = 0.925,
		jetCFrame = CFrame.new(0, 0.2, 4.45) * JET_TURN,
		jetSize = JET_SIZE,
		BreakOrder = { "tail", "sail", "head" },
		Tail = { Length = 3, Width = 0.4, Root = { Width = 0.66, Height = 0.53, Lift = -0.12 } },
		Skin = SPINO_SKIN,
		Plain = true,
		KeepTexture = { sail = true },
		Marks = {
			On = {
				body = SpinoStyle.body,
				frontleftleg = SpinoStyle.frontFoot,
				frontrightleg = SpinoStyle.frontFoot,
				backleftleg = SpinoStyle.backFoot,
				backrightleg = SpinoStyle.backFoot,
			},
			Colors = SPINO_PAINT,
		},
		TailStripes = TRexStyle.TailStripes,
		StripeColor = SPINO_STRIPE,
		Face = {
			blocks = SpinoStyle.head,
			jawHinge = SpinoStyle.jawHinge,
			Colors = {
				skin = SPINO_SKIN,
				stripe = SPINO_STRIPE,
				belly = SPINO_BELLY,
				mouth = Color3.fromRGB(150, 58, 58),
				tooth = Color3.fromRGB(245, 240, 225),
				eye = Color3.fromRGB(250, 200, 40),
				dark = Color3.fromRGB(20, 20, 20),
			},
		},
		-- Three on each foot, out of the front of its blunt toe, measured on
		-- the mesh's left legs.
		Talons = {
			{
				Legs = { "frontleftleg", "frontrightleg" },
				Shape = {
					root = { 0, -0.414, -0.26 },
					middle = { 0, -0.431, -0.397 },
					tip = { 0, -0.491, -0.521 },
					width = 0.077,
					depth = 0.052,
				},
				At = { -0.302, 0, 0.302 },
			},
			{
				Legs = { "backleftleg", "backrightleg" },
				Shape = {
					root = { 0, -0.414, -0.367 },
					middle = { 0, -0.431, -0.498 },
					tip = { 0, -0.491, -0.616 },
					width = 0.077,
					depth = 0.052,
				},
				At = { -0.302, 0, 0.302 },
			},
		},
	},
	TRex = {
		Fit = Vector3.new(1.6, 0.9, 1.7),
		Lift = 0.925,
		jetCFrame = CFrame.new(0, 0.7, 3.4) * JET_TURN,
		jetSize = JET_SIZE,
		BreakOrder = { "leftarm", "rightarm", "tail" },
		Tail = { Length = 2, Width = 0.3, Root = { Width = 1, Height = 0.48, Lift = -0.1 } },
		Skin = TRexCar.Skin,
	},
} :: { [string]: Look }

-- The meshes of a look, or nil if it isn't a dino or the place has lost them,
-- in which case the car keeps its generated look.
function DinoCars.mesh(look: string?): Model?
	if not look or not DinoCars.Looks[look] then
		return nil
	end
	local mesh = ReplicatedStorage:FindFirstChild(`{look}Mesh`)
	return if mesh and mesh:IsA("Model") then mesh else nil
end

-- How far a part with a TailRoot attribute has turned about that root at
-- `time` seconds.
function DinoCars.tailTurn(time: number): CFrame
	return CFrame.Angles(0, DinoStyle.tailSway(time), 0)
end

-- How far a part with a JawHinge attribute has turned about that hinge,
-- chomping in step with the legs' `moves` (TRexStyle.jawTurn).
function DinoCars.jawTurn(moves: DinoLegs.Moves): CFrame
	return CFrame.Angles(TRexStyle.jawTurn(moves.size / DinoLegs.reach(math.huge), moves.phase), 0, 0)
end

local function buildLook(look: string, mesh: Model, hullCFrame: CFrame, parent: Instance): { BasePart }
	if look == "Velociraptor" then
		return VelociraptorCar.build(mesh, hullCFrame, parent)
	end
	local info = DinoCars.Looks[look]
	if look == "Triceratops" then
		return TriceratopsCar.build(mesh, info.Fit, info.Lift, info.Tail :: DinoStyle.Tail, hullCFrame, parent)
	end
	if look == "TRex" then
		return TRexCar.build(mesh, info.Fit, info.Lift, info.Tail :: DinoStyle.Tail, hullCFrame, parent)
	end
	local parts: { BasePart } = {}
	local function place(part: BasePart, at: CFrame, group: string?)
		part.CFrame = hullCFrame * at
		part.Anchored = true
		part.CanCollide = false
		part.CanTouch = false
		part.CanQuery = false
		part.Massless = true
		if group then
			part:SetAttribute("DinoPiece", group)
		end
		part.Parent = parent
		table.insert(parts, part)
	end
	local function fitted(piece: BasePart): DinoStyle.Bounds
		local at = piece.Position * info.Fit + Vector3.new(0, info.Lift, 0)
		local size = piece.Size * info.Fit
		return { x = at.X, y = at.Y, z = at.Z, sx = size.X, sy = size.Y, sz = size.Z }
	end
	local tail = mesh:FindFirstChild("tail")
	local replaced: BasePart? = if info.Tail and tail and tail:IsA("BasePart") then tail else nil
	local head = mesh:FindFirstChild("head")
	local face: BasePart? = if info.Face and head and head:IsA("BasePart") then head else nil
	for _, piece in mesh:GetChildren() do
		if piece:IsA("BasePart") and piece ~= replaced and piece ~= face then
			local part = piece:Clone()
			if info.Plain and not (info.KeepTexture and info.KeepTexture[piece.Name]) then
				if part:IsA("MeshPart") then
					part.TextureID = ""
				end
				part.Color = info.Skin or part.Color
			end
			part.Size = piece.Size * info.Fit
			place(part, CFrame.new(piece.Position * info.Fit + Vector3.new(0, info.Lift, 0)))
		end
	end
	if replaced and info.Tail then
		local body = mesh:FindFirstChild("body")
		local width = if body and body:IsA("BasePart") then fitted(body).sx else fitted(replaced).sx
		DinoDress.tail(fitted(replaced), width, info.Tail, info.Skin or replaced.Color, place)
		if info.TailStripes and info.StripeColor then
			DinoDress.tailStripes(fitted(replaced), width, info.Tail, info.TailStripes, info.StripeColor, place)
		end
		if info.TailScales and info.ScaleColor then
			DinoDress.tailScales(fitted(replaced), width, info.Tail, info.TailScales, info.ScaleColor, place)
		end
	end
	if face and info.Face then
		local jawHinge = info.Face.jawHinge
		local hinge = if jawHinge then jawHinge(fitted(face)) else nil
		local at = if hinge then Vector3.new(hinge.x, hinge.y, hinge.z) else nil
		DinoDress.blocks(info.Face.blocks(fitted(face)), info.Face.Colors, place, at, "head")
	end
	if info.Marks then
		for name, blocks in info.Marks.On do
			local piece = mesh:FindFirstChild(name)
			if piece and piece:IsA("BasePart") then
				DinoDress.blocks(blocks(fitted(piece)), info.Marks.Colors, place, nil, name)
			end
		end
	end
	for _, talons in info.Talons or {} do
		for _, name in talons.Legs do
			local leg = mesh:FindFirstChild(name)
			if leg and leg:IsA("BasePart") then
				for _, x in talons.At do
					DinoDress.toeTalon(DinoStyle.talon(fitted(leg), talons.Shape, x), name, place)
				end
			end
		end
	end
	return parts
end

function DinoCars.build(look: string, mesh: Model, hullCFrame: CFrame, parent: Instance): { BasePart }
	local parts = buildLook(look, mesh, hullCFrame, parent)
	local function side(part: BasePart): number
		return math.sign(hullCFrame:PointToObjectSpace(part.Position).X)
	end
	for _, leg in parts do
		if DinoLegs.isLeg(leg.Name) then
			local at = hullCFrame:PointToObjectSpace(leg.Position)
			local hip = at + Vector3.new(0, leg.Size.Y / 2, 0)
			leg:SetAttribute("DinoLeg", leg.Name)
			leg:SetAttribute("LegHip", hip)
			for _, part in parts do
				local on = part:GetAttribute("ClawLeg")
				local claw = part.Name == "Claw" and (on == leg.Name or on == nil and side(part) == side(leg))
				-- Marks on a leg (DinoDress.blocks) are in its group.
				local mark = part ~= leg and part:GetAttribute("DinoPiece") == leg.Name
				if claw or mark then
					part:SetAttribute("DinoLeg", leg.Name)
					part:SetAttribute("LegHip", hip)
				end
			end
		end
	end
	return parts
end

return DinoCars
