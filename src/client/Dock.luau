--!strict
-- The buttons on the left side of the screen, in one tidy block: the wide Heroes button, small tiles
-- below it, and a little gear in the corner. Yen is above the hotbar. Each menu's own script adds its
-- button here.

local Players = game:GetService("Players")
local GuiService = game:GetService("GuiService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local UiStyle = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("UiStyle"))
local Settings = require(script.Parent:WaitForChild("Settings"))
local Widgets = require(script.Parent:WaitForChild("Widgets"))

local Colors = UiStyle.Colors
local White, Black = Colors.White, Color3.new()

-- Pixels. Sizes are without the dark line around a button.
local TILE, GAP = 52, 6
local WIDTH, MAIN_HEIGHT = TILE * 2 + GAP, 44
local GEAR = 34
local OUTLINE = 2
local LEFT = 9 -- from the side of the screen
local BIG_CORNER, SMALL_CORNER = 13, 4 -- see UiStyle.leaf
local INSET = 4 -- from the outside of the rim to the striped middle
local SMALL_SCREEN = 500 -- pixels high
local LOW_HEIGHT = 40 -- of the wide button below the tiles
local LIGHT_TIME = 2.8 -- seconds from one light on the wide button to the next
local RAY_TURN = 24 -- seconds for a whole turn of the rays behind its icon

local gui = Instance.new("ScreenGui")
gui.Name = "Dock"
gui.ResetOnSpawn = false
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
local frame = Instance.new("Frame")
frame.Name = "Buttons"
frame.Size = UDim2.fromOffset(WIDTH, MAIN_HEIGHT + (TILE + GAP) * 2)
frame.BackgroundTransparency = 1
frame.Parent = gui

local Dock = {}
Dock.Width = LEFT + WIDTH + 16 -- pixels that other things on the left have to stay clear of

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

local corner: TextButton? = nil -- the gear
local low: TextButton? = nil -- the wide button of addLow
local function place()
	local height = gui.AbsoluteSize.Y
	-- Computers have the chat above the buttons, and phones the thumbstick below them. All of it stands
	-- on whole pixels, for the fine pattern.
	local isSmall = height < SMALL_SCREEN
	local tall = MAIN_HEIGHT + (TILE + GAP) * 2
	if low then
		-- Below the tiles it would be on the thumbstick of a phone, so there it is beside the gear.
		low.Position = UDim2.fromOffset(WIDTH / 2, LOW_HEIGHT / 2)
			+ (if isSmall then UDim2.fromOffset(GEAR + GAP, 3 - GAP - LOW_HEIGHT) else UDim2.fromOffset(0, tall + GAP))
		frame.Size = UDim2.fromOffset(WIDTH, if isSmall then tall else tall + GAP + LOW_HEIGHT)
	end
	local top = math.round(height * (if isSmall then 0.4 else 0.5) - frame.Size.Y.Offset / 2)
	frame.Position = UDim2.fromOffset(LEFT, top)
	if corner then
		local y = if isSmall then top - GEAR - GAP else height - GEAR - 9
		corner.Position = UDim2.fromOffset(LEFT + GEAR / 2, y + GEAR / 2)
	end
	-- Above the heads of the heroes in Hotbar, which is smaller on small screens too.
	yen.Position = UDim2.new(0.5, 0, 1, -20 - 116 * math.clamp(height / 600, 0.8, 1))
end
gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(place)
place()
gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")

-- The colour of a theme somewhere between its first and last one, from 0 to 1. light is 1, or less to
-- make it darker.
local function getColor(theme: UiStyle.Theme, share: number, light: number): Color3
	local middle = theme.Middle or theme.First:Lerp(theme.Last, 0.5)
	local color = if share < 0.5 then theme.First:Lerp(middle, share * 2) else middle:Lerp(theme.Last, share * 2 - 1)
	return Black:Lerp(color, light)
end

local function blend(theme: UiStyle.Theme, light: number): ColorSequence
	return ColorSequence.new({
		ColorSequenceKeypoint.new(0, getColor(theme, 0, light)),
		ColorSequenceKeypoint.new(0.5, getColor(theme, 0.5, light)),
		ColorSequenceKeypoint.new(1, getColor(theme, 1, light)),
	})
end

-- What the inside of a button looks like, from its top left corner to the bottom right one. Fills has
-- the parts with a plain colour, from 0 to 1, and there are slanted stripes between them. Lights says
-- how bright the colours are at some places.
type Pattern = { Fills: { { number } }, Lights: { { number } }, Stripe: number, Checker: number }
local SQUARE: Pattern = {
	Fills = { { 0, 0.297 }, { 0.605, 0.657 }, { 0.698, 1 } },
	Lights = { { 0, 0.78 }, { 0.3, 0.58 }, { 0.6, 0.52 }, { 0.7, 0.56 }, { 1, 0.78 } },
	Stripe = 3.5, -- pixels from one to the next
	Checker = 22, -- pixels that the fine pattern reaches along the sides, from two corners
}
local WIDE: Pattern = {
	Fills = { { 0, 0.13 }, { 0.27, 0.72 }, { 0.75, 0.78 }, { 0.87, 1 } },
	Lights = { { 0, 0.7 }, { 0.13, 0.6 }, { 0.27, 0.42 }, { 0.42, 0.2 }, { 0.56, 0.42 }, { 0.68, 0.24 }, { 0.78, 0.5 }, { 0.87, 0.6 }, { 1, 0.78 } },
	Stripe = 2.9,
	Checker = 19,
}

local function addLayer(parent: Instance, name: string): (Frame, UIGradient)
	local layer = Instance.new("Frame")
	layer.Name = name
	layer.Size = UDim2.fromScale(1, 1)
	layer.BackgroundColor3 = White
	layer.BorderSizePixel = 0
	local gradient = Instance.new("UIGradient")
	gradient.Rotation = 45
	gradient.Parent = layer
	UiStyle.leaf(layer, BIG_CORNER - INSET + 1, 1)
	layer.Parent = parent
	return layer, gradient
end

local function addPattern(middle: Frame, size: Vector2, pattern: Pattern, theme: UiStyle.Theme)
	local length = size.X + size.Y
	local stripes, tint = addLayer(middle, "Stripes")
	stripes.BackgroundColor3 = getColor(theme, 0.5, 0.45)
	tint.TileMode = Enum.GradientTileMode.Repeat
	tint.Scale = pattern.Stripe / length
	tint.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.1),
		NumberSequenceKeypoint.new(0.45, 0.1),
		NumberSequenceKeypoint.new(0.55, 1),
		NumberSequenceKeypoint.new(0.95, 1),
		NumberSequenceKeypoint.new(1, 0.1),
	})

	local _, plain = addLayer(middle, "Fills")
	local colors: { ColorSequenceKeypoint } = {}
	for _, light in pattern.Lights do
		table.insert(colors, ColorSequenceKeypoint.new(light[1], getColor(theme, light[1], light[2])))
	end
	plain.Color = ColorSequence.new(colors)
	local shown: { NumberSequenceKeypoint } = {}
	for _, fill in pattern.Fills do
		if fill[1] > 0 then
			table.insert(shown, NumberSequenceKeypoint.new(fill[1] - 0.004, 1))
		end
		table.insert(shown, NumberSequenceKeypoint.new(fill[1], 0))
		table.insert(shown, NumberSequenceKeypoint.new(fill[2], 0))
		if fill[2] < 1 then
			table.insert(shown, NumberSequenceKeypoint.new(fill[2] + 0.004, 1))
		end
	end
	plain.Transparency = NumberSequence.new(shown)

	local checker = Instance.new("Frame")
	checker.Name = "Checker"
	checker.Size = UDim2.fromScale(1, 1)
	checker.BackgroundTransparency = 1
	checker.Parent = middle
	for row = 0, pattern.Checker - 2 do
		local wide = pattern.Checker - row
		UiStyle.addChecker(checker, size.X - wide, size.X, row, 0.3)
		UiStyle.addChecker(checker, 0, wide, size.Y - 1 - row, 0.3)
	end
