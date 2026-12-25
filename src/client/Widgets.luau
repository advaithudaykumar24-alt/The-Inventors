--!strict
-- Buttons, search fields, labels, rows and lists shared by every menu.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Economy = require(Shared:WaitForChild("Economy"))
local Fighters = require(Shared:WaitForChild("Fighters"))
local Passes = require(Shared:WaitForChild("Passes"))
local RelicModels = require(Shared:WaitForChild("RelicModels"))
local UiStyle = require(Shared:WaitForChild("UiStyle"))

local Colors = UiStyle.Colors
local BLACK = Color3.fromRGB(5, 4, 4) -- of strips and pills
local HINT = Color3.fromRGB(150, 150, 156) -- of descriptions, and of empty search fields

local Widgets = {}

Widgets.Hint = HINT
-- The icon of each thing in Economy.Shop.
Widgets.ShopIcons = { House = "house", Level = "globe-detailed", Speed = "person-running", Jump = "person-jumping", DeliveryBonus = "gift-box" } :: { [string]: string }

function Widgets.getColor(fighter: Economy.Owned): Color3
	local rarity = Economy.getRarity(fighter.Id)
	return if rarity then rarity.Color else Colors.Blue
end

local function styleText(item: TextLabel | TextButton, maxSize: number)
	UiStyle.text(item, 2)
	item.TextScaled = true
	item.TextWrapped = true
	local limit = Instance.new("UITextSizeConstraint")
	limit.MaxTextSize = maxSize
	limit.Parent = item
	local padding = Instance.new("UIPadding")
	padding.PaddingLeft = UDim.new(0, 6)
	padding.PaddingRight = UDim.new(0, 6)
	padding.PaddingTop = UDim.new(0, 4)
	padding.PaddingBottom = UDim.new(0, 4)
	padding.Parent = item
end

-- The words of a button are a label on top of it, because the shade of a button would make them dark
-- too. They follow its Text and TextColor3.
local function addWords(button: TextButton, maxSize: number)
	local words = Instance.new("TextLabel")
	words.Name = "Words"
	words.Size = UDim2.fromScale(1, 1)
	words.BackgroundTransparency = 1
	words.TextScaled = true
	words.TextWrapped = true
	UiStyle.text(words, 2)
	local limit = Instance.new("UITextSizeConstraint")
	limit.MaxTextSize = maxSize
	limit.Parent = words
	UiStyle.fadeLetters(words)
	local function update()
		words.Text, words.TextColor3 = button.Text, button.TextColor3
	end
	button.TextColor3 = Colors.White
	button.TextTransparency = 1
	button:GetPropertyChangedSignal("Text"):Connect(update)
	button:GetPropertyChangedSignal("TextColor3"):Connect(update)
	update()
	words.Parent = button
end

-- position is of its top left corner. textSize is the biggest that its text gets.
function Widgets.createButton(parent: Instance, name: string, size: UDim2, position: UDim2, color: Color3, textSize: number?): TextButton
	local button = Instance.new("TextButton")
	button.Name = name
	button.Text = ""
	button.Size = size
	-- By its middle, so that it stays in place when it grows and shrinks.
	button.AnchorPoint = Vector2.new(0.5, 0.5)
	button.Position = position + UDim2.new(size.X.Scale / 2, size.X.Offset / 2, size.Y.Scale / 2, size.Y.Offset / 2)
	UiStyle.box(button, color, 14, 3)
	-- Low and wide buttons are leaves.
	local low = size.Y.Scale == 0 and size.Y.Offset <= 48
	if low and (size.X.Offset >= 60 or size.X.Scale >= 0.3) then
		UiStyle.leaf(button, 13, 5)
	end
	local padding = Instance.new("UIPadding")
	padding.PaddingLeft = UDim.new(0, 6)
	padding.PaddingRight = UDim.new(0, 6)
	padding.PaddingTop = UDim.new(0, 4)
	padding.PaddingBottom = UDim.new(0, 4)
	padding.Parent = button
	addWords(button, textSize or 20)
	button.Parent = parent
	return button
end

