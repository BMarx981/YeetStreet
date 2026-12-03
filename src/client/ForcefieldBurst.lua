--!strict
-- ForcefieldBurst (ModuleScript) -> StarterPlayerScripts.ForcefieldBurst
-- The red forcefield burst on the edge glass where a car hits it: a disc of
-- red energy that spreads from the point of impact and fades, bigger and
-- brighter for harder hits (ForcefieldHit). The local car's hits come from
-- CarController the step its CarSensor feels them; other cars' hits come
-- from the server on ReplicatedStorage.GlassHit (EdgeGlassLook). Only for
-- looks. Numbers are in Tuning.TestPark.Glass.Burst.

local CollectionService = game:GetService("CollectionService")
local Debris = game:GetService("Debris")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local ForcefieldHit = require(ReplicatedStorage.ForcefieldHit)
local Tuning = require(ReplicatedStorage.Tuning)

local B = Tuning.TestPark.Glass.Burst

local ForcefieldBurst = {}

-- The closest point on `pane` to `position`, in the pane's own frame, and
-- how far away it is.
function ForcefieldBurst.closest(pane: BasePart, position: Vector3): (Vector3, number)
	local half = pane.Size / 2
	local here = pane.CFrame:PointToObjectSpace(position)
	local point = Vector3.new(
		math.clamp(here.X, -half.X, half.X),
		math.clamp(here.Y, -half.Y, half.Y),
		math.clamp(here.Z, -half.Z, half.Z)
	)
	return point, (here - point).Magnitude
end

local function disc(cframe: CFrame, thickness: number, transparency: number): Part
	local part = Instance.new("Part")
	part.Name = "ForcefieldBurst"
	part.Shape = Enum.PartType.Cylinder
	part.Material = Enum.Material.Neon
	part.Color = B.Color
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.CastShadow = false
	part.Transparency = transparency
	part.Size = Vector3.new(thickness, 1, 1)
	part.CFrame = cframe
	part.Parent = workspace.CurrentCamera
	Debris:AddItem(part, B.Time + 0.1)
	return part
end

-- A burst on the glass nearest `position` (a car's middle), for a hit of
-- `strength`. Nothing if no glass is within Reach.
function ForcefieldBurst.at(position: Vector3, strength: number)
	local pane: BasePart?, point, best = nil, Vector3.zero, B.Reach
	for _, instance in CollectionService:GetTagged("Glass") do
		if instance:IsA("BasePart") then
			local here, distance = ForcefieldBurst.closest(instance, position)
			if distance < best then
				pane, point, best = instance, here, distance
			end
		end
	end
	if not pane then
		return
	end
	local burst = ForcefieldHit.burst(strength, B)
	-- A cylinder's round faces are along its X axis; turn them to face out of
	-- the pane, and make it a little thicker than the pane so it shows.
	local cframe = pane.CFrame * CFrame.new(point.X, point.Y, 0) * CFrame.Angles(0, math.rad(90), 0)
	local thickness = pane.Size.Z
	local info = TweenInfo.new(B.Time, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
	local size = burst.radius * 2

	-- The wave spreading out to the full radius.
	local wave = disc(cframe, thickness + 0.4, 1 - burst.opacity)
	TweenService:Create(wave, info, { Size = Vector3.new(thickness + 0.4, size, size), Transparency = 1 }):Play()

	-- A brighter core at the point of impact that fades faster.
	local core = disc(cframe, thickness + 0.6, 1 - burst.opacity)
	core.Color = B.Color:Lerp(Color3.new(1, 1, 1), 0.5)
	local fast = TweenInfo.new(B.Time / 2, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
	local small = size / 3
	TweenService:Create(core, fast, { Size = Vector3.new(thickness + 0.6, small, small), Transparency = 1 }):Play()

	local light = Instance.new("PointLight")
	light.Color = B.Color
	light.Range = burst.radius
	light.Brightness = 2 * burst.opacity
	light.Parent = core
	TweenService:Create(light, fast, { Brightness = 0 }):Play()
end

return ForcefieldBurst
