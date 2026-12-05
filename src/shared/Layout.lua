--!strict
-- Layout (ModuleScript) -> ReplicatedStorage.Layout
-- Which screen layout the HUD uses. Pure, see InputAxes. Values live in
-- Tuning.Layout.
--
-- The phone layout keeps the right side clear for the touch buttons: the
-- rebirth chip and a short run card sit top middle, and the timer chips at
-- the top left. Tablets get it too, since the full run card covers their
-- JETS and GAS buttons. Computers get it only in a short window.
--
-- Also the drive pad's size on a touch screen (padScale), and when the
-- phone's clean flight mode is on (stepFlying).

local Layout = {}

-- Seconds the car must stay up before a flying state turns on, and stay down
-- before it turns off.
export type Delays = { On: number, Off: number }

-- Same fields as Tuning.Layout, declared here so this module needs no require.
export type Tuning = {
	CompactHeight: number, -- screens shorter than this, in pixels, get the phone layout
	PadHeight: number, -- screen height the drive pad's sizes are drawn for
	PadMaxScale: number, -- the drive pad never grows past this
	MinButton: number, -- points; the smallest drive button never shrinks under this
	CleanFlight: Delays,
}

-- Whether the car counts as flying, and how long the car's real state has
-- disagreed with that.
export type Flying = { flying: boolean, held: number }

Layout.FLYING_START = table.freeze({ flying = false, held = 0 }) :: Flying

-- Whether a screen gets the phone layout: any touch screen, and any screen
-- shorter than CompactHeight.
function Layout.compact(touch: boolean, height: number, tuning: Tuning): boolean
	return touch or height < tuning.CompactHeight
end

-- How much to scale the drive pad on a screen this tall. `smallest` is the
-- smallest button's size at scale 1, kept at least MinButton. `stack` is the
-- tallest column's height at scale 1, which must fit in the `room` it has;
-- fitting wins over MinButton.
function Layout.padScale(height: number, smallest: number, stack: number, room: number, tuning: Tuning): number
	local scale = math.min(height / tuning.PadHeight, tuning.PadMaxScale)
	scale = math.max(scale, tuning.MinButton / smallest)
	return math.min(scale, room / stack)
end

-- One frame of a flying state that follows `airborne` only after it has held
-- for delays.On seconds (going up) or delays.Off seconds (coming down), so
-- small hops and short touchdowns don't flip it. Returns a new state.
function Layout.stepFlying(state: Flying, airborne: boolean, dt: number, delays: Delays): Flying
	if airborne == state.flying then
		return if state.held == 0 then state else { flying = state.flying, held = 0 }
	end
	local held = state.held + dt
	if held >= (if airborne then delays.On else delays.Off) then
		return { flying = airborne, held = 0 }
	end
	return { flying = state.flying, held = held }
end

return Layout
