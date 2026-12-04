--!strict
-- LagoonBones (LocalScript) -> StarterPlayerScripts.LagoonBones
-- Hides each lagoon bone this player has grabbed until it is back for them.
-- The server says which bone and for how long (LagoonBoneTaken,
-- Parks.DinoBones); the pickup's chime and glow are BonePickup's. Other
-- players still see the bone, as it is still there for them.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local CHECK_EVERY = 0.25 -- seconds between looks at which bones to show

-- When each grabbed bone comes back here (os.clock), by its Index.
local backAt: { [number]: number } = {}

local function show(box: Instance, shown: boolean)
	for _, piece in box:GetChildren() do
		if piece:IsA("BasePart") then
			piece.LocalTransparencyModifier = if shown then 0 else 1
		end
	end
end

local function bones(): Instance?
	local parks = workspace:FindFirstChild("Parks")
	local dino = parks and parks:FindFirstChild("Dino")
	return dino and dino:FindFirstChild("LagoonBones")
end

local function refresh()
	local folder = bones()
	if not folder then
		return
	end
	local now = os.clock()
	for _, box in folder:GetChildren() do
		local index = box:GetAttribute("Index")
		if typeof(index) == "number" then
			local back = backAt[index]
			if back and now >= back then
				backAt[index] = nil
				back = nil
			end
			show(box, back == nil)
		end
	end
end

local remote = ReplicatedStorage:WaitForChild("LagoonBoneTaken") :: RemoteEvent
remote.OnClientEvent:Connect(function(index: any, seconds: any)
	if typeof(index) == "number" and typeof(seconds) == "number" then
		backAt[index] = os.clock() + seconds
		refresh()
	end
end)

local since = 0
RunService.Heartbeat:Connect(function(dt: number)
	since += dt
	if since >= CHECK_EVERY and next(backAt) ~= nil then
		since = 0
		refresh()
	end
end)
