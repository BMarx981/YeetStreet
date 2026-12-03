--!strict
-- Layout (ModuleScript) -> ReplicatedStorage.Layout
-- Which screen layout the HUD uses. Pure, see InputAxes. Values live in
-- Tuning.Layout.
--
-- The phone layout keeps the right side clear for the touch buttons: the
-- rebirth chip and a short run card sit top middle, and the timer chips at
-- the top left. Tablets get it too, since the full run card covers their
-- JETS and GAS buttons. Computers get it only in a short window.

local Layout = {}

-- Same fields as Tuning.Layout, declared here so this module needs no require.
export type Tuning = {
	CompactHeight: number, -- screens shorter than this, in pixels, get the phone layout
}

-- Whether a screen gets the phone layout: any touch screen, and any screen
-- shorter than CompactHeight.
function Layout.compact(touch: boolean, height: number, tuning: Tuning): boolean
	return touch or height < tuning.CompactHeight
end

return Layout
