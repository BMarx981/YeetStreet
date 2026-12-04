--!strict
-- Wading (ModuleScript) -> ReplicatedStorage.Wading
-- How water treats a car, from how deep its hull's middle is under the
-- water's top (Lagoon.depthAt). share says how much of the car is in: none
-- with the middle Soak / 2 above the top, all of it Soak / 2 below. In the
-- water it is held up (Lift, a share of gravity) and dragged back, harder up
-- and down (RiseDrag) than along (Drag), so it sinks slowly and hops float.
-- Its top speed and jets shrink toward their TopSpeed and Jets shares.
-- Going in fast splashes, and running along partly in throws spray.
-- Pure, see InputAxes. Numbers are in Tuning.Wading.

local Wading = {}

export type Tuning = {
	Soak: number, -- studs the hull's middle goes from dry to all the way in
	Lift: number, -- share of gravity the water holds up, all the way in
	Drag: number, -- per second, how fast the water takes speed along
	RiseDrag: number, -- per second, up and down
	TopSpeed: number, -- share of top speed left all the way in
	Jets: number, -- share of jet push left all the way in
	SplashSpeed: number, -- slower than this going in makes no splash
	SplashFull: number, -- going in this fast makes the biggest splash
	SprayRate: number, -- spray drops a second, flat out partly in
}

-- How much of the car is in the water, 0 to 1. `depth` is its middle under
-- the water's top (negative above it), nil where there is no water.
function Wading.share(depth: number?, T: Tuning): number
	if depth == nil then
		return 0
	end
	return math.clamp(depth / T.Soak + 0.5, 0, 1)
end

-- The water's push on the car, as acceleration, from its velocity.
function Wading.accel(
	vx: number,
	vy: number,
	vz: number,
	share: number,
	gravity: number,
	T: Tuning
): (number, number, number)
	if share <= 0 then
		return 0, 0, 0
	end
	return -share * T.Drag * vx, share * (T.Lift * gravity - T.RiseDrag * vy), -share * T.Drag * vz
end

-- `full` (top speed or jet push) with the car `share` in the water, where
-- all the way in leaves `under` of it.
function Wading.scale(full: number, share: number, under: number): number
	return full * (1 + (under - 1) * share)
end

-- How big a splash the car makes, 0 to 1, going from `before` to `share` in
-- at `speed`: none unless it just went in fast enough.
function Wading.splash(before: number, share: number, speed: number, T: Tuning): number
	if before > 0 or share <= 0 or speed < T.SplashSpeed then
		return 0
	end
	return math.min(speed / T.SplashFull, 1)
end

-- Spray drops a second off a car partly in the water at `speed`.
function Wading.spray(share: number, speed: number, T: Tuning): number
	if share <= 0 or share >= 1 then
		return 0
	end
	return T.SprayRate * math.min(speed / T.SplashFull, 1)
end

return Wading
