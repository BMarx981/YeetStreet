--!strict
-- CurvedWall (ModuleScript) -> ServerScriptService.Pieces.CurvedWall
-- Reusable curved wall pieces for building parks: quarter pipes, lean-back
-- walls, half pipes, swept corners, and bowls. The cross section comes from
-- CurveProfile; this module builds it from anchored planks inside a Model whose
-- pivot is the piece's base, so a piece moves as one. A wall can also carry a
-- glass pane standing straight up from the top edge of its curve, to stop
-- cars flying over it.
--
-- A `base` CFrame sits on the ground on the line where the curve starts, with
-- its LookVector pointing the way the wall rises. Its RightVector runs along
-- the wall.

local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local CurveProfile = require(ReplicatedStorage.CurveProfile)

local CurvedWall = {}

-- Engine limit on a part's size along any axis.
local MAX_PART = 2048
-- Planks are this much longer than their chord so the seams stay closed.
local OVERLAP = 0.4

local DEFAULT_COLOR = Color3.fromRGB(150, 154, 162)

-- A glass pane on the top edge of the curve, rising to `height` above the
-- wall's base, its face toward the ground in line with the edge.
export type Pane = {
	height: number,
	thickness: number,
	color: Color3,
	transparency: number,
}

export type Options = {
	radius: number,
	endAngle: number, -- degrees: 90 is a quarter pipe, past 90 leans back
	steps: number, -- planks from bottom to top
	thickness: number,
	color: Color3?,
	material: Enum.Material?,
	-- Where set, the curve stops at this height and runs flat in to the top
	-- of the whole curve, for a wall lower than the curve.
	height: number?,
	-- Where set, the wall carries this pane. Not for a wall with `height`.
	pane: Pane?,
}

local function newModel(parent: Instance, name: string, pivot: CFrame): Model
	local model = Instance.new("Model")
	model.Name = name
	model.WorldPivot = pivot
	model.Parent = parent
	return model
end

local function profile(options: Options): { CurveProfile.Plank }
	if options.height then
		local depth = CurveProfile.extent(options.radius, options.endAngle)
		local points = CurveProfile.clip(options.radius, options.endAngle, options.steps, options.height, depth)
		return CurveProfile.toPlanks(points)
	end
	return CurveProfile.planks(options.radius, options.endAngle, options.steps)
end

local function buildPlank(parent: Instance, base: CFrame, plank: CurveProfile.Plank, width: number, options: Options)
	local part = Instance.new("Part")
	part.Name = "Plank"
	part.Anchored = true
	part.Size = Vector3.new(width, options.thickness, plank.length + OVERLAP)
	-- Tilting about X lifts the plank's far end; then drop it half its
	-- thickness so its top face lies on the curve.
	part.CFrame = base
		* CFrame.new(0, plank.up, -plank.out)
		* CFrame.Angles(plank.tilt, 0, 0)
		* CFrame.new(0, -options.thickness / 2, 0)
	part.Color = options.color or DEFAULT_COLOR
	part.Material = options.material or Enum.Material.Concrete
	part.TopSurface = Enum.SurfaceType.Smooth
	part.BottomSurface = Enum.SurfaceType.Smooth
	part.Parent = parent
end

-- `width` wide, centered on `base` along the wall.
local function buildPane(parent: Instance, base: CFrame, width: number, options: Options, pane: Pane)
	local out, up = CurveProfile.tip(options.radius, options.endAngle)
	local tall = pane.height - up
	local part = Instance.new("Part")
	part.Name = "Pane"
	part.Anchored = true
	part.Size = Vector3.new(width, tall, pane.thickness)
	part.CFrame = base * CFrame.new(0, up + tall / 2, -(out + pane.thickness / 2))
	part.Color = pane.color
	part.Material = Enum.Material.Glass
	part.Transparency = pane.transparency
	part.CastShadow = false
	-- Frictionless, so a car pressed against it by its jets still slides
	-- down instead of hanging there.
	part.CustomPhysicalProperties = PhysicalProperties.new(2.4, 0, 0.2, 100, 1)
	part.TopSurface = Enum.SurfaceType.Smooth
	part.BottomSurface = Enum.SurfaceType.Smooth
	-- CarSensor never counts glass as ground, so hitting it never ends a run.
	CollectionService:AddTag(part, "Glass")
	part.Parent = parent
end

-- A model for panes, sent to every client when it joins and never streamed
-- out: the driver's client runs the car's physics, and a car only hits glass
-- its client has.
local function paneModel(parent: Instance, pivot: CFrame): Model
	local model = newModel(parent, "Pane", pivot)
	model.ModelStreamingMode = Enum.ModelStreamingMode.Persistent
	return model