-- A round button with an icon from UiStyle, such as "star".
function Widgets.createRound(parent: Instance, name: string, size: number, position: UDim2, icon: string, sign: string, color: Color3, iconSize: number?): TextButton
	local button = Widgets.createButton(parent, name, UDim2.fromOffset(size, size), position, color)
	UiStyle.round(button)
	local symbol = UiStyle.icon(button, icon, sign, iconSize or math.round(size * 0.57))
	symbol.AnchorPoint = Vector2.new(0.5, 0.5)
	symbol.Position = UDim2.fromScale(0.5, 0.5)
	return button
end

-- A square card in a grid. The button is in a cell, so it can grow without pushing the others away.
function Widgets.createCard(grid: Instance, name: string): (Frame, TextButton)
	local cell = Instance.new("Frame")
	cell.Name = name
	cell.BackgroundTransparency = 1
	cell.Parent = grid
	local button = Widgets.createButton(cell, "Card", UDim2.fromScale(1, 1), UDim2.new(), Colors.Dark)
	Widgets.makeCard(button)
	return cell, button
end

-- The chosen card is bigger, and above the ones beside it.
function Widgets.chooseCard(cell: Frame, button: TextButton, isChosen: boolean)
	UiStyle.enlarge(button, if isChosen then 1.12 else 1)
	cell.ZIndex = if isChosen then 2 else 1
end

-- A grid of cards of the same size in a list.
function Widgets.createGrid(list: ScrollingFrame, name: string, size: number, gap: number): Frame
	local grid = Instance.new("Frame")
	grid.Name = name
	grid.Size = UDim2.fromScale(1, 0)
	grid.AutomaticSize = Enum.AutomaticSize.Y
	grid.BackgroundTransparency = 1
	local layout = Instance.new("UIGridLayout")
	layout.CellSize = UDim2.fromOffset(size, size)
	layout.CellPadding = UDim2.fromOffset(gap, gap)
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Parent = grid
	grid.Parent = list
	return grid
end

-- Makes a button a square box for a picture, with room for things that stand out of it.
function Widgets.makeCard(button: TextButton)
	local padding, corner = button:FindFirstChildOfClass("UIPadding"), button:FindFirstChildOfClass("UICorner")
	if padding then
		padding:Destroy()
	end
	if corner then
		corner.CornerRadius = UDim.new(0.115, 0)
	end
end

-- A square for a picture in a row.
function Widgets.createSquare(parent: Instance, size: number, position: UDim2): Frame
	local square = Instance.new("Frame")
	square.Name = "Square"
	square.Size = UDim2.fromOffset(size, size)
	square.Position = position
	UiStyle.box(square, Colors.Dark, 7, 2)
	square.Parent = parent
	return square
end

-- The name along the bottom of a card, on as many lines as it needs.
function Widgets.addName(card: GuiObject, name: string): TextLabel
	local label = Widgets.createText(card, "CardName", UDim2.new(1, -6, 0, 40), UDim2.new(0, 3, 1, -44), 12)
	label.TextYAlignment = Enum.TextYAlignment.Bottom
	label.TextWrapped = true
	label.Text = name
	label.ZIndex = 5
	return label
end

-- A black field with a thin rim to type in.
function Widgets.createSearch(parent: Instance, name: string, size: UDim2, position: UDim2, hint: string, theme: UiStyle.Theme): TextBox
	local box = Instance.new("TextBox")
	box.Name = name
	box.Size = size
	box.Position = position
	box.BackgroundColor3 = BLACK
	box.BackgroundTransparency = 0.15
	box.BorderSizePixel = 0
	box.ClearTextOnFocus = false
	box.Font = UiStyle.Font
	box.TextSize = 12
	box.TextColor3 = Colors.White
	box.TextXAlignment = Enum.TextXAlignment.Left
	box.TextTruncate = Enum.TextTruncate.AtEnd
	box.PlaceholderText = hint
	box.PlaceholderColor3 = HINT
	box.Text = ""
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 8)
	corner.Parent = box
	local rim = Instance.new("UIStroke")
	rim.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	rim.BorderStrokePosition = Enum.BorderStrokePosition.Inner
	rim.Color = Colors.White
	rim.Thickness = 1.6
	local fade = Instance.new("UIGradient")
	fade.Color = ColorSequence.new(theme.Bright:Lerp(BLACK, 0.72), theme.Dark:Lerp(BLACK, 0.72))
	fade.Parent = rim
	rim.Parent = box
	local padding = Instance.new("UIPadding")
	padding.PaddingLeft = UDim.new(0, 14)
	padding.PaddingRight = UDim.new(0, 10)
	padding.Parent = box
	box.Parent = parent
	return box
