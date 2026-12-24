--!strict
-- The buttons on the left side of the screen, in one tidy block: the wide Heroes button and small
-- tiles below it, above the thumbstick. Yen is above the hotbar. Each menu's own script adds its
-- button here.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local UiStyle = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("UiStyle"))
local Widgets = require(script.Parent:WaitForChild("Widgets"))

local Colors = UiStyle.Colors
local White, Ink = Colors.White, Colors.Outline

local TILE, GAP = 56, 8
local WIDTH, MAIN_HEIGHT = TILE * 2 + GAP, 46
local INSET = 4 -- pixels from the rim to the striped middle
local STRIPES = 9 -- in each half. A gradient can't have more.

local gui = Instance.new("ScreenGui")
gui.Name = "Dock"
gui.ResetOnSpawn = false
local frame = Instance.new("Frame")
frame.Name = "Buttons"
frame.AnchorPoint = Vector2.new(0, 0.5)
frame.Size = UDim2.fromOffset(WIDTH, MAIN_HEIGHT + TILE * 2 + GAP * 2)
frame.BackgroundTransparency = 1
frame.Parent = gui

local Dock = {}
Dock.Width = WIDTH + 24 -- pixels that other things on the left have to stay clear of

local yen = Instance.new("TextLabel")
yen.Name = "Yen"
yen.AnchorPoint = Vector2.new(0.5, 1)
yen.Size = UDim2.fromOffset(220, 28)
yen.BackgroundTransparency = 1
yen.TextScaled = true
UiStyle.text(yen, 3)
yen.TextColor3 = Colors.Yellow
yen.Parent = gui
Dock.Yen = yen

local function place()
	local height = gui.AbsoluteSize.Y
	-- Computers have the chat above the buttons, and phones the thumbstick below them.
	frame.Position = UDim2.new(0, 12, if height < 500 then 0.4 else 0.5, 0)
	-- Above the heads of the heroes in Hotbar, which is smaller on small screens too.
	yen.Position = UDim2.new(0.5, 0, 1, -20 - 116 * math.clamp(height / 600, 0.8, 1))
end
gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(place)
place()
gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")

-- Slanted stripes that are strong in two corners, and gone in the middle.
local function addStripes(middle: Frame, theme: UiStyle.Theme)
	for half = 0, 1 do
		local stripes = Instance.new("Frame")
		stripes.Name = "Stripes"
		stripes.Size = UDim2.fromScale(1, 1)
		stripes.BackgroundColor3 = theme[half + 1]
		stripes.BorderSizePixel = 0
		local round = Instance.new("UICorner")
		round.CornerRadius = UDim.new(0, 5)
		round.Parent = stripes
		local points: { NumberSequenceKeypoint } = {}
		for index = 0, STRIPES * 2 do
			local place = index / (STRIPES * 4) -- 0 is the corner, 0.5 the middle
			local clear = if index % 2 == 0 then 0.35 + place * 1.2 else 1
			table.insert(points, NumberSequenceKeypoint.new(place, math.min(clear, 1)))
		end
		table.insert(points, NumberSequenceKeypoint.new(1, 1))
		local fade = Instance.new("UIGradient")
		fade.Rotation = 45 + half * 180 -- the second half starts in the other corner
		fade.Transparency = NumberSequence.new(points)
		fade.Parent = stripes
		stripes.Parent = middle
	end
end

