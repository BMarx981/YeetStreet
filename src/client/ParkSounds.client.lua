--!strict
-- ParkSounds (LocalScript) -> StarterPlayerScripts.ParkSounds
-- Each park's background loop on this client, like Downtown's traffic and
-- the Scrapyard's machines (Tuning.ParkSounds.Loops). A park's loop plays
-- while the camera is over its area, quieter the higher it is above the
-- park (Ambience), fading in and out at the park's edge. It follows the
-- camera, so it plays in a replay too.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local SoundService = game:GetService("SoundService")

local Ambience = require(ReplicatedStorage.Ambience)
local MapLayout = require(ReplicatedStorage.MapLayout)
local Tuning = require(ReplicatedStorage.Tuning)

local PS = Tuning.ParkSounds

type Loop = { area: MapLayout.Area, volume: number, sound: Sound }
local loops: { Loop } = {}

for id, settings in PS.Loops do
	local area = MapLayout.find(Tuning.Map.Areas :: any, id)
	if not area then
		warn(`ParkSounds: no {id} area; its loop is silent`)
		continue
	end
	local sound = Instance.new("Sound")
	sound.Name = `{id}Ambience`
	sound.SoundId = settings.Id
	sound.Looped = true
	sound.Volume = 0
	sound.Parent = SoundService
	table.insert(loops, { area = area :: MapLayout.Area, volume = settings.Volume, sound = sound })
end

RunService.RenderStepped:Connect(function(dt: number)
	local camera = workspace.CurrentCamera
	local eye = if camera then camera.CFrame.Position else nil
	for _, loop in loops do
		local target = 0
		if eye and MapLayout.contains(loop.area, eye.X, eye.Z) then
			local height = eye.Y - Tuning.Map.FloorTop
			target = loop.volume * Ambience.heightShare(height, PS.Height)
		end
		local sound = loop.sound
		local step = loop.volume * dt / PS.Fade
		if sound.Volume < target then
			sound.Volume = math.min(sound.Volume + step, target)
		else
			sound.Volume = math.max(sound.Volume - step, target)
		end
		local heard = sound.Volume > 0
		if heard ~= sound.Playing then
			sound.Playing = heard
		end
	end
end)