end

-- Calls `each` with the base and length of every piece of a straight run
-- `length` studs long, centered on `base`: one, or equal pieces where it is
-- longer than one part can be.
local function eachPiece(base: CFrame, length: number, each: (pieceBase: CFrame, pieceLength: number) -> ())
	local pieces = math.ceil(length / MAX_PART)
	local pieceLength = length / pieces
	for i = 1, pieces do
		each(base * CFrame.new((i - 0.5) * pieceLength - length / 2, 0, 0), pieceLength)
	end
end

-- The pane alone along a straight run of wall, for a wall already built.
function CurvedWall.straightPane(parent: Instance, base: CFrame, length: number, options: Options, pane: Pane): Model
	local model = paneModel(parent, base)
	eachPiece(base, length, function(pieceBase, pieceLength)
		buildPane(model, pieceBase, pieceLength, options, pane)
	end)
	return model
end

-- The pane alone along a corner of wall (see corner), for a wall already
-- built. Each slice is as wide as its outer face, so neighbors close up.
function CurvedWall.cornerPane(
	parent: Instance,
	pivot: CFrame,
	turnRadius: number,
	turnAngle: number,
	slices: number,
	options: Options,
	pane: Pane
): Model
	local model = paneModel(parent, pivot)
	local out = CurveProfile.tip(options.radius, options.endAngle)
	local sliceAngle = turnAngle / slices
	local width = CurveProfile.sliceLength(turnRadius + out + pane.thickness, sliceAngle)
	for i = 1, slices do
		local base = pivot * CFrame.Angles(0, math.rad(sliceAngle * (i - 0.5)), 0) * CFrame.new(0, 0, -turnRadius)
		buildPane(model, base, width, options, pane)
	end
	return model
end

-- A straight run of wall `length` studs long, centered on `base`. Longer than
-- one part can be, it is split into equal pieces.
function CurvedWall.straight(parent: Instance, base: CFrame, length: number, options: Options): Model
	local model = newModel(parent, "CurvedWall", base)
	local planks = profile(options)
	eachPiece(base, length, function(pieceBase, pieceLength)
		for _, plank in planks do
			buildPlank(model, pieceBase, plank, pieceLength, options)
		end
	end)
	if options.pane then
		CurvedWall.straightPane(model, base, length, options, options.pane)
	end
	return model
end

-- The wall swept around `pivot`'s up axis, `turnRadius` studs from the pivot
-- to the base line. It starts rising along the pivot's LookVector and turns
-- left (counterclockwise seen from above) by `turnAngle` degrees in `slices`
-- slices. The wall rises away from the pivot, as on the inside of a bowl.
function CurvedWall.corner(
	parent: Instance,
	pivot: CFrame,
	turnRadius: number,
	turnAngle: number,
	slices: number,
	options: Options
): Model
	local model = newModel(parent, "CurvedCorner", pivot)
	local planks = profile(options)
	local sliceAngle = turnAngle / slices
	for i = 1, slices do
		local base = pivot * CFrame.Angles(0, math.rad(sliceAngle * (i - 0.5)), 0) * CFrame.new(0, 0, -turnRadius)
		for _, plank in planks do
			buildPlank(model, base, plank, CurveProfile.sliceLength(turnRadius + plank.out, sliceAngle), options)
		end
	end
	if options.pane then
		CurvedWall.cornerPane(model, pivot, turnRadius, turnAngle, slices, options, options.pane)
	end
	return model
end

-- The wall swept around the outside of a corner, such as a building's: it
-- rises toward `pivot` from `turnRadius` out, so its top meets the corner's
-- edge. It starts out along the pivot's LookVector and turns left by
-- `turnAngle` degrees in `slices` slices. Each plank is as wide as its slice
-- at its outer, lower end, so neighbors overlap a little instead of leaving
-- gaps.
function CurvedWall.outside(
	parent: Instance,
	pivot: CFrame,
	turnRadius: number,
	turnAngle: number,
	slices: number,
	options: Options
): Model
	local model = newModel(parent, "OutsideCorner", pivot)
	local planks = profile(options)
	local sliceAngle = turnAngle / slices
	for i = 1, slices do
		local base = pivot
			* CFrame.Angles(0, math.rad(sliceAngle * (i - 0.5)), 0)
			* CFrame.new(0, 0, -turnRadius)
			* CFrame.Angles(0, math.pi, 0)
		for _, plank in planks do
			local outerEnd = turnRadius - (plank.out - plank.length / 2 * math.cos(plank.tilt))
			buildPlank(model, base, plank, CurveProfile.sliceLength(outerEnd, sliceAngle), options)
		end
	end
	return model
