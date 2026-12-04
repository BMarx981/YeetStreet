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
-- (CarSounds.muffle), in a replay too. The jungle's sound loops while the
-- camera is in the lagoon, quieter under the water, where the underwater
-- loop plays (Tuning.LagoonSounds).

local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local SoundService = game:GetService("SoundService")

local Lagoon = require(ReplicatedStorage.Lagoon)
local MapLayout = require(ReplicatedStorage.MapLayout)
local Tuning = require(ReplicatedStorage.Tuning)
local Wading = require(ReplicatedStorage.Wading)
local CarSounds = require(script.Parent.CarSounds)
local LagoonFx = require(script.Parent.LagoonFx)
local ReplayPlayer = require(script.Parent.ReplayPlayer)

local W = Tuning.Wading
local LS = Tuning.LagoonSounds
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

local function loop(name: string, id: string): Sound
	local sound = Instance.new("Sound")
	sound.Name = name
	sound.SoundId = id
	sound.Looped = true
	sound.Volume = 0
	sound.Parent = SoundService
	return sound
end
local jungle = loop("LagoonJungle", LS.Jungle.Id)
local underwater = loop("LagoonUnderwater", LS.Underwater.Id)

-- Fades a loop toward `volume`, playing it only while it can be heard.
local function fade(sound: Sound, volume: number, dt: number)
	local step = math.max(LS.Jungle.Volume, LS.Underwater.Volume) * dt / LS.Fade
	if sound.Volume < volume then
		sound.Volume = math.min(sound.Volume + step, volume)
	else
		sound.Volume = math.max(sound.Volume - step, volume)
	end
	local heard = sound.Volume > 0
	if heard ~= sound.Playing then
		sound.Playing = heard
	end
end

type Soak = { share: number, trail: LagoonFx.Trail? }
local soaks: { [Model]: Soak } = {}

local function depthAt(position: Vector3): number?
	return Lagoon.depthAt(lagoon, position.X, position.Y, position.Z)
end

local function update(dt: number)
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
	local eye = if camera then camera.CFrame.Position else Vector3.zero
	local cameraDepth = if camera then depthAt(eye) else nil
	local under = cameraDepth ~= nil and cameraDepth > 0
	if tint.Enabled ~= under then
		tint.Enabled = under
		blur.Enabled = under
	end
	CarSounds.muffle(under)
	local rect = lagoon.shape.rect
	local x, z = eye.X - lagoon.x, eye.Z - lagoon.z
	local inside = x >= rect.MinX and x <= rect.MaxX and z >= rect.MinZ and z <= rect.MaxZ
	fade(jungle, if inside then LS.Jungle.Volume * (if under then LS.UnderJungle else 1) else 0, dt)
	fade(underwater, if under then LS.Underwater.Volume else 0, dt)
end

RunService.RenderStepped:Connect(update)
