--!strict
-- RebirthChip (ModuleScript) -> StarterPlayerScripts.RebirthChip
-- A chip on the right of the screen, above the run card and the garage
-- panel. From Tuning.RebirthChip.ShowAt of the way to the next rebirth
-- (Rebirth.progress) it shows NEXT REBIRTH with a bar and the percent, and an
-- x that hides it until the needed car is owned. Once it is, the chip pops
-- into a REBIRTH button with the new run pay. Rebirth.chip picks which.
-- Reads the Cash, CarsOwned, and Rebirths attributes Garage sets; a new
-- rebirth starts it over, undismissed. What a tap does is up to its owner
-- (GarageMenu), which can show a refused rebirth's reason on the chip.
-- On the phone layout (UiStyle.compact) the touch buttons fill the right
-- side, so a smaller chip sits top middle, and it hides while a menu or the
-- run card is up, and in clean flight mode (CleanFlight).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Rebirth = require(ReplicatedStorage.Rebirth)
local Tuning = require(ReplicatedStorage.Tuning)
local CleanFlight = require(script.Parent.CleanFlight)
local Hud = require(script.Parent.Hud)
local UiStyle = require(script.Parent.UiStyle)

local RebirthChip = {}

-- `problem` shows a line under the chip for a while, such as why a rebirth
-- was refused.
export type Chip = {
	problem: (text: string) -> (),
}

local C = Tuning.RebirthChip
local HEIGHT = 64
local BAR_HEIGHT = 12
local FILL = TweenInfo.new(0.3, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)

local player = Players.LocalPlayer :: Player

local function number(name: string): number
	local value = player:GetAttribute(name)
	return if typeof(value) == "number" then value else 0
end

local function owned(): { string }
	local value = player:GetAttribute("CarsOwned")
	return if typeof(value) == "string" and value ~= "" then string.split(value, ",") else {}
end

