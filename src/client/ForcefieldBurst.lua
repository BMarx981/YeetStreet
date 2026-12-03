--!strict
-- ForcefieldBurst (ModuleScript) -> StarterPlayerScripts.ForcefieldBurst
-- The red forcefield burst on the edge glass where a car hits it: rings of
-- red energy that ripple out from the point of impact and fade, around a
-- quick bright flash, bigger and brighter for harder hits (ForcefieldHit).
-- The rings are drawn on a SurfaceGui laid on the glass. The local car's hits come from
-- CarController the step its CarSensor feels them; other cars' hits come
-- from the server on ReplicatedStorage.GlassHit (EdgeGlassLook). Only for
-- looks. Numbers are in Tuning.TestPark.Glass.Burst.

local CollectionService = game:GetService("CollectionService")
local Debris = game:GetService("Debris")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local ForcefieldHit = require(ReplicatedStorage.ForcefieldHit)
local Tuning = require(ReplicatedStorage.Tuning)

local B = Tuning.TestPark.Glass.Burst
-- How finely the rings are drawn on their SurfaceGui.
local PIXELS_PER_STUD = 20

local player = Players.LocalPlayer :: Player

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

-- A neon disc flat on the glass at `cframe`, gone after `life` seconds.
local function disc(cframe: CFrame, thickness: number, transparency: number, life: number): Part
	local part = Instance.new("Part")
	part.Name = "ForcefieldCore"
	part.Shape = Enum.PartType.Cylinder
	part.Material = Enum.Material.Neon
	part.Color = B.Color:Lerp(Color3.new(1, 1, 1), 0.5)
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.CastShadow = false
	part.Transparency = transparency
	part.Size = Vector3.new(thickness, 1, 1)
	part.CFrame = cframe
	part.Parent = workspace.CurrentCamera
	Debris:AddItem(part, life + 0.1)
	return part
end

-- An invisible square board `size` studs across at `cframe`, its front face
-- out, with a glowing SurfaceGui on it to draw the rings on.
local function board(cframe: CFrame, size: number): SurfaceGui
	local part = Instance.new("Part")
	part.Name = "ForcefieldRings"
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.CastShadow = false
	part.Transparency = 1
	part.Size = Vector3.new(size, size, 0.2)
	part.CFrame = cframe
	part.Parent = workspace.CurrentCamera
	local gui = Instance.new("SurfaceGui")
	gui.Name = "ForcefieldRings"
	gui.Face = Enum.NormalId.Front
	gui.Adornee = part
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = PIXELS_PER_STUD
	gui.LightInfluence = 0
	gui.Brightness = B.RingGlow
	gui.ResetOnSpawn = false
	gui.Parent = player:FindFirstChildOfClass("PlayerGui") or part
	Debris:AddItem(part, B.Time + 0.2)
	Debris:AddItem(gui, B.Time + 0.2)
	return gui
end

-- A ring on `gui` that starts after `delay` seconds as a dot at the middle,
-- then spreads to `scale` of the board across over `time` seconds, thinning
-- and fading from `transparency` as it goes.
local function ring(gui: SurfaceGui, delay: number, scale: number, transparency: number, time: number)
	local frame = Instance.new("Frame")
	frame.AnchorPoint = Vector2.new(0.5, 0.5)
	frame.Position = UDim2.fromScale(0.5, 0.5)
	frame.Size = UDim2.fromScale(0, 0)
	frame.BackgroundTransparency = 1
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0.5, 0)
	corner.Parent = frame
	local width = B.RingWidth * PIXELS_PER_STUD
	local stroke = Instance.new("UIStroke")
	stroke.Color = B.Color
	stroke.Thickness = width
	stroke.Transparency = 1
	stroke.Parent = frame
	frame.Parent = gui
	task.delay(delay, function()
		stroke.Transparency = transparency
		local spread = TweenInfo.new(time, Enum.EasingStyle.Sine, Enum.EasingDirection.Out)
		TweenService:Create(frame, spread, { Size = UDim2.fromScale(scale, scale) }):Play()
		local fade = TweenInfo.new(time, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
		TweenService:Create(stroke, fade, { Transparency = 1, Thickness = width / 4 }):Play()
	end)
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
	local thickness = pane.Size.Z

	-- Rings ripple out from the point of impact like a stone dropped in a
	-- still lake, each one after the last a little smaller and fainter, on
	-- the side of the glass the car hit. A board's front faces along its
	-- look vector, the pane's -Z, so it turns round for the +Z side.
	local side = if pane.CFrame:PointToObjectSpace(position).Z >= 0 then 1 else -1
	local turn = if side > 0 then CFrame.Angles(0, math.pi, 0) else CFrame.identity
	local size = 2 * (burst.radius + B.RingWidth)
	local gui = board(pane.CFrame * CFrame.new(point.X, point.Y, side * (thickness / 2 + 0.3)) * turn, size)
	for k = 0, B.Rings - 1 do
		local share = 1 - k / (B.Rings + 1)
		local delay = k * B.RingGap
		ring(gui, delay, share * 2 * burst.radius / size, 1 - burst.opacity * share, B.Time - delay)
	end

	-- A bright flash at the point of impact that fades fast. A cylinder's
	-- round faces are along its X axis; turn them to face out of the pane,
	-- and make it a little thicker than the pane so it shows.
	local cframe = pane.CFrame * CFrame.new(point.X, point.Y, 0) * CFrame.Angles(0, math.rad(90), 0)
	local core = disc(cframe, thickness + 0.6, 1 - burst.opacity, B.CoreTime)
	local fast = TweenInfo.new(B.CoreTime, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
	local small = burst.radius / 3
	TweenService:Create(core, fast, { Size = Vector3.new(thickness + 0.6, small, small), Transparency = 1 }):Play()

	local light = Instance.new("PointLight")
	light.Color = B.Color
	light.Range = burst.radius
	light.Brightness = 2 * burst.opacity
	light.Parent = core
	TweenService:Create(light, fast, { Brightness = 0 }):Play()
end

return ForcefieldBurst
