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
-- While its Mode attribute is "stumble" (a car crashed into it), it rocks
-- side to side on its feet, settling over Tuning.Dino.Grazers.StumbleTime.
-- Numbers are in Tuning.Dino.Grazers.

local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local DinoCars = require(ReplicatedStorage.DinoCars)
local DinoLegs = require(ReplicatedStorage.DinoLegs)
local Tuning = require(ReplicatedStorage.Tuning)

-- Unless its Scale attribute says otherwise.
local SCALE: number = Tuning.Dino.Grazers.Scale
local CHOMP_RATE: number = Tuning.Dino.Spino.Look.ChompRate
local STUMBLE_TIME: number = Tuning.Dino.Grazers.StumbleTime
-- Past this far from the camera an NPC is left where it was last drawn.
local DRAW_DISTANCE = 2000
-- How quickly it glides after the server's moves, per second, as the T-Rex
-- does (TRexLook).
local SMOOTH = 15
-- A stumble rocks it this far each way, this many times a second.
local STUMBLE_DEGREES = 14
local STUMBLE_RATE = 2.5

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
	stumbledAt: number?, -- when its stumble began, while it stumbles
}

local npcs: { [Model]: Npc } = {}

local function scaled(at: Vector3, scale: number): CFrame
	return CFrame.new(at * scale)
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
	for _, part in DinoCars.build(look, mesh, CFrame.identity, folder) do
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
		stumbledAt = nil,
	}
end

-- How far it rocks this frame, in radians: none unless it stumbles.
local function rock(npc: Npc): number
	if npc.model:GetAttribute("Mode") ~= "stumble" then
		npc.stumbledAt = nil
		return 0
	end
	local now = os.clock()
	local since = now - (npc.stumbledAt or now)
	npc.stumbledAt = npc.stumbledAt or now
	local fade = math.max(1 - since / STUMBLE_TIME, 0)
	return math.rad(STUMBLE_DEGREES) * fade * math.sin(2 * math.pi * STUMBLE_RATE * since)
end

-- Where its Root should be drawn this frame: at Root, or for a hunter where
-- its Head says.
local function target(npc: Npc): CFrame
	local head, headRest = npc.head, npc.headRest
	if head and headRest then
		return head.CFrame * headRest:Inverse()
	end
	return npc.root.CFrame
end

-- Its jaw's turn: chomping steadily while it chews, otherwise with its steps.
local function jawTurn(npc: Npc): CFrame
	if npc.model:GetAttribute("Chewing") == true then
		local phase = (2 * math.pi * CHOMP_RATE * os.clock()) % (2 * math.pi)
		return DinoCars.jawTurn({ phase = phase, size = DinoLegs.reach(math.huge), flying = 0 })
	end
	return DinoCars.jawTurn(npc.moves)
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
	local tailTurn = DinoCars.tailTurn(os.clock())
	for model, npc in npcs do
		if model.Parent == nil then
			remove(model)
			continue
		end
		local goal = target(npc)
		local last = npc.shown
		local at = if last then last:Lerp(goal, 1 - math.exp(-SMOOTH * dt)) else goal
		npc.shown = at
		-- Its legs step as its car's would at its speed, not slowed by its
		-- size, so a walk still shows a stride and a run a full one.
		local speed = if last and dt > 0 then (at.Position - last.Position):Dot(at.LookVector) / dt else 0
		DinoLegs.step(npc.moves, speed, false, dt)
		if (at.Position - eye).Magnitude > DRAW_DISTANCE then
			continue
		end
		local body = at * CFrame.Angles(0, 0, rock(npc)) * CFrame.new(0, npc.lift, 0)
		local jaw = jawTurn(npc)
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
