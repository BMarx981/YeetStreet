--!strict
-- ForcefieldHit (ModuleScript) -> ReplicatedStorage.ForcefieldHit
-- How big and bright the red burst on the edge glass is for a hit of a
-- given strength (the car's sudden change in speed, studs per second, as
-- CarSensor measures it). Harder hits spread further and glow brighter, up
-- to FullStrength. Numbers are in Tuning.TestPark.Glass.Burst.

export type Tuning = {
	MinStrength: number,
	FullStrength: number,
	MinRadius: number,
	MaxRadius: number,
	MinOpacity: number,
	MaxOpacity: number,
}

export type Burst = {
	radius: number, -- studs the burst spreads from the point of impact
	opacity: number, -- 0 to 1, how solid it starts
}

local ForcefieldHit = {}

function ForcefieldHit.burst(strength: number, T: Tuning): Burst
	local power = math.clamp((strength - T.MinStrength) / (T.FullStrength - T.MinStrength), 0, 1)
	return {
		radius = T.MinRadius + (T.MaxRadius - T.MinRadius) * power,
		opacity = T.MinOpacity + (T.MaxOpacity - T.MinOpacity) * power,
	}
end

return ForcefieldHit