end

-- A black plate that shows something, such as "3/5".
function Widgets.createPlate(parent: Instance, name: string, size: UDim2, position: UDim2, textSize: number): (Frame, TextLabel)
	local plate = Instance.new("Frame")
	plate.Name = name
	plate.Size = size
	plate.Position = position
	plate.BackgroundColor3 = BLACK
	plate.BackgroundTransparency = 0.1
	plate.BorderSizePixel = 0
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 8)
	corner.Parent = plate
	local label = Widgets.createText(plate, "Label", UDim2.new(1, -16, 1, -8), UDim2.fromOffset(8, 4), textSize)
	UiStyle.fadeLetters(label)
	plate.Parent = parent
	return plate, label
end

-- A black strip along an edge of a menu, for its buttons.
function Widgets.createStrip(parent: Instance, name: string, size: UDim2, position: UDim2): Frame
	local strip = Instance.new("Frame")
	strip.Name = name
	strip.Size = size
	strip.Position = position
	strip.BackgroundColor3 = BLACK
	strip.BackgroundTransparency = 0.05
	strip.BorderSizePixel = 0
	strip.Parent = parent
	return strip
end

-- A small switch: a red knob on the left is off, and a green one on the right is on. The button is
-- bigger than what players see, for fingers.
function Widgets.createSwitch(parent: Instance, name: string, position: UDim2): (TextButton, (on: boolean) -> ())
	local track = Instance.new("Frame")
	track.Name = name
	track.Size = UDim2.fromOffset(43, 21)
	track.Position = position
	track.BackgroundColor3 = BLACK
	track.BorderSizePixel = 0
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0.5, 0)
	corner.Parent = track
	local rim = Instance.new("UIStroke")
	rim.Name = "Border"
	rim.Thickness = 1.6
	rim.BorderStrokePosition = Enum.BorderStrokePosition.Inner
	rim.Parent = track
	local knob = Instance.new("Frame")
	knob.Name = "Knob"
	knob.Size = UDim2.fromOffset(18, 13.5)
	UiStyle.box(knob, Colors.Red, 14, 1.8)
	UiStyle.round(knob)
	knob.Parent = track
	local button = Instance.new("TextButton")
	button.Name = "Button"
	button.Text = ""
	button.BackgroundTransparency = 1
	button.Position = UDim2.fromOffset(-10, -10)
	button.Size = UDim2.new(1, 20, 1, 20)
	button.ZIndex = 4
	button.Parent = track
	track.Parent = parent
	return button, function(on: boolean)
		local color = if on then Colors.Green else Colors.Red
		knob.BackgroundColor3 = color
		knob.Position = UDim2.fromOffset(if on then 21.25 else 3.75, 3.75)
		rim.Color = color:Lerp(Colors.Outline, 0.75)
	end
end

function Widgets.createLabel(parent: Instance, name: string, size: UDim2, position: UDim2): TextLabel
	local label = Instance.new("TextLabel")
	label.Name = name
	label.Size = size
	label.Position = position
	label.BackgroundTransparency = 1
	styleText(label, 22)
	label.Parent = parent
	return label
end

-- A tight line of text for cards, with no space around it.
function Widgets.createText(parent: Instance, name: string, size: UDim2, position: UDim2, maxSize: number): TextLabel
	local label = Instance.new("TextLabel")
	label.Name = name
	label.Size = size
	label.Position = position
	label.BackgroundTransparency = 1
	label.TextScaled = true
	label.ZIndex = 2 -- above the pictures
	UiStyle.text(label, 1.5)
	local limit = Instance.new("UITextSizeConstraint")
	limit.MaxTextSize = maxSize
	limit.Parent = label
	label.Parent = parent
	return label
end