-- `onTap` runs when the REBIRTH button is pressed, with the chip's problem
-- function for it to report a refusal.
function RebirthChip.new(parent: Instance, onTap: (problem: (string) -> ()) -> ()): Chip
	local gui = Instance.new("ScreenGui")
	gui.Name = "RebirthChip"
	gui.ResetOnSpawn = false
	gui.DisplayOrder = 6 -- above the garage panel, under the confirm screen
	gui.Parent = parent

	local holder = Instance.new("Frame")
	holder.Name = "Chip"
	holder.Size = UDim2.fromOffset(C.Width, HEIGHT)
	holder.BackgroundTransparency = 1
	holder.Parent = gui
	local scale = Instance.new("UIScale")
	scale.Parent = holder

	-- The progress chip.
	local progress = Instance.new("Frame")
	progress.Name = "Progress"
	progress.AnchorPoint = Vector2.new(0.5, 0.5) -- so it bounces in place
	progress.Position = UDim2.fromScale(0.5, 0.5)
	progress.Size = UDim2.fromScale(1, 1)
	progress.BackgroundColor3 = UiStyle.Asphalt
	progress.BackgroundTransparency = 0.1
	progress.Visible = false
	progress.Parent = holder
	UiStyle.corner(progress, 10)
	UiStyle.stroke(progress, 3, UiStyle.Yellow, true)

	local title = UiStyle.text("Title", progress, 20, true)
	title.Text = "NEXT REBIRTH"
	title.Position = UDim2.fromOffset(12, 6)
	title.Size = UDim2.new(1, -48, 0, 24)
	title.TextColor3 = UiStyle.Yellow

	local close = Instance.new("TextButton")
	close.Name = "Close"
	close.Text = "x"
	close.Font = UiStyle.TitleFont
	close.TextSize = 20
	close.TextColor3 = Color3.new(1, 1, 1)
	close.BackgroundColor3 = UiStyle.Ink
	close.AnchorPoint = Vector2.new(1, 0)
	close.Position = UDim2.new(1, -6, 0, 6)
	close.Size = UDim2.fromOffset(26, 26)
	close.Parent = progress
	UiStyle.corner(close, 13)

	local bar = Instance.new("Frame")
	bar.Name = "Bar"
	bar.Position = UDim2.fromOffset(12, 40)
	bar.Size = UDim2.new(1, -78, 0, BAR_HEIGHT)
	bar.BackgroundColor3 = UiStyle.Ink
	bar.BorderSizePixel = 0
	bar.Parent = progress
	UiStyle.corner(bar, BAR_HEIGHT // 2)

	local fill = Instance.new("Frame")
	fill.Name = "Fill"
	fill.Size = UDim2.fromScale(0, 1)
	fill.BackgroundColor3 = UiStyle.Yellow
	fill.BorderSizePixel = 0
	fill.Parent = bar
	UiStyle.corner(fill, BAR_HEIGHT // 2)

	local percent = UiStyle.text("Percent", progress, 20, true)
	percent.AnchorPoint = Vector2.new(1, 0)
	percent.Position = UDim2.new(1, -10, 0, 33)
	percent.Size = UDim2.fromOffset(56, 24)
	percent.TextXAlignment = Enum.TextXAlignment.Right

	-- The REBIRTH button it pops into.
	local button = UiStyle.sticker("Rebirth", holder, "")
	button.Size = UDim2.fromScale(1, 1)
	button.BackgroundColor3 = UiStyle.Red
	button.Visible = false
	UiStyle.springy(button)

	local word = UiStyle.text("Word", button, 30, true)
	word.Text = "REBIRTH!"
	word.Size = UDim2.new(1, 0, 0, 36)
	word.Position = UDim2.fromOffset(0, 4)
	word.TextXAlignment = Enum.TextXAlignment.Center

	local pay = UiStyle.text("Pay", button, 16, false)
	pay.Size = UDim2.new(1, 0, 0, 18)
	pay.Position = UDim2.fromOffset(0, 40)
	pay.TextXAlignment = Enum.TextXAlignment.Center

	local problemLine = UiStyle.text("Problem", holder, 15, true)
	problemLine.Size = UDim2.new(1, 40, 0, 36) -- room for two lines
	problemLine.TextYAlignment = Enum.TextYAlignment.Top
	problemLine.TextWrapped = true
	problemLine.Visible = false

	-- On the right on computers, top middle on the phone layout, with the
	-- problem line under it lined up the same way.
	UiStyle.onLayout(function(compact: boolean)
		holder.AnchorPoint = if compact then Vector2.new(0.5, 0) else Vector2.new(1, 0.5)
		holder.Position = if compact then UDim2.new(0.5, 0, 0, C.CompactTop) else UDim2.new(1, -16, C.Height, 0)
		scale.Scale = if compact then C.CompactScale else 1
		problemLine.AnchorPoint = if compact then Vector2.new(0.5, 0) else Vector2.new(1, 0)
		problemLine.Position = if compact then UDim2.new(0.5, 0, 1, 6) else UDim2.new(1, 0, 1, 6)
		problemLine.TextXAlignment = if compact then Enum.TextXAlignment.Center else Enum.TextXAlignment.Right
	end)

	-- On the phone layout, menus and the run card show where the chip sits.
	RunService.Heartbeat:Connect(function()
		holder.Visible = not (CleanFlight.active() or UiStyle.compact() and (UiStyle.panelOpen() or Hud.cardShowing()))
	end)

	local dismissed = false
	local shown: Rebirth.ChipState = "Hidden"
	local rebirths = Rebirth.count(player:GetAttribute("Rebirths"))

	local function refresh()
		local now = Rebirth.count(player:GetAttribute("Rebirths"))
		if now ~= rebirths then
			rebirths = now
			dismissed = false
		end
		local done = Rebirth.progress(owned(), number("Cash"), rebirths, Tuning.Ladder, Tuning.Rebirth)
		local state = Rebirth.chip(done, dismissed, C.ShowAt)
		progress.Visible = state == "Progress"
		button.Visible = state == "Ready"
		button.Active = state == "Ready"
		TweenService:Create(fill, FILL, { Size = UDim2.fromScale(done, 1) }):Play()
		percent.Text = `{Rebirth.percent(done)}%`
		pay.Text = `x{Rebirth.payMultiplier(rebirths + 1, Tuning.Rebirth)} run pay`
		if state ~= shown then
			if state == "Ready" then
				UiStyle.bounce(button)
				UiStyle.play("Open")
			elseif state == "Progress" then
				UiStyle.bounce(progress)
			end
			shown = state
		end
		if state == "Hidden" then
			problemLine.Visible = false
		end
	end

	local problemAt = 0
	local function problem(text: string)
		problemAt = os.clock()
		local at = problemAt
		problemLine.Text = text
		problemLine.Visible = true
		UiStyle.shake(button)
		task.delay(C.ProblemTime, function()
			if problemAt == at then
				problemLine.Visible = false
			end
		end)
	end

	close.Activated:Connect(function()
		dismissed = true
		UiStyle.play("Close")
		refresh()
	end)
	button.Activated:Connect(function()
		if button.Active then
			onTap(problem)
		end
	end)
	for _, name in { "Cash", "CarsOwned", "Rebirths" } do
		player:GetAttributeChangedSignal(name):Connect(refresh)
	end
	refresh()

	-- A ready button bounces now and then, so it gets noticed.
	task.spawn(function()
		while true do
			task.wait(C.PulseEvery)
			if button.Visible then
				UiStyle.pulse(button)
			end
		end
	end)

	return { problem = problem }
end

return RebirthChip
