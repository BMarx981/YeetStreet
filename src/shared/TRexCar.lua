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
		DinoDress.blocks(Style.head(fitted(head)), COLORS, place, Vector3.new(hinge.x, hinge.y, hinge.z))
	end
	if body and body:IsA("BasePart") then
		DinoDress.blocks(Style.body(fitted(body)), COLORS, place)
	end
	-- Toe talons swing with their leg; finger talons fly off with their arm.
	for _, name in { "leftleg", "rightleg" } do
		local leg = mesh:FindFirstChild(name)
		if leg and leg:IsA("BasePart") then
			for _, x in Style.Toes do
				DinoDress.toeTalon(DinoStyle.talon(fitted(leg), Style.Toe, x), name, place)
			end
		end
	end
	for _, name in { "leftarm", "rightarm" } do
		local arm = mesh:FindFirstChild(name)
		if arm and arm:IsA("BasePart") then
			for _, finger in Style.Fingers do
				DinoDress.fingerTalon(DinoStyle.talon(fitted(arm), finger, 0), name, place)
			end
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
