--!strict
-- The Last Drop Cafe's menu, and a small tile on the left for each food that is still working.
-- It only sends requests: CafeService on the server decides. ShopMenus opens this menu, like the
-- other shops', when the prompt at the counter is used.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Food = require(Shared:WaitForChild("Food"))
local UiStyle = require(Shared:WaitForChild("UiStyle"))
local Menus = require(script.Parent:WaitForChild("Menus"))
local Widgets = require(script.Parent:WaitForChild("Widgets"))
local request = Shared:WaitForChild("Request") :: RemoteEvent

local player = Players.LocalPlayer
local Colors = UiStyle.Colors

local function getNumber(name: string): number?
	local value = player:GetAttribute(name)
	return if type(value) == "number" then value else nil
end

-- Seconds until a food wears off, or 0.
local function getLeft(id: string): number
	return math.max((getNumber(`Food{id}`) or 0) - Workspace:GetServerTimeNow(), 0)
end

local function clock(seconds: number): string
	local whole = math.ceil(seconds)
	return string.format("%d:%02d", whole // 60, whole % 60)
end

-- The menu ---------------------------------------------------------------------------------

local content = Menus.create("Cafe", "Last Drop Cafe", Vector2.new(480, 360))
local list = Widgets.createList(content, "Items", UDim2.fromScale(1, 1), UDim2.new(), false)
local updates: { () -> () } = {}

local function addSymbol(parent: Instance, item: Food.Item, size: UDim2, position: UDim2, maxSize: number)
	local symbol = Widgets.createText(parent, "Sign", size, position, maxSize)
	symbol.Text = item.Sign
	symbol.TextColor3 = item.Color
end

for order, item in Food.List do
	local row = Widgets.createRow(list, item.Id, order)
	row.Size = UDim2.new(1, -8, 0, 62)
	addSymbol(row, item, UDim2.fromOffset(46, 46), UDim2.fromOffset(6, 8), 42)
	local label = Widgets.createLabel(row, "Info", UDim2.new(1, -174, 1, 0), UDim2.fromOffset(56, 0))
	label.TextXAlignment = Enum.TextXAlignment.Left
	local buy = Widgets.createButton(row, "Buy", UDim2.fromOffset(104, 44), UDim2.new(1, -110, 0, 9), Colors.Grey)
	buy.Activated:Connect(function()
		request:FireServer("BuyFood", item.Id)
	end)
	table.insert(updates, function()
		local yen, scale, left = getNumber("Yen"), getNumber("FoodPriceScale"), getLeft(item.Id)
		label.Text = `{item.Name}\n{item.About}, {if left > 0 then `{clock(left)} left` else `{Food.Seconds // 60} min`}`
		if not yen or not scale then
			buy.Text = "Loading..."
			buy.BackgroundColor3 = Colors.Grey
		elseif left > Food.Seconds * (Food.MostHelpings - 1) then
			buy.Text = "Full!"
			buy.BackgroundColor3 = Colors.Grey
		else
			local price = item.Price * scale
			buy.Text = `¥{Widgets.shortNumber(price)}`
			buy.BackgroundColor3 = if yen >= price then Colors.Green else Colors.Grey
		end
	end)
end

local function updateMenu()
	if Menus.getOpen() == "Cafe" then
		for _, update in updates do
			update()
		end
	end
end
Menus.onChanged(updateMenu)

-- What is still working ----------------------------------------------------------------------

local gui = Instance.new("ScreenGui")
gui.Name = "FoodTiles"
gui.ResetOnSpawn = false
local column = Instance.new("Frame")
column.Name = "Tiles"
column.AnchorPoint = Vector2.new(0, 0.5)
column.Position = UDim2.new(0, 10, 0.4, 0) -- between the chat button and the thumbstick
column.Size = UDim2.fromOffset(96, 98)
column.BackgroundTransparency = 1
local grid = Instance.new("UIGridLayout")
grid.CellSize = UDim2.fromOffset(44, 46)
grid.CellPadding = UDim2.fromOffset(6, 6)
grid.SortOrder = Enum.SortOrder.LayoutOrder
grid.Parent = column
column.Parent = gui
gui.Parent = player:WaitForChild("PlayerGui")

local tiles: { [string]: { Frame: Frame, Time: TextLabel } } = {}
for order, item in Food.List do
	local frame = Instance.new("Frame")
	frame.Name = item.Id
	frame.LayoutOrder = order
	frame.Visible = false
	UiStyle.box(frame, Colors.Dark, 12, 3)
	addSymbol(frame, item, UDim2.new(1, 0, 0, 27), UDim2.fromOffset(0, 1), 24)
	local label = Widgets.createText(frame, "Time", UDim2.new(1, 0, 0, 16), UDim2.new(0, 0, 1, -18), 15)
	frame.Parent = column
	tiles[item.Id] = { Frame = frame, Time = label }
end

local function updateTiles()
	for id, tile in tiles do
		local left = getLeft(id)
		tile.Frame.Visible = left > 0
		if left > 0 then
			tile.Time.Text = clock(left)
			tile.Time.TextColor3 = if left < 20 then Colors.Red else Colors.White
		end
	end
end

local function updateAll()
	updateMenu()
	updateTiles()
end
for _, item in Food.List do
	player:GetAttributeChangedSignal(`Food{item.Id}`):Connect(updateAll)
end
player:GetAttributeChangedSignal("Yen"):Connect(updateMenu)
player:GetAttributeChangedSignal("FoodPriceScale"):Connect(updateMenu)
while true do
	updateAll()
	task.wait(0.5)
end
