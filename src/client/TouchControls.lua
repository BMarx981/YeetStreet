--!strict
-- TouchControls (ModuleScript) -> StarterPlayerScripts.TouchControls
-- On screen buttons for phones and tablets, placed for thumbs. Left thumb
-- works the stick and rolls, right thumb works gas, brake, and jets.
--
-- Each button counts the touches currently on it, so two fingers on one button
-- and a finger sliding off do not leave it stuck down. A press ends when the
-- touch's InputObject changes to End or Cancel, wherever the finger is.
--
-- The stick (TouchStick) steers sideways and pitches up and down, the same as
-- the gamepad's left stick. One touch holds it at a time, and it reads from
-- where that thumb landed, so a thumb off the middle doesn't steer until it
-- moves. The knob shows how far it has moved.
--
-- The WINGS and FIRE buttons show only while the car is a PlaneCar
-- (showPlane). In a HeliCar (showHeli), WINGS shows as ROTOR, and the roll
-- buttons say DOWN and UP.
--
-- The roll buttons show only in the air (step), and hide a moment after
-- landing (Tuning.Touch.RollButtons), so small bumps don't flash them off. A
-- HeliCar always shows them, since UP lifts it off the ground.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local InputAxes = require(ReplicatedStorage.InputAxes)
local Layout = require(ReplicatedStorage.Layout)
local TouchStick = require(ReplicatedStorage.TouchStick)
local Tuning = require(ReplicatedStorage.Tuning)

local STICK = Tuning.Touch
local KNOB_SIZE = 56

local TouchControls = {}

export type Frame = {
	steer: number,
	throttle: number,
	pitch: number, -- the stick's up and down, up positive like Thumbstick1
	roll: number,
	jet: boolean,
	reset: boolean,
	wings: boolean,
	fire: boolean,
}

type ButtonSpec = {
	name: string,
	label: string,
	anchor: Vector2,
	position: UDim2,
	size: UDim2,
}

local BUTTONS: { ButtonSpec } = {
	{
		name = "RollLeft",
		label = "ROLL <",
		anchor = Vector2.new(0, 1),
		position = UDim2.new(0, 24, 1, -156),
		size = UDim2.fromOffset(96, 56),
	},
	{
		name = "RollRight",
		label = "ROLL >",
		anchor = Vector2.new(0, 1),
		position = UDim2.new(0, 132, 1, -156),
		size = UDim2.fromOffset(96, 56),
	},
	{
		name = "Gas",
		label = "GAS",
		anchor = Vector2.new(1, 1),
		position = UDim2.new(1, -24, 1, -24),
		size = UDim2.fromOffset(110, 110),
	},
	{
		name = "Brake",
		label = "BRAKE",
		anchor = Vector2.new(1, 1),
		position = UDim2.new(1, -146, 1, -24),
		size = UDim2.fromOffset(90, 90),
	},
	{
		name = "Jet",
		label = "JETS",
		anchor = Vector2.new(1, 1),
		position = UDim2.new(1, -24, 1, -146),
		size = UDim2.fromOffset(110, 90),
	},
	{
		name = "Wings",
		label = "WINGS",
		anchor = Vector2.new(1, 1),
		position = UDim2.new(1, -24, 1, -248),
		size = UDim2.fromOffset(110, 56),
	},
	{
		name = "Fire",
		label = "FIRE",
		anchor = Vector2.new(1, 1),
		position = UDim2.new(1, -146, 1, -126),
		size = UDim2.fromOffset(90, 90),
	},
	{
		name = "Reset",
		label = "RESET",
		anchor = Vector2.new(1, 0),
		position = UDim2.new(1, -24, 0, 72),
		size = UDim2.fromOffset(80, 40),
	},
}

local touches: { [string]: number } = {}
local gui: ScreenGui? = nil
local planeShown = false
local heliShown = false
local PLANE_BUTTONS = { "Wings", "Fire" }
-- Whether the car counts as in the air for the roll buttons.
local rollAir = Layout.FLYING_START

