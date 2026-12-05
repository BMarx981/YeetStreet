--!strict
-- TopBar (ModuleScript) -> StarterPlayerScripts.TopBar
-- Lays out the menu buttons in the Roblox top bar, so the player list can't
-- cover them. Each menu builds its own open button and hands it here (add).
--
-- Computers get a row at the top right: CONTROLS, INVITE, TELEPORT, DAILY,
-- REPLAY, and GARAGE, from the right. A hidden button leaves no hole.
--
-- The phone layout (UiStyle.compact) gets GARAGE and a MENU button. MENU
-- opens a tray under it with TELEPORT, DAILY, INVITE, CONTROLS, REPLAY, RESET
-- and EXIT CAR while driving, and the squad label, and shows DAILY's "!" badge. On
-- foot, touch screens also get a CAR button, which does what Z does.
--
-- The buttons move into this module's ScreenGui. A closed tray hides them by
-- hiding itself, so the menus can keep setting their own buttons' Visible.
--
-- In the phone's clean flight mode (CleanFlight) the tray closes and the row
-- fades, coming back after landing.

local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local CleanFlight = require(script.Parent.CleanFlight)
local UiStyle = require(script.Parent.UiStyle)

local TopBar = {}

export type Slot = "Garage" | "Replay" | "Daily" | "Teleport" | "Invite" | "Controls"

local STICKER = Vector2.new(120, 32) -- a button in the row
local STEP = 128 -- from one button's middle to the next in the row
local EDGE = 12 -- points from the right edge to the row
local ROW_Y = -20 -- the row's middle, above the top of the game's area
local TRAY_ITEM = Vector2.new(150, 40)
local TRAY_GAP = 8
local SQUAD_HEIGHT = 24
local FADED = 0.75 -- how far toward see-through the row fades in clean flight
local FADE = TweenInfo.new(0.25)

-- From the right.
local ROW: { Slot } = { "Controls", "Invite", "Teleport", "Daily", "Replay", "Garage" }
-- From the top.
local TRAY: { Slot } = { "Teleport", "Daily", "Invite", "Controls", "Replay" }

-- Where a thing sat before it came here, to put the squad label back.
type Home = {
	parent: Instance?,
	anchor: Vector2,
	position: UDim2,
	size: UDim2,
	align: Enum.TextXAlignment,
}

type Parts = {
	gui: ScreenGui,
	menu: TextButton,
	menuBadge: TextLabel,
	car: TextButton,
	reset: TextButton,
	exit: TextButton,
	tray: Frame,
}

local buttons: { [Slot]: GuiObject } = {}
local squad: TextLabel? = nil
local squadHome: Home? = nil
local parts: Parts? = nil
local trayOpen = false
local driving = false
local compact = false
local exitCar: () -> () = function() end
local resetCar: () -> () = function() end
-- Each faded part's transparencies from before it faded, to fade back to.
local unfaded: { [Instance]: { [string]: number } } = {}
local getCar: () -> () = function() end

local place: () -> () -- forward declaration so build() can hook it up

local function sticker(name: string, parent: Instance, label: string): TextButton
	local b = UiStyle.sticker(name, parent, label)
	b.Size = UDim2.fromOffset(STICKER.X, STICKER.Y)
	UiStyle.springy(b)
	return b
end

local function setTray(open: boolean)
	trayOpen = open
	place()
end

local function seeThrough(item: Instance): { string }
	if item:IsA("TextButton") or item:IsA("TextLabel") then
		return { "BackgroundTransparency", "TextTransparency" }
	elseif item:IsA("UIStroke") then
		return { "Transparency" }
	elseif item:IsA("GuiObject") then
		return { "BackgroundTransparency" }
	end
	return {}
end

