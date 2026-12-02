--!strict
-- TestPark (ModuleScript) -> ServerScriptService.TestPark
-- The M0 test site: flat ground, a runway, one curved launch ramp, and distance
-- boards past the lip. Cars drive toward -Z. Built once by WorldBootstrap.
-- The boards are tagged Knockable, so PropService knocks them over when a car
-- passes through.
--
-- The ramp is a chain of planks whose pitch steps from RampStartAngle to
-- RampEndAngle. The last PadPlanks carry a LaunchSpeed attribute; the driving
-- client reads it from its wheel raycasts and tops its speed up to that value
-- while on them. They also carry a RespawnCFrame at the back end of the
-- runway, where a reset or wreck puts a car that last launched here.

local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local CurveProfile = require(ReplicatedStorage.CurveProfile)
local Scrapyard = require(ReplicatedStorage.Scrapyard)
local Tuning = require(ReplicatedStorage.Tuning)
local CurvedWall = require(ServerScriptService.Pieces.CurvedWall)

local P = Tuning.TestPark

local TestPark = {}

local function block(
	parent: Instance,
	name: string,
	size: Vector3,
	cframe: CFrame,
	color: Color3,
	material: Enum.Material
): Part
	local part = Instance.new("Part")
	part.Name = name
	part.Anchored = true
	part.Size = size
	part.CFrame = cframe
	part.Color = color
	part.Material = material
	part.TopSurface = Enum.SurfaceType.Smooth
	part.BottomSurface = Enum.SurfaceType.Smooth
	part.Parent = parent
	return part
end

-- Hull center for spawn lane `index` (1-based, wraps). Faces -Z.
function TestPark.spawnCFrame(index: number): CFrame
	local lane = (index - 1) % P.SpawnLanes
	local x = (lane - (P.SpawnLanes - 1) / 2) * P.SpawnLaneSpacing
	return CFrame.new(x, P.SpawnHeight, P.SpawnZ)
end

local function buildRamp(parent: Instance): number
	local ramp = Instance.new("Folder")
	ramp.Name = "Ramp"
	ramp.Parent = parent

	local point = Vector3.new(0, 0, P.RampStartZ)
	for i = 1, P.RampPlanks do
		local t = (i - 1) / math.max(P.RampPlanks - 1, 1)
		local angle = math.rad(P.RampStartAngle + (P.RampEndAngle - P.RampStartAngle) * t)
		local dir = Vector3.new(0, math.sin(angle), -math.cos(angle))
		local mid = point + dir * (P.RampPlankLength / 2)
		local look = CFrame.lookAt(mid, mid + dir)
		local isPad = i > P.RampPlanks - P.PadPlanks

		-- Planks overlap a little so the seams between pitch steps stay closed.
		local plank = block(
			ramp,
			if isPad then "LaunchPad" else "Plank",
			Vector3.new(P.RampWidth, P.RampThickness, P.RampPlankLength + 0.4),
			look * CFrame.new(0, -P.RampThickness / 2, 0),
			if isPad then Color3.fromRGB(255, 200, 40) else Color3.fromRGB(90, 96, 110),
			if isPad then Enum.Material.Neon else Enum.Material.DiamondPlate
		)
		if isPad then
			plank:SetAttribute("LaunchSpeed", P.LaunchSpeed)
			plank:SetAttribute("RespawnCFrame", CFrame.new(0, P.SpawnHeight, P.RespawnZ))
		end

		-- Support block under the low end of the plank, kept below the plank's
		-- underside so it never pokes through the driving surface.
		local supportHeight = point.Y - P.RampThickness * 1.2
		if supportHeight > 0.5 then
			local depth = P.RampPlankLength * math.cos(angle)
			block(
				ramp,
				"Support",
				Vector3.new(P.RampWidth - 2, supportHeight, depth),
				CFrame.new(0, supportHeight / 2, mid.Z),
				Color3.fromRGB(60, 62, 70),
				Enum.Material.Concrete
			)
		end

		point += dir * P.RampPlankLength
	end

	return point.Z
end

local function buildBoard(parent: Instance, x: number, z: number, distance: number)
	local board = block(
		parent,
		`Board{distance}`,
		Vector3.new(P.BoardWidth, P.BoardHeight, 1),
		CFrame.new(x, P.BoardHeight / 2, z),
		Color3.fromRGB(245, 245, 240),
		Enum.Material.SmoothPlastic
	)
	CollectionService:AddTag(board, "Knockable")
	-- The +Z face is the one a car flying toward -Z sees. Scaled text tops out
	-- at 100 pixels, so the canvas is kept 80 pixels tall to let the number
	-- fill the board however big it is.
	local gui = Instance.new("SurfaceGui")
	gui.Face = Enum.NormalId.Back
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = 80 / P.BoardHeight
	gui.Parent = board
	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundTransparency = 1
	label.Text = tostring(distance)
	label.TextScaled = true
	label.Font = Enum.Font.GothamBlack
	label.TextColor3 = Color3.fromRGB(30, 30, 40)
	label.Parent = gui
end

-- Covers the ground rectangle with tiles of at most GroundTile studs; the last
-- tile in each row and column is cut to fit.
local function buildGround(parent: Instance)
	local ground = Instance.new("Folder")
	ground.Name = "Ground"
	ground.Parent = parent

	local z = P.GroundBackZ
	while z > P.GroundFrontZ do
		local depth = math.min(P.GroundTile, z - P.GroundFrontZ)
		local x = -P.GroundHalfWidth
		while x < P.GroundHalfWidth do
			local width = math.min(P.GroundTile, P.GroundHalfWidth - x)
			block(
				ground,
				"Tile",
				Vector3.new(width, 4, depth),
				CFrame.new(x + width / 2, -2, z - depth / 2),
				Color3.fromRGB(96, 150, 72),
				Enum.Material.Grass
			)
			x += width
		end
		z -= depth
	end
