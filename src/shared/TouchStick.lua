--!strict
-- TouchStick (ModuleScript) -> ReplicatedStorage.TouchStick
-- The phone's thumbstick: where the thumb is from the stick's middle, in
-- screen pixels, as steer and throttle. Pure, see InputAxes. Values live in
-- Tuning.Touch.
--
-- It works like W, A, S, and D. Sideways steers. Any push up is full gas and
-- any push down full brake, so straight left or right is A or D alone. In the
-- air the car turns throttle into nose down and up, as it does for W and S.

local InputAxes = require("./InputAxes")

local TouchStick = {}

-- Same fields as Tuning.Touch, declared here so this module needs no require.
export type Tuning = {
	StickRadius: number, -- how far the thumb moves from the middle for a full push
	StickDeadzone: number, -- share of StickRadius that reads nothing, each way
}

-- Steer (right positive) and throttle (1 gas, -1 brake, 0 neither) for a
-- thumb `dx`, `dy` pixels from the stick's middle, screen y down. Past the
-- edge reads the same as on the edge in that direction. The deadzone up and
-- down leaves a band around straight sideways that only steers.
function TouchStick.axes(dx: number, dy: number, tuning: Tuning): (number, number)
	local x = dx / tuning.StickRadius
	local y = -dy / tuning.StickRadius
	local length = math.sqrt(x * x + y * y)
	if length > 1 then
		x /= length
		y /= length
	end
	return InputAxes.deadzone(x, tuning.StickDeadzone), math.sign(InputAxes.deadzone(y, tuning.StickDeadzone))
end

return TouchStick
