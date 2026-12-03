--!strict
-- ReplayRecorder (ModuleScript) -> StarterPlayerScripts.ReplayRecorder
-- Records the local player's car onto a ReplayTape and keeps the clips of its
-- last few flights (Tuning.Replay.Keep), for the replay to play, through
-- wrecks and car changes. CarController tells it when the car changes (start,
-- stop) and, each physics step, where the car is and whether it is in the air
-- or on a run (step).
--
-- The clip is cut Tail seconds after the flight ends (ReplayTape.due), or at
-- once if the car goes first (a wreck, reset, or exit), so it never shows the
-- next car. A flight still in the air when the car goes, as in a wreck, ends
-- there.
--
-- A replay carries the car's attributes (CarParts) as they were at the start
-- of its clip, so the replay can build the same car. Broken<Slot> counts are
-- those from before the clip; the clip's marks say when the rest broke off.
-- The clip's flips say when the jets burned (JetsBurning), the brake lights
-- glowed (Braking), lava set the car on fire (Burning), a tornado carried
-- it (Riding, while its Tornado attribute is set), and the car wrecked
-- (Wrecked, from ReplicatedStorage.CarWrecked naming this car). Its bursts
-- say when and how hard the car hit the edge glass (burst, from
-- CarController).
-- The attributes are copied as they change rather than read at the cut, since
-- by then a wrecked car is gone. It also carries the server's time at the
-- start of the clip and what ReplayWorld recorded over it, so the world can
-- be drawn as it was then.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local CarParts = require(ReplicatedStorage.CarParts)
local ReplayTape = require(ReplicatedStorage.ReplayTape)
local Tuning = require(ReplicatedStorage.Tuning)
local ReplayWorld = require(script.Parent.ReplayWorld)

local R = Tuning.Replay

-- The car's attributes that light something on it, flipped on the tape.
local SWITCHES = { "JetsBurning", "Braking", "Burning" }

export type Replay = {
	clip: ReplayTape.Clip<CFrame>,
	look: { [string]: any }, -- the car's attributes at the start of the clip
	serverStart: number, -- the server's time at the start of the clip
	world: ReplayWorld.World, -- creatures and the like over the clip
	car: string, -- the car's name, which the server's creatures go by
	airtime: number, -- seconds the flight was in the air
}

local ReplayRecorder = {}

local tape: ReplayTape.Tape<CFrame> = ReplayTape.new()
local look: { [string]: any } = {}
local carName = ""
local connections: { RBXScriptConnection } = {}
local recent: { Replay } = {}

local function cut(window: ReplayTape.Window?)
	if not window then
		return
	end
	local clip = ReplayTape.cut(tape, window.from, window.to)
	if not clip then
		return
	end
	local before = table.clone(look)
	for slot, count in ReplayTape.broken(clip, clip.duration) do
		local attribute = CarParts.brokenAttribute(slot)
		local now = before[attribute]
		before[attribute] = math.max((if typeof(now) == "number" then now else 0) - count, 0)
	end
	-- The tape runs on os.clock.
	local serverStart = clip.start + workspace:GetServerTimeNow() - os.clock()
	ReplayTape.remember(recent, {
		clip = clip,
		look = before,
		serverStart = serverStart,
		car = carName,
		airtime = window.airtime,
		world = ReplayWorld.cut(window.from, window.to, clip.start),
	}, R.Keep)
end

-- Starts recording `model`, the car the local player just got into.
function ReplayRecorder.start(model: Model)
	ReplayRecorder.stop()
	tape = ReplayTape.new()
	look = model:GetAttributes()
	carName = model.Name
	for _, switch in SWITCHES do
		if look[switch] == true then
			ReplayTape.flip(tape, os.clock(), switch, true)
		end
	end
	if look.Tornado ~= nil then
		ReplayTape.flip(tape, os.clock(), "Riding", true)
	end
	table.insert(
		connections,
		model.AttributeChanged:Connect(function(attribute: string)
			local value = model:GetAttribute(attribute)
			if table.find(SWITCHES, attribute) then
				ReplayTape.flip(tape, os.clock(), attribute, value == true)
			elseif attribute == "Tornado" then
				ReplayTape.flip(tape, os.clock(), "Riding", value ~= nil)
			end
			for _, slot in CarParts.Slots do
				if attribute == CarParts.brokenAttribute(slot) then
					local was = look[attribute]
					local more = (if typeof(value) == "number" then value else 0)
						- (if typeof(was) == "number" then was else 0)
					for _ = 1, more do
						ReplayTape.mark(tape, os.clock(), slot)
					end
				end
			end
			look[attribute] = value
		end)
	)
	local wrecked = ReplicatedStorage:FindFirstChild("CarWrecked")
	if wrecked and wrecked:IsA("RemoteEvent") then
		table.insert(
			connections,
			wrecked.OnClientEvent:Connect(function(_position: any, car: any)
				if car == model then
					ReplayTape.flip(tape, os.clock(), "Wrecked", true)
				end
			end)
		)
	end
end

-- Stops recording the car, cutting the last flight's clip if it was waiting.
function ReplayRecorder.stop()
	local now = os.clock()
	ReplayTape.fly(tape, now, false, R)
	cut(ReplayTape.due(tape, now, true))
	for _, connection in connections do
		connection:Disconnect()
	end
	table.clear(connections)
end

-- Notes that the car just hit the edge glass `strength` hard, for the
-- replay's forcefield burst (ForcefieldBurst).
function ReplayRecorder.burst(strength: number)
	ReplayTape.burst(tape, os.clock(), strength)
end

-- Records this physics step. `flying` is whether the car is in the air or on
-- a run, such as riding a rail.
function ReplayRecorder.step(hull: BasePart, flying: boolean)
	local now = os.clock()
	ReplayTape.record(tape, now, hull.CFrame, R)
	ReplayWorld.record(now)
	ReplayTape.fly(tape, now, flying, R)
	cut(ReplayTape.due(tape, now, false))
end

-- The last few flights' replays, oldest first.
function ReplayRecorder.recent(): { Replay }
	return recent
end

-- The last flight's replay, nil until one has ended and its clip was cut.
function ReplayRecorder.last(): Replay?
	return recent[#recent]
end

return ReplayRecorder
