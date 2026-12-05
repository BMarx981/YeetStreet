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
-- On the phone layout (UiStyle.compact) a big chip would cover the car, so a
-- small one sits in the timer column at the top left (TimerChip) instead: the
-- percent and an x, or a small REBIRTH! button. Like the timer chips, it
-- hides in clean flight mode and during replays.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Rebirth = require(ReplicatedStorage.Rebirth)
local Tuning = require(ReplicatedStorage.Tuning)
local TimerChip = require(script.Parent.TimerChip)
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
local MINI_HEIGHT = 30 -- the phone chip, as tall as a timer chip
local MINI_ORDER = 3 -- under the streak, event, and golden chips
local MINI_ICON = "🔁"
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

	-- On the right, with the problem line under it.
	holder.AnchorPoint = Vector2.new(1, 0.5)
	holder.Position = UDim2.new(1, -16, C.Height, 0)
	problemLine.AnchorPoint = Vector2.new(1, 0)
	problemLine.Position = UDim2.new(1, 0, 1, 6)
	problemLine.TextXAlignment = Enum.TextXAlignment.Right

	-- The phone chip: the percent and an x.
	local mini = Instance.new("Frame")
	mini.Name = "Rebirth"
	mini.BackgroundColor3 = UiStyle.Ink
	mini.BackgroundTransparency = 0.25
	mini.Size = UDim2.fromOffset(0, MINI_HEIGHT)
	mini.AutomaticSize = Enum.AutomaticSize.X
	mini.Visible = false
	UiStyle.corner(mini, 8)
	local miniPadding = Instance.new("UIPadding")
	miniPadding.PaddingLeft = UDim.new(0, 8)
	miniPadding.PaddingRight = UDim.new(0, 3)
	miniPadding.Parent = mini
	local miniList = Instance.new("UIListLayout")
	miniList.FillDirection = Enum.FillDirection.Horizontal
	miniList.VerticalAlignment = Enum.VerticalAlignment.Center
	miniList.SortOrder = Enum.SortOrder.LayoutOrder
	miniList.Padding = UDim.new(0, 6)
	miniList.Parent = mini
	local miniPercent = UiStyle.text("Percent", mini, 20, true)
	miniPercent.TextColor3 = UiStyle.Yellow
	miniPercent.Size = UDim2.fromOffset(0, MINI_HEIGHT)
	miniPercent.AutomaticSize = Enum.AutomaticSize.X
	miniPercent.LayoutOrder = 1
	local miniClose = close:Clone()
	miniClose.Size = UDim2.fromOffset(24, 24)
	miniClose.LayoutOrder = 2
	miniClose.Parent = mini
	TimerChip.add(mini, MINI_ORDER)

	-- And the small REBIRTH! button it pops into, with a refused rebirth's
	-- reason beside it.
	local miniReady = Instance.new("Frame")
	miniReady.Name = "RebirthReady"
	miniReady.BackgroundTransparency = 1
	miniReady.Size = UDim2.fromOffset(0, MINI_HEIGHT)
	miniReady.AutomaticSize = Enum.AutomaticSize.X
	miniReady.Visible = false
	local readyList = miniList:Clone()
	readyList.Parent = miniReady
	local miniButton = UiStyle.sticker("Rebirth", miniReady, "REBIRTH!")
	miniButton.TextSize = 18
	miniButton.Size = UDim2.fromOffset(110, MINI_HEIGHT)
	miniButton.BackgroundColor3 = UiStyle.Red
	miniButton.TextColor3 = Color3.new(1, 1, 1)
	miniButton.LayoutOrder = 1
	UiStyle.springy(miniButton)
	local miniProblem = UiStyle.text("Problem", miniReady, 15, true)
	miniProblem.Size = UDim2.fromOffset(0, MINI_HEIGHT)
	miniProblem.AutomaticSize = Enum.AutomaticSize.X
	miniProblem.LayoutOrder = 2
	miniProblem.Visible = false
	TimerChip.add(miniReady, MINI_ORDER)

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
		local compact = UiStyle.compact()
		holder.Visible = not compact
		progress.Visible = state == "Progress"
		button.Visible = state == "Ready"
		button.Active = state == "Ready" and not compact
		mini.Visible = compact and state == "Progress"
		miniReady.Visible = compact and state == "Ready"
		miniButton.Active = state == "Ready" and compact
		TweenService:Create(fill, FILL, { Size = UDim2.fromScale(done, 1) }):Play()
		percent.Text = `{Rebirth.percent(done)}%`
		miniPercent.Text = `{MINI_ICON} {Rebirth.percent(done)}%`
		pay.Text = `x{Rebirth.payMultiplier(rebirths + 1, Tuning.Rebirth)} run pay`
		if state ~= shown then
			if state == "Ready" then
				UiStyle.bounce(if compact then miniReady else button)
				UiStyle.play("Open")
			elseif state == "Progress" then
				UiStyle.bounce(if compact then mini else progress)
			end
			shown = state
		end
		if state == "Hidden" then
			problemLine.Visible = false
			miniProblem.Visible = false
		end
	end

	local problemAt = 0
	local function problem(text: string)
		problemAt = os.clock()
		local at = problemAt
		problemLine.Text = text
		problemLine.Visible = true
		miniProblem.Text = text
		miniProblem.Visible = true
		UiStyle.shake(if UiStyle.compact() then miniButton else button)
		task.delay(C.ProblemTime, function()
			if problemAt == at then
				problemLine.Visible = false
				miniProblem.Visible = false
			end
		end)
	end

	local function dismiss()
		dismissed = true
		UiStyle.play("Close")
		refresh()
	end
	close.Activated:Connect(dismiss)
	miniClose.Activated:Connect(dismiss)
	for _, b in { button, miniButton } do
		b.Activated:Connect(function()
			if b.Active then
				onTap(problem)
			end
		end)
	end
	for _, name in { "Cash", "CarsOwned", "Rebirths" } do
		player:GetAttributeChangedSignal(name):Connect(refresh)
	end
	-- Again whenever the layout switches between phone and computer.
	UiStyle.onLayout(function()
		refresh()
	end)

	-- A ready button bounces now and then, so it gets noticed.
	task.spawn(function()
		while true do
			task.wait(C.PulseEvery)
			if button.Visible and holder.Visible then
				UiStyle.pulse(button)
			elseif miniReady.Visible then
				UiStyle.pulse(miniButton)
			end
		end
	end)

	return { problem = problem }
end

return RebirthChip
