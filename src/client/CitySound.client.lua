--!strict
-- CitySound (LocalScript) -> StarterPlayerScripts.CitySound
-- Downtown's city sound on this client: traffic, horns, and sirens loop while
-- the camera is over the City area, quieter the higher it is above the
-- rooftops (Ambience), fading in and out at the park's edge
-- (Tuning.CitySounds). It follows the camera, so it plays in a replay too.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local SoundService = game:GetService("SoundService")

local Ambience = require(ReplicatedStorage.Ambience)
local MapLayout = require(ReplicatedStorage.MapLayout)
local Tuning = require(ReplicatedStorage.Tuning)

local CS = Tuning.CitySounds

local area = MapLayout.find(Tuning.Map.Areas :: any, "City")
if not area then
	warn("CitySound: no City area; Downtown is silent")
	return
end
local city = area :: MapLayout.Area

local sound = Instance.new("Sound")
sound.Name = "CityAmbience"
sound.SoundId = CS.City.Id
sound.Looped = true
sound.Volume = 0
sound.Parent = SoundService

RunService.RenderStepped:Connect(function(dt: number)
	local camera = workspace.CurrentCamera
	local target = 0
	if camera then
		local eye = camera.CFrame.Position
		if MapLayout.contains(city, eye.X, eye.Z) then
			local height = eye.Y - Tuning.Map.FloorTop
			target = CS.City.Volume * Ambience.heightShare(height, CS.Height)
		end
	end
	local step = CS.City.Volume * dt / CS.Fade
	if sound.Volume < target then
		sound.Volume = math.min(sound.Volume + step, target)
	else
		sound.Volume = math.max(sound.Volume - step, target)
	end
	local heard = sound.Volume > 0
	if heard ~= sound.Playing then
		sound.Playing = heard
	end
end)
