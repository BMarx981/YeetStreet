--!strict
-- DinoBones (ModuleScript) -> ServerScriptService.Parks.DinoBones
-- The bones hidden around Dino Valley's lagoon (LagoonBones): under ferns,
-- on the river's bed and on the lake's bed. Each is an invisible box with a
-- bone's look inside, like a bone rain bone (DinoWeather), lying on the
-- ground there, only for looks and for the server's check.
--
-- Every player grabs each bone once, and it is back for them Respawn seconds
-- later; nobody else's grab takes it from them. Each Heartbeat the server
-- checks every car in the lagoon, its hull grown by Tuning.BonePickup.Reach
-- like bone rain, and every player on foot there, against the bones, and
-- pays its owner a bone for each one there for them (Garage.addBones). The
-- player's client hears it as a bone pickup (BonePickupEvent, BonePickup)
-- and is told which bone to hide until when (LagoonBoneTaken, LagoonBones).
-- Numbers are in Tuning.Dino.Lagoon.Bones.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local ServerScriptService = game:GetService("ServerScriptService")

local LagoonBones = require(ReplicatedStorage.LagoonBones)
local Tuning = require(ReplicatedStorage.Tuning)

local BONE_COLOR = Color3.fromRGB(220, 210, 180)
local BOX = Vector3.new(3, 1.5, 6) -- the invisible box the bone lies in
local SHAFT = 1
local KNOB = 1.8
local KNOB_GAP = 0.65 -- from the shaft's middle to each knob's
local ON_FOOT = Vector3.new(4, 6, 4) -- a player on foot reaches a bone in this box round their root

local DinoBones = {}

local function piece(box: BasePart, shape: Enum.PartType, size: Vector3, offset: CFrame)
	local part = Instance.new("Part")
	part.Name = "Look"
	part.Shape = shape
	part.Size = size
	part.CFrame = box.CFrame * offset
	part.Color = BONE_COLOR
	part.Material = Enum.Material.SmoothPlastic
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.Parent = box
end

-- A bone lying at `at`, turned `turn` radians, the `index`th.
local function bone(parent: Instance, at: Vector3, turn: number, index: number): Part
	local box = Instance.new("Part")
	box.Name = "LagoonBone"
	box.Size = BOX
	box.CFrame = CFrame.new(at + Vector3.new(0, BOX.Y / 2, 0)) * CFrame.Angles(0, turn, 0)
	box.Transparency = 1
	box.Anchored = true
	box.CanCollide = false
	box.CanTouch = false
	box:SetAttribute("Index", index)
	local half = BOX.Z / 2 - KNOB / 2
	piece(box, Enum.PartType.Cylinder, Vector3.new(half * 2, SHAFT, SHAFT), CFrame.Angles(0, math.pi / 2, 0))
	for _, z in { -half, half } do
		for _, x in { -KNOB_GAP, KNOB_GAP } do
			piece(box, Enum.PartType.Ball, Vector3.one * KNOB, CFrame.new(x, 0, z))
		end
	end
	box.Parent = parent
	return box
end

-- Lays the bones at `spots` (world X and Z, with the ground's height at
-- each from `ground`) in a model in `parent`, and starts the checks. `rect`
-- is the lagoon in the world, where cars are checked.
function DinoBones.start(
	parent: Instance,
	spots: { LagoonBones.Spot },
	ground: (x: number, z: number) -> number,
	rect: { MinX: number, MaxX: number, MinZ: number, MaxZ: number }
)
	-- Only here, not with the requires above: ParkFreeze requires the park's
	-- modules in Edit, where the save module must never load.
	local Garage = require(ServerScriptService.Garage)
	local B = Tuning.Dino.Lagoon.Bones
	local model = Instance.new("Model")
	model.Name = "LagoonBones"
	-- Persistent, so a client can always find a bone to hide by its Index.
	model.ModelStreamingMode = Enum.ModelStreamingMode.Persistent
	local random = Random.new(B.Seed)
	for index, spot in spots do
		bone(model, Vector3.new(spot.X, ground(spot.X, spot.Z), spot.Z), random:NextNumber(0, 2 * math.pi), index)
	end
	model.Parent = parent

	local taken = Instance.new("RemoteEvent")
	taken.Name = "LagoonBoneTaken"
	taken.Parent = ReplicatedStorage
	local pickup = ReplicatedStorage:FindFirstChild("BonePickupEvent")

	-- When each player last grabbed each bone (os.clock).
	local grabbed: { [Player]: { [number]: number } } = {}
	Players.PlayerRemoving:Connect(function(player: Player)
		grabbed[player] = nil
	end)

	local overlap = OverlapParams.new()
	overlap.FilterType = Enum.RaycastFilterType.Include
	overlap.FilterDescendantsInstances = { model }

	local function inLagoon(p: Vector3): boolean
		return p.X >= rect.MinX and p.X <= rect.MaxX and p.Z >= rect.MinZ and p.Z <= rect.MaxZ
	end

	local function grab(player: Player, frame: CFrame, size: Vector3)
		local now = os.clock()
		for _, part in workspace:GetPartBoundsInBox(frame, size, overlap) do
			local index = part:GetAttribute("Index")
			if part.Name ~= "LagoonBone" or typeof(index) ~= "number" then
				continue
			end
			local mine = grabbed[player]
			if not mine then
				mine = {}
				grabbed[player] = mine
			end
			if LagoonBones.ready(mine[index], now, B :: any) then
				mine[index] = now
				Garage.addBones(player, 1, "LagoonBone")
				if pickup and pickup:IsA("RemoteEvent") then
					pickup:FireClient(player)
				end
				taken:FireClient(player, index, B.Respawn)
			end
		end
	end

	RunService.Heartbeat:Connect(function()
		if not model:IsDescendantOf(workspace) then
			return
		end
		local cars = workspace:FindFirstChild("Cars")
		for _, car in if cars then cars:GetChildren() else {} do
			local userId = car:GetAttribute("OwnerUserId")
			local hull = car:FindFirstChild("Hull")
			local player = if typeof(userId) == "number" then Players:GetPlayerByUserId(userId) else nil
			if player and hull and hull:IsA("BasePart") and inLagoon(hull.Position) then
				grab(player, hull.CFrame, hull.Size + Tuning.BonePickup.Reach * 2)
			end
		end
		for _, player in Players:GetPlayers() do
			local character = player.Character
			local humanoid = character and character:FindFirstChildOfClass("Humanoid")
			local root = character and character:FindFirstChild("HumanoidRootPart")
			if
				humanoid
				and humanoid.Health > 0
				and humanoid.SeatPart == nil
				and root
				and root:IsA("BasePart")
				and inLagoon(root.Position)
			then
				grab(player, root.CFrame, ON_FOOT)
			end
		end
	end)
end

return DinoBones
