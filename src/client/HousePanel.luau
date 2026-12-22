--!strict
-- The House button and panel: placed fighters, the inventory, and the speed boost.
-- It only sends requests. The server decides, then sends back the new inventory.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Economy = require(Shared:WaitForChild("Economy"))
local Fighters = require(Shared:WaitForChild("Fighters"))

type OwnedFighter = { Key: string, Id: string, Modifier: string?, Spot: number? }

local player = Players.LocalPlayer

local DARK = Color3.fromRGB(25, 25, 40)
local MID = Color3.fromRGB(55, 55, 80)
local GREEN = Color3.fromRGB(35, 140, 80)
local GREY = Color3.fromRGB(80, 80, 95)
local YELLOW = Color3.fromRGB(255, 220, 90)

local HousePanel = {}

local function style(item: GuiObject, color: Color3)
	item.BackgroundColor3 = color
	item.BorderSizePixel = 0
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 10)
	corner.Parent = item
end

local function styleText(item: TextLabel | TextButton, maxSize: number)
	item.Font = Enum.Font.GothamBold
	item.TextColor3 = Color3.new(1, 1, 1)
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
	style(button, color)
	styleText(button, 18)
	button.Parent = parent
	return button
end

local function createLabel(parent: Instance, name: string, size: UDim2, position: UDim2): TextLabel
	local label = Instance.new("TextLabel")
	label.Name = name
	label.Size = size
	label.Position = position
	label.BackgroundTransparency = 1
	styleText(label, 20)
	label.Parent = parent
	return label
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
	local open = createButton(gui, "Open", UDim2.fromOffset(110, 44), UDim2.new(1, -122, 0.45, 4), MID)

	local panel = Instance.new("Frame")
	panel.Name = "Panel"
	panel.AnchorPoint = Vector2.new(0.5, 0.5)
	panel.Position = UDim2.fromScale(0.5, 0.5)
	panel.Size = UDim2.fromScale(0.9, 0.94)
	panel.Active = true -- taps on the panel don't reach the game behind it
	panel.Visible = false
	style(panel, DARK)
	local limit = Instance.new("UISizeConstraint")
	limit.MaxSize = Vector2.new(460, 360)
	limit.Parent = panel
	panel.Parent = gui

	local title = createLabel(panel, "Title", UDim2.new(1, -72, 0, 44), UDim2.fromOffset(8, 6))
	title.TextXAlignment = Enum.TextXAlignment.Left
	local close = createButton(panel, "Close", UDim2.fromOffset(44, 44), UDim2.new(1, -52, 0, 6), GREY)
	close.Text = "X"

	local spots = Instance.new("Frame")
	spots.Name = "Spots"
	spots.Size = UDim2.new(1, -16, 0, 60)
	spots.Position = UDim2.fromOffset(8, 56)
	spots.BackgroundTransparency = 1
	spots.Parent = panel

	local list = Instance.new("ScrollingFrame")
	list.Name = "Inventory"
	list.Size = UDim2.new(1, -16, 1, -184)
	list.Position = UDim2.fromOffset(8, 124)
	list.BackgroundTransparency = 1
	list.BorderSizePixel = 0
	list.ScrollBarThickness = 6
	list.CanvasSize = UDim2.new()
	list.AutomaticCanvasSize = Enum.AutomaticSize.Y
	list.Parent = panel
	local layout = Instance.new("UIListLayout")
	layout.Padding = UDim.new(0, 6)
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Parent = list

	local empty = createLabel(panel, "Empty", UDim2.new(1, -32, 0, 40), UDim2.fromOffset(16, 128))
	empty.Text = "Deliver fighters to add them here!"

	local speed = createButton(panel, "Speed", UDim2.new(1, -16, 0, 44), UDim2.new(0, 8, 1, -52), GREEN)

	gui.Parent = player:WaitForChild("PlayerGui")

	-- Built once and reused, so a tap is never lost while the panel updates.
	local shownInSpot: { [number]: OwnedFighter } = {}
	local spotButtons: { TextButton } = {}
	for spot = 1, Config.HouseSpots do
		local share = 1 / Config.HouseSpots
		local button = createButton(
			spots,
			`Spot{spot}`,
			UDim2.new(share, -4, 1, 0),
			UDim2.new(share * (spot - 1), 2, 0, 0),
			MID
		)
		button.Activated:Connect(function()
			local fighter = shownInSpot[spot]
			if fighter then
				request:FireServer("Remove", fighter.Key)
			end
		end)
		table.insert(spotButtons, button)
	end

	local function updateSpeed()
		local level = player:GetAttribute("SpeedLevel")
		local yen = player:GetAttribute("Yen")
		if type(level) ~= "number" or type(yen) ~= "number" then
			speed.Text = "Loading..."
			speed.BackgroundColor3 = GREY
			return
		end
		local nextBoost = Config.SpeedBoosts[level + 1]
		if nextBoost then
			speed.Text = `Speed +{math.round(nextBoost.Bonus * 100)}%   ¥{nextBoost.Price}`
			speed.BackgroundColor3 = if yen >= nextBoost.Price then GREEN else GREY
		else
			speed.Text = "Speed MAX"
			speed.BackgroundColor3 = GREY
		end
	end

	local function updateIncome()
		open.Text = `House\n+¥{player:GetAttribute("Income") or 0}/s`
	end

	local function updateCanPlace()
		open.BackgroundColor3 = if player:GetAttribute("CanPlace") then GREEN else MID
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
			button.BackgroundColor3 = if fighter then MID else GREY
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
			row.Size = UDim2.new(1, -10, 0, 48)
			row.LayoutOrder = -math.round(earns * 100) -- best earners first
			style(row, MID)

			local label = createLabel(row, "Fighter", UDim2.new(1, -110, 1, 0), UDim2.fromOffset(4, 0))
			label.TextXAlignment = Enum.TextXAlignment.Left
			label.Text = `{describe(group.First)} x{group.Count}   +¥{earns}/s`

			local place = createButton(row, "Place", UDim2.fromOffset(96, 44), UDim2.new(1, -98, 0, 2), if full then GREY else GREEN)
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
	end)
	close.Activated:Connect(function()
		panel.Visible = false
	end)
	speed.Activated:Connect(function()
		request:FireServer("BuySpeed")
	end)

	player:GetAttributeChangedSignal("Yen"):Connect(updateSpeed)
	player:GetAttributeChangedSignal("SpeedLevel"):Connect(updateSpeed)
	player:GetAttributeChangedSignal("Income"):Connect(updateIncome)
	player:GetAttributeChangedSignal("CanPlace"):Connect(updateCanPlace)
	updateSpeed()
	updateIncome()
	updateCanPlace()
	showInventory({})
	inventoryEvent.OnClientEvent:Connect(showInventory)
end

return HousePanel
