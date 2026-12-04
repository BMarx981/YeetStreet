--!strict
-- LagoonWater (LocalScript) -> StarterPlayerScripts.LagoonWater
-- The lagoon's water on this client, behind Dino Valley's volcano (Lagoon).
-- Every car in workspace.Cars is checked each frame for how far it is in
-- the water (Wading): going in fast splashes, running along partly in
-- throws spray, and all the way under it trails bubbles (LagoonFx). The
-- local player's car is left out while a replay hides it; the ghost has its
-- own (ReplayPlayer). How the car moves in the water is CarController's.
--
-- With the camera under the water, the screen turns murky green and
-- blurred (Tuning.Wading.Under) and car sounds are muffled
-- (CarSounds.muffle), in a replay too.

local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Lagoon = require(ReplicatedStorage.Lagoon)
local MapLayout = require(ReplicatedStorage.MapLayout)
local Tuning = require(ReplicatedStorage.Tuning)
local Wading = require(ReplicatedStorage.Wading)
local CarSounds = require(script.Parent.CarSounds)
local LagoonFx = require(script.Parent.LagoonFx)
local ReplayPlayer = require(script.Parent.ReplayPlayer)

local W = Tuning.Wading
local player = Players.LocalPlayer

local area = MapLayout.find(Tuning.Map.Areas :: any, "Dino")
if not area then
	warn("LagoonWater: no Dino area; no lagoon water")
	return
end
local lagoon = Lagoon.world(Tuning.Dino.Lagoon :: any, area :: any, Tuning.Map.FloorTop)

local tint = Instance.new("ColorCorrectionEffect")
tint.Name = "LagoonUnder"
tint.TintColor = W.Under.Tint
tint.Saturation = W.Under.Saturation
tint.Brightness = W.Under.Brightness
tint.Enabled = false
tint.Parent = Lighting
local blur = Instance.new("BlurEffect")
blur.Name = "LagoonUnder"
blur.Size = W.Under.Blur
blur.Enabled = false
blur.Parent = Lighting

type Soak = { share: number, trail: LagoonFx.Trail? }
local soaks: { [Model]: Soak } = {}

local function depthAt(position: Vector3): number?
	return Lagoon.depthAt(lagoon, position.X, position.Y, position.Z)
end

local function update()
	local cars = workspace:FindFirstChild("Cars")
	local seen: { [Model]: boolean } = {}
	if cars then
		local replaying = ReplayPlayer.isPlaying()
		for _, car in cars:GetChildren() do
			local hull = car:FindFirstChild("Hull")
			if not (car:IsA("Model") and hull and hull:IsA("BasePart")) then
				continue
			end
			seen[car] = true
			local soak = soaks[car]
			if not soak then
				soak = { share = 0 }
				soaks[car] = soak
			end
			local position = hull.Position
			local depth = depthAt(position)
			local share = Wading.share(depth, W)
			local hidden = replaying and car:GetAttribute("OwnerUserId") == player.UserId
			local trail = soak.trail
			if depth and share > 0 and not hidden then
				local speed = hull.AssemblyLinearVelocity.Magnitude
				local top = position.Y + depth
				local strength = Wading.splash(soak.share, share, speed, W)
				if strength > 0 then
					LagoonFx.splash(Vector3.new(position.X, top, position.Z), strength)
				end
				if not trail then
					trail = LagoonFx.trail()
					soak.trail = trail
				end
				LagoonFx.show(trail :: LagoonFx.Trail, position, top, Wading.spray(share, speed, W), share >= 1)
			elseif trail then
				LagoonFx.hide(trail)
			end
			soak.share = share
		end
	end
	for car, soak in soaks do
		if not seen[car] then
			if soak.trail then
				LagoonFx.remove(soak.trail)
			end
			soaks[car] = nil
		end
	end

	local camera = workspace.CurrentCamera
	local cameraDepth = if camera then depthAt(camera.CFrame.Position) else nil
	local under = cameraDepth ~= nil and cameraDepth > 0
	if tint.Enabled ~= under then
		tint.Enabled = under
		blur.Enabled = under
	end
	CarSounds.muffle(under)
end

RunService.RenderStepped:Connect(update)
