--!strict
-- LoadFlight (ModuleScript) -> ReplicatedFirst.LoadFlight
-- The loading screen's numbers and math. The car's flight is the progress
-- bar: it leaves the ramp at 0 and lands on the pad at 1. Progress comes
-- from the load stages that have finished, creeping forward inside a stage
-- so the car never hangs still, and never going back.
-- Lives in ReplicatedFirst with the LoadingScreen script, since
-- ReplicatedStorage (and Tuning) may not have reached the client yet.

local LoadFlight = {}

export type Stage = "Game" | "Save" | "Car"

-- How much of the flight each stage is worth: the place loading, the save
-- loading, and the player sitting in their own car.
LoadFlight.Weights = {
	Game = 0.6,
	Save = 0.2,
	Car = 0.2,
} :: { [Stage]: number }

-- While a stage loads, the car creeps up to this share of what is left.
LoadFlight.CreepShare = 0.5
-- Seconds for the creep to cover about two thirds of its share.
LoadFlight.CreepTime = 4
-- How fast the shown progress catches up with the goal, per second.
LoadFlight.CatchUp = 3
-- Closer than this to the goal, the shown progress jumps onto it.
LoadFlight.Snap = 0.005

LoadFlight.TipSeconds = 4
-- Longest tip, in characters, that fits one line on a phone.
LoadFlight.TipLength = 48
LoadFlight.SkipAfter = 5

export type InputKind = "Keys" | "Touch" | "Pad"

-- One list per input, in the same order, so a tip keeps its place if the
-- player switches input mid-load.
LoadFlight.Tips = {
	Keys = {
		"Hold SHIFT in the air to fire your jets",
		"Roll with Q and E for trick points",
		"Stuck? Press R to reset your car",
		"Crashes pay too. Smash into stuff!",
		"Upgrade Jets in the GARAGE to fly farther",
		"Rebirth to multiply your pay",
	},
	Touch = {
		"Hold JETS in the air to fire your jets",
		"Roll with ROLL < and > for trick points",
		"Stuck? Tap RESET to reset your car",
		"Crashes pay too. Smash into stuff!",
		"Upgrade Jets in the GARAGE to fly farther",
		"Rebirth to multiply your pay",
	},
	Pad = {
		"Hold A in the air to fire your jets",
		"Roll with LB and RB for trick points",
		"Stuck? Press Y to reset your car",
		"Crashes pay too. Smash into stuff!",
		"Upgrade Jets in the GARAGE to fly farther",
		"Rebirth to multiply your pay",
	},
} :: { [InputKind]: { string } }

-- Text made safe to show in a RichText label, where < and > would start a
-- tag (the touch roll tip names ROLL < and >).
function LoadFlight.escape(text: string): string
	local safe = string.gsub(text, "&", "&amp;")
	safe = string.gsub(safe, "<", "&lt;")
	safe = string.gsub(safe, ">", "&gt;")
	return safe
end

-- Which tips to show for UserInputService.PreferredInput, by its name.
function LoadFlight.kind(preferredInput: string): InputKind
	if preferredInput == "Touch" then
		return "Touch"
	elseif preferredInput == "Gamepad" then
		return "Pad"
	end
	return "Keys"
end
LoadFlight.GiveUpAfter = 20

-- The share of the flight the finished stages are worth.
function LoadFlight.done(stages: { [Stage]: boolean }): number
	local total = 0
	for stage, weight in LoadFlight.Weights do
		if stages[stage] then
			total += weight
		end
	end
	return total
end

-- Where the car is headed: the finished stages plus a creep that grows
-- with the seconds since the last stage finished. Only lands once every
-- stage is done.
function LoadFlight.goal(done: number, sinceStage: number): number
	if done >= 1 - 1e-9 then
		return 1
	end
	local creep = LoadFlight.CreepShare * (1 - math.exp(-sinceStage / LoadFlight.CreepTime))
	return done + (1 - done) * creep
end

-- The shown progress after dt seconds of chasing the goal.
function LoadFlight.step(shown: number, goal: number, dt: number): number
	if goal <= shown then
		return shown
	end
	local nextShown = shown + (goal - shown) * (1 - math.exp(-dt * LoadFlight.CatchUp))
	if goal - nextShown <= LoadFlight.Snap then
		return goal
	end
	return nextShown
end

-- The car's spot on an arc `width` across and `height` tall, measured from
-- the ramp's lip with up as positive, and its tilt in degrees (Roblox
-- rotation, clockwise, so nose up is negative).
function LoadFlight.arc(progress: number, width: number, height: number): (number, number, number)
	local p = math.clamp(progress, 0, 1)
	local x = p * width
	local y = 4 * height * p * (1 - p)
	local slope = 4 * height * (1 - 2 * p) / width
	return x, y, -math.deg(math.atan(slope))
end

-- Which of `count` tips shows `elapsed` seconds in, or nil with no tips.
function LoadFlight.tip(elapsed: number, count: number): number?
	if count <= 0 then
		return nil
	end
	return math.floor(elapsed / LoadFlight.TipSeconds) % count + 1
end

function LoadFlight.showSkip(elapsed: number): boolean
	return elapsed >= LoadFlight.SkipAfter
end

function LoadFlight.timedOut(elapsed: number): boolean
	return elapsed >= LoadFlight.GiveUpAfter
end

return LoadFlight