-- 7.5 and 750 stay the same, 4000 becomes 4K and 1200000 becomes 1.2M, so prices fit on a phone.
local UNITS = {
	{ Size = 1e15, Sign = "Qa" }, { Size = 1e12, Sign = "T" }, { Size = 1e9, Sign = "B" }, { Size = 1e6, Sign = "M" }, { Size = 1000, Sign = "K" },
}
function Widgets.shortNumber(value: number): string
	for _, unit in UNITS do
		if value >= unit.Size then
			return `{math.floor(value / unit.Size * 10) / 10}{unit.Sign}`
		end
	end
	return tostring(math.floor(value * 10) / 10)
end

-- The player's own Yen: every digit up to 10 million, and then such as 5.2T, or it gets too small to read.
function Widgets.showYen(yen: number): string
	return `¥{if yen >= 1e7 then Widgets.shortNumber(yen) else yen}`
end

-- A hero's title, such as "the Star Breaker". Only some have one.
function Widgets.getTitle(id: string): string?
	local design = Fighters[id]
	return if design then (design :: any).Title else nil
end

function Widgets.getFullName(id: string): string
	local design = Fighters[id]
	local name = if design then design.Name else id
	local title = Widgets.getTitle(id)
	return if title then `{name}, {title}` else name
end

function Widgets.describe(fighter: Economy.Owned): string
	local design = Fighters[fighter.Id]
	local name = if design then design.Name else fighter.Id
	return if fighter.Modifier then `[{fighter.Modifier}] {name}` else name
end

-- A list that scrolls one way, with room for the thick borders it would otherwise cut off.
function Widgets.createList(parent: Instance, name: string, size: UDim2, position: UDim2, sideways: boolean): ScrollingFrame
	local list = Instance.new("ScrollingFrame")
	list.Name = name
	list.Size = size
	list.Position = position
	list.BackgroundTransparency = 1
	list.BorderSizePixel = 0
	list.ScrollBarThickness = 8
	list.ScrollBarImageColor3 = Color3.fromRGB(138, 138, 144)
	list.CanvasSize = UDim2.new()
	list.AutomaticCanvasSize = if sideways then Enum.AutomaticSize.X else Enum.AutomaticSize.Y
	list.ScrollingDirection = if sideways then Enum.ScrollingDirection.X else Enum.ScrollingDirection.Y

	local padding = Instance.new("UIPadding")
	padding.PaddingLeft = UDim.new(0, 4)
	padding.PaddingRight = UDim.new(0, 4)
	padding.PaddingTop = UDim.new(0, 4)
	padding.PaddingBottom = UDim.new(0, 4)
	padding.Parent = list

	local layout = Instance.new("UIListLayout")
	layout.FillDirection = if sideways then Enum.FillDirection.Horizontal else Enum.FillDirection.Vertical
	layout.Padding = UDim.new(0, 5)
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Parent = list

	list.Parent = parent
	return list
end

-- A dark row in a list. With a theme, its rim has some of that colour.
function Widgets.createRow(parent: Instance, name: string, order: number, theme: UiStyle.Theme?): Frame
	local row = Instance.new("Frame")
	row.Name = name
	row.Size = UDim2.new(1, -8, 0, 50)
	row.LayoutOrder = order
	row.BackgroundColor3 = BLACK
	row.BackgroundTransparency = 0.4
	row.BorderSizePixel = 0
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 5)
	corner.Parent = row
	local rim = Instance.new("UIStroke")
	rim.Name = "Border"
	rim.Color = BLACK
	rim.Thickness = 1.5
	rim.BorderStrokePosition = Enum.BorderStrokePosition.Inner
	rim.Parent = row
	row.Parent = parent
	if theme then
		Widgets.chooseRow(row, theme, false)
	end
	return row
end

-- The rim of the chosen row is much brighter.
function Widgets.chooseRow(row: Frame, theme: UiStyle.Theme, isChosen: boolean)
	local rim = row:FindFirstChild("Border")
	if rim and rim:IsA("UIStroke") then
		rim.Color = BLACK:Lerp(theme.Dark:Lerp(theme.Bright, 0.5), if isChosen then 0.85 else 0.36)
	end
end