-- The touch holding the stick, where it landed and where it is now, and the
-- knob that shows it.
local stickInput: InputObject? = nil
local stickFrom = Vector2.zero
local stickAt = Vector2.zero
local knob: Frame? = nil

-- Sets a button's look for the car being driven, if the button has been built.
local function setButton(screen: ScreenGui, name: string, visible: boolean, label: string?)
	local button = screen:FindFirstChild(name)
	if button and button:IsA("TextButton") then
		button.Visible = visible
		if label then
			button.Text = label
		end
	end
end

local function showForCar(screen: ScreenGui)
	setButton(screen, "Wings", planeShown or heliShown, if heliShown then "ROTOR" else "WINGS")
	setButton(screen, "Fire", planeShown)
	local roll = heliShown or rollAir.flying
	setButton(screen, "RollLeft", roll, if heliShown then "DOWN" else "ROLL <")
	setButton(screen, "RollRight", roll, if heliShown then "UP" else "ROLL >")
	if not roll then
		touches.RollLeft = nil
		touches.RollRight = nil
	end
end

local function isDown(name: string): boolean
	return (touches[name] or 0) > 0
end

local function buildButton(parent: Instance, spec: ButtonSpec)
	local button = Instance.new("TextButton")
	button.Name = spec.name
	button.Text = spec.label
	button.AnchorPoint = spec.anchor
	button.Position = spec.position
	button.Size = spec.size
	button.AutoButtonColor = false
	button.BackgroundColor3 = Color3.fromRGB(20, 20, 28)
	button.BackgroundTransparency = 0.45
	button.TextColor3 = Color3.new(1, 1, 1)
	button.Font = Enum.Font.GothamBlack
	button.TextSize = 20
	button.Parent = parent
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 18)
	corner.Parent = button

	local function refresh()
		button.BackgroundTransparency = if isDown(spec.name) then 0.1 else 0.45
	end

	button.InputBegan:Connect(function(input: InputObject)
		if
			input.UserInputType ~= Enum.UserInputType.Touch
			and input.UserInputType ~= Enum.UserInputType.MouseButton1
		then
			return
		end
		touches[spec.name] = (touches[spec.name] or 0) + 1
		refresh()
		local connection: RBXScriptConnection
		connection = input:GetPropertyChangedSignal("UserInputState"):Connect(function()
			local state = input.UserInputState
			if state == Enum.UserInputState.End or state == Enum.UserInputState.Cancel then
				connection:Disconnect()
				touches[spec.name] = math.max((touches[spec.name] or 0) - 1, 0)
				refresh()
			end
		end)
	end)
end

local function flat(position: Vector3): Vector2
	return Vector2.new(position.X, position.Y)
end

-- Puts the knob where the thumb is, no farther out than the stick's edge.
local function moveKnob()
	local dot = knob
	if not dot then
		return
	end
	local offset = stickAt - stickFrom
	if offset.Magnitude > STICK.StickRadius then
		offset = offset.Unit * STICK.StickRadius
	end
	dot.Position = UDim2.new(0.5, offset.X, 0.5, offset.Y)
	dot.BackgroundTransparency = if stickInput then 0.1 else 0.5
end

local function releaseStick()
	stickInput = nil
	stickFrom = Vector2.zero
	stickAt = Vector2.zero
	moveKnob()
end

