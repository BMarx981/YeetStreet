--!strict
-- TRexCar (ModuleScript) -> ReplicatedStorage.TRexCar
-- Dresses the T-Rex mesh like Dino Valley's T-Rex (TRexLook): the mesh's own
-- head, with its bumps, is left out for TRexStyle's blocky head with sharp
-- fangs, and the body, arms, and legs lose their bright texture for the
-- park's dark green, with its tan chest and dark stripes, and a curved talon
-- out of each toe and finger, whose claws the texture painted. Physics and the
-- pieces that fly off in a crash stay the mesh's. The tail and its stripes
-- are built by DinoDress. The lower jaw's parts carry a JawHinge attribute, the point in
-- hull space they swing about to chomp (DinoCars.jawTurn).

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Style = require(ReplicatedStorage.TRexStyle)
local DinoStyle = require(ReplicatedStorage.DinoStyle)
local DinoDress = require(ReplicatedStorage.DinoDress)

local TRexCar = {}

-- TRexLook's colors.
TRexCar.Skin = Color3.fromRGB(58, 92, 48)
local COLORS = {
	skin = TRexCar.Skin,
	stripe = Color3.fromRGB(34, 56, 30),
	belly = Color3.fromRGB(196, 172, 120),
	mouth = Color3.fromRGB(150, 58, 58),
	tooth = Color3.fromRGB(245, 240, 225),
	eye = Color3.fromRGB(250, 200, 40),
	dark = Color3.fromRGB(20, 20, 20),
}
local CLAW = Color3.fromRGB(130, 112, 92)

function TRexCar.build(
	mesh: Model,
	fit: Vector3,
	lift: number,
	tailShape: DinoStyle.Tail,
	hull: CFrame,
	parent: Instance
): { BasePart }
	local parts: { BasePart } = {}
	local function place(part: BasePart, at: CFrame, group: string?)
		part.CFrame = hull * at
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
	local function fitted(piece: BasePart): Style.Bounds
		local size = piece.Size * fit
		return {
			x = piece.Position.X * fit.X,
			y = piece.Position.Y * fit.Y + lift,
			z = piece.Position.Z * fit.Z,
			sx = size.X,
			sy = size.Y,
			sz = size.Z,
		}
	end
	local function block(piece: Style.Piece, class: string): BasePart
		local part = Instance.new(class) :: BasePart
		part.Color = COLORS[piece.color]
		part.Material = Enum.Material.SmoothPlastic
		part.TopSurface = Enum.SurfaceType.Smooth
		part.BottomSurface = Enum.SurfaceType.Smooth
		return part
	end
	local function dress(pieces: { Style.Piece }, hinge: Vector3?)
		for _, piece in pieces do
			local first = #parts + 1
			local at = CFrame.new(piece.x, piece.y, piece.z) * CFrame.Angles(math.rad(piece.pitch), 0, 0)
			if piece.fang then
				-- Two wedges back to back, their square sides meeting in the
				-- middle and their slopes running out to one point.
				local turn = if piece.fang < 0 then CFrame.Angles(math.pi, 0, 0) else CFrame.identity
				for _, half in { CFrame.identity, CFrame.Angles(0, math.pi, 0) } do
					local part = block(piece, "WedgePart")
					part.Name = piece.name
					part.Size = Vector3.new(piece.sx, piece.sy, piece.sz / 2)
					place(part, at * turn * half * CFrame.new(0, 0, -piece.sz / 4))
				end
			else
				local part = block(piece, "Part")
				part.Name = piece.name
				part.Size = Vector3.new(piece.sx, piece.sy, piece.sz)
				place(part, at)
			end
			if piece.jaw and hinge then
				for i = first, #parts do
					parts[i]:SetAttribute("JawHinge", hinge)
				end
			end
		end
	end
	local head = mesh:FindFirstChild("head")
	local tail = mesh:FindFirstChild("tail")
	local body = mesh:FindFirstChild("body")
	for _, piece in mesh:GetChildren() do
		if piece:IsA("BasePart") and piece ~= head and piece ~= tail then
			local part = piece:Clone()
			if part:IsA("MeshPart") then
				part.TextureID = ""
			end
			part.Color = TRexCar.Skin
			part.Size = piece.Size * fit
			place(part, CFrame.new(piece.Position * fit + Vector3.new(0, lift, 0)))
		end
	end
	if head and head:IsA("BasePart") then
		local hinge = Style.jawHinge(fitted(head))
		dress(Style.head(fitted(head)), Vector3.new(hinge.x, hinge.y, hinge.z))
	end
	if body and body:IsA("BasePart") then
		dress(Style.body(fitted(body)))
	end
	-- Toe talons are named Claw, so they swing with their leg (DinoCars.build);
	-- finger talons fly off with their arm.
	local function talons(list: { Style.Talon }, name: string, group: string)
		for _, talon in list do
			local spike = DinoStyle.spike(talon.root, talon.middle, talon.tip, talon.width, talon.depth)
			DinoDress.surface(spike, name, group, CLAW, place)
		end
	end
	for _, name in { "leftleg", "rightleg" } do
		local leg = mesh:FindFirstChild(name)
		if leg and leg:IsA("BasePart") then
			talons(Style.footClaws(fitted(leg)), "Claw", name)
		end
	end
	for _, name in { "leftarm", "rightarm" } do
		local arm = mesh:FindFirstChild(name)
		if arm and arm:IsA("BasePart") then
			talons(Style.armClaws(fitted(arm)), "ArmClaw", name)
		end
	end
	if tail and tail:IsA("BasePart") then
		local width = if body and body:IsA("BasePart") then fitted(body).sx else fitted(tail).sx
		DinoDress.tail(fitted(tail), width, tailShape, TRexCar.Skin, place)
		DinoDress.tailStripes(fitted(tail), width, tailShape, Style.TailStripes, COLORS.stripe, place)
	end
	return parts
end

return TRexCar
