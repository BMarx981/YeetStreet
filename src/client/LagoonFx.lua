--!strict
-- LagoonFx (ModuleScript) -> StarterPlayerScripts.LagoonFx
-- The lagoon's water around a car, drawn on this client: a splash where a
-- car goes in fast, spray off one running along partly in, and bubbles
-- trailing off one all the way under. LagoonWater draws them for every real
-- car, and ReplayPlayer for a replay's ghost. Particles are drawn on each
-- client, so they are made here. How big and how many come from Wading and
-- Tuning.Wading. A splash also plays its sound there (Tuning.LagoonSounds).

local Debris = game:GetService("Debris")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Tuning = require(ReplicatedStorage.Tuning)

local LagoonFx = {}

local W = Tuning.Wading
local SPLASH_SOUND = Tuning.LagoonSounds.Splash

local DROP_COLOR = ColorSequence.new(Color3.fromRGB(175, 205, 185), Color3.fromRGB(95, 135, 110))
local MIST_COLOR = ColorSequence.new(Color3.fromRGB(215, 230, 220))
local BUBBLE_COLOR = ColorSequence.new(Color3.fromRGB(220, 240, 235))
local SMOKE = "rbxasset://textures/particles/smoke_main.dds"
local SPLASH_LIFE = 4 -- seconds before a splash's emitters and sound go, past the last drop

-- Where a car's spray and bubbles come from, which follows it.
export type Trail = {
	part: BasePart,
	surface: Attachment, -- on the water's top, over the car
	spray: ParticleEmitter,
	bubbles: ParticleEmitter,
}

local folder: Folder? = nil
local function holder(name: string, position: Vector3): Part
	if not (folder and folder.Parent) then
		local made = Instance.new("Folder")
		made.Name = "LagoonFx"
		made.Parent = workspace
		folder = made
	end
	local part = Instance.new("Part")
	part.Name = name
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.Transparency = 1
	part.Size = Vector3.one
	part.CFrame = CFrame.new(position)
	part.Parent = folder
	return part
end

local function drops(parent: Instance): ParticleEmitter
	local emitter = Instance.new("ParticleEmitter")
	emitter.Enabled = false
	emitter.Color = DROP_COLOR
	emitter.Transparency = NumberSequence.new(0.15, 0.7)
	emitter.Size = NumberSequence.new(1.4, 0.5)
	emitter.Lifetime = NumberRange.new(0.8, 1.6)
	emitter.Speed = NumberRange.new(20, 55)
	emitter.SpreadAngle = Vector2.new(40, 40)
	emitter.EmissionDirection = Enum.NormalId.Top
	emitter.Acceleration = Vector3.new(0, -workspace.Gravity * 0.5, 0)
	emitter.Parent = parent
	return emitter
end

-- Throws water up and out at `position` on the water's top, `strength` 0
-- to 1 being how fast the car went in.
function LagoonFx.splash(position: Vector3, strength: number)
	local anchor = holder("Splash", position)
	local burst = drops(anchor)
	local mist = Instance.new("ParticleEmitter")
	mist.Enabled = false
	mist.Texture = SMOKE
	mist.Color = MIST_COLOR
	mist.Size = NumberSequence.new(5, 16)
	mist.Transparency = NumberSequence.new(0.55, 1)
	mist.Lifetime = NumberRange.new(1, 2)
	mist.Speed = NumberRange.new(8, 20)
	mist.SpreadAngle = Vector2.new(70, 70)
	mist.EmissionDirection = Enum.NormalId.Top
	mist.Acceleration = Vector3.new(0, -6, 0)
	mist.Parent = anchor
	burst:Emit(math.max(1, math.round(W.Splash.Drops * strength)))
	mist:Emit(math.max(1, math.round(W.Splash.Mist * strength)))
	local sound = Instance.new("Sound")
	sound.SoundId = SPLASH_SOUND.Id
	sound.Volume = SPLASH_SOUND.Volume * (0.4 + 0.6 * strength)
	sound.PlaybackSpeed = SPLASH_SOUND.Pitch * (1.15 - 0.3 * strength)
	sound.RollOffMode = Enum.RollOffMode.Linear
	sound.RollOffMaxDistance = SPLASH_SOUND.Hearing
	sound.Parent = anchor
	sound:Play()
	Debris:AddItem(anchor, SPLASH_LIFE)
end

-- A car's spray and bubbles, off until shown.
function LagoonFx.trail(): Trail
	local part = holder("Trail", Vector3.zero)
	local surface = Instance.new("Attachment")
	surface.Name = "Surface"
	surface.Parent = part
	local spray = drops(surface)
	spray.Speed = NumberRange.new(8, 22)
	spray.SpreadAngle = Vector2.new(60, 60)
	spray.Enabled = true
	spray.Rate = 0

	local bubbles = Instance.new("ParticleEmitter")
	bubbles.Texture = SMOKE
	bubbles.Color = BUBBLE_COLOR
	bubbles.LightEmission = 0.3
	bubbles.Size = NumberSequence.new(0.5, 0.9)
	bubbles.Transparency = NumberSequence.new(0.2, 0.8)
	bubbles.Lifetime = NumberRange.new(1.5, 3)
	bubbles.Speed = NumberRange.new(2, 5)
	bubbles.SpreadAngle = Vector2.new(30, 30)
	bubbles.EmissionDirection = Enum.NormalId.Top
	bubbles.Acceleration = Vector3.new(0, 6, 0)
	bubbles.Rate = W.Bubbles
	bubbles.Enabled = false
	bubbles.Parent = part
	return { part = part, surface = surface, spray = spray, bubbles = bubbles }
end

-- Puts a car's trail on it at `position`, the water's top `top` high:
-- `spray` drops a second off it (Wading.spray), bubbles while `under`.
-- `timeScale` runs the particles slower, or stops them at 0, for a replay.
function LagoonFx.show(trail: Trail, position: Vector3, top: number, spray: number, under: boolean, timeScale: number?)
	trail.part.CFrame = CFrame.new(position)
	trail.surface.WorldPosition = Vector3.new(position.X, top, position.Z)
	trail.spray.Rate = spray
	if trail.bubbles.Enabled ~= under then
		trail.bubbles.Enabled = under
	end
	local scale = timeScale or 1
	trail.spray.TimeScale = scale
	trail.bubbles.TimeScale = scale
end

-- Stops a car's spray and bubbles, leaving what is already out there.
function LagoonFx.hide(trail: Trail)
	trail.spray.Rate = 0
	trail.bubbles.Enabled = false
end

-- Takes a car's trail away.
function LagoonFx.remove(trail: Trail)
	trail.part:Destroy()
end

return LagoonFx
