--!strict
-- Buttons, labels, rows and lists shared by every menu.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Economy = require(Shared:WaitForChild("Economy"))
local Fighters = require(Shared:WaitForChild("Fighters"))
local RelicModels = require(Shared:WaitForChild("RelicModels"))
local UiStyle = require(Shared:WaitForChild("UiStyle"))

local Colors = UiStyle.Colors

local Widgets = {}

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

function Widgets.createButton(parent: Instance, name: string, size: UDim2, position: UDim2, color: Color3): TextButton
	local button = Instance.new("TextButton")
	button.Name = name
	button.Size = size
	button.Position = position
	UiStyle.box(button, color, 14, 3)
	styleText(button, 20)
	button.Parent = parent
	return button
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
function Widgets.shortNumber(value: number): string
	if value >= 1e6 then
		return `{math.floor(value / 1e5) / 10}M`
	elseif value >= 1000 then
		return `{math.floor(value / 100) / 10}K`
	end
	return tostring(math.floor(value * 10) / 10)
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
	list.ScrollBarThickness = 6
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
	layout.Padding = UDim.new(0, 10)
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Parent = list

	list.Parent = parent
	return list
end

function Widgets.createRow(parent: Instance, name: string, order: number): Frame
	local row = Instance.new("Frame")
	row.Name = name
	row.Size = UDim2.new(1, -8, 0, 50)
	row.LayoutOrder = order
	UiStyle.box(row, Colors.Dark, 14, 3)
	row.Parent = parent
	return row
end

-- The same for fighters that look and earn the same, and both follow or both don't, so they can share a card. One in the hotbar never does.
function Widgets.getKind(fighter: Economy.Owned): string
	local relics = table.clone(fighter.Relics or {})
	table.sort(relics)
	return `{fighter.Id}/{fighter.Modifier or ""}/{table.concat(relics, ",")}/{fighter.Pet == true}/{fighter.Ability or ""}`
end

-- What a relic does, such as "+20% Yen  +6% Power". Give a fighter's id to leave out Power when it
-- doesn't count for that fighter.
function Widgets.describeRelic(relic: Economy.Relic, fighterId: string?): string
	local text = `+{math.round(relic.Yen * 100)}% Yen`
	if not fighterId or Economy.hasPower(fighterId, relic) then
		text ..= `  +{math.round(relic.Power * 100)}% Power`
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