-- Fades the phone row (`roots` and everything in them) toward see-through,
-- or back to how it was.
local function fade(roots: { Instance }, faded: boolean)
	for _, root in roots do
		local items = root:GetDescendants()
		table.insert(items, root)
		for _, item in items do
			local saved = unfaded[item]
			local goal = {}
			if faded then
				if not saved then
					saved = {}
					for _, name in seeThrough(item) do
						(saved :: any)[name] = (item :: any)[name]
					end
					unfaded[item] = saved
				end
				for name, value in saved :: { [string]: number } do
					goal[name] = value + (1 - value) * FADED
				end
			elseif saved then
				goal = saved
				unfaded[item] = nil
			end
			if next(goal) then
				TweenService:Create(item, FADE, goal):Play()
			end
		end
	end
end

local function build(): Parts
	local gui = Instance.new("ScreenGui")
	gui.Name = "TopBar"
	gui.ResetOnSpawn = false
	gui.DisplayOrder = 5 -- above the HUD and touch buttons, like the menus

	local menu = sticker("Menu", gui, "MENU")
	local menuBadge = UiStyle.alert(menu)
	menu.Activated:Connect(function()
		setTray(not trayOpen)
	end)

	local car = sticker("Car", gui, "CAR")
	car.Activated:Connect(function()
		getCar()
	end)

	local tray = Instance.new("Frame")
	tray.Name = "Tray"
	tray.AnchorPoint = Vector2.new(1, 0)
	tray.BackgroundColor3 = UiStyle.Asphalt
	tray.Visible = false
	tray.Parent = gui
	UiStyle.corner(tray, 12)
	UiStyle.stroke(tray, 3, UiStyle.Ink, true)

	local reset = sticker("Reset", tray, "RESET")
	reset.Activated:Connect(function()
		setTray(false)
		resetCar()
	end)

	local exit = sticker("ExitCar", tray, "EXIT CAR")
	exit.Activated:Connect(function()
		setTray(false)
		exitCar()
	end)

	CleanFlight.onChanged(function(on: boolean)
		if on then
			setTray(false)
		end
		local p = parts
		if p then
			local roots: { Instance } = { p.menu, p.car }
			if buttons.Garage then
				table.insert(roots, buttons.Garage)
			end
			fade(roots, on)
		end
	end)

	gui.Parent = (Players.LocalPlayer :: Player):WaitForChild("PlayerGui")
	UiStyle.onLayout(function(now: boolean)
		compact = now
		trayOpen = false
		place()
	end)
	return { gui = gui, menu = menu, menuBadge = menuBadge, car = car, reset = reset, exit = exit, tray = tray }
end

local function ensure(): Parts
	local p = parts
	if not p then
		p = build()
		parts = p
	end
	return p
end

-- Puts a button in the row, `index` steps from the right.
local function inRow(b: GuiObject, index: number, parent: Instance)
	b.Parent = parent
	b.AnchorPoint = Vector2.new(0.5, 0.5)
	b.Position = UDim2.new(1, -EDGE - STICKER.X / 2 - STEP * index, 0, ROW_Y)
	b.Size = UDim2.fromOffset(STICKER.X, STICKER.Y)
end

