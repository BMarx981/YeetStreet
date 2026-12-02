--!strict
-- DinoHits (ModuleScript) -> ServerScriptService.Parks.DinoHits
-- Finds the cars crashing into one of Dino Valley's dino NPCs (DinoBump),
-- for the server code that runs it (Parks.DinoGrazers, Parks.DinoRex). Each
-- step it checks every car in workspace.Cars along its path since the last
-- step, skipping cars something holds (anchored), cars going slower than
-- Tuning.Dino.Grazers.HitSpeed (parked against it, or one it walks into),
-- and any car that hit this NPC within the last HitRest seconds, so one
-- crash counts once. Each crash goes out on ServerStorage.PropSmashed as a
-- "Dino" target, which ScoreService pays like a palm tree: only on a run, in
-- the air.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

local DinoBump = require(ReplicatedStorage.DinoBump)
local Tuning = require(ReplicatedStorage.Tuning)

local HIT_REST: number = Tuning.Dino.Grazers.HitRest
local HIT_SPEED: number = Tuning.Dino.Grazers.HitSpeed
local TARGET = "Dino"

local DinoHits = {}

-- An NPC's body, as in DinoBump.Body.
export type Hit = { Front: number, Back: number, Radius: number, Height: number }

-- Returns a check for one NPC with the body `hit` standing on `floor`: given
-- where the NPC is this step and how long the step was, it returns the cars
-- that crashed into it.
function DinoHits.new(hit: Hit, floor: number): (x: number, z: number, heading: number, dt: number) -> { Model }
	local carsFolder = workspace:WaitForChild("Cars")
	local last: { [Model]: Vector3 } = {}
	local restUntil: { [Model]: number } = {}
	return function(x: number, z: number, heading: number, dt: number): { Model }
		local body: DinoBump.Body = {
			x = x,
			z = z,
			heading = heading,
			floor = floor,
			Front = hit.Front,
			Back = hit.Back,
			Radius = hit.Radius,
			Height = hit.Height,
		}
		local now = os.clock()
		local seen: { [Model]: Vector3 } = {}
		local crashed: { Model } = {}
		for _, car in carsFolder:GetChildren() do
			local hull = if car:IsA("Model") then car.PrimaryPart else nil
			if hull and not hull.Anchored then
				local to = hull.Position
				local from = last[car] or to
				seen[car] = to
				if
					(restUntil[car] or 0) <= now
					and (to - from).Magnitude <= Tuning.Run.TeleportDistance
					and (to - from).Magnitude >= HIT_SPEED * dt
					and DinoBump.hits(body, from.X, from.Y, from.Z, to.X, to.Y, to.Z)
				then
					restUntil[car] = now + HIT_REST
					table.insert(crashed, car)
				end
			end
		end
		last = seen
		for car, endsAt in restUntil do
			if endsAt <= now then
				restUntil[car] = nil
			end
		end
		local propSmashed = ServerStorage:FindFirstChild("PropSmashed")
		for _, car in crashed do
			if propSmashed and propSmashed:IsA("BindableEvent") then
				propSmashed:Fire(car, TARGET)
			end
		end
		return crashed
	end
end

return DinoHits
