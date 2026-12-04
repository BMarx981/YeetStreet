--!strict
-- LoadingScreen (LocalScript) -> ReplicatedFirst.LoadingScreen
-- Covers the world while the game loads, in the street garage look of the
-- menus. A car flies from a ramp to a landing deck as the progress bar
-- (LoadFlight): it leaves the ramp at 0% and lands at 100%.
-- Runs from ReplicatedFirst before anything else reaches the client, so it
-- only uses what is in ReplicatedFirst with it.

local Players = game:GetService("Players")
local ReplicatedFirst = game:GetService("ReplicatedFirst")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local LoadFlight = require(script.Parent:WaitForChild("LoadFlight"))

local YELLOW = Color3.fromRGB(255, 196, 0)
local INK = Color3.fromRGB(22, 22, 26)
local ASPHALT = Color3.fromRGB(38, 40, 46)
local GROUND = Color3.fromRGB(60, 63, 70)
local STEEL = Color3.fromRGB(150, 156, 166)
local CAR_RED = Color3.fromRGB(220, 60, 50)
local CAR_DARK = Color3.fromRGB(160, 36, 30)
local GLASS = Color3.fromRGB(170, 220, 255)
local FLAME = Color3.fromRGB(255, 140, 30)

local TITLE_FONT = Enum.Font.LuckiestGuy
local BODY_FONT = Enum.Font.GothamBold

local STRIPE_WIDTH = 10
local STRIPE_SPACING = 20
local BAND_HEIGHT = 18

-- The flight area, as shares of the screen, and the decks' shares of it.
local STAGE_WIDTH = 0.72
local STAGE_HEIGHT = 0.38
local STAGE_Y = 0.56
local RAMP_WIDTH = 0.16
local DECK_WIDTH = 0.16
local DECK_HEIGHT = 0.3
local ARC_HEIGHT = 0.62

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

local function frame(name: string, color: Color3, parent: Instance): Frame
	local f = Instance.new("Frame")
	f.Name = name
	f.BackgroundColor3 = color
	f.BorderSizePixel = 0
	f.Parent = parent
	return f
end

local function round(f: GuiObject, radius: UDim)
	local corner = Instance.new("UICorner")
	corner.CornerRadius = radius
	corner.Parent = f
end

local function stroke(label: TextLabel, thickness: number)
	local s = Instance.new("UIStroke")
	s.Thickness = thickness
	s.Color = INK
	s.Parent = label
end

-- A yellow and black band as wide as its parent, like UiStyle.hazard.
local function hazard(parent: Instance, height: number, count: number): Frame
	local band = frame("Hazard", INK, parent)
	band.ClipsDescendants = true
	band.Size = UDim2.new(1, 0, 0, height)
	for i = -1, count do
		local stripe = frame("Stripe", YELLOW, band)
		stripe.AnchorPoint = Vector2.new(0.5, 0.5)
		stripe.Position = UDim2.new(0, i * STRIPE_SPACING, 0.5, 0)
		stripe.Size = UDim2.fromOffset(STRIPE_WIDTH, height * 3)
		stripe.Rotation = 40
	end
	return band
end

local gui = Instance.new("ScreenGui")
gui.Name = "LoadingScreen"
gui.IgnoreGuiInset = true
-- Covers the whole screen, notch and home bar areas too, so the world never
-- shows at the edges. Only SKIP needs to stay clear of them (SKIP_MARGIN).
gui.ScreenInsets = Enum.ScreenInsets.None
gui.ResetOnSpawn = false
gui.DisplayOrder = 1000
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling

local root = frame("Root", ASPHALT, gui)
root.Size = UDim2.fromScale(1, 1)
root.Active = true -- keeps clicks from reaching the world under it

local top = hazard(root, BAND_HEIGHT, 240)
top.Position = UDim2.fromScale(0, 0)
local bottom = hazard(root, BAND_HEIGHT, 240)
bottom.AnchorPoint = Vector2.new(0, 1)
bottom.Position = UDim2.fromScale(0, 1)

local title = Instance.new("TextLabel")
title.Name = "Title"
title.BackgroundTransparency = 1
title.AnchorPoint = Vector2.new(0.5, 0.5)
title.Position = UDim2.fromScale(0.5, 0.2)
title.Size = UDim2.fromScale(0.8, 0.16)
title.Font = TITLE_FONT
title.Text = "YEET STREET"
title.TextColor3 = YELLOW
title.TextScaled = true
title.Parent = root
stroke(title, 4)

-- The flight: a ramp on the left, a landing deck on the right, the same
-- height, with the ground between them.
local stage = frame("Stage", ASPHALT, root)
stage.BackgroundTransparency = 1
stage.AnchorPoint = Vector2.new(0.5, 0.5)
stage.Position = UDim2.fromScale(0.5, STAGE_Y)
stage.Size = UDim2.fromScale(STAGE_WIDTH, STAGE_HEIGHT)

