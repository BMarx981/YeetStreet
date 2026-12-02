--!strict
-- DinoGrazers (ModuleScript) -> ServerScriptService.Parks.DinoGrazers
-- Runs one of Dino Valley's plant eater NPCs on the server, which owns where
-- it is. Each Heartbeat it steps the brain (Grazer) with every car in
-- workspace.Cars as the server sees it, and moves the NPC there.
--
-- The server moves only one invisible part, Root, on the ground under the
-- NPC's middle, facing its way. The model is tagged DinoNpc, with its Look
-- attribute naming the dino car it looks like and its Mode attribute the
-- brain's mode. Each client draws it from those (DinoNpcLook).
--
-- A car that crashes into it (DinoHits) makes it stumble, then run from that
-- car, and pays like a palm tree if the car was on a run in the air.
-- Numbers are in Tuning.Dino.Grazers.

local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Grazer = require(ReplicatedStorage.Grazer)
local Rex = require(ReplicatedStorage.Rex)
local Rng = require(ReplicatedStorage.Rng)
local Tuning = require(ReplicatedStorage.Tuning)
local DinoHits = require(script.Parent.DinoHits)

local G: Grazer.Tuning = Tuning.Dino.Grazers :: any

local DinoGrazers = {}

-- Starts the NPC that looks like the dino car `look` in `model`, at x, z
-- facing `heading`, picking where to roam from `seed`, with the body `hit`
-- that cars crash into.
function DinoGrazers.start(
	model: Model,
	territory: Rex.Territory,
	look: string,
	x: number,
	z: number,
	heading: number,
	seed: number,
	hit: DinoHits.Hit
)
	local root = Instance.new("Part")
	root.Name = "Root"
	root.Anchored = true
	root.CanCollide = false
	root.CanQuery = false
	root.CanTouch = false
	root.Transparency = 1
	root.Size = Vector3.one
	root.Parent = model
	model.PrimaryPart = root
	model:SetAttribute("Look", look)
	CollectionService:AddTag(model, "DinoNpc")

	local s = Grazer.new(x, z, heading)
	local rng = Rng.new(seed)
	local carsFolder = workspace:WaitForChild("Cars")
	local crashes = DinoHits.new(hit, territory.floor)
	local function place()
		root.CFrame = CFrame.new(s.x, territory.floor, s.z) * CFrame.Angles(0, s.heading, 0)
		if model:GetAttribute("Mode") ~= s.mode then
			model:SetAttribute("Mode", s.mode)
		end
	end
	place()

	RunService.Heartbeat:Connect(function(dt: number)
		-- While the park is put away (the :dino admin command) it stands still.
		if not model:IsDescendantOf(workspace) then
			return
		end
		local cars: { Rex.Car } = {}
		for _, car in carsFolder:GetChildren() do
			local hull = if car:IsA("Model") then car.PrimaryPart else nil
			if hull then
				local p, v = hull.Position, hull.AssemblyLinearVelocity
				table.insert(cars, { id = car, x = p.X, y = p.Y, z = p.Z, vx = v.X, vy = v.Y, vz = v.Z })
			end
		end
		Grazer.step(s, cars, territory, rng, dt, G)
		for _, car in crashes(s.x, s.z, s.heading, dt) do
			Grazer.hit(s, car)
		end
		place()
	end)
end

return DinoGrazers