local function buildStick(parent: Instance)
	local size = 2 * STICK.StickRadius
	local base = Instance.new("TextButton")
	base.Name = "Stick"
	base.Text = ""
	base.AnchorPoint = Vector2.new(0, 1)
	base.Position = UDim2.new(0, 24, 1, -24)
	base.Size = UDim2.fromOffset(size, size)
	base.AutoButtonColor = false
	base.BackgroundColor3 = Color3.fromRGB(20, 20, 28)
	base.BackgroundTransparency = 0.45
	base.Parent = parent
	local baseCorner = Instance.new("UICorner")
	baseCorner.CornerRadius = UDim.new(0.5, 0)
	baseCorner.Parent = base

	local dot = Instance.new("Frame")
	dot.Name = "Knob"
	dot.AnchorPoint = Vector2.new(0.5, 0.5)
	dot.Size = UDim2.fromOffset(KNOB_SIZE, KNOB_SIZE)
	dot.BackgroundColor3 = Color3.new(1, 1, 1)
	dot.Parent = base
	local dotCorner = Instance.new("UICorner")
	dotCorner.CornerRadius = UDim.new(0.5, 0)
	dotCorner.Parent = dot
	knob = dot
	moveKnob()

	base.InputBegan:Connect(function(input: InputObject)
		if
			stickInput
			or (
				input.UserInputType ~= Enum.UserInputType.Touch
				and input.UserInputType ~= Enum.UserInputType.MouseButton1
			)
		then
			return
		end
		stickInput = input
		stickFrom = flat(input.Position)
		stickAt = stickFrom
		moveKnob()
		local moved = input:GetPropertyChangedSignal("Position"):Connect(function()
			if stickInput == input then
				stickAt = flat(input.Position)
				moveKnob()
			end
		end)
		local ended: RBXScriptConnection
		ended = input:GetPropertyChangedSignal("UserInputState"):Connect(function()
			local state = input.UserInputState
			if state == Enum.UserInputState.End or state == Enum.UserInputState.Cancel then
				moved:Disconnect()
				ended:Disconnect()
				if stickInput == input then
					releaseStick()
				end
			end
		end)
	end)

	-- A mouse held on the stick (Studio) moves it with separate MouseMovement
	-- inputs rather than changing its own.
	UserInputService.InputChanged:Connect(function(input: InputObject)
		local held = stickInput
		if
			held
			and held.UserInputType == Enum.UserInputType.MouseButton1
			and input.UserInputType == Enum.UserInputType.MouseMovement
		then
			stickAt = flat(input.Position)
			moveKnob()
		end
	end)
end

local function build(): ScreenGui
	local screen = Instance.new("ScreenGui")
	screen.Name = "TouchControls"
	screen.ResetOnSpawn = false
	screen.IgnoreGuiInset = true
	screen.Parent = (Players.LocalPlayer :: Player):WaitForChild("PlayerGui")
	buildStick(screen)
	for _, spec in BUTTONS do
		buildButton(screen, spec)
	end
	showForCar(screen)
	return screen
end

-- Shows the buttons on touch devices only. Hiding clears any held buttons.
function TouchControls.setVisible(visible: boolean)
	if visible and not UserInputService.TouchEnabled then
		return
	end
	if visible and not gui then
		gui = build()
	end
	if gui then
		gui.Enabled = visible
	end
	if not visible then
		table.clear(touches)
		releaseStick()
		rollAir = Layout.FLYING_START
		if gui then
			showForCar(gui)
		end
	end
end

-- Shows or hides the WINGS and FIRE buttons, for whether the car is a
-- PlaneCar.
function TouchControls.showPlane(shown: boolean)
	planeShown = shown
	if gui then
		showForCar(gui)
	end
	if not shown then
		for _, name in PLANE_BUTTONS do
			touches[name] = nil
		end
	end
end

-- Shows or hides the ROTOR button and the DOWN and UP labels, for whether the
-- car is a HeliCar.
function TouchControls.showHeli(shown: boolean)
	heliShown = shown
	if gui then
		showForCar(gui)
	end
end

-- Each frame while driving: whether the car is off the ground, for the roll
-- buttons.
function TouchControls.step(airborne: boolean, dt: number)
	local was = rollAir.flying
	rollAir = Layout.stepFlying(rollAir, airborne, dt, Tuning.Touch.RollButtons)
	if rollAir.flying ~= was and gui then
		showForCar(gui)
	end
end

function TouchControls.read(): Frame
	local offset = stickAt - stickFrom
	local steer, pitch = TouchStick.axes(offset.X, offset.Y, STICK)
	return {
		steer = steer,
		throttle = InputAxes.fromKeys(isDown("Brake"), isDown("Gas")),
		pitch = pitch,
		roll = InputAxes.fromKeys(isDown("RollLeft"), isDown("RollRight")),
		jet = isDown("Jet"),
		reset = isDown("Reset"),
		wings = isDown("Wings"),
		fire = isDown("Fire"),
	}
end

return TouchControls
