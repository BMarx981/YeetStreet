--!strict
-- EdgeGlassLook (LocalScript) -> StarterPlayerScripts.EdgeGlassLook
-- Hides the tall glass panes on the outer walls (tag "Glass", built by
-- CurvedWall) on this client, so they never tint the sky. Once the player's
-- car or character comes within NearDistance of a pane, a disc of the same
-- glass shows on that pane at the closest point, fading in as they get
-- closer. Only for looks: the panes still collide as before. Also bursts
-- red where other players' cars hit the glass, as the server says on
-- ReplicatedStorage.GlassHit (ForcefieldBurst).
-- Numbers are in Tuning.TestPark.Glass.

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local ForcefieldBurst = require(script.Parent:WaitForChild("ForcefieldBurst"))
local Tuning = require(ReplicatedStorage.Tuning)

local G = Tuning.TestPark.Glass
local player = Players.LocalPlayer :: Player

-- Each pane's own transparency, from before it was hidden.
local panes: { [BasePart]: number } = {}

local function hide(instance: Instance)
	if instance:IsA("BasePart") and panes[instance] == nil then
		panes[instance] = instance.Transparency
		instance.Transparency = 1
	end
end

for _, instance in CollectionService:GetTagged("Glass") do
	hide(instance)
end
CollectionService:GetInstanceAddedSignal("Glass"):Connect(hide)
CollectionService:GetInstanceRemovedSignal("Glass"):Connect(function(instance)
	if instance:IsA("BasePart") then
		panes[instance] = nil
	end
end)

local disc = Instance.new("Part")
disc.Name = "NearGlass"
disc.Shape = Enum.PartType.Cylinder
disc.Material = Enum.Material.Glass
disc.Anchored = true
disc.CanCollide = false
disc.CanQuery = false
disc.CanTouch = false
disc.CastShadow = false
disc.Transparency = 1
disc.Parent = workspace.CurrentCamera

-- The closest pane to `position` within NearDistance, with the closest
-- point on it in the pane's own frame and how far away that is.
local function nearest(position: Vector3): (BasePart?, Vector3, number)
	local best: BasePart?, bestPoint, bestDistance = nil, Vector3.zero, G.NearDistance
	for pane in panes do
		local point, distance = ForcefieldBurst.closest(pane, position)
		if distance < bestDistance then
			best, bestPoint, bestDistance = pane, point, distance
		end
	end
	return best, bestPoint, bestDistance
end

RunService.Heartbeat:Connect(function()
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	local pane: BasePart?, point, distance = nil, Vector3.zero, 0
	if root and root:IsA("BasePart") then
		pane, point, distance = nearest(root.Position)
	end
	if not pane then
		disc.Transparency = 1
		return
	end
	local glass = panes[pane] or G.Transparency
	local near = 1 - distance / G.NearDistance
	disc.Color = pane.Color
	-- A cylinder's round faces are along its X axis; turn them to face out
	-- of the pane, and make it a little thicker than the pane so it shows.
	disc.Size = Vector3.new(pane.Size.Z + 0.2, G.NearSize, G.NearSize)
	disc.CFrame = pane.CFrame * CFrame.new(point.X, point.Y, 0) * CFrame.Angles(0, math.rad(90), 0)
	disc.Transparency = 1 - (1 - glass) * near
end)

local glassHit = ReplicatedStorage:WaitForChild("GlassHit")
if glassHit:IsA("RemoteEvent") then
	glassHit.OnClientEvent:Connect(ForcefieldBurst.at)
else
	warn("EdgeGlassLook: ReplicatedStorage.GlassHit is not a RemoteEvent; no bursts for other cars")
end
