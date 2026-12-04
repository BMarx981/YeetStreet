--!strict
-- CarSounds (ModuleScript) -> StarterPlayerScripts.CarSounds
-- The engine loop on every car in workspace.Cars that has a driver, made on
-- this client from Tuning.CarSounds.Engine. Its pitch and volume follow the
-- car's speed (EngineSound), and the local player's car also revs with the
-- gas CarController passes to CarSounds.drive. Other players' cars play
-- lower and quieter, fade in from Tuning.EngineSound.Reach, and only the
-- closest few play. Their gas isn't known here, and a short ray along each
-- one's down says whether it is in the air.
-- Each of those cars also plays the jet loop (Tuning.CarSounds.Jet) while
-- its JetsBurning attribute is true, the same way lower and quieter on
-- other players' cars.
-- A wreck anywhere plays one of the Wreck crunches at random where it
-- happened (ReplicatedStorage.CarWrecked), and the local player's hard hits
-- thud, louder the harder they are (CrashSound). CarController passes each
-- hit to CarSounds.hit the step its own CarSensor feels it, rather than
-- waiting for the server's CarImpact, which comes a network round trip late.
-- During a replay the local player's car goes quiet (hideOwn), and the
-- ghost's sounds (ReplaySounds) use loop, play, and crunch from here.
-- The player's engine sound setting (the EngineSound attribute the server
-- puts on them) turns every engine and jet loop down or off, the ghost's too.
-- With the camera under the lagoon's water, every loop sounds muffled
-- (muffle, from LagoonWater).

local Debris = game:GetService("Debris")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local SoundService = game:GetService("SoundService")

local CrashSound = require(ReplicatedStorage.CrashSound)
local EngineSound = require(ReplicatedStorage.EngineSound)
local Impact = require(ReplicatedStorage.Impact)
local Tuning = require(ReplicatedStorage.Tuning)

local CarSounds = {}

local E = Tuning.EngineSound
local C = Tuning.CrashSound
local SPEC = Tuning.CarSounds.Engine
local JET = Tuning.CarSounds.Jet
local WRECKS = Tuning.CarSounds.Wreck
local HIT = Tuning.CarSounds.Hit

local HULL_WAIT = 30 -- seconds to wait for a new car's hull to replicate
-- How a loop sounds under water: the highs cut, the middle down a little.
local MUFFLE_HIGH = -30
local MUFFLE_MID = -12
local WRECK_LIFE = 6 -- seconds before a wreck's sound is removed, past the longest crunch

export type Spec = { Id: string, Pitch: number, Volume: number }

type Engine = {
	car: Model,
	hull: BasePart,
	own: boolean,
	sound: Sound,
	pitch: number, -- where the engine has glided to, before SPEC.Pitch
	volume: number, -- before SPEC.Volume
	jet: Sound,
	jetVolume: number, -- before JET.Volume
}

local player = Players.LocalPlayer
local engines: { Engine } = {}
local rayParams = RaycastParams.new()
rayParams.FilterType = Enum.RaycastFilterType.Exclude

-- The local player's gas and whether their car is in the air, from CarController.
local gas = 0
local airborne = false

-- Whether the local player's car is hidden for a replay, which has its own sounds.
local ownHidden = false

-- Every loop's muffle, on while the camera is under water.
local muffled = false
local muffles: { [EqualizerSoundEffect]: boolean } = setmetatable({}, { __mode = "k" }) :: any

-- How much the engine sound setting scales every loop.
local setting = 1
local function readSetting()
	setting = EngineSound.settingVolume(player:GetAttribute("EngineSound"), E.Settings)
end
readSetting()
player:GetAttributeChangedSignal("EngineSound"):Connect(readSetting)

-- Called by CarController every step while the local player drives.
function CarSounds.drive(throttle: number, inAir: boolean)
	gas = throttle
	airborne = inAir
end

-- Fades the local player's car out while a replay hides it (ReplayPlayer),
-- and back in after.
function CarSounds.hideOwn(hidden: boolean)
	ownHidden = hidden
end

-- Muffles every loop, or stops muffling them.
function CarSounds.muffle(on: boolean)
	if on == muffled then
		return
	end
	muffled = on
	for effect in muffles do
		effect.Enabled = on
	end
end

local function driven(e: Engine): boolean
	local seat = e.car:FindFirstChild("DriverSeat")
	return seat ~= nil and seat:IsA("Seat") and seat.Occupant ~= nil
end

local function flying(e: Engine): boolean
	return workspace:Raycast(e.hull.Position, -e.hull.CFrame.UpVector * E.GroundProbe, rayParams) == nil