end

-- Two straight walls facing each other across `width` studs of flat floor,
-- one rising along `center`'s LookVector and one behind it. They run
-- `length` studs along its RightVector.
function CurvedWall.halfPipe(parent: Instance, center: CFrame, width: number, length: number, options: Options): Model
	local model = newModel(parent, "HalfPipe", center)
	for _, turn in { 0, math.pi } do
		CurvedWall.straight(model, center * CFrame.Angles(0, turn, 0) * CFrame.new(0, 0, -width / 2), length, options)
	end
	return model
end

-- A full ring of wall around `center`, with a flat floor `floorRadius` studs
-- across from the center to where the curve starts.
function CurvedWall.bowl(parent: Instance, center: CFrame, floorRadius: number, slices: number, options: Options): Model
	local model = CurvedWall.corner(parent, center, floorRadius, 360, slices, options)
	model.Name = "Bowl"
	return model
end

-- A ring of straight slope around `center`, rising toward it from
-- `outerRadius` in to `outerRadius - run`, `height` studs high, in `steps`
-- planks per slice. Drive up it from any side to reach what it rings. Each
-- plank is as wide as its slice at its outer end, so neighbors overlap a
-- little instead of leaving gaps.
function CurvedWall.berm(
	parent: Instance,
	center: CFrame,
	outerRadius: number,
	height: number,
	run: number,
	slices: number,
	steps: number,
	options: Options
): Model
	local model = newModel(parent, "Berm", center)
	local slope = math.atan2(height, run)
	local stepRun = run / steps
	local sliceAngle = 360 / slices
	for i = 1, slices do
		local spin = center * CFrame.Angles(0, math.rad(sliceAngle * (i - 0.5)), 0)
		for s = 1, steps do
			local fromEdge = (s - 0.5) * stepRun
			local distance = outerRadius - fromEdge
			local part = Instance.new("Part")
			part.Name = "Plank"
			part.Anchored = true
			part.Size = Vector3.new(
				CurveProfile.sliceLength(distance + stepRun / 2, sliceAngle),
				options.thickness,
				stepRun / math.cos(slope) + OVERLAP
			)
			-- Out from the center, turned to face it, tilted up the slope.
			part.CFrame = spin
				* CFrame.new(0, fromEdge * math.tan(slope), -distance)
				* CFrame.Angles(0, math.pi, 0)
				* CFrame.Angles(slope, 0, 0)
				* CFrame.new(0, -options.thickness / 2, 0)
			part.Color = options.color or DEFAULT_COLOR
			part.Material = options.material or Enum.Material.Concrete
			part.TopSurface = Enum.SurfaceType.Smooth
			part.BottomSurface = Enum.SurfaceType.Smooth
			part.Parent = model
		end
	end
	return model
end

-- Fills the space under every plank of a piece down to `floorY` with blocks,
-- so it is a solid ramp that no car can drive underneath. Each block stops
-- just below its plank's lowest edge, so it never pokes through the surface.
-- Planks too steep to have anything under them are skipped.
function CurvedWall.fill(piece: Model, floorY: number, options: Options)
	for _, plank in piece:GetDescendants() do
		if not (plank:IsA("BasePart") and plank.Name == "Plank") then
			continue
		end
		local look = plank.CFrame.LookVector
		local tilt = math.asin(math.clamp(look.Y, -1, 1))
		local depth = plank.Size.Z * math.cos(tilt)
		local lowest = plank.Position.Y
			- plank.Size.Y / 2 * math.cos(tilt)
			- plank.Size.Z / 2 * math.abs(math.sin(tilt))
		local height = lowest - floorY - 0.1
		if depth < 0.5 or height < 0.5 then
			continue
		end
		local center = Vector3.new(plank.Position.X, floorY + height / 2, plank.Position.Z)
		local part = Instance.new("Part")
		part.Name = "Fill"
		part.Anchored = true
		part.Size = Vector3.new(plank.Size.X, height, depth)
		part.CFrame = CFrame.lookAt(center, center + Vector3.new(look.X, 0, look.Z))
		part.Color = options.color or DEFAULT_COLOR
		part.Material = options.material or Enum.Material.Concrete
		part.Parent = plank.Parent
	end
end

return CurvedWall