end

local function addButton(parent: Instance, name: string, size: Vector2, position: UDim2, theme: UiStyle.Theme): TextButton
	local button = Widgets.createButton(parent, name, UDim2.fromOffset(size.X, size.Y), position, White)
	Widgets.makeCard(button)
	UiStyle.leaf(button, BIG_CORNER, SMALL_CORNER)
	button:SetAttribute("OwnRim", true)
	local gap = button:FindFirstChild("Shine") :: UIGradient -- the dark part inside the rim
	gap.Rotation = 45
	gap.Color = blend(theme, 0.2)
	local border = button:FindFirstChild("Border") :: UIStroke
	border.Thickness = 2
	border.Color = White
	local rim = border:FindFirstChildOfClass("UIGradient") :: UIGradient
	rim.Rotation = 45
	rim.Color = blend(theme, 1)
	local edge = button:FindFirstChild("Edge") :: UIShadow
	edge.Color = getColor(theme, 0.5, 0.2)
	edge.Spread = UDim2.fromOffset(OUTLINE * 2, OUTLINE * 2)
	local glow = Instance.new("UIShadow")
	glow.Name = "Glow"
	glow.Color = getColor(theme, 0.5, 1)
	glow.Transparency = 0.6
	glow.BlurRadius = UDim.new(0, 12)
	glow.Spread = UDim2.fromOffset(OUTLINE * 2, OUTLINE * 2)
	glow.ZIndex = -2
	glow.Parent = button
	return button