end

local EDGE_OPTIONS: CurvedWall.Options = {
	radius = P.WallRadius,
	endAngle = P.WallEndAngle,
	steps = P.WallSteps,
	thickness = P.WallThickness,
}

-- Lays out the edge wall: calls `straight` for each side, the east side in
-- `eastPieces` from its front to its back, and `corner` for each corner,
-- turning left from one side's facing to the next.
local function edgeLayout(
	straight: (base: CFrame, length: number) -> (),
	corner: (pivot: CFrame) -> (),
	eastPieces: (front: number, back: number) -> { Scrapyard.Span }
)
	-- Each straight's base line sits `depth` in from the ground's edge, and
	-- each corner pivots a further WallCornerRadius in, so they meet.
	local depth = CurveProfile.extent(P.WallRadius, P.WallEndAngle)
	local inset = depth + P.WallCornerRadius
	local x = P.GroundHalfWidth - inset
	local front = P.GroundFrontZ + inset
	local back = P.GroundBackZ - inset

	local function side(at: Vector3, out: Vector3, length: number)
		straight(CFrame.lookAt(at, at + out), length)
	end
	side(Vector3.new(0, 0, P.GroundFrontZ + depth), -Vector3.zAxis, 2 * x)
	side(Vector3.new(0, 0, P.GroundBackZ - depth), Vector3.zAxis, 2 * x)
	side(Vector3.new(-P.GroundHalfWidth + depth, 0, (front + back) / 2), -Vector3.xAxis, back - front)
	for _, piece in eastPieces(front, back) do
		side(
			Vector3.new(P.GroundHalfWidth - depth, 0, (piece.from + piece.to) / 2),
			Vector3.xAxis,
			piece.to - piece.from
		)
	end

	local function turn(at: Vector3, startOut: Vector3)
		corner(CFrame.lookAt(at, at + startOut))
	end
	turn(Vector3.new(-x, 0, front), -Vector3.zAxis)
	turn(Vector3.new(x, 0, front), Vector3.xAxis)
	turn(Vector3.new(x, 0, back), Vector3.zAxis)
	turn(Vector3.new(-x, 0, back), -Vector3.xAxis)
end

-- Curved walls all around the ground, so a car heading off the edge rides up
-- the wall and drops back inside. Straight walls along each side, joined by
-- curved corners. The Scrapyard cuts its gate out of the east side when it is
-- built.
local function buildEdgeWall(parent: Instance)
	local wall = Instance.new("Folder")
	wall.Name = "EdgeWall"
	wall.Parent = parent

	edgeLayout(function(base, length)
		CurvedWall.straight(wall, base, length, EDGE_OPTIONS)
	end, function(pivot)
		CurvedWall.corner(wall, pivot, P.WallCornerRadius, 90, P.WallCornerSlices, EDGE_OPTIONS)
	end, function(front, back)
		return { { from = front, to = back } }
	end)
end

-- The glass on top of the edge wall (Tuning.TestPark.Glass), with the
-- Scrapyard's gate left open all the way up. Built on every server start,
-- since the wall itself is saved in the place; any glass already there is
-- replaced.
function TestPark.buildEdgeGlass(park: Instance)
	local old = park:FindFirstChild("EdgeGlass")
	if old then
		old:Destroy()
	end
	local glass = Instance.new("Folder")
	glass.Name = "EdgeGlass"

	local G = P.Glass
	local pane: CurvedWall.Pane = {
		height = G.Height,
		thickness = G.Thickness,
		color = G.Color,
		transparency = G.Transparency,
	}
	local S = Tuning.Scrapyard
	edgeLayout(function(base, length)
		CurvedWall.straightPane(glass, base, length, EDGE_OPTIONS, pane)
	end, function(pivot)
		CurvedWall.cornerPane(glass, pivot, P.WallCornerRadius, 90, P.WallCornerSlices, EDGE_OPTIONS, pane)
	end, function(front, back)
		return Scrapyard.cutSpan(front, back, S.GateZ - S.GateWidth / 2, S.GateZ + S.GateWidth / 2)
	end)
	glass.Parent = park
end

function TestPark.build(): Folder
	local folder = Instance.new("Folder")
	folder.Name = "TestPark"

	buildGround(folder)
	buildEdgeWall(folder)
	TestPark.buildEdgeGlass(folder)

	local runwayStart = P.SpawnZ + 30
	local runwayLength = runwayStart - P.RampStartZ
	block(
		folder,
		"Runway",
		Vector3.new(P.RunwayWidth, 1, runwayLength),
		CFrame.new(0, -0.45, P.RampStartZ + runwayLength / 2),
		Color3.fromRGB(52, 52, 58),
		Enum.Material.Asphalt
	)

	local lipZ = buildRamp(folder)

	local boards = Instance.new("Folder")
	boards.Name = "DistanceBoards"
	boards.Parent = folder
	for i = 1, P.BoardCount do
		local distance = i * P.BoardSpacing
		buildBoard(boards, -P.BoardX, lipZ - distance, distance)
		buildBoard(boards, P.BoardX, lipZ - distance, distance)
	end

	folder.Parent = workspace
	return folder
end

return TestPark
