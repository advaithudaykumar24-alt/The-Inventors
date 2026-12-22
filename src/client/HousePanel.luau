--!strict
-- The House button and panel: placed fighters, the inventory, and the upgrades for sale.
-- It only sends requests. The server decides, then sends back the new inventory.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Economy = require(Shared:WaitForChild("Economy"))
local Fighters = require(Shared:WaitForChild("Fighters"))
local UiStyle = require(Shared:WaitForChild("UiStyle"))

type OwnedFighter = { Key: string, Id: string, Modifier: string?, Spot: number? }

local player = Players.LocalPlayer

local Colors = UiStyle.Colors

local HousePanel = {}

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

local function createButton(parent: Instance, name: string, size: UDim2, position: UDim2, color: Color3): TextButton
	local button = Instance.new("TextButton")
	button.Name = name
	button.Size = size
	button.Position = position
	UiStyle.box(button, color, 14, 3)
	styleText(button, 20)
	button.Parent = parent
	return button
end

local function createLabel(parent: Instance, name: string, size: UDim2, position: UDim2): TextLabel
	local label = Instance.new("TextLabel")
	label.Name = name
	label.Size = size
	label.Position = position
	label.BackgroundTransparency = 1
	styleText(label, 22)
	label.Parent = parent
	return label
end

-- 750 stays 750, 4000 becomes 4K and 1200000 becomes 1.2M, so prices fit on a phone.
local function shortNumber(value: number): string
	if value >= 1e6 then
		return `{math.floor(value / 1e5) / 10}M`
	elseif value >= 1000 then
		return `{math.floor(value / 100) / 10}K`
	end
	return tostring(value)
end

local function describe(fighter: OwnedFighter): string
	local design = Fighters[fighter.Id]
	local name = if design then design.Name else fighter.Id
	return if fighter.Modifier then `[{fighter.Modifier}] {name}` else name
end