end

local function addMiddle(button: TextButton): Frame
	local middle = Instance.new("Frame")
	middle.Name = "Middle"
	middle.Position = UDim2.fromOffset(INSET, INSET)
	middle.Size = UDim2.new(1, -INSET * 2, 1, -INSET * 2)
	middle.BackgroundTransparency = 1
	middle.Parent = button
	return middle
end

-- An icon in the colours of the theme, with two bands of light on it.
local function addIcon(button: TextButton, icon: string, sign: string, size: number, x: number, y: number, theme: UiStyle.Theme): TextLabel
	local label = UiStyle.icon(button, icon, sign, size)
	label.AnchorPoint = Vector2.new(0.5, 0.5)
	label.Position = UDim2.fromOffset(x, y)
	local outline = label:FindFirstChildOfClass("UIStroke")
	if outline then
		outline.Thickness = 2.4
		outline.Color = getColor(theme, 0.5, 0.12)
	end
	local shine = Instance.new("UIGradient")
	shine.Rotation = 45
	local points: { ColorSequenceKeypoint } = {}
	for _, step in { { 0, 0 }, { 0.34, 0 }, { 0.35, 0.2 }, { 0.46, 0.2 }, { 0.47, 0 }, { 0.5, 0 }, { 0.51, 0.2 }, { 0.55, 0.2 }, { 0.56, 0 }, { 1, 0 } } do
		local color = getColor(theme, step[1], 1)
		table.insert(points, ColorSequenceKeypoint.new(step[1], color:Lerp(White, step[2])))
	end
	shine.Color = ColorSequence.new(points)
	shine.Parent = label
	return label
end

local function addCaption(button: TextButton, text: string, size: UDim2, position: UDim2, textSize: number): TextLabel
	local caption = Widgets.createText(button, "Caption", size, position, textSize)
	caption.Text = text
	caption.ZIndex = 5
	local outline = caption:FindFirstChildOfClass("UIStroke")
	if outline then
		outline.Thickness = 2
	end
	return caption
end

local moving: { (time: number) -> () } = {}