local ground = frame("Ground", GROUND, stage)
local ramp = frame("Ramp", STEEL, stage)
local post = frame("Post", GROUND, stage)
local deck = frame("Deck", GROUND, stage)
local deckTop = hazard(deck, 10, 80)
deckTop.Position = UDim2.fromScale(0, 0)

-- The car sits in the top half of a holder centered on its spot on the arc,
-- since a GuiObject turns around its center.
local holder = frame("Car", ASPHALT, stage)
holder.BackgroundTransparency = 1
holder.AnchorPoint = Vector2.new(0.5, 0.5)
holder.ZIndex = 2
local flame = frame("Flame", FLAME, holder)
round(flame, UDim.new(0.5, 0))
local body = frame("Body", CAR_RED, holder)
round(body, UDim.new(0.25, 0))
local cabin = frame("Cabin", CAR_DARK, holder)
round(cabin, UDim.new(0.3, 0))
local window = frame("Window", GLASS, cabin)
round(window, UDim.new(0.3, 0))
local wheels = { frame("WheelBack", INK, holder), frame("WheelFront", INK, holder) }
for _, wheel in wheels do
	round(wheel, UDim.new(0.5, 0))
	wheel.ZIndex = 2
end

local percent = Instance.new("TextLabel")
percent.Name = "Percent"
percent.BackgroundTransparency = 1
percent.AnchorPoint = Vector2.new(0.5, 0)
percent.Position = UDim2.fromScale(0.5, STAGE_Y + STAGE_HEIGHT / 2 + 0.02)
percent.Size = UDim2.fromScale(0.3, 0.07)
percent.Font = TITLE_FONT
percent.Text = "0%"
percent.TextColor3 = Color3.new(1, 1, 1)
percent.TextScaled = true
percent.Parent = root
stroke(percent, 2)

local status = Instance.new("TextLabel")
status.Name = "Status"
status.BackgroundTransparency = 1
status.AnchorPoint = Vector2.new(0.5, 0)
status.Position = UDim2.fromScale(0.5, STAGE_Y + STAGE_HEIGHT / 2 + 0.095)
status.Size = UDim2.fromScale(0.6, 0.035)
status.Font = BODY_FONT
status.Text = "Loading the city..."
status.TextColor3 = STEEL
status.TextScaled = true
status.Parent = root

local tipLabel = Instance.new("TextLabel")
tipLabel.Name = "Tip"
tipLabel.BackgroundTransparency = 1
tipLabel.AnchorPoint = Vector2.new(0.5, 0)
tipLabel.Position = UDim2.fromScale(0.5, STAGE_Y + STAGE_HEIGHT / 2 + 0.145)
tipLabel.Size = UDim2.fromScale(0.8, 0.04)
tipLabel.Font = BODY_FONT
tipLabel.RichText = true
tipLabel.Text = ""
tipLabel.TextColor3 = Color3.new(1, 1, 1)
tipLabel.TextScaled = true
tipLabel.Parent = root

