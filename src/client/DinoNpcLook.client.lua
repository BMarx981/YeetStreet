--!strict
-- DinoNpcLook (LocalScript) -> StarterPlayerScripts.DinoNpcLook
-- Draws Dino Valley's dino NPCs on this client. Each model tagged DinoNpc
-- (Parks.DinoGrazers, and Parks.Dino for the Spinosaurus) has an invisible
-- Root part on the ground under its middle, facing its way, and a Look
-- attribute naming a dino car. This builds that car's look (DinoCars) Scale
-- times its size, feet on the ground at Root, in a folder of its own outside
-- the model, and moves it each frame, gliding after the server's moves:
-- legs stepping as fast as it goes (DinoLegs), tail swaying, jaw chomping,
-- the way CarVisuals runs a dino car. Its parts are anchored, with no
-- collisions, touches or queries.
--
-- A hunter (Parks.DinoRex) also has a Head part, which rests at its
-- HeadRest attribute in Root's frame: the whole dino is drawn following its
-- Head, so it lunges, rears and shakes a held car with its whole body. While
-- its Chewing attribute is set its jaw chomps at Tuning.Dino.Spino's
-- ChompRate.
--
-- A model with a Skin attribute (the lagoon's Spinosauruses) wears its own
-- colors: Skin, Stripe and Belly in place of its look's, and its sail plain
-- Sail in place of its picture.
--
-- While its Mode attribute is "stumble" (a car crashed into it), it rocks
-- side to side on its feet, settling over Tuning.Dino.Grazers.StumbleTime.
--
-- Each footfall thuds, and it calls as it starts to run from a car, or for
-- a hunter to chase one (Tuning.Dino.Grazers.Sounds), from its body.
-- While the park is put away (the :dino admin command), so is the drawing.
-- The model, Root and Head are recorded for replays (ReplayWorld.follow).
-- During one it is drawn from the recording, jumping there
-- (Tuning.Replay.Jump) as the replay starts or scrubs, its tail, jaw and
-- stumble on the replay's clock, and it calls as the replay passes the
-- moment it did.
-- Numbers are in Tuning.Dino.Grazers.

local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local DinoCars = require(ReplicatedStorage.DinoCars)
local DinoLegs = require(ReplicatedStorage.DinoLegs)
local Tuning = require(ReplicatedStorage.Tuning)
local ReplayWorld = require(script.Parent.ReplayWorld)

-- Unless its Scale attribute says otherwise.
local SCALE: number = Tuning.Dino.Grazers.Scale
local CHOMP_RATE: number = Tuning.Dino.Spino.Look.ChompRate
local STUMBLE_TIME: number = Tuning.Dino.Grazers.StumbleTime
-- Past this far from the camera an NPC is left where it was last drawn. It is
-- always drawn once, so it never sits where it was built.
local DRAW_DISTANCE = 2000
-- How quickly it glides after the server's moves, per second, as the T-Rex
-- does (TRexLook).
local SMOOTH = 15
-- A stumble rocks it this far each way, this many times a second.
local STUMBLE_DEGREES = 14
local STUMBLE_RATE = 2.5
local SOUNDS = Tuning.Dino.Grazers.Sounds
-- A footfall thuds only while its legs swing at least this far, and at
-- least STEP_GAP seconds after the last.
local STEP_FROM = math.rad(3)
local STEP_GAP = 0.2
-- The mode it calls on starting, by what it was: a plant eater running, a
-- hunter chasing.
local CALLS: { [string]: string } = { flee = "roam", chase = "roam" }

local looks = Instance.new("Folder")
looks.Name = "DinoNpcLooks"
looks.Parent = workspace

-- How a part moves with the NPC: fixed to the body, or turning with the
-- tail, the jaw, or a leg about the point `at` (Scale times hull space).
type Piece = {
	part: BasePart,
	offset: CFrame, -- from the middle of its car's hull, scaled, at rest
	swing: "body" | "tail" | "jaw" | "leg",
	at: CFrame?,
	leg: string?,
}

type Npc = {
	model: Model,
	root: BasePart,
	head: BasePart?,
	headRest: CFrame?, -- where Head rests in Root's frame
	folder: Folder,
	pieces: { Piece },
	lift: number, -- studs from Root up to the hull's middle, so the feet touch the ground
	moves: DinoLegs.Moves,
	shown: CFrame?, -- where Root is drawn, gliding after the server's
	drawn: boolean, -- moved there at least once, off the origin it was built at
	stumbledAt: number?, -- when its stumble began, while it stumbles
	step: Sound,
	call: Sound,
	footfall: number, -- which half stride its legs are in
	steppedAt: number,
	lastMode: any,
}

local npcs: { [Model]: Npc } = {}

local function scaled(at: Vector3, scale: number): CFrame
	return CFrame.new(at * scale)
end

local function near(a: Color3, b: Color3): boolean
	return math.abs(a.R - b.R) + math.abs(a.G - b.G) + math.abs(a.B - b.B) < 0.02
end

-- Paints the parts in the model's own colors, if it has them.
local function recolor(model: Model, look: string, parts: { BasePart })
	local spec = (DinoCars.Looks :: any)[look]
	local skin, stripe = model:GetAttribute("Skin"), model:GetAttribute("Stripe")
	local belly, sail = model:GetAttribute("Belly"), model:GetAttribute("Sail")
	if
		not spec
		or typeof(skin) ~= "Color3"
		or typeof(stripe) ~= "Color3"
		or typeof(belly) ~= "Color3"
		or typeof(sail) ~= "Color3"
	then
		return
	end
	local swaps: { { Color3 } } =
		{ { spec.Skin, skin }, { spec.StripeColor, stripe }, { spec.Marks.Colors.belly, belly } }
	for _, part in parts do
		if part.Name == "sail" then
			if part:IsA("MeshPart") then
				part.TextureID = ""
			end
			part.Color = sail
			continue
		end
		for _, swap in swaps do
			if near(part.Color, swap[1]) then
				part.Color = swap[2]
				break
			end
		end
	end
end

local function add(model: Model)
	if npcs[model] then
		return
	end
	local look = model:GetAttribute("Look")
	local mesh = DinoCars.mesh(if typeof(look) == "string" then look else nil)
	local root = model:WaitForChild("Root", 10)
	if not mesh or not root or not root:IsA("BasePart") or typeof(look) ~= "string" then
		warn(`DinoNpcLook: can't draw {model.Name}`)
		return
	end
	local own = model:GetAttribute("Scale")
	local scale = if typeof(own) == "number" then own else SCALE
	local folder = Instance.new("Folder")
	folder.Name = model.Name
	local pieces: { Piece } = {}
	local lowest = math.huge
	local built = DinoCars.build(look, mesh, CFrame.identity, folder)
	recolor(model, look, built)
	for _, part in built do
		local cf = part.CFrame
		part.Size *= scale
		part.Anchored = true
		part.CanCollide = false
		part.CanTouch = false
		part.CanQuery = false
		local offset = CFrame.new(cf.Position * scale) * cf.Rotation
		lowest = math.min(lowest, offset.Position.Y - part.Size.Y / 2)
		local tail, hinge = part:GetAttribute("TailRoot"), part:GetAttribute("JawHinge")
		local leg, hip = part:GetAttribute("DinoLeg"), part:GetAttribute("LegHip")
		local piece: Piece = { part = part, offset = offset, swing = "body" }
		if typeof(tail) == "Vector3" then
			piece.swing, piece.at = "tail", scaled(tail, scale)
		elseif typeof(hinge) == "Vector3" then
			piece.swing, piece.at = "jaw", scaled(hinge, scale)
		elseif typeof(leg) == "string" and typeof(hip) == "Vector3" then
			piece.swing, piece.at, piece.leg = "leg", scaled(hip, scale), leg
		end
		table.insert(pieces, piece)
	end
	folder.Parent = looks
	local head = model:FindFirstChild("Head")
	local headRest = model:GetAttribute("HeadRest")
	local hunter = head and head:IsA("BasePart") and typeof(headRest) == "Vector3"
	for _, followed in { model, root, if hunter then head else nil } do
		ReplayWorld.follow(followed :: Instance)
	end
	-- Its sounds come from its body.
	local voice = pieces[1].part
	for _, piece in pieces do
		if piece.part.Name == "body" then
			voice = piece.part
		end
	end
	local pitch = SOUNDS.Pitch[look] or { Step = 1, Call = 1 }
	local function sound(name: string, spec: { Id: string, Volume: number, Hearing: number }, speed: number): Sound
		local made = Instance.new("Sound")
		made.Name = name
		made.SoundId = spec.Id
		made.Volume = spec.Volume
		made.PlaybackSpeed = speed
		made.RollOffMaxDistance = spec.Hearing
		made.Parent = voice
		return made
	end
	npcs[model] = {
		model = model,
		root = root,
		head = if hunter then head :: BasePart else nil,
		headRest = if hunter then CFrame.new(headRest :: Vector3) else nil,
		folder = folder,
		pieces = pieces,
		lift = -lowest,
		moves = DinoLegs.newMoves(),
		shown = nil,
		drawn = false,
		stumbledAt = nil,
		step = sound("Step", SOUNDS.Step, pitch.Step),
		call = sound("Call", SOUNDS.Call, pitch.Call),
		footfall = 0,
		steppedAt = 0,
		lastMode = model:GetAttribute("Mode"),
	}
end

-- How far it rocks this frame, in radians: none unless it stumbles. In a
-- replay, from when the recording says the stumble began.
local function rock(npc: Npc, mode: any, clock: number, watching: boolean): number
	if mode ~= "stumble" then
		npc.stumbledAt = nil
		return 0
	end
	local change = if watching then ReplayWorld.lastChange(npc.model, "Mode") else nil
	local began = if change then change.t else (npc.stumbledAt or clock)
	npc.stumbledAt = began
	local since = clock - began
	local fade = math.max(1 - since / STUMBLE_TIME, 0)
	return math.rad(STUMBLE_DEGREES) * fade * math.sin(2 * math.pi * STUMBLE_RATE * since)
end

-- Where its Root should be drawn this frame: at Root, or for a hunter where
-- its Head says, as the world being drawn has them.
local function target(npc: Npc): CFrame
	local head, headRest = npc.head, npc.headRest
	if head and headRest then
		return ReplayWorld.cframe(head) * headRest:Inverse()
	end
	return ReplayWorld.cframe(npc.root)
end

-- Its jaw's turn: chomping steadily while it chews, otherwise with its steps.
local function jawTurn(npc: Npc, clock: number): CFrame
	if ReplayWorld.attribute(npc.model, "Chewing") == true then
		local phase = (2 * math.pi * CHOMP_RATE * clock) % (2 * math.pi)
		return DinoCars.jawTurn({ phase = phase, size = DinoLegs.reach(math.huge), flying = 0 })
	end
	return DinoCars.jawTurn(npc.moves)
end

-- Calls as it starts to run or chase: live as its mode changes, in a replay
-- as the replay passes the change.
local function calls(npc: Npc, mode: any, watching: boolean)
	if watching then
		local change, from = ReplayWorld.lastChange(npc.model, "Mode")
		if
			change
			and CALLS[change.value] ~= nil
			and CALLS[change.value] == from
			and #ReplayWorld.passed(npc.model, "Mode") > 0
		then
			npc.call:Play()
		end
	elseif mode ~= npc.lastMode and CALLS[mode] ~= nil and CALLS[mode] == npc.lastMode then
		npc.call:Play()
	end
	npc.lastMode = mode
end

-- Thuds as each foot comes down: every half stride while it walks, louder
-- the bigger its stride.
local function steps(npc: Npc, clock: number)
	local moves = npc.moves
	local footfall = math.floor(moves.phase / math.pi)
	if footfall ~= npc.footfall then
		npc.footfall = footfall
		if moves.size >= STEP_FROM and clock - npc.steppedAt >= STEP_GAP then
			npc.steppedAt = clock
			npc.step.Volume = SOUNDS.Step.Volume * math.clamp(moves.size / DinoLegs.reach(math.huge), 0.3, 1)
			npc.step:Play()
		end
	end
end

local function remove(model: Model)
	local npc = npcs[model]
	if npc then
		npc.folder:Destroy()
		npcs[model] = nil
	end
end

for _, model in CollectionService:GetTagged("DinoNpc") do
	if model:IsA("Model") then
		task.spawn(add, model)
	end
end
CollectionService:GetInstanceAddedSignal("DinoNpc"):Connect(function(model: Instance)
	if model:IsA("Model") then
		add(model)
	end
end)
CollectionService:GetInstanceRemovedSignal("DinoNpc"):Connect(function(model: Instance)
	if model:IsA("Model") then
		remove(model)
	end
end)

RunService.RenderStepped:Connect(function(dt: number)
	local camera = workspace.CurrentCamera
	local eye = if camera then camera.CFrame.Position else Vector3.zero
	local parts: { BasePart } = {}
	local frames: { CFrame } = {}
	local watching = ReplayWorld.isWatching()
	local clock = ReplayWorld.time()
	local tailTurn = DinoCars.tailTurn(clock)
	for model, npc in npcs do
		if model.Parent == nil then
			remove(model)
			continue
		end
		-- The :dino command can put the park away; the drawing goes with it.
		local shown = model:IsDescendantOf(workspace)
		if (npc.folder.Parent ~= nil) ~= shown then
			npc.folder.Parent = if shown then looks else nil
		end
		if not shown then
			continue
		end
		local mode = ReplayWorld.attribute(model, "Mode")
		calls(npc, mode, watching)
		local goal = target(npc)
		local last = npc.shown
		if last and (goal.Position - last.Position).Magnitude > Tuning.Replay.Jump then
			last = goal
		end
		local at = if last then last:Lerp(goal, 1 - math.exp(-SMOOTH * dt)) else goal
		npc.shown = at
		-- Its legs step as its car's would at its speed, not slowed by its
		-- size, so a walk still shows a stride and a run a full one.
		local speed = if last and dt > 0 then (at.Position - last.Position):Dot(at.LookVector) / dt else 0
		DinoLegs.step(npc.moves, speed, false, dt)
		steps(npc, clock)
		if npc.drawn and (at.Position - eye).Magnitude > DRAW_DISTANCE then
			continue
		end
		npc.drawn = true
		local body = at * CFrame.Angles(0, 0, rock(npc, mode, clock, watching)) * CFrame.new(0, npc.lift, 0)
		local jaw = jawTurn(npc, clock)
		for _, piece in npc.pieces do
			local frame = body * piece.offset
			local pivot = piece.at
			if pivot then
				local turn = if piece.swing == "tail"
					then tailTurn
					elseif piece.swing == "jaw" then jaw
					else CFrame.Angles(DinoLegs.angle(npc.moves, piece.leg or ""), 0, 0)
				frame = body * pivot * turn * pivot:Inverse() * piece.offset
			end
			table.insert(parts, piece.part)
			table.insert(frames, frame)
		end
	end
	if #parts > 0 then
		workspace:BulkMoveTo(parts, frames, Enum.BulkMoveMode.FireCFrameChanged)
	end
end)
