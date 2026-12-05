--!strict
-- Ambience (ModuleScript) -> ReplicatedStorage.Ambience
-- How loud a park's background loop is for a camera at a height above the
-- ground, like Downtown's city sound (Tuning.ParkSounds): full up to
-- Height.Full, then fading evenly to Height.Least of it by Height.Quiet and
-- staying there above it.

local Ambience = {}

export type Height = {
	Full: number, -- studs above the ground heard at full volume
	Quiet: number, -- studs above the ground where it is quietest
	Least: number, -- share of the volume heard at Quiet and above
}

function Ambience.heightShare(height: number, H: Height): number
	if height <= H.Full then
		return 1
	end
	if height >= H.Quiet then
		return H.Least
	end
	local t = (height - H.Full) / (H.Quiet - H.Full)
	return 1 + (H.Least - 1) * t
end

return Ambience
