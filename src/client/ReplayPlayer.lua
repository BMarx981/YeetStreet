--!strict
-- ReplayPlayer (ModuleScript) -> StarterPlayerScripts.ReplayPlayer
-- Plays a replay from ReplayRecorder: a ghost of the car moves along the
-- clip. The ghost is built from the replay's look attributes the way
-- CarPreview builds a car, with stand-in wheels, and leaves off the parts
-- broken before the clip. It is only on this client and out of physics: its
-- parts are anchored, with no collisions, touches, or queries, and each frame
-- puts every part where the clip says.
--
-- Parts that broke off during the clip (its marks) come off the ghost at the
-- same time, in CarDesign.breakable order, and fly off along a path
-- (ReplayDebris) that follows the replay's clock, so they pause, slow down,
-- and scrub with the car. Scrubbing back to before a break puts the part
-- back on. Like real broken parts, they are gone after PartLifetime.
--
-- Real cars keep their wheels, but a ghost with no parts left would be four
-- wheels flying in formation, so its wheels come off with its last part, as
-- in a wreck, and roll away. Brake discs and calipers go with their wheel.
--
-- The ghost lights up as the car did, from the clip's flips: jet flames
-- (JetFlames), brake lights (BrakeLights), and lava fire. Flames, smoke, and
-- fire run on the replay's clock, so they freeze on pause and slow down with
-- it. It also flies the car's trail (CarTrail.ghost), lit in the air as on
-- a real car, checked on the replay's clock.
--
-- It wears the limited looks the car wore (LimitedLooks.ghost), held on as
-- pieces: Gold Rims ride their wheel, and the underglow's color and the
-- crown's float follow the server time of the moment shown, so they look
-- as they did in the run and freeze on pause. The hidden real car's lights,
-- like its underglow, are off until the replay ends.
--
-- The driver rides in the ghost: a look-only copy of the player's character,
-- sitting in it the way they sit in the real car as the replay starts, since
-- nobody leaves their seat in a flight. When the car is wrecked (its wheels
-- come off), the driver goes, as the real one goes to the new car. While the
-- replay shows the car riding a tornado (the clip's Riding flips), the
-- driver's arms flail over their head as they did (Flail), on the replay's
-- clock.
--
-- While it plays, the real car and its driver are hidden on this screen,
-- Controls gives the car no input, and CarController leaves the camera and
-- HUD alone. The camera starts on the ghost from the side, a little behind
-- the way the run went (Tuning.Replay), and the player can circle it from
-- there (ReplayCamera). The last frame holds for EndHold, then the replay
-- closes, unless it is paused. ReplayControls pauses, seeks, and changes the
-- speed on its clock (ReplayClock).
--
-- While it plays, the world is drawn at the replay's moment (ReplayWorld):
-- things on the server's clock, like the trains, and recorded creatures.
-- The ghost has its engine, jets, and wreck crunch (ReplaySounds), and the
-- real car's sounds fade out with it hidden (CarSounds.hideOwn). Where the
-- car hit the edge glass (the clip's bursts), the red forcefield bursts
-- again as the replay plays over the hit (ForcefieldBurst). In the lagoon's
-- water (Lagoon, Wading) the ghost splashes going in, throws spray, and
-- trails bubbles under, as real cars do (LagoonFx), on the replay's clock.
--
-- With streaming on, this client only has the map near the real car, so as
-- a replay starts it asks for the map along the ghost's path, every
-- StreamSpacing studs. That map streams out again while the real car is far
-- away, so every StreamRefresh seconds it asks again round the ghost and
-- where it will be StreamAhead seconds on.
--
-- HeliCar and PlaneCar replay with their generated look, so their ghosts
-- break apart though the real ones don't yet.
--
-- The Axolotl Throttle replays as itself, with its tail, gills, and laugh moved
-- on the replay's clock. A replay has no wheels to read, so its steering comes
-- from how the car turned, and its laugh from when parts broke. Its gills and
-- tail fly off like a ghost's parts, but its body stays on through a wreck, so
-- it keeps its wheels too.
--
-- The mesh Velociraptor replays as itself the same way: its arms and tail fly
-- off, and the rest stays on through a wreck. It has no wheels to show.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local AxolotlMoves = require(ReplicatedStorage.AxolotlMoves)
local AxolotlThrottle = require(ReplicatedStorage.AxolotlThrottle)
local CarDesign = require(ReplicatedStorage.CarDesign)
local DinoCars = require(ReplicatedStorage.DinoCars)
local DinoLegs = require(ReplicatedStorage.DinoLegs)
local Lagoon = require(ReplicatedStorage.Lagoon)
local MapLayout = require(ReplicatedStorage.MapLayout)
local CarParts = require(ReplicatedStorage.CarParts)
local ReplayClock = require(ReplicatedStorage.ReplayClock)
local ReplayOrbit = require(ReplicatedStorage.ReplayOrbit)
local ReplayTape = require(ReplicatedStorage.ReplayTape)
local Tuning = require(ReplicatedStorage.Tuning)
local Wading = require(ReplicatedStorage.Wading)
local BrakeLights = require(script.Parent.BrakeLights)
local CarPreview = require(script.Parent.CarPreview)
local CarTrail = require(script.Parent.CarTrail)
local Flail = require(script.Parent.Flail)
local ForcefieldBurst = require(script.Parent.ForcefieldBurst)
local CarSounds = require(script.Parent.CarSounds)
local JetFlames = require(script.Parent.JetFlames)
local LagoonFx = require(script.Parent.LagoonFx)
local LimitedLooks = require(script.Parent.LimitedLooks)
local ReplayCamera = require(script.Parent.ReplayCamera)
local ReplayDebris = require(script.Parent.ReplayDebris)
local ReplayRecorder = require(script.Parent.ReplayRecorder)
local ReplaySounds = require(script.Parent.ReplaySounds)
local ReplayWorld = require(script.Parent.ReplayWorld)

local R = Tuning.Replay
local T = Tuning.Toughness

local RENDER_NAME = "YeetStreetReplay"

-- Seconds the clock may differ from where the last frame and its speed put
-- it before it counts as a seek.
local SEEK_SLACK = 1e-3
-- Seconds either side of the clock's time the ghost's speed is measured over,
-- for its engine sound.
local SPEED_SPAN = 0.05
-- A jump of more seconds than this between frames is a seek, which doesn't
-- splash the ghost into the lagoon.
local SPLASH_SEEK = 0.25

local dinoArea = MapLayout.find(Tuning.Map.Areas :: any, "Dino")
local lagoon = if dinoArea then Lagoon.world(Tuning.Dino.Lagoon :: any, dinoArea :: any, Tuning.Map.FloorTop) else nil

local ReplayPlayer = {}

-- One part of the ghost.
type Piece = {
	part: BasePart,
	offset: CFrame, -- from the car's pose
	breakAt: number?, -- clip time it breaks off, nil if it stays on
	path: { CFrame }?, -- where it flies once broken, worked out when first needed
	wheel: boolean?, -- a wheel, which rolls once off
	on: number?, -- the index of the wheel piece it rides on, for a brake
	tailRoot: Vector3?, -- the point a dino's tail part sways about, in the car's space
	leg: string?, -- the dino leg this part swings with
	legHip: Vector3?, -- the point that leg swings about, in the car's space
	jawHinge: Vector3?, -- the point a dino's lower jaw part chomps about, in the car's space
	goneAt: number?, -- clip time it disappears without flying off, for the driver
}

-- The moving pieces of an Axolotl Throttle ghost, each moved by changing its
-- offset. `rest` is the offset it was built with.
type Swinging = { piece: Piece, rest: CFrame }

type AxolotlGhost = {
	moves: AxolotlMoves.Moves,
	time: number, -- the clip time last moved to
	hits: { number }, -- clip times parts broke
	ground: RaycastParams?, -- set as the replay starts, once the ghost is known
	tail: Swinging?,
	leftGill: Swinging?,
	rightGill: Swinging?,
	mouth: Piece?,
}

-- A dino ghost's running legs.
type LegsGhost = {
	moves: DinoLegs.Moves,
	time: number, -- the clip time last moved to
	ground: RaycastParams,
}

-- A jet flame on the part it blows out of.
type Flame = {
	part: BasePart,
	jets: { JetFlames.Jet }, -- just the one, for JetFlames.light
}

-- The ghost's jet flames, brake lights, and lava fire.
type Lights = {
	flames: { Flame },
	brakes: { BrakeLights.Brake },
	fire: Fire,
	emitters: { ParticleEmitter }, -- the flames' and smoke's, which follow the clock
	trail: CarTrail.Ghost?,
	time: number, -- the clip time last shown, to tell a seek
}

-- One arm of the ghost's driver, kept so it can flail while the replay shows
-- the car riding a tornado. Frames are in the car's space; each part's rest
-- offset is put back when the ride ends.
type DriverArm = {
	upper: Piece,
	lower: Piece,
	hand: Piece?,
	shoulderName: string,
	elbowName: string,
	shoulder: CFrame, -- the shoulder joint, on the torso
	upperOut: CFrame, -- from the shoulder joint to the upper arm
	elbowIn: CFrame, -- the elbow joint, on the upper arm
	lowerOut: CFrame, -- from the elbow joint to the lower arm
	handRel: CFrame, -- the hand, from the lower arm
	rest: { CFrame }, -- upper, lower and hand offsets at rest
}

type Playing = {
	replay: ReplayRecorder.Replay,
	ghost: Model,
	lights: Lights,
	looks: ((number) -> ())?, -- moves the worn limited looks to a server time
	sounds: ReplaySounds.Sounds,
	axolotl: AxolotlGhost?,
	legs: LegsGhost?,
	pieces: { Piece },
	parts: { BasePart }, -- the pieces' parts, for BulkMoveTo
	cframes: { CFrame }, -- reused each frame
	random: Random,
	streamed: number, -- os.clock when the map round the ghost was last asked for
	hidden: { BasePart },
	dimmed: { Light }, -- the real car's lights that were on, like its underglow
	clock: ReplayClock.Clock,
	arms: { DriverArm }, -- the driver's, if it has arms to flail
	shown: number, -- the clip time last shown, for the glass bursts
	soaked: number, -- how far in the lagoon's water the ghost was last shown (Wading.share)
	at: Vector3, -- where the ghost was last shown, and how fast it went
	moving: number,
	wake: LagoonFx.Trail?, -- its spray and bubbles, once it has been in the water
}

local playing: Playing? = nil

local function noPhysics(part: BasePart)
	part.CanCollide = false
	part.CanTouch = false
	part.CanQuery = false
	part.Massless = true
end

-- For a fixed mesh look under `ghost`: leaves off the pieces of `order` lost
-- before the clip. Returns when the others break off, and the clip times parts
-- broke.
local function meshBreaks(
	replay: ReplayRecorder.Replay,
	design: CarDesign.Design,
	ghost: Model,
	order: { string }
): ({ [Instance]: number }, { number })
	local before, total = 0, 0
	for _, slot in CarParts.Slots do
		local value = replay.look[CarParts.brokenAttribute(slot)]
		before += if typeof(value) == "number" then value else 0
		total += #CarDesign.breakable(design, slot)
	end
	local hits: { number } = {}
	for _, mark in replay.clip.marks do
		table.insert(hits, mark.t)
	end
	local gone, times = AxolotlMoves.pieceBreaks(before, hits, total)
	local breakAt: { [Instance]: number } = {}
	for k, name in order do
		for _, part in ghost:GetChildren() do
			if part.Name == name or part:GetAttribute("DinoPiece") == name then
				if k <= gone then
					part:Destroy()
				else
					breakAt[part] = times[k]
				end
			end
		end
	end
	return breakAt, hits
end

-- A dino car under `ghost`, leaving off the pieces lost before the clip.
local function buildDino(
	replay: ReplayRecorder.Replay,
	dino: string,
	mesh: Model,
	design: CarDesign.Design,
	ghost: Model
): { Piece }
	DinoCars.build(dino, mesh, CFrame.new(), ghost)
	local breakAt = meshBreaks(replay, design, ghost, DinoCars.Looks[dino].BreakOrder)
	local pieces: { Piece } = {}
	for _, part in ghost:GetDescendants() do
		if part:IsA("BasePart") then
			noPhysics(part)
			part.Anchored = true
			local root = part:GetAttribute("TailRoot")
			local leg = part:GetAttribute("DinoLeg")
			local hip = part:GetAttribute("LegHip")
			local hinge = part:GetAttribute("JawHinge")
			table.insert(pieces, {
				part = part,
				offset = part.CFrame,
				breakAt = breakAt[part],
				tailRoot = if typeof(root) == "Vector3" then root else nil,
				leg = if typeof(leg) == "string" then leg else nil,
				legHip = if typeof(hip) == "Vector3" then hip else nil,
				jawHinge = if typeof(hinge) == "Vector3" then hinge else nil,
			})
		end
	end
	return pieces
end

-- The Axolotl Throttle under `ghost`, leaving off the pieces lost before the
-- clip, with the pieces that move.
local function buildAxolotl(
	replay: ReplayRecorder.Replay,
	mesh: Model,
	design: CarDesign.Design,
	ghost: Model
): ({ Piece }, AxolotlGhost)
	AxolotlThrottle.build(mesh, CFrame.new(), ghost)
	local breakAt, hits = meshBreaks(replay, design, ghost, AxolotlThrottle.BreakOrder)

	local pieces: { Piece } = {}
	local axolotl: AxolotlGhost = { moves = AxolotlMoves.newMoves(), time = 0, hits = hits }
	for _, part in ghost:GetDescendants() do
		if part:IsA("BasePart") then
			noPhysics(part)
			part.Anchored = true
			local piece: Piece = {
				part = part,
				offset = part.CFrame,
				breakAt = breakAt[part],
				wheel = if part.Name == "Wheel" then true else nil,
			}
			table.insert(pieces, piece)
			local swinging = { piece = piece, rest = part.CFrame }
			if part.Name == "tail" then
				axolotl.tail = swinging
			elseif part.Name == "leftgills" then
				axolotl.leftGill = swinging
			elseif part.Name == "rightgills" then
				axolotl.rightGill = swinging
			elseif part.Name == "Mouth" then
				axolotl.mouth = piece
			end
		end
	end
	return pieces, axolotl
end

-- An unseen part of the ghost at `offset` from the car's pose, for a flame or
-- fire to come from, added to its pieces.
local function addHolder(ghost: Model, pieces: { Piece }, name: string, size: Vector3, offset: CFrame): BasePart
	local part = Instance.new("Part")
	part.Name = name
	part.Size = size
	part.CFrame = offset
	part.Transparency = 1
	noPhysics(part)
	part.Anchored = true
	part.Parent = ghost
	table.insert(pieces, { part = part, offset = offset })
	return part
end

-- Puts the ghost's lights on it, all off: flames on its thrusters, or on a
-- nozzle at `nozzle` for a mesh look, which has none; its brake lights; and
-- a fire in the middle, as CarVisuals does on a real car.
local function lightUp(
	ghost: Model,
	design: CarDesign.Design,
	pieces: { Piece },
	nozzle: { size: Vector3, cframe: CFrame }?
): Lights
	local c = design.flameColor
	local color = Color3.fromRGB(c[1], c[2], c[3])
	local step = CarDesign.step(ghost:GetAttribute("LevelJets") :: number, Tuning.CarLooks.StatSteps)
	local flames: { Flame } = {}
	local brakes: { BrakeLights.Brake } = {}
	for _, part in ghost:GetDescendants() do
		local index = part:GetAttribute("PartIndex")
		if part:IsA("BasePart") and typeof(index) == "number" then
			local role = design.parts[index].role
			if role == "thruster" then
				table.insert(flames, { part = part, jets = { JetFlames.add(part, color, step) } })
			elseif role == "brakeLight" then
				BrakeLights.add(brakes, part)
			end
		end
	end
	if nozzle then
		local part = addHolder(ghost, pieces, "Nozzle", nozzle.size, nozzle.cframe)
		table.insert(flames, { part = part, jets = { JetFlames.add(part, color, step) } })
	end
	local all: { JetFlames.Jet } = {}
	for _, flame in flames do
		for _, jet in flame.jets do
			table.insert(all, jet)
		end
	end
	JetFlames.paint(all, JetFlames.colorsFor(ghost, color))
	local emitters: { ParticleEmitter } = {}
	for _, flame in flames do
		for _, emitter in flame.jets[1].emitters do
			table.insert(emitters, emitter)
		end
	end

	local fire = Instance.new("Fire")
	fire.Size = T.LavaFireSize
	fire.Heat = T.LavaFireSize * 1.5
	fire.Enabled = false
	fire.Parent = addHolder(ghost, pieces, "FireHolder", Vector3.one, CFrame.new())
	local hull = addHolder(ghost, pieces, "TrailHolder", Tuning.Chassis.HullSize, CFrame.new())
	local trail = CarTrail.ghost(ghost, hull)
	if trail and trail.sparkles then
		table.insert(emitters, trail.sparkles)
	end
	return { flames = flames, brakes = brakes, fire = fire, emitters = emitters, trail = trail, time = 0 }
end

-- Puts the limited looks the car wore on `ghost`, each part a piece that
-- rides the piece it is fixed to, with Gold Rims on `wheels`. Returns what
-- moves them to a server time, nil if it wears none.
local function dressUp(ghost: Model, pieces: { Piece }, wheels: { BasePart }): ((number) -> ())?
	local index: { [BasePart]: number } = {}
	for i, piece in pieces do
		index[piece.part] = i
	end
	local hull = addHolder(ghost, pieces, "LooksHolder", Tuning.Chassis.HullSize, CFrame.new())
	index[hull] = #pieces
	local function hold(base: BasePart, part: BasePart, offset: CFrame): Piece
		part.Anchored = true
		local piece: Piece = { part = part, offset = offset, on = index[base] }
		table.insert(pieces, piece)
		index[part] = #pieces
		return piece
	end
	return LimitedLooks.ghost(ghost, hull, {
		wheels = wheels,
		fix = function(base: BasePart, part: BasePart)
			hold(base, part, base.CFrame:ToObjectSpace(part.CFrame))
		end,
		float = function(base: BasePart, part: BasePart, offset: CFrame): (CFrame) -> ()
			local piece = hold(base, part, offset)
			return function(moved: CFrame)
				piece.offset = moved
			end
		end,
	})
end

-- The ghost car for `replay`, its pieces, and its lights, built at the
-- origin, or nil if the look is incomplete.
local function buildGhost(replay: ReplayRecorder.Replay): (Model?, { Piece }, AxolotlGhost?, Lights?)
	local look = replay.look
	local ghost = Instance.new("Model")
	ghost.Name = "ReplayGhost"
	for key, value in look do
		ghost:SetAttribute(key, value)
	end
	local design = CarParts.designFor(ghost)
	if not design then
		ghost:Destroy()
		return nil, {}, nil, nil
	end

	local dinoMesh = if look.HeliCar ~= true and look.PlaneCar ~= true then DinoCars.mesh(look.DinoMesh) else nil
	if dinoMesh then
		local dino = DinoCars.Looks[look.DinoMesh]
		local dinoPieces = buildDino(replay, look.DinoMesh, dinoMesh, design, ghost)
		local lights = lightUp(ghost, design, dinoPieces, { size = dino.jetSize, cframe = dino.jetCFrame })
		return ghost, dinoPieces, nil, lights
	end

	local mesh = if look.AxolotlThrottle == true
			and look.HeliCar ~= true
			and look.PlaneCar ~= true
		then AxolotlThrottle.mesh()
		else nil
	if mesh then
		local axolotlPieces, axolotl = buildAxolotl(replay, mesh, design, ghost)
		local nozzle = { size = AxolotlThrottle.jetSize, cframe = AxolotlThrottle.jetCFrame }
		return ghost, axolotlPieces, axolotl, lightUp(ghost, design, axolotlPieces, nozzle)
	end

	local parts = CarParts.build(design, CFrame.new(), ghost)
	local breaks = ReplayTape.breaks(replay.clip)
	local breakAt: { [BasePart]: number } = {}
	local left: { [string]: number } = {}
	for _, slot in CarParts.Slots do
		local value = look[CarParts.brokenAttribute(slot)]
		local before = if typeof(value) == "number" then value else 0
		local times = breaks[slot] or {}
		local breakable = CarDesign.breakable(design, slot)
		left[slot] = math.max(#breakable - before, 0)
		for k, index in breakable do
			if k <= before then
				parts[index]:Destroy()
			else
				breakAt[parts[index]] = times[k - before]
			end
		end
	end
	CarPreview.wheels(design, ghost)
	local stripped = ReplayTape.stripped(replay.clip, left)
	local pieces: { Piece } = {}
	local riders: { [BasePart]: boolean } = {}
	for i, spec in design.parts do
		if spec.wheel then
			riders[parts[i]] = true
		end
	end
	for _, part in ghost:GetDescendants() do
		if part:IsA("BasePart") then
			noPhysics(part)
			part.Anchored = true
			if part.Name == "Wheel" then
				table.insert(pieces, { part = part, offset = part.CFrame, breakAt = stripped, wheel = true })
			elseif not riders[part] then
				table.insert(pieces, { part = part, offset = part.CFrame, breakAt = breakAt[part] })
			end
		end
	end
	-- Brakes ride on the nearest wheel, so after it in the list.
	for part in riders do
		local on: number? = nil
		local nearest = math.huge
		for i, piece in pieces do
			local distance = (piece.part.Position - part.Position).Magnitude
			if piece.wheel and distance < nearest then
				on, nearest = i, distance
			end
		end
		local wheel = if on then pieces[on] else nil
		local offset = if wheel then wheel.offset:Inverse() * part.CFrame else part.CFrame
		table.insert(pieces, { part = part, offset = offset, on = on })
	end
	return ghost, pieces, nil, lightUp(ghost, design, pieces, nil)
end

-- Adds the driver to the ghost, if `character` sits in `car`: a copy of the
-- character with every part anchored at its offset from the car now, and no
-- joints, scripts, sounds, or nameplate. The voice chat emitter goes too, or
-- the player's voice would come out of the ghost. Its Humanoid stays, for the
-- clothes. Its arm joints are read first, so its arms can flail while the
-- car rides a tornado (Flail); returns those arms.
-- The arm joints the driver's arms flail by.
local ARM_JOINTS = { RightShoulder = true, LeftShoulder = true, RightElbow = true, LeftElbow = true }

-- A joint's two parts and its frame on each: C0 and C1 for a Motor6D, the
-- attachments' frames for an AnimationConstraint (newer avatars).
type Joint = { part0: BasePart, part1: BasePart, c0: CFrame, c1: CFrame }

local function jointOf(joint: Instance): Joint?
	if joint:IsA("Motor6D") then
		local part0, part1 = joint.Part0, joint.Part1
		if part0 and part1 then
			return { part0 = part0, part1 = part1, c0 = joint.C0, c1 = joint.C1 }
		end
	elseif joint:IsA("AnimationConstraint") then
		local a0, a1 = joint.Attachment0, joint.Attachment1
		local part0 = if a0 then a0.Parent else nil
		local part1 = if a1 then a1.Parent else nil
		if a0 and a1 and part0 and part1 and part0:IsA("BasePart") and part1:IsA("BasePart") then
			return { part0 = part0, part1 = part1, c0 = a0.CFrame, c1 = a1.CFrame }
		end
	end
	return nil
end

local function addDriver(ghost: Model, pieces: { Piece }, car: Model?, character: Model?): { DriverArm }
	if not (car and character) then
		return {}
	end
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	local seat = humanoid and humanoid.SeatPart
	if not (seat and seat:IsDescendantOf(car)) then
		return {}
	end
	local archivable = character.Archivable
	character.Archivable = true
	local copy = character:Clone()
	character.Archivable = archivable
	if not copy then
		return {}
	end
	copy.Name = "Driver"
	local carPose = car:GetPivot()
	local joints: { [string]: Joint } = {}
	for _, item in copy:GetDescendants() do
		if ARM_JOINTS[item.Name] then
			joints[item.Name] = jointOf(item)
		end
	end
	for _, item in copy:GetDescendants() do
		if
			item:IsA("BaseScript")
			or item:IsA("ModuleScript")
			or item:IsA("Sound")
			or item:IsA("AudioEmitter")
			or item:IsA("AudioListener")
			or item:IsA("Wire")
			or item:IsA("JointInstance")
			or item:IsA("WeldConstraint")
			or item:IsA("Constraint")
			or item:IsA("Animator")
		then
			item:Destroy()
		end
	end
	local copyHumanoid = copy:FindFirstChildOfClass("Humanoid")
	if copyHumanoid then
		copyHumanoid.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
		copyHumanoid.HealthDisplayType = Enum.HumanoidHealthDisplayType.AlwaysOff
		copyHumanoid.RequiresNeck = false
		copyHumanoid.BreakJointsOnDeath = false
		copyHumanoid.EvaluateStateMachine = false
	end
	local wrecked: number? = nil
	for _, piece in pieces do
		if piece.wheel then
			wrecked = piece.breakAt
			break
		end
	end
	local pieceOf: { [BasePart]: Piece } = {}
	for _, part in copy:GetDescendants() do
		if part:IsA("BasePart") then
			noPhysics(part)
			part.Anchored = true
			local piece = { part = part, offset = carPose:ToObjectSpace(part.CFrame), goneAt = wrecked }
			pieceOf[part] = piece
			table.insert(pieces, piece)
		end
	end
	copy.Parent = ghost

	local arms: { DriverArm } = {}
	for _, side in { "Right", "Left" } do
		local shoulder, elbow = joints[side .. "Shoulder"], joints[side .. "Elbow"]
		if not (shoulder and elbow) then
			continue
		end
		local upper, lower = pieceOf[shoulder.part1], pieceOf[elbow.part1]
		local handPart = copy:FindFirstChild(side .. "Hand")
		local hand = if handPart and handPart:IsA("BasePart") then pieceOf[handPart] else nil
		if not (upper and lower and elbow.part0 == shoulder.part1) then
			continue
		end
		table.insert(arms, {
			upper = upper,
			lower = lower,
			hand = hand,
			shoulderName = side .. "Shoulder",
			elbowName = side .. "Elbow",
			shoulder = carPose:ToObjectSpace(shoulder.part0.CFrame * shoulder.c0),
			upperOut = shoulder.c1:Inverse(),
			elbowIn = elbow.c0,
			lowerOut = elbow.c1:Inverse(),
			handRel = if hand then lower.offset:ToObjectSpace(hand.offset) else CFrame.identity,
			rest = { upper.offset, lower.offset, if hand then hand.offset else CFrame.identity },
		})
	end
	return arms
end

-- Flails the driver's arms over their head while the replay shows the car
-- riding a tornado, and puts them back as they were otherwise.
local function moveArms(arms: { DriverArm }, clip: ReplayTape.Clip<CFrame>, time: number)
	local turns = if ReplayTape.lit(clip, "Riding", time) then Flail.joints(time) else nil
	for _, arm in arms do
		local hand = arm.hand
		if turns then
			local upper = arm.shoulder * turns[arm.shoulderName] * arm.upperOut
			local lower = upper * arm.elbowIn * turns[arm.elbowName] * arm.lowerOut
			arm.upper.offset = upper
			arm.lower.offset = lower
			if hand then
				hand.offset = lower * arm.handRel
			end
		else
			arm.upper.offset = arm.rest[1]
			arm.lower.offset = arm.rest[2]
			if hand then
				hand.offset = arm.rest[3]
			end
		end
	end
end

local function poseAt(clip: ReplayTape.Clip<CFrame>, t: number): CFrame
	local a, b, alpha = ReplayTape.sample(clip, t)
	return a:Lerp(b, alpha)
end

-- Works out where `piece` flies after it breaks off: thrown with the car's
-- speed then, plus BreakPop away from the car's middle, like a real one.
local function flyOff(now: Playing, piece: Piece, at: number): { CFrame }
	local clip = now.replay.clip
	local pose = poseAt(clip, at)
	local start = pose * piece.offset
	local d = R.DebrisStep
	local velocity = (poseAt(clip, at + d).Position - poseAt(clip, at - d).Position) / (2 * d)
	local away = start.Position - pose.Position
	local pop = if away.Magnitude > 1e-3 then away.Unit * T.BreakPop else Vector3.zero
	local spin = now.random:NextUnitVector() * R.DebrisSpin
	local path = ReplayDebris.path(start, velocity + pop, piece.part.Size, spin, { now.ghost }, piece.wheel)
	piece.path = path
	return path
end

-- Where the camera starts: side on to the way the run went, turned
-- CameraAngle toward behind it.
local function startOrbit(clip: ReplayTape.Clip<CFrame>): ReplayOrbit.Orbit
	local first = clip.frames[1].pose
	local last = clip.frames[#clip.frames].pose
	local travel = (last.Position - first.Position) * Vector3.new(1, 0, 1)
	if travel.Magnitude < 1e-3 then
		travel = first.LookVector * Vector3.new(1, 0, 1)
	end
	if travel.Magnitude < 1e-3 then
		travel = -Vector3.zAxis
	end
	travel = travel.Unit
	local side = travel:Cross(Vector3.yAxis)
	local angle = math.rad(R.CameraAngle)
	local flat = side * math.cos(angle) - travel * math.sin(angle)
	return ReplayOrbit.new(ReplayOrbit.facing(flat.X, flat.Z), math.rad(R.CameraPitch), R.CameraDistance, R)
end

local function streamAround(at: Vector3)
	local player = Players.LocalPlayer
	task.spawn(function()
		local ok, err = pcall(player.RequestStreamAroundAsync, player, at)
		if not ok then
			warn(`ReplayPlayer: could not stream the map around {at}: {err}`)
		end
	end)
end

local function streamAlong(clip: ReplayTape.Clip<CFrame>)
	if not workspace.StreamingEnabled then
		return
	end
	local points: { Vector3 } = {}
	local last: Vector3? = nil
	for _, frame in clip.frames do
		local at = frame.pose.Position
		if not last or (at - last).Magnitude >= R.StreamSpacing then
			table.insert(points, at)
			last = at
		end
	end
	table.insert(points, clip.frames[#clip.frames].pose.Position)
	for _, at in points do
		streamAround(at)
	end
end

local function swing(swinging: Swinging?, root: CFrame, turn: CFrame)
	if swinging then
		swinging.piece.offset = root * turn * root:Inverse() * swinging.rest
	end
end

-- Moves the Axolotl Throttle's pieces to clip time `time`. Scrubbing back
-- doesn't run them backward; they carry on from wherever they were.
local function moveAxolotl(axolotl: AxolotlGhost, clip: ReplayTape.Clip<CFrame>, time: number, pose: CFrame)
	local M = AxolotlMoves
	local d = R.DebrisStep
	local behind, ahead = poseAt(clip, time - d), poseAt(clip, time + d)
	local speed = (ahead.Position - behind.Position).Magnitude / (2 * d)
	local _, yaw = behind:ToObjectSpace(ahead):ToEulerAnglesYXZ()
	local steer = M.steerFromTurn(yaw / (2 * d), speed, 2 * Tuning.Chassis.WheelbaseHalf)
	local airborne = workspace:Raycast(pose.Position, Vector3.new(0, -M.AirCheck, 0), axolotl.ground) == nil
	local moves = axolotl.moves
	M.step(moves, steer, speed, airborne, math.max(time - axolotl.time, 0))
	axolotl.time = time

	swing(axolotl.tail, AxolotlThrottle.tailRoot, CFrame.Angles(0, moves.tailYaw, 0))
	swing(axolotl.leftGill, AxolotlThrottle.leftGillRoot, CFrame.Angles(0, moves.sweep, -moves.flap))
	swing(axolotl.rightGill, AxolotlThrottle.rightGillRoot, CFrame.Angles(0, -moves.sweep, moves.flap))
	local mouth = axolotl.mouth
	if mouth then
		local open = M.smileOpen(M.sinceHit(axolotl.hits, time))
		local at = M.mouthAt(open)
		mouth.offset = CFrame.new(at.x, at.y, at.z)
		mouth.part.Transparency = if open > 0 then 0 else 1
	end
end

-- Moves a dino ghost's legs to clip time `time`, by how the car moved around
-- then. Like the Axolotl's pieces, scrubbing back doesn't run them backward.
local function moveLegs(legs: LegsGhost, clip: ReplayTape.Clip<CFrame>, time: number, pose: CFrame)
	local d = R.DebrisStep
	local speed = -poseAt(clip, time - d):ToObjectSpace(poseAt(clip, time + d)).Z / (2 * d)
	local airborne = workspace:Raycast(pose.Position, Vector3.new(0, -DinoLegs.AirCheck, 0), legs.ground) == nil
	DinoLegs.step(legs.moves, speed, airborne, math.max(time - legs.time, 0))
	legs.time = time
end

-- Lights the ghost as the car was lit at the clock's time. The flames, smoke,
-- and fire run at the clock's speed, so they freeze while it is paused, and a
-- seek clears the smoke left along the way. A flame on a broken part goes out
-- once the part is gone.
local function showLights(now: Playing, dt: number)
	local lights = now.lights
	local clip = now.replay.clip
	local clock = now.clock
	local time = clock.time
	local jets = ReplayTape.lit(clip, "JetsBurning", time)
	for _, flame in lights.flames do
		JetFlames.light(flame.jets, jets and flame.part.LocalTransparencyModifier < 1)
	end
	BrakeLights.light(lights.brakes, ReplayTape.lit(clip, "Braking", time))
	lights.fire.Enabled = ReplayTape.lit(clip, "Burning", time)

	local scale = if clock.paused then 0 else math.clamp(clock.speed, 0, 1)
	lights.fire.TimeScale = scale
	local seek = math.abs(time - lights.time - dt * scale) > SEEK_SLACK
	lights.time = time
	for _, emitter in lights.emitters do
		emitter.TimeScale = scale
		if seek then
			emitter:Clear()
		end
	end
	if lights.trail then
		CarTrail.showGhost(lights.trail, dt * scale, seek)
	end
end

-- The lagoon's water round the ghost at `position`, moving at `velocity`:
-- a splash going in, only while the clip plays on (not on a seek), and
-- spray and bubbles that run on the replay's clock.
local function showWater(now: Playing, position: Vector3, velocity: Vector3, time: number)
	local depth = if lagoon then Lagoon.depthAt(lagoon, position.X, position.Y, position.Z) else nil
	local share = Wading.share(depth, Tuning.Wading)
	local wake = now.wake
	if depth and share > 0 then
		local clock = now.clock
		local speed = velocity.Magnitude
		local top = position.Y + depth
		local playedOn = not clock.paused and time > now.shown and time - now.shown <= SPLASH_SEEK
		local strength = if playedOn then Wading.splash(now.soaked, share, speed, Tuning.Wading) else 0
		if strength > 0 then
			LagoonFx.splash(Vector3.new(position.X, top, position.Z), strength)
		end
		if not wake then
			wake = LagoonFx.trail()
			now.wake = wake
		end
		local scale = if clock.paused then 0 else math.clamp(clock.speed, 0, 1)
		LagoonFx.show(
			wake :: LagoonFx.Trail,
			position,
			top,
			Wading.spray(share, speed, Tuning.Wading),
			share >= 1,
			scale
		)
	elseif wake then
		LagoonFx.hide(wake)
	end
	now.soaked = share
end

local function show(now: Playing, dt: number)
	local time = now.clock.time
	local pose = poseAt(now.replay.clip, time)
	if now.looks then
		now.looks(now.replay.serverStart + time)
	end
	if now.axolotl then
		moveAxolotl(now.axolotl, now.replay.clip, time, pose)
	end
	local legs = now.legs
	if legs then
		moveLegs(legs, now.replay.clip, time, pose)
	end
	moveArms(now.arms, now.replay.clip, time)
	ReplayWorld.watch({
		world = now.replay.world,
		time = time,
		serverTime = now.replay.serverStart + time,
		car = now.replay.car,
		carPose = pose,
	})
	for i, piece in now.pieces do
		local breakAt = piece.breakAt
		local on = piece.on
		if on then
			now.cframes[i] = now.cframes[on] * piece.offset
			piece.part.LocalTransparencyModifier = now.pieces[on].part.LocalTransparencyModifier
		elseif breakAt and time >= breakAt then
			now.cframes[i] = ReplayDebris.at(piece.path or flyOff(now, piece, breakAt), time - breakAt)
			piece.part.LocalTransparencyModifier = if time - breakAt > T.PartLifetime then 1 else 0
		else
			local tailRoot = piece.tailRoot
			local hip = piece.legHip
			local hinge = piece.jawHinge
			if hinge and legs then
				now.cframes[i] = pose
					* CFrame.new(hinge)
					* DinoCars.jawTurn(legs.moves)
					* CFrame.new(-hinge)
					* piece.offset
			elseif tailRoot then
				now.cframes[i] = pose
					* CFrame.new(tailRoot)
					* DinoCars.tailTurn(time)
					* CFrame.new(-tailRoot)
					* piece.offset
			elseif hip and legs then
				local turn = DinoLegs.angle(legs.moves, piece.leg :: string)
				now.cframes[i] = pose * CFrame.new(hip) * CFrame.Angles(turn, 0, 0) * CFrame.new(-hip) * piece.offset
			else
				now.cframes[i] = pose * piece.offset
			end
			local goneAt = piece.goneAt
			piece.part.LocalTransparencyModifier = if goneAt and time >= goneAt then 1 else 0
		end
	end
	workspace:BulkMoveTo(now.parts, now.cframes, Enum.BulkMoveMode.FireCFrameChanged)
	showLights(now, dt)
	local ahead = poseAt(now.replay.clip, time + SPEED_SPAN).Position
	local behind = poseAt(now.replay.clip, time - SPEED_SPAN).Position
	local speed = (ahead - behind):Dot(pose.LookVector) / (2 * SPEED_SPAN)
	ReplaySounds.show(now.sounds, now.replay.clip, now.clock, pose, speed, dt)
	for _, burst in now.replay.clip.bursts do
		if ReplayClock.passed(now.clock, now.shown, burst.t, dt) then
			ForcefieldBurst.at(poseAt(now.replay.clip, burst.t).Position, burst.strength)
		end
	end
	local velocity = (ahead - behind) / (2 * SPEED_SPAN)
	showWater(now, pose.Position, velocity, time)
	now.at, now.moving = pose.Position, if now.clock.paused then 0 else velocity.Magnitude
	now.shown = time
	ReplayCamera.update(pose.Position, dt)
	if workspace.StreamingEnabled and os.clock() - now.streamed >= R.StreamRefresh then
		now.streamed = os.clock()
		streamAround(pose.Position)
		streamAround(poseAt(now.replay.clip, time + R.StreamAhead).Position)
	end
end

-- Whether a replay is playing.
function ReplayPlayer.isPlaying(): boolean
	return playing ~= nil
end

-- The playing replay's clock, to pause, seek, or change speed; nil if none.
function ReplayPlayer.clock(): ReplayClock.Clock?
	local now = playing
	return if now then now.clock else nil
end

-- Where the ghost is and how fast it goes (0 paused), nil if no replay is
-- playing, so plants rustle as it passes (BushRustle).
function ReplayPlayer.ghost(): (Vector3?, number)
	local now = playing
	if not now then
		return nil, 0
	end
	return now.at, now.moving
end

-- The replay playing, nil if none.
function ReplayPlayer.current(): ReplayRecorder.Replay?
	local now = playing
	return if now then now.replay else nil
end

-- Stops the replay, if one is playing, and shows the real car again.
function ReplayPlayer.stop()
	local now = playing
	if not now then
		return
	end
	playing = nil
	RunService:UnbindFromRenderStep(RENDER_NAME)
	ReplayWorld.watch(nil)
	ReplayCamera.stop()
	CarSounds.hideOwn(false)
	now.ghost:Destroy()
	if now.wake then
		LagoonFx.remove(now.wake)
	end
	for _, part in now.hidden do
		part.LocalTransparencyModifier = 0
	end
	for _, light in now.dimmed do
		light.Enabled = true
	end
end

-- Plays `replay`, hiding `car` and `character` while it does.
function ReplayPlayer.play(replay: ReplayRecorder.Replay, car: Model?, character: Model?)
	ReplayPlayer.stop()
	local ghost, pieces, axolotl, lights = buildGhost(replay)
	if not ghost or not lights then
		warn("ReplayPlayer: the replay's car has no look attributes; nothing to play")
		return
	end
	-- The Axolotl Throttle's wheels are its own, which a real one keeps
	-- hidden from Gold Rims.
	local wheels: { BasePart } = {}
	for _, piece in pieces do
		if piece.wheel and not axolotl then
			table.insert(wheels, piece.part)
		end
	end
	local looks = dressUp(ghost, pieces, wheels)
	local arms = addDriver(ghost, pieces, car, character)
	local ground = RaycastParams.new()
	ground.FilterType = Enum.RaycastFilterType.Exclude
	ground.FilterDescendantsInstances = { ghost, workspace:FindFirstChild("Cars") :: Instance, character :: Instance }
	if axolotl then
		axolotl.ground = ground
	end
	local legs: LegsGhost? = nil
	for _, piece in pieces do
		if piece.legHip then
			legs = { moves = DinoLegs.newMoves(), time = 0, ground = ground }
			break
		end
	end
	local hidden: { BasePart } = {}
	local dimmed: { Light } = {}
	for _, model in { car, character } do
		if model then
			for _, part in model:GetDescendants() do
				if part:IsA("BasePart") then
					part.LocalTransparencyModifier = 1
					table.insert(hidden, part)
				elseif part:IsA("Light") and part.Enabled then
					part.Enabled = false
					table.insert(dimmed, part)
				end
			end
		end
	end
	local parts: { BasePart } = {}
	for i, piece in pieces do
		parts[i] = piece.part
	end
	local now: Playing = {
		replay = replay,
		ghost = ghost,
		lights = lights,
		looks = looks,
		sounds = ReplaySounds.start(ghost, replay.clip, replay.look, ground),
		axolotl = axolotl,
		legs = legs,
		pieces = pieces,
		parts = parts,
		cframes = table.create(#pieces),
		random = Random.new(),
		streamed = os.clock(),
		hidden = hidden,
		dimmed = dimmed,
		clock = ReplayClock.new(replay.clip.duration),
		arms = arms,
		shown = 0,
		soaked = 0,
		at = Vector3.zero,
		moving = 0,
	}
	playing = now
	CarSounds.hideOwn(true)
	streamAlong(replay.clip)
	ReplayCamera.start(startOrbit(replay.clip))
	ghost.Parent = workspace
	show(now, 0)
	workspace.CurrentCamera.FieldOfView = Tuning.Camera.Fov
	RunService:BindToRenderStep(RENDER_NAME, Enum.RenderPriority.Camera.Value + 1, function(dt: number)
		ReplayClock.advance(now.clock, dt)
		if ReplayClock.done(now.clock, R.EndHold) then
			ReplayPlayer.stop()
			return
		end
		show(now, dt)
	end)
end

return ReplayPlayer