-- What a fighter earns every second for this player. A gamepass makes it more.
function Widgets.getIncome(fighter: Economy.Owned): number
	return Economy.getIncome(fighter) * Passes.getShownYen(Players.LocalPlayer)
end

-- The same for fighters that look and earn the same, and both follow or both don't, so they can share a card. One in the hotbar never does.
function Widgets.getKind(fighter: Economy.Owned): string
	local relics = table.clone(fighter.Relics or {})
	table.sort(relics)
	return `{fighter.Id}/{fighter.Modifier or ""}/{table.concat(relics, ",")}/{fighter.Pet == true}/{fighter.Ability or ""}/{Passes.getShownYen(Players.LocalPlayer)}`
end

-- What a relic does, such as "+20% Yen  +6% Power". Give a fighter's id to leave out Power when it
-- doesn't count for that fighter.
function Widgets.describeRelic(relic: Economy.Relic, fighterId: string?): string
	local text = `+{Widgets.shortNumber(math.round(relic.Yen * 100))}% Yen`
	if not fighterId or Economy.hasPower(fighterId, relic) then
		text ..= `  +{Widgets.shortNumber(math.round(relic.Power * 100))}% Power`
	end
	return text
end

-- Roblox gets a texture ready when it is first drawn, which takes seconds, and draws a still picture
-- only once. So relics stayed white in menus. Two things help: drawing the pictures again now and
-- then, by moving the camera by a hair, and Widgets.keepRelics.
local REDRAW_TIME = 0.5 -- seconds
local pictures: { [Camera]: CFrame } = {}
task.spawn(function()
	local nudge = 0.001
	while true do
		task.wait(REDRAW_TIME)
		nudge = -nudge
		for camera, place in pictures do
			camera.CFrame = place * CFrame.new(0, 0, nudge)
		end
	end
end)

local function createPicture(size: UDim2, position: UDim2, view: CFrame): ViewportFrame
	local frame = Instance.new("ViewportFrame")
	frame.Name = "Icon"
	frame.Size = size
	frame.Position = position
	frame.BackgroundTransparency = 1
	frame.Ambient = Color3.fromRGB(190, 190, 200)
	local camera = Instance.new("Camera")
	camera.FieldOfView = 40
	camera.CFrame = view
	camera.Parent = frame
	frame.CurrentCamera = camera
	pictures[camera] = view
	frame.Destroying:Connect(function()
		pictures[camera] = nil
	end)
	return frame
end

-- A small picture of a relic or chest.
function Widgets.createIcon(parent: Instance, name: string, size: UDim2, position: UDim2)
	local frame = createPicture(size, position, CFrame.lookAt(Vector3.new(-1.2, 1, -5), Vector3.new(0, 0.1, 0)))
	RelicModels.create(name).Parent = frame
	frame.Parent = parent
end

-- Keeps every relic and chest on the screen in a small corner, almost invisible, so their textures are
-- ready before a menu or a chest shows them. getMore gives other pieces that need the same.
function Widgets.keepRelics(getMore: () -> { Instance })
	local gui = Instance.new("ScreenGui")
	gui.Name = "RelicKeeper"
	gui.ResetOnSpawn = false
	gui.DisplayOrder = -10
	local frame = createPicture(UDim2.fromOffset(60, 36), UDim2.fromScale(0, 0), CFrame.lookAt(Vector3.new(0, 0, -30), Vector3.zero))
	frame.ImageTransparency = 0.99
	local place = 0
	local function getPlace(): CFrame
		place += 1
		return CFrame.new(((place - 1) % 6 - 2.5) * 4, (math.floor((place - 1) / 6) - 1.5) * 4, 0)
	end
	for _, list in { Config.Relics, Config.Crates } :: { { { Name: string } } } do
		for _, item in list do
			local model = RelicModels.create(item.Name)
			model:PivotTo(getPlace())
			model.Parent = frame
		end
	end
	for _, item in getMore() do
		if item:IsA("BasePart") then
			item.CFrame = getPlace()
			item.Parent = frame
		elseif item:IsA("ImageLabel") then
			item.Size = UDim2.fromOffset(8, 8)
			item.ImageTransparency = 0.99
			item.Parent = gui
		end
	end
	frame.Parent = gui
	gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
end

return Widgets