-- The wide button on top. Light travels across it all the time.
function Dock.addMain(name: string, icon: string, sign: string, theme: UiStyle.Theme): TextButton
	local button = addButton(frame, name, Vector2.new(WIDTH, MAIN_HEIGHT), UDim2.new(), theme)
	local middle = addMiddle(button)
	addPattern(middle, Vector2.new(WIDTH - INSET * 2, MAIN_HEIGHT - INSET * 2), WIDE, theme)
	local rays = UiStyle.addRays(button, UDim2.fromOffset(25, MAIN_HEIGHT / 2), 78, 5, 0.75, Color3.fromRGB(255, 200, 110), Color3.fromRGB(255, 80, 80))
	local label = addIcon(button, icon, sign, 35, 25, MAIN_HEIGHT / 2, theme)
	label.ZIndex = 3
	local caption = addCaption(button, name, UDim2.new(1, -48, 0, 26), UDim2.fromOffset(42, MAIN_HEIGHT / 2 - 13), 20)
	local warm = Instance.new("UIGradient")
	warm.Rotation = 90
	local top, bottom = Color3.fromRGB(251, 204, 98), Color3.fromRGB(236, 88, 80)
	warm.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, top),
		ColorSequenceKeypoint.new(0.25, top),
		ColorSequenceKeypoint.new(0.8, bottom),
		ColorSequenceKeypoint.new(1, bottom),
	})
	warm.Parent = caption

	local layer, light = addLayer(middle, "Light")
	layer.ZIndex = 4
	layer.BackgroundColor3 = theme.Bright:Lerp(White, 0.5)
	light.Rotation = 25
	light.TileMode = Enum.GradientTileMode.Repeat
	light.Scale = 1.25 -- one light behind the other, without a pause
	light.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1),
		NumberSequenceKeypoint.new(0.36, 1),
		NumberSequenceKeypoint.new(0.47, 0.62),
		NumberSequenceKeypoint.new(0.53, 0.62),
		NumberSequenceKeypoint.new(0.64, 1),
		NumberSequenceKeypoint.new(1, 1),
	})
	table.insert(moving, function(time: number)
		light.Offset = Vector2.new((time / LIGHT_TIME % 1 - 0.5) * light.Scale, 0)
		rays.Rotation = time / RAY_TURN % 1 * 360
	end)
	return button
end

-- A small tile with an icon and its name. at counts from 1, left to right and down. The icons are in
-- UiStyle.icon, and sign is the Japanese letter that replaces one.
function Dock.addTile(name: string, at: number, icon: string, sign: string, theme: UiStyle.Theme): TextButton
	local column, row = (at - 1) % 2, (at - 1) // 2
	local position = UDim2.fromOffset(column * (TILE + GAP), MAIN_HEIGHT + GAP + row * (TILE + GAP))
	local button = addButton(frame, name, Vector2.new(TILE, TILE), position, theme)
	addPattern(addMiddle(button), Vector2.new(TILE - INSET * 2, TILE - INSET * 2), SQUARE, theme)
	addIcon(button, icon, sign, 32, TILE / 2, TILE / 2 - 3, theme).ZIndex = 3
	addCaption(button, name, UDim2.new(1, 12, 0, 18), UDim2.new(0, -6, 1, -19), 15)
	return button
end

-- A wide button below the tiles, or beside the gear on a phone, with an icon, its name and a line of text
-- under it. There can be one. Returns the button and that line.
function Dock.addLow(name: string, icon: string, sign: string, theme: UiStyle.Theme): (TextButton, TextLabel)
	local size = Vector2.new(WIDTH, LOW_HEIGHT)
	local button = addButton(frame, name, size, UDim2.new(), theme)
	addPattern(addMiddle(button), size - Vector2.new(INSET, INSET) * 2, WIDE, theme)
	addIcon(button, icon, sign, 27, 21, LOW_HEIGHT / 2, theme).ZIndex = 3
	addCaption(button, name, UDim2.new(1, -42, 0, 19), UDim2.fromOffset(38, 3), 17)
	local line = addCaption(button, "", UDim2.new(1, -42, 0, 14), UDim2.fromOffset(38, 21), 12)
	line.Name = "Line"
	line.TextColor3 = Colors.Yellow
	low = button
	place()
	return button, line
