--!strict
-- The My Items tab: every relic the player owns, and their house, level and boosts.
-- Display only. Relics are put on in the Heroes tab, and everything is bought in Town.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Economy = require(Shared:WaitForChild("Economy"))
local UiStyle = require(Shared:WaitForChild("UiStyle"))
local HeroesPage = require(script.Parent:WaitForChild("HeroesPage"))
local Widgets = require(script.Parent:WaitForChild("Widgets"))

local player = Players.LocalPlayer
local Colors = UiStyle.Colors

local ItemsPage = {}

function ItemsPage.create(page: Frame): ({ HeroesPage.OwnedFighter }, { [string]: number }) -> ()
	local list = Widgets.createList(page, "List", UDim2.fromScale(1, 1), UDim2.new(), false)

	local function addHeading(text: string, order: number)
		local heading = Widgets.createLabel(list, "Heading", UDim2.new(1, -8, 0, 28), UDim2.new())
		heading.LayoutOrder = order
		heading.TextXAlignment = Enum.TextXAlignment.Left
		heading.Text = text
	end

	addHeading("My relics", 1)
	local relicGrid = Instance.new("Frame")
	relicGrid.Name = "Relics"
	relicGrid.LayoutOrder = 2
	relicGrid.Size = UDim2.new(1, -8, 0, 0)
	relicGrid.AutomaticSize = Enum.AutomaticSize.Y
	relicGrid.BackgroundTransparency = 1
	local layout = Instance.new("UIGridLayout")
	layout.CellSize = UDim2.new(0.2, -6, 0, 92)
	layout.CellPadding = UDim2.fromOffset(6, 8)
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Parent = relicGrid
	relicGrid.Parent = list

	-- One card for each relic, with how many the player has of each number of stars.
	local cards: { [string]: { Card: Frame, Title: TextLabel, Count: TextLabel, Color: Color3 } } = {}
	for index, relic in Economy.Relics do
		if cards[relic.Name] then
			continue
		end
		local card = Instance.new("Frame")
		card.Name = relic.Name
		card.LayoutOrder = index
		UiStyle.box(card, Colors.Dark, 14, 3)
		UiStyle.dots(card, Colors.Outline, 0.6)
		card.Parent = relicGrid
		Widgets.createIcon(card, relic.Name, UDim2.new(1, 0, 0, 54), UDim2.fromOffset(0, 2))
		local title = Widgets.createText(card, "RelicName", UDim2.new(1, -6, 0, 16), UDim2.fromOffset(3, 55), 14)
		title.Text = relic.Name
		title.TextColor3 = relic.Rarity.Color
		local count = Widgets.createText(card, "Count", UDim2.new(1, -6, 0, 16), UDim2.fromOffset(3, 72), 14)
		count.TextColor3 = Colors.Yellow
		cards[relic.Name] = { Card = card, Title = title, Count = count, Color = relic.Rarity.Color }
	end

	addHeading("My upgrades", 3)
	for order, item in Economy.Shop do
		local row = Widgets.createRow(list, item.Id, 3 + order)
		row.Size = UDim2.new(1, -8, 0, 40)
		local title = Widgets.createLabel(row, "ItemName", UDim2.new(0.5, -4, 1, 0), UDim2.fromOffset(4, 0))
		title.TextXAlignment = Enum.TextXAlignment.Left
		title.Text = item.OwnedName
		local value = Widgets.createLabel(row, "Value", UDim2.new(0.5, -4, 1, 0), UDim2.fromScale(0.5, 0))
		value.TextXAlignment = Enum.TextXAlignment.Right
		value.TextColor3 = Colors.Yellow

		local function update()
			local owned = player:GetAttribute(item.Attribute)
			local level = if type(owned) == "number" then item.Levels[owned] else nil
			value.Text = if type(owned) ~= "number"
				then "..."
				elseif level then item.Describe(level, owned)
				else "None yet"
		end
		player:GetAttributeChangedSignal(item.Attribute):Connect(update)
		update()
	end

	return function(owned: { HeroesPage.OwnedFighter }, spare: { [string]: number })
		local total: { [string]: number } = table.clone(spare)
		for _, fighter in owned do
			for _, id in fighter.Relics or {} do
				total[id] = (total[id] or 0) + 1
			end
		end
		local texts: { [string]: { string } } = {}
		for _, relic in Economy.Relics do
			local count = total[relic.Id]
			if count then
				texts[relic.Name] = texts[relic.Name] or {}
				table.insert(texts[relic.Name], `{relic.Star}★ x{count}`)
			end
		end
		for name, shown in cards do
			local text = texts[name]
			shown.Count.Text = if text then table.concat(text, "  ") else "None"
			-- The ones the player has are lit in the colour of their rarity.
			shown.Card.BackgroundColor3 = if text then shown.Color:Lerp(Colors.Outline, 0.3) else Colors.Dark
			shown.Title.TextColor3 = if text then Colors.White else shown.Color
		end
	end
end

return ItemsPage