function HousePanel.start(request: RemoteEvent, inventoryEvent: RemoteEvent)
	local gui = Instance.new("ScreenGui")
	gui.Name = "HouseGui"
	gui.ResetOnSpawn = false
	gui.DisplayOrder = 5 -- above the other panels

	-- Under the Yen counter, clear of the chat, thumbstick and jump button.
	local open = createButton(gui, "Open", UDim2.fromOffset(110, 44), UDim2.new(1, -122, 0.45, 6), Colors.Blue)

	local panel = Instance.new("Frame")
	panel.Name = "Panel"
	panel.AnchorPoint = Vector2.new(0.5, 0.5)
	panel.Position = UDim2.fromScale(0.5, 0.5)
	panel.Size = UDim2.fromScale(0.9, 0.94)
	panel.Active = true -- taps on the panel don't reach the game behind it
	panel.Visible = false
	UiStyle.box(panel, Colors.Purple, 20)
	local limit = Instance.new("UISizeConstraint")
	limit.MaxSize = Vector2.new(460, 360)
	limit.Parent = panel
	panel.Parent = gui

	local title = createLabel(panel, "Title", UDim2.new(1, -72, 0, 44), UDim2.fromOffset(8, 6))
	title.TextXAlignment = Enum.TextXAlignment.Left
	local close = createButton(panel, "Close", UDim2.fromOffset(44, 44), UDim2.new(1, -50, 0, 6), Colors.Red)
	close.Text = "X"

	local spots = Instance.new("Frame")
	spots.Name = "Spots"
	spots.Size = UDim2.new(1, -16, 0, 60)
	spots.Position = UDim2.fromOffset(8, 60)
	spots.BackgroundTransparency = 1
	spots.Parent = panel

	local list = Instance.new("ScrollingFrame")
	list.Name = "Inventory"
	list.Size = UDim2.new(1, -16, 1, -198)
	list.Position = UDim2.fromOffset(8, 128)
	list.BackgroundTransparency = 1
	list.BorderSizePixel = 0
	list.ScrollBarThickness = 6
	list.CanvasSize = UDim2.new()
	list.AutomaticCanvasSize = Enum.AutomaticSize.Y
	list.Parent = panel
	-- Room for the thick borders, which the list would otherwise cut off.
	local listPadding = Instance.new("UIPadding")
	listPadding.PaddingLeft = UDim.new(0, 4)
	listPadding.PaddingTop = UDim.new(0, 4)
	listPadding.PaddingBottom = UDim.new(0, 4)
	listPadding.Parent = list
	local layout = Instance.new("UIListLayout")
	layout.Padding = UDim.new(0, 10)
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Parent = list

	local empty = createLabel(panel, "Empty", UDim2.new(1, -32, 0, 40), UDim2.fromOffset(16, 134))
	empty.Text = "Deliver fighters to add them here!"

	local speed = createButton(panel, "Speed", UDim2.new(1 / 3, -14, 0, 52), UDim2.new(0, 10, 1, -62), Colors.Grey)
	local bonus = createButton(panel, "DeliveryBonus", UDim2.new(1 / 3, -14, 0, 52), UDim2.new(1 / 3, 7, 1, -62), Colors.Grey)
	local level = createButton(panel, "Level", UDim2.new(1 / 3, -14, 0, 52), UDim2.new(2 / 3, 4, 1, -62), Colors.Grey)

	gui.Parent = player:WaitForChild("PlayerGui")

	-- Built once and reused, so a tap is never lost while the panel updates.
	local shownInSpot: { [number]: OwnedFighter } = {}
	local spotButtons: { TextButton } = {}
	for spot = 1, Config.HouseSpots do
		local share = 1 / Config.HouseSpots
		local button = createButton(
			spots,
			`Spot{spot}`,
			UDim2.new(share, -10, 1, 0),
			UDim2.new(share * (spot - 1), 5, 0, 0),
			Colors.Dark
		)
		button.Activated:Connect(function()
			local fighter = shownInSpot[spot]
			if fighter then
				request:FireServer("Remove", fighter.Key)
			end
		end)
		table.insert(spotButtons, button)
	end

	-- Green when it can be bought, grey when it can't.
	local function showUpgrade(button: TextButton, name: string, level: unknown, offer: string?, price: number?)
		local yen = player:GetAttribute("Yen")
		if type(level) ~= "number" or type(yen) ~= "number" then
			button.Text = "Loading..."
			button.BackgroundColor3 = Colors.Grey
		elseif offer and price then
			button.Text = `{name} {offer}\n¥{shortNumber(price)}`
			button.BackgroundColor3 = if yen >= price then Colors.Green else Colors.Grey
		else
			button.Text = `{name} MAX`
			button.BackgroundColor3 = Colors.Grey
		end
	end

	local function updateUpgrades()
		local speedLevel = player:GetAttribute("SpeedLevel")
		local boost = if type(speedLevel) == "number" then Config.SpeedBoosts[speedLevel + 1] else nil
		showUpgrade(
			speed,
			"Speed",
			speedLevel,
			if boost then `+{math.round(boost.Bonus * 100)}%` else nil,
			if boost then boost.Price else nil
		)

		local bonusLevel = player:GetAttribute("DeliveryLevel")
		local nextBonus = if type(bonusLevel) == "number" then Config.DeliveryBonuses[bonusLevel + 1] else nil
		showUpgrade(
			bonus,
			"Delivery",
			bonusLevel,
			if nextBonus then `x{nextBonus.Multiplier}` else nil,
			if nextBonus then nextBonus.Price else nil
		)

		local highest = player:GetAttribute("HighestLevel")
		local nextLevel = if type(highest) == "number" then Config.Levels[highest + 1] else nil
		showUpgrade(
			level,
			"Level",
			highest,
			if type(highest) == "number" and nextLevel then `{highest + 1}` else nil,
			if nextLevel then nextLevel.Price else nil
		)
	end

	local function updateIncome()
		open.Text = `House\n+¥{player:GetAttribute("Income") or 0}/s`
	end

	local function updateCanPlace()
		open.BackgroundColor3 = if player:GetAttribute("CanPlace") then Colors.Green else Colors.Blue
	end

	local function showInventory(owned: { OwnedFighter })
		table.clear(shownInSpot)
		-- Matching fighters share one row, so a big inventory stays short.
		local groups: { [string]: { First: OwnedFighter, Count: number } } = {}
		local placedCount, income = 0, 0
		for _, fighter in owned do
			if fighter.Spot then
				shownInSpot[fighter.Spot] = fighter
				placedCount += 1
				income += Economy.getIncome(fighter.Id)
			else
				local kind = `{fighter.Id}/{fighter.Modifier or ""}`
				local group = groups[kind]
				if group then
					group.Count += 1
				else
					groups[kind] = { First = fighter, Count = 1 }
				end
			end
		end

		title.Text = `House {placedCount}/{Config.HouseSpots}   +¥{income}/s`
		for spot, button in spotButtons do
			local fighter = shownInSpot[spot]
			button.Text = if fighter then `{describe(fighter)}\nTake out` else "Empty"
			button.BackgroundColor3 = if fighter then Colors.Blue else Colors.Dark
		end

		for _, child in list:GetChildren() do
			if child:IsA("Frame") then
				child:Destroy()
			end
		end
		local full = placedCount >= Config.HouseSpots
		for _, group in groups do
			local earns = Economy.getIncome(group.First.Id)
			local row = Instance.new("Frame")
			row.Name = "Row"
			row.Size = UDim2.new(1, -14, 0, 50)
			row.LayoutOrder = -math.round(earns * 100) -- best earners first
			UiStyle.box(row, Colors.Dark, 14, 3)

			local label = createLabel(row, "Fighter", UDim2.new(1, -110, 1, 0), UDim2.fromOffset(4, 0))
			label.TextXAlignment = Enum.TextXAlignment.Left
			label.Text = `{describe(group.First)} x{group.Count}   +¥{earns}/s`

			local place = createButton(row, "Place", UDim2.fromOffset(96, 40), UDim2.new(1, -102, 0, 5), if full then Colors.Grey else Colors.Green)
			place.Text = if full then "House full" else "Place"
			place.Activated:Connect(function()
				if not full then
					request:FireServer("Place", group.First.Key)
				end
			end)
			row.Parent = list
		end
		empty.Visible = next(groups) == nil
	end

	open.Activated:Connect(function()
		panel.Visible = not panel.Visible
		if panel.Visible then
			UiStyle.pop(panel)
		end
	end)
	close.Activated:Connect(function()
		panel.Visible = false
	end)
	speed.Activated:Connect(function()
		request:FireServer("BuySpeed")
	end)
	bonus.Activated:Connect(function()
		request:FireServer("BuyDeliveryBonus")
	end)
	level.Activated:Connect(function()
		request:FireServer("BuyLevel")
	end)

	player:GetAttributeChangedSignal("Yen"):Connect(updateUpgrades)
	player:GetAttributeChangedSignal("SpeedLevel"):Connect(updateUpgrades)
	player:GetAttributeChangedSignal("DeliveryLevel"):Connect(updateUpgrades)
	player:GetAttributeChangedSignal("HighestLevel"):Connect(updateUpgrades)
	player:GetAttributeChangedSignal("Income"):Connect(updateIncome)
	player:GetAttributeChangedSignal("CanPlace"):Connect(updateCanPlace)
	updateUpgrades()
	updateIncome()
	updateCanPlace()
	showInventory({})
	inventoryEvent.OnClientEvent:Connect(showInventory)
end

return HousePanel