end

-- A button in the same look for another place on the screen, such as Sprint. It has an icon on the left,
-- and room for text from Dock.FaceText on. It has to stand on whole pixels.
Dock.FaceText = 34
function Dock.createFace(parent: Instance, name: string, size: Vector2, icon: string, sign: string, theme: UiStyle.Theme): TextButton
	local button = addButton(parent, name, size, UDim2.new(), theme)
	addPattern(addMiddle(button), size - Vector2.new(INSET, INSET) * 2, WIDE, theme)
	addIcon(button, icon, sign, 27, 20, size.Y / 2, theme).ZIndex = 3
	return button
end

-- The little button in the corner, with no name.
function Dock.addCorner(name: string, icon: string, sign: string, theme: UiStyle.Theme): TextButton
	local button = addButton(gui, name, Vector2.new(GEAR, GEAR), UDim2.new(), theme)
	local border = button:FindFirstChild("Border") :: UIStroke
	border.Thickness = 3
	-- Pieces of light run along its rim.
	local rim = border:FindFirstChildOfClass("UIGradient") :: UIGradient
	rim.TileMode = Enum.GradientTileMode.Mirror
	local points: { ColorSequenceKeypoint } = {}
	for _, step in { { 0, 0 }, { 0.2, 0 }, { 0.21, 0.25 }, { 0.32, 0.25 }, { 0.33, 0 }, { 0.38, 0 }, { 0.39, 0.25 }, { 0.43, 0.25 }, { 0.44, 0 }, { 0.75, 0 }, { 0.76, 0.25 }, { 0.92, 0.25 }, { 0.93, 0 }, { 1, 0 } } do
		table.insert(points, ColorSequenceKeypoint.new(step[1], getColor(theme, step[1], 1):Lerp(Color3.fromRGB(130, 170, 255), step[2] * 2.4)))
	end
	rim.Color = ColorSequence.new(points)
	local gap = button:FindFirstChild("Shine") :: UIGradient
	gap.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, Color3.fromRGB(34, 22, 60)),
		ColorSequenceKeypoint.new(0.4, Color3.fromRGB(48, 46, 112)),
		ColorSequenceKeypoint.new(0.65, Color3.fromRGB(22, 24, 38)),
		ColorSequenceKeypoint.new(1, Color3.fromRGB(48, 70, 120)),
	})
	local label = UiStyle.icon(button, icon, sign, 20)
	label.AnchorPoint = Vector2.new(0.5, 0.5)
	label.Position = UDim2.fromScale(0.5, 0.5)
	label.ZIndex = 3
	local fade = Instance.new("UIGradient")
	fade.Rotation = 90
	fade.Color = ColorSequence.new(Color3.fromRGB(143, 124, 240), Color3.fromRGB(184, 120, 240))
	fade.Parent = label
	table.insert(moving, function(time: number)
		rim.Offset = Vector2.new(time / 5 % 2, 0)
	end)
	corner = button
	place()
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
		new.ZIndex = 6
		UiStyle.box(new, Colors.Red, 8, 2.5)
		UiStyle.round(new)
		local label = Widgets.createText(new, "Mark", UDim2.fromScale(1, 1), UDim2.new(), 17)
		label.Text = "!"
		new.Parent = button
		mark = new
	end
	(mark :: Frame).Visible = on
end

local lastTime = -1
RunService.RenderStepped:Connect(function()
	local still = Settings.get("LowGraphics") or GuiService.ReducedMotionEnabled
	local time = if still then 0 else os.clock()
	if time ~= lastTime then
		lastTime = time
		for _, move in moving do
			move(time)
		end
	end
end)

return Dock