function place()
	local p = parts
	if not p then
		return
	end

	if not compact then
		p.menu.Visible = false
		p.car.Visible = false
		p.tray.Visible = false
		local index = 0
		for _, slot in ROW do
			local b = buttons[slot]
			if b then
				inRow(b, index, p.gui)
				if b.Visible then
					index += 1
				end
			end
		end
		local label, home = squad, squadHome
		if label and home then
			label.Parent = home.parent
			label.AnchorPoint = home.anchor
			label.Position = home.position
			label.Size = home.size
			label.TextXAlignment = home.align
		end
		return
	end

	-- The phone row: MENU, then CAR on foot, then GARAGE, from the right.
	p.menu.Visible = true
	inRow(p.menu, 0, p.gui)
	local index = 1
	p.car.Visible = not driving and UserInputService.TouchEnabled
	if p.car.Visible then
		inRow(p.car, index, p.gui)
		index += 1
	end
	local garage = buttons.Garage
	if garage then
		inRow(garage, index, p.gui)
	end

	-- The tray: two buttons a row, so it fits under the top bar on the
	-- shortest phones, skipping what is hidden, then the squad label across
	-- the bottom.
	p.tray.Visible = trayOpen
	p.tray.Position = UDim2.new(1, -EDGE, 0, TRAY_GAP)
	local width = 2 * TRAY_ITEM.X + 3 * TRAY_GAP
	local count = 0
	local function cell(item: GuiObject)
		local column, row = count % 2, count // 2
		item.Parent = p.tray
		item.AnchorPoint = Vector2.new(0.5, 0.5)
		item.Position = UDim2.fromOffset(
			TRAY_GAP + column * (TRAY_ITEM.X + TRAY_GAP) + TRAY_ITEM.X / 2,
			TRAY_GAP + row * (TRAY_ITEM.Y + TRAY_GAP) + TRAY_ITEM.Y / 2
		)
		item.Size = UDim2.fromOffset(TRAY_ITEM.X, TRAY_ITEM.Y)
		if item.Visible then
			count += 1
		end
	end
	for _, slot in TRAY do
		local b = buttons[slot]
		if b then
			cell(b)
		end
	end
	p.reset.Visible = driving
	cell(p.reset)
	p.exit.Visible = driving
	cell(p.exit)
	local y = TRAY_GAP + math.ceil(count / 2) * (TRAY_ITEM.Y + TRAY_GAP)
	local label = squad
	if label then
		label.Parent = p.tray
		label.TextXAlignment = Enum.TextXAlignment.Center
		label.AnchorPoint = Vector2.new(0.5, 0)
		label.Position = UDim2.new(0.5, 0, 0, y)
		label.Size = UDim2.fromOffset(width - 2 * TRAY_GAP, SQUAD_HEIGHT)
		if label.Visible then
			y += SQUAD_HEIGHT + TRAY_GAP
		end
	end
	p.tray.Size = UDim2.fromOffset(width, y)
end

-- Places again whenever a button shows or hides, so the row leaves no hole
-- and the tray no gap.
local function follow(item: GuiObject)
	item:GetPropertyChangedSignal("Visible"):Connect(place)
end

-- Takes a menu's open button. On the phone layout, choosing one in the tray
-- closes the tray.
function TopBar.add(slot: Slot, button: GuiButton)
	local p = ensure()
	buttons[slot] = button
	follow(button)
	if table.find(TRAY, slot) then
		button.Activated:Connect(function()
			if trayOpen then
				setTray(false)
			end
		end)
	end
	-- MENU shows DAILY's "!" badge.
	local ready = button:FindFirstChild("Ready")
	if ready and ready:IsA("GuiObject") then
		local function mirror()
			p.menuBadge.Visible = ready.Visible
		end
		ready:GetPropertyChangedSignal("Visible"):Connect(mirror)
		mirror()
	end
	place()
end

-- Takes the squad label (InviteMenu), which moves into the tray on the phone
-- layout and stays where it was built on computers.
function TopBar.addSquad(label: TextLabel)
	ensure()
	squad = label
	squadHome = {
		parent = label.Parent,
		anchor = label.AnchorPoint,
		position = label.Position,
		size = label.Size,
		align = label.TextXAlignment,
	}
	follow(label)
	place()
end

-- What RESET, EXIT CAR, and CAR do: reset the car (R), get out of it, and get
-- a car (Z).
function TopBar.start(onReset: () -> (), onExitCar: () -> (), onGetCar: () -> ())
	resetCar = onReset
	exitCar = onExitCar
	getCar = onGetCar
	ensure()
	place()
end

-- Whether the player is driving: RESET and EXIT CAR show in the tray, CAR in
-- the row on foot.
function TopBar.setDriving(on: boolean)
	driving = on
	if not on then
		trayOpen = false
	end
	place()
end

return TopBar