end

-- Loops that skip silence at the ends of their file, by sound id. Their seam
-- still clicks, so each plays with a twin half a loop apart, the two
-- crossfading (EngineSound.seamGain), each silent `quiet` seconds of the
-- file either side of its seam.
type LoopRegion = { range: NumberRange, quiet: number }
local LOOP_REGIONS: { [string]: LoopRegion } = {
	[JET.Id] = { range = NumberRange.new(JET.LoopStart, JET.LoopEnd), quiet = JET.SeamQuiet },
}

-- Each crossfaded loop's twin and quiet time, by the loop CarSounds.loop returned.
type Twin = { sound: Sound, quiet: number }
local twins: { [Sound]: Twin } = {}

-- A silent looped sound on the hull that fades out by Reach (OwnReach for
-- the local player's car).
function CarSounds.loop(name: string, spec: Spec, own: boolean, hull: BasePart): Sound
	local sound = Instance.new("Sound")
	sound.Name = name
	sound.SoundId = spec.Id
	sound.Looped = true
	local region = LOOP_REGIONS[spec.Id]
	if region then
		sound.PlaybackRegionsEnabled = true
		sound.LoopRegion = region.range
	end
	sound.Volume = 0
	sound.RollOffMode = Enum.RollOffMode.Linear
	sound.RollOffMinDistance = if own then E.OwnFullDistance else E.OthersFullDistance
	sound.RollOffMaxDistance = if own then E.OwnReach else E.Reach
	local muffle = Instance.new("EqualizerSoundEffect")
	muffle.Name = "Muffle"
	muffle.HighGain = MUFFLE_HIGH
	muffle.MidGain = MUFFLE_MID
	muffle.LowGain = 0
	muffle.Enabled = muffled
	muffle.Parent = sound
	muffles[muffle] = true
	sound.Parent = hull
	if region then
		local twin = sound:Clone()
		twin.Name = name .. "Twin"
		twin.Parent = hull
		local twinMuffle = twin:FindFirstChild("Muffle")
		if twinMuffle and twinMuffle:IsA("EqualizerSoundEffect") then
			muffles[twinMuffle] = true
		end
		twins[sound] = { sound = twin, quiet = region.quiet }
		sound.Destroying:Connect(function()
			twins[sound] = nil
		end)
	end
	return sound
end

-- Sets a loop's pitch and volume, playing it only while it can be heard.
-- The engine sound setting scales the volume.
function CarSounds.play(sound: Sound, spec: Spec, pitch: number, volume: number)
	local heard = volume * setting
	local pair = twins[sound]
	local twin = if pair then pair.sound else nil
	if heard > 0 then
		sound.PlaybackSpeed = spec.Pitch * pitch
		if pair and twin then
			local region, quiet = sound.LoopRegion, pair.quiet
			if not sound.Playing then
				twin.TimePosition = EngineSound.twinStart(sound.TimePosition, region.Min, region.Max)
			end
			twin.PlaybackSpeed = sound.PlaybackSpeed
			sound.Volume = spec.Volume * heard * EngineSound.seamGain(sound.TimePosition, region.Min, region.Max, quiet)
			twin.Volume = spec.Volume * heard * EngineSound.seamGain(twin.TimePosition, region.Min, region.Max, quiet)
			if not twin.Playing then
				twin.Playing = true
			end
		else
			sound.Volume = spec.Volume * heard
		end
		if not sound.Playing then
			sound.Playing = true
		end
	elseif sound.Playing then
		sound.Playing = false
		if twin then
			twin.Playing = false
		end
	end
end

local random = Random.new()

-- One of the Wreck crunches, heard by everyone near where the car wrecked.
-- `pitch` multiplies the crunch's own, 1 if not given.
function CarSounds.crunch(position: Vector3, pitch: number?)
	local spec = WRECKS[CrashSound.pick(#WRECKS, random:NextNumber())]
	local part = Instance.new("Part")
	part.Name = "WreckSound"
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.Transparency = 1
	part.Size = Vector3.one
	part.CFrame = CFrame.new(position)
	local sound = Instance.new("Sound")
	sound.SoundId = spec.Id
	sound.PlaybackSpeed = spec.Pitch * (pitch or 1)
	sound.Volume = spec.Volume
	sound.RollOffMode = Enum.RollOffMode.Linear
	sound.RollOffMinDistance = C.WreckFullDistance
	sound.RollOffMaxDistance = C.WreckReach
	sound.Parent = part
	part.Parent = workspace
	sound:Play()
	Debris:AddItem(part, WRECK_LIFE)
end

-- The local player's thud, made up front so it has loaded by the first hit,
-- and played again for each hard hit.
local thud = Instance.new("Sound")
thud.Name = "CarHit"
thud.SoundId = HIT.Id
thud.PlaybackSpeed = HIT.Pitch
thud.Parent = SoundService
local thudAt = -math.huge

-- Thuds for a hit on the local player's car, `hit` being CarSensor's
-- impact in the car's own space, `sincePush` seconds after CarController
-- last set its speed itself.
function CarSounds.hit(hit: Vector3, sincePush: number)
	local now = os.clock()
	local slot = Impact.slot(hit.X, hit.Y, hit.Z)
	local volume = CrashSound.hitVolume(hit.Magnitude, slot, now - thudAt, sincePush, C)
	if volume <= 0 then
		return
	end
	thudAt = now
	thud.Volume = HIT.Volume * volume
	thud.TimePosition = HIT.Start
	thud:Play()
end

local function add(car: Model)
	local hull = car:WaitForChild("Hull", HULL_WAIT)
	if not (hull and hull:IsA("BasePart")) or car.Parent == nil then
		return
	end
	local own = car:GetAttribute("OwnerUserId") == player.UserId
	-- Named apart from the hull's Jet force, which CarController finds by name.
	table.insert(engines, {
		car = car,
		hull = hull,
		own = own,
		sound = CarSounds.loop("EngineLoop", SPEC, own, hull),
		pitch = E.IdlePitch,
		volume = 0,
		jet = CarSounds.loop("JetLoop", JET, own, hull),
		jetVolume = 0,
	})
end

local function update(dt: number)
	for i = #engines, 1, -1 do
		if engines[i].car.Parent == nil then
			table.remove(engines, i)
		end
	end

	-- Only the closest few other cars with a driver play.
	local camera = workspace.CurrentCamera
	local listener = if camera then camera.CFrame.Position else Vector3.zero
	local others: { Engine } = {}
	local distances: { number } = {}
	for _, e in engines do
		if not e.own and driven(e) then
			table.insert(others, e)
			table.insert(distances, (e.hull.Position - listener).Magnitude)
		end
	end
	local picked = EngineSound.nearest(distances, E.MaxOthers, E.Reach)
	local playing: { [Engine]: boolean } = {}
	for i, e in others do
		if picked[i] then
			playing[e] = true
		end
	end

	for _, e in engines do
		local on = if e.own then driven(e) and not ownHidden else playing[e] == true
		local pitch, volume = e.pitch, 0
		if on then
			local topSpeed = e.car:GetAttribute("TopSpeed")
			local speed = e.hull.AssemblyLinearVelocity:Dot(e.hull.CFrame.LookVector)
			pitch, volume = EngineSound.target(
				speed,
				if typeof(topSpeed) == "number" then topSpeed else 0,
				if e.own then gas else 0,
				if e.own then airborne else flying(e),
				e.own,
				E
			)
		end
		e.pitch = EngineSound.approach(e.pitch, pitch, E.PitchRate, dt)
		e.volume = EngineSound.approach(e.volume, volume, E.VolumeRate, dt)
		CarSounds.play(e.sound, SPEC, e.pitch, e.volume)

		local jetPitch, jetVolume = EngineSound.jet(on and e.car:GetAttribute("JetsBurning") == true, e.own, E)
		e.jetVolume = EngineSound.approach(e.jetVolume, jetVolume, E.JetFadeRate, dt)
		CarSounds.play(e.jet, JET, jetPitch, e.jetVolume)
	end
end

function CarSounds.start()
	task.spawn(function()
		local folder = workspace:WaitForChild("Cars")
		rayParams.FilterDescendantsInstances = { folder }
		folder.ChildAdded:Connect(function(child)
			if child:IsA("Model") then
				add(child)
			end
		end)
		for _, child in folder:GetChildren() do
			if child:IsA("Model") then
				task.spawn(add, child)
			end
		end
		RunService.RenderStepped:Connect(update)
	end)
	task.spawn(function()
		local wrecked = ReplicatedStorage:WaitForChild("CarWrecked")
		if not wrecked:IsA("RemoteEvent") then
			warn("CarSounds: ReplicatedStorage.CarWrecked is not a RemoteEvent; wrecks stay silent")
			return
		end
		wrecked.OnClientEvent:Connect(function(position: any)
			if typeof(position) == "Vector3" then
				CarSounds.crunch(position)
			end
		end)
	end)
end

return CarSounds
