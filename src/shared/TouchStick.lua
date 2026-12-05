--!strict
-- TouchStick (ModuleScript) -> ReplicatedStorage.TouchStick
-- The phone's thumbstick: where the thumb is from the stick's middle, in
-- screen pixels, as steer and pitch. Pure, see InputAxes. Values live in
-- Tuning.Touch.
--
-- Pitch reads screen up as positive, the same as the gamepad's Thumbstick1,
-- so Controls can feed it to pitch the same way.

local InputAxes = require("./InputAxes")

local TouchStick = {}

-- Same fields as Tuning.Touch, declared here so this module needs no require.
export type Tuning = {
	StickRadius: number, -- how far the thumb moves from the middle for a full push
	StickDeadzone: number, -- share of StickRadius that reads nothing
}

-- Steer (right positive) and pitch (up positive) for a thumb `dx`, `dy`
-- pixels from the stick's middle, screen y down. Past the edge reads the same
-- as on the edge in that direction.
function TouchStick.axes(dx: number, dy: number, tuning: Tuning): (number, number)
	local x = dx / tuning.StickRadius
	local y = -dy / tuning.StickRadius
	local length = math.sqrt(x * x + y * y)
	if length > 1 then
		x /= length
		y /= length
	end
	return InputAxes.deadzone(x, tuning.StickDeadzone), InputAxes.deadzone(y, tuning.StickDeadzone)
end

return TouchStick
