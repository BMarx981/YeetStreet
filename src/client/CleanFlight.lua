--!strict
-- CleanFlight (ModuleScript) -> StarterPlayerScripts.CleanFlight
-- The phone's clean flight mode: while the car is in the air on the phone
-- layout (UiStyle.compact), the timer chips, rebirth chip, and bones hide, the
-- top bar fades, and event banners wait for landing. Fuel, cash, the live
-- score, and trick popups stay.
--
-- It starts a moment into the air and ends a moment after landing
-- (Tuning.Layout.CleanFlight, Layout.stepFlying), so small hops don't make
-- the screen flicker. CarController steps it each frame while driving.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Layout = require(ReplicatedStorage.Layout)
local Tuning = require(ReplicatedStorage.Tuning)
local UiStyle = require(script.Parent.UiStyle)

local CleanFlight = {}

local state = Layout.FLYING_START
local on = false
local listeners: { (on: boolean) -> () } = {}

local function set(now: boolean)
	if now == on then
		return
	end
	on = now
	for _, listener in listeners do
		task.spawn(listener, now)
	end
end

-- Each frame while driving: whether the car is off the ground.
function CleanFlight.step(airborne: boolean, dt: number)
	state = Layout.stepFlying(state, airborne, dt, Tuning.Layout.CleanFlight)
	set(state.flying and UiStyle.compact())
end

-- Out of the car: everything comes back at once.
function CleanFlight.reset()
	state = Layout.FLYING_START
	set(false)
end

-- Whether clean flight mode is on.
function CleanFlight.active(): boolean
	return on
end

-- Calls `listener` with the new value whenever clean flight mode turns on or
-- off.
function CleanFlight.onChanged(listener: (on: boolean) -> ())
	table.insert(listeners, listener)
end

return CleanFlight