local TIP_FADE = TweenInfo.new(0.3, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
local TIP_PREFIX = `<font color="#{YELLOW:ToHex()}">TIP</font>   `

-- A yellow sticker button like the menus' (UiStyle), top right under the
-- stripe band, hidden until LoadFlight.showSkip. A gamepad can't click it,
-- so B skips too and the label says so.
local SKIP_POP = TweenInfo.new(0.25, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
-- In from the right edge by this share of the screen, past a phone's
-- rounded corners and camera cutout (62 of 874 on an iPhone 17 Pro).
local SKIP_MARGIN = 0.08
local skip = Instance.new("TextButton")
skip.Name = "Skip"
skip.AnchorPoint = Vector2.new(1, 0)
skip.Position = UDim2.new(1 - SKIP_MARGIN, 0, 0, BAND_HEIGHT + 12)
skip.Size = UDim2.fromOffset(120, 48)
skip.BackgroundColor3 = YELLOW
skip.BorderSizePixel = 0
skip.AutoButtonColor = true
skip.Font = TITLE_FONT
skip.Text = "SKIP"
skip.TextColor3 = INK
skip.TextSize = 28
skip.Rotation = -2
skip.Visible = false
skip.Parent = root
round(skip, UDim.new(0, 8))
local skipRim = Instance.new("UIStroke")
skipRim.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
skipRim.Thickness = 3
skipRim.Color = INK
skipRim.Parent = skip
local skipScale = Instance.new("UIScale")
skipScale.Parent = skip

-- Lays out the ramp, deck, and car parts in pixels from the stage's size.
-- Returns the ramp's lip and the arc's width and height.
local carLength = 60
local function layout(): (Vector2, number, number)
	local size = stage.AbsoluteSize
	local w, h = size.X, size.Y
	local rampW = w * RAMP_WIDTH
	local deckW = w * DECK_WIDTH
	local deckH = h * DECK_HEIGHT
	local groundY = h

	ground.AnchorPoint = Vector2.new(0, 1)
	ground.Position = UDim2.fromOffset(0, groundY)
	ground.Size = UDim2.new(1, 0, 0, 6)

	-- The ramp's surface runs from the ground up to its lip.
	local lip = Vector2.new(rampW, groundY - deckH)
	local foot = Vector2.new(0, groundY)
	local mid = (lip + foot) / 2
	local span = lip - foot
	ramp.AnchorPoint = Vector2.new(0.5, 0.5)
	ramp.Position = UDim2.fromOffset(mid.X, mid.Y)
	ramp.Size = UDim2.fromOffset(span.Magnitude, 10)
	ramp.Rotation = math.deg(math.atan2(span.Y, span.X))
	post.AnchorPoint = Vector2.new(0.5, 1)
	post.Position = UDim2.fromOffset(lip.X - 4, groundY)
	post.Size = UDim2.fromOffset(8, deckH)

	deck.AnchorPoint = Vector2.new(1, 1)
	deck.Position = UDim2.fromOffset(w, groundY)
	deck.Size = UDim2.fromOffset(deckW, deckH)

	carLength = math.clamp(w * 0.09, 44, 110)
	local c = carLength
	local wheelSize = c * 0.26
	local lift = wheelSize / 2 -- body sits on the wheels' centers
	holder.Size = UDim2.fromOffset(c * 1.6, c * 1.6)
	body.AnchorPoint = Vector2.new(0.5, 1)
	body.Position = UDim2.new(0.5, 0, 0.5, -lift * 0.6)
	body.Size = UDim2.fromOffset(c, c * 0.28)
	cabin.AnchorPoint = Vector2.new(0.5, 1)
	cabin.Position = UDim2.new(0.5, -c * 0.06, 0.5, -lift * 0.6 - c * 0.26)
	cabin.Size = UDim2.fromOffset(c * 0.5, c * 0.24)
	window.AnchorPoint = Vector2.new(0.5, 0.5)
	window.Position = UDim2.fromScale(0.55, 0.5)
	window.Size = UDim2.fromScale(0.7, 0.6)
	for i, wheel in wheels do
		wheel.AnchorPoint = Vector2.new(0.5, 1)
		wheel.Position = UDim2.new(0.5, (if i == 1 then -1 else 1) * c * 0.32, 0.5, 0)
		wheel.Size = UDim2.fromOffset(wheelSize, wheelSize)
	end
	flame.AnchorPoint = Vector2.new(1, 0.5)
	flame.Position = UDim2.new(0.5, -c * 0.48, 0.5, -lift * 0.6 - c * 0.14)

	-- From the ramp's lip to the middle of the deck, at the same height.
	local arcW = (w - deckW / 2) - lip.X
	return lip, arcW, h * ARC_HEIGHT
end

local lip, arcW, arcH = layout()
stage:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()
	lip, arcW, arcH = layout()
end)

local function placeCar(progress: number, now: number)
	local x, y, tilt = LoadFlight.arc(progress, arcW, arcH)
	holder.Position = UDim2.fromOffset(lip.X + x, lip.Y - y)
	holder.Rotation = tilt
	-- The jets flicker while the car is in the air.
	local flying = progress > 0 and progress < 1
	flame.Visible = flying
	if flying then
		local flicker = 0.8 + 0.4 * math.abs(math.sin(now * 25))
		flame.Size = UDim2.fromOffset(carLength * 0.3 * flicker, carLength * 0.14)
	end
end

-- What the status line says while each stage is the next one to finish.
local STATUS: { { stage: LoadFlight.Stage, text: string } } = {
	{ stage = "Game", text = "Loading the city..." },
	{ stage = "Save", text = "Loading your garage..." },
	{ stage = "Car", text = "Fueling up your car..." },
}

-- The server sets Rebirths on the player once their save has loaded
-- (Garage), so it is there for any loaded save, new or old.
local function saveLoaded(): boolean
	return player:GetAttribute("Rebirths") ~= nil
end

-- Sitting in the driver's seat of a car the server made for this player
-- (CarService marks it with OwnerUserId).
local function inOwnCar(): boolean
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local seat = humanoid and humanoid.SeatPart
	if not seat then
		return false
	end
	local car = seat:FindFirstAncestorWhichIsA("Model")
	return car ~= nil and car:GetAttribute("OwnerUserId") == player.UserId
end

-- Shows the tip for this moment, worded for the player's input, fading it
-- in when it changes.
local shownTip = ""
local function showTip(elapsed: number)
	local tips = LoadFlight.Tips[LoadFlight.kind(UserInputService.PreferredInput.Name)]
	local index = LoadFlight.tip(elapsed, #tips)
	local text = if index then tips[index] else ""
	if text == shownTip then
		return
	end
	shownTip = text
	tipLabel.Text = TIP_PREFIX .. LoadFlight.escape(text)
	tipLabel.TextTransparency = 1
	TweenService:Create(tipLabel, TIP_FADE, { TextTransparency = 0 }):Play()
end

gui.Parent = playerGui
ReplicatedFirst:RemoveDefaultLoadingScreen()

local stages: { [LoadFlight.Stage]: boolean } = {}
local started = os.clock()
local stageAt = started
local shown = 0
local lastDone = 0

placeCar(0, started)

-- The car hops once on touchdown and bounces to rest, then the screen fades.
local HOP_HEIGHT = 0.2 -- of the car's length
local HOP_UP = TweenInfo.new(0.12, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
local HOP_DOWN = TweenInfo.new(0.4, Enum.EasingStyle.Bounce, Enum.EasingDirection.Out)
local LANDED_HOLD = 0.35
local FADE = TweenInfo.new(0.45, Enum.EasingStyle.Quad, Enum.EasingDirection.In)

local function touchdown()
	status.Text = "Let's go!"
	status.TextColor3 = YELLOW
	skip.Visible = false
	local rest = holder.Position
	local up = TweenService:Create(holder, HOP_UP, { Position = rest - UDim2.fromOffset(0, carLength * HOP_HEIGHT) })
	up:Play()
	up.Completed:Wait()
	local down = TweenService:Create(holder, HOP_DOWN, { Position = rest })
	down:Play()
	down.Completed:Wait()
	task.wait(LANDED_HOLD)
end

-- Fades every part of the screen out together, then removes it.
local function fadeOut()
	root.Active = false -- the world under it can be clicked as it fades
	for _, item in gui:GetDescendants() do
		local goal: { [string]: number } = {}
		if item:IsA("GuiObject") then
			goal.BackgroundTransparency = 1
		end
		if item:IsA("TextLabel") or item:IsA("TextButton") then
			goal.TextTransparency = 1
		end
		if item:IsA("UIStroke") then
			goal.Transparency = 1
		end
		if next(goal) then
			TweenService:Create(item, FADE, goal):Play()
		end
	end
	task.wait(FADE.Time)
	gui:Destroy()
end

local connections: { RBXScriptConnection } = {}
local lifted = false
-- Lifts the screen once: with the touchdown when the car has landed, or
-- straight to the fade on SKIP or the time limit.
local function lift(landed: boolean)
	if lifted then
		return
	end
	lifted = true
	for _, c in connections do
		c:Disconnect()
	end
	task.spawn(function()
		if landed then
			touchdown()
		end
		fadeOut()
	end)
end

local function showSkip()
	if skip.Visible then
		return
	end
	local pad = LoadFlight.kind(UserInputService.PreferredInput.Name) == "Pad"
	skip.Text = if pad then "B  SKIP" else "SKIP"
	skip.Size = UDim2.fromOffset(if pad then 150 else 120, 48)
	skipScale.Scale = 0
	skip.Visible = true
	TweenService:Create(skipScale, SKIP_POP, { Scale = 1 }):Play()
end

table.insert(
	connections,
	skip.Activated:Connect(function()
		lift(false)
	end)
)
table.insert(
	connections,
	UserInputService.InputBegan:Connect(function(input: InputObject)
		if skip.Visible and input.KeyCode == Enum.KeyCode.ButtonB then
			lift(false)
		end
	end)
)

local connection: RBXScriptConnection
connection = RunService.RenderStepped:Connect(function(dt: number)
	local now = os.clock()
	stages.Game = game:IsLoaded()
	stages.Save = saveLoaded()
	stages.Car = inOwnCar()

	local done = LoadFlight.done(stages)
	if done ~= lastDone then
		lastDone = done
		stageAt = now
		for _, line in STATUS do
			if not stages[line.stage] then
				status.Text = line.text
				break
			end
		end
	end
	shown = LoadFlight.step(shown, LoadFlight.goal(done, now - stageAt), dt)
	placeCar(shown, now)
	percent.Text = `{math.floor(shown * 100)}%`
	showTip(now - started)
	if LoadFlight.showSkip(now - started) then
		showSkip()
	end

	if shown >= 1 or LoadFlight.timedOut(now - started) then
		lift(shown >= 1)
	end
end)
table.insert(connections, connection)