local function addButton(name: string, size: UDim2, position: UDim2, theme: UiStyle.Theme): TextButton
	local first, last = theme[1], theme[2]
	local button = Widgets.createButton(frame, name, size, position, first:Lerp(last, 0.5):Lerp(Ink, 0.8))
	button.Text = ""
	local padding = button:FindFirstChildOfClass("UIPadding")
	if padding then
		padding:Destroy()
	end
	local corner = button:FindFirstChildOfClass("UICorner") :: UICorner
	corner.CornerRadius = UDim.new(0, 9)

	button:SetAttribute("OwnRim", true)
	local border = button:FindFirstChild("Border") :: UIStroke
	border.Thickness = 3
	border.Color = White
	local blend = border:FindFirstChildOfClass("UIGradient") :: UIGradient
	blend.Rotation = 45
	blend.Color = ColorSequence.new(first:Lerp(White, 0.12), last:Lerp(White, 0.12))
	local edge = button:FindFirstChild("Edge") :: UIShadow
	edge.Color = first:Lerp(last, 0.5):Lerp(Ink, 0.85)
	edge.Spread = UDim2.fromOffset(5, 5)
	local glow = Instance.new("UIShadow")
	glow.Name = "Glow"
	glow.Color = first:Lerp(last, 0.5)
	glow.Transparency = 0.5
	glow.BlurRadius = UDim.new(0, 12)
	glow.Spread = UDim2.fromOffset(6, 6)
	glow.ZIndex = -2
	glow.Parent = button

	local middle = Instance.new("Frame")
	middle.Name = "Middle"
	middle.Position = UDim2.fromOffset(INSET, INSET)
	middle.Size = UDim2.new(1, -INSET * 2, 1, -INSET * 2)
	middle.BackgroundColor3 = White
	middle.BorderSizePixel = 0
	local round = Instance.new("UICorner")
	round.CornerRadius = UDim.new(0, 5)
	round.Parent = middle
	local shade = Instance.new("UIGradient")
	shade.Rotation = 45
	shade.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, first:Lerp(Ink, 0.45)),
		ColorSequenceKeypoint.new(0.5, first:Lerp(last, 0.5):Lerp(Ink, 0.78)),
		ColorSequenceKeypoint.new(1, last:Lerp(Ink, 0.5)),
	})
	shade.Parent = middle
	addStripes(middle, theme)
	middle.Parent = button
	return button
end

-- The wide button on top. Returns the small line of text below its name too.
function Dock.addMain(name: string, icon: string, sign: string, theme: UiStyle.Theme): (TextButton, TextLabel)
	local button = addButton(name, UDim2.fromOffset(WIDTH, MAIN_HEIGHT), UDim2.new(), theme)
	UiStyle.icon(button, icon, sign, 32, theme).Position = UDim2.fromOffset(8, 7)
	local caption = Widgets.createText(button, "Caption", UDim2.new(1, -48, 0, 22), UDim2.fromOffset(44, 4), 21)
	caption.Text = name
	local warm = Instance.new("UIGradient")
	warm.Rotation = 90
	warm.Color = ColorSequence.new(theme[2]:Lerp(White, 0.45), theme[2])
	warm.Parent = caption
	local small = Widgets.createText(button, "Small", UDim2.new(1, -48, 0, 15), UDim2.fromOffset(44, 26), 14)
	return button, small
end

-- A small tile with an icon and its name. place counts from 1, left to right and down. The icons are
-- in UiStyle.icon, and sign is the Japanese letter that replaces one.
function Dock.addTile(name: string, place: number, icon: string, sign: string, theme: UiStyle.Theme): TextButton
	local column, row = (place - 1) % 2, (place - 1) // 2
	local at = UDim2.fromOffset(column * (TILE + GAP), MAIN_HEIGHT + GAP + row * (TILE + GAP))
	local button = addButton(name, UDim2.fromOffset(TILE, TILE), at, theme)
	UiStyle.icon(button, icon, sign, 34, theme).Position = UDim2.fromOffset((TILE - 34) / 2, 6)
	local caption = Widgets.createText(button, "Caption", UDim2.new(1, 8, 0, 16), UDim2.new(0, -4, 1, -19), 15)
	caption.ZIndex = 3
	caption.Text = name
	return button
end

-- A small mark on the corner of a button that has something to do.
function Dock.setAlert(button: GuiObject, on: boolean)
	local mark = button:FindFirstChild("Alert") :: Frame?
	if not mark then
		local new = Instance.new("Frame")
		new.Name = "Alert"
		new.AnchorPoint = Vector2.new(0.5, 0.5)
		new.Size = UDim2.fromOffset(20, 20)
		new.Position = UDim2.new(1, 0, 0, 2)
		new.ZIndex = 5
		UiStyle.box(new, Colors.Red, 8, 2.5)
		UiStyle.round(new)
		local label = Widgets.createText(new, "Mark", UDim2.fromScale(1, 1), UDim2.new(), 17)
		label.Text = "!"
		label.ZIndex = 6
		new.Parent = button
		mark = new
	end
	(mark :: Frame).Visible = on
end

return Dock
