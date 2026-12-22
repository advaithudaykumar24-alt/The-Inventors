--!strict
-- The My Items tab: every relic the player owns, and their house, level and boosts.
-- Display only. Relics are put on in the Heroes tab, and everything is bought in Town.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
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
	local relicRow = Instance.new("Frame")
	relicRow.Name = "Relics"
	relicRow.LayoutOrder = 2
	relicRow.Size = UDim2.new(1, -8, 0, 108)
	relicRow.BackgroundTransparency = 1
	relicRow.Parent = list
	local relicLabels: { [string]: { Card: Frame, Count: TextLabel } } = {}
	for index, relic in Config.Relics do
		local share = 1 / #Config.Relics
		local card = Instance.new("Frame")
		card.Name = relic.Name
		card.Size = UDim2.new(share, -6, 1, 0)
		card.Position = UDim2.new((index - 1) * share, 3, 0, 0)
		UiStyle.box(card, Colors.Dark, 14, 3)
		card.Parent = relicRow
		Widgets.createIcon(card, relic.Name, UDim2.new(1, 0, 0, 54), UDim2.fromOffset(0, 2))
		Widgets.createText(card, "RelicName", UDim2.new(1, -6, 0, 16), UDim2.fromOffset(3, 55), 14).Text = relic.Name
		Widgets.createText(card, "Bonus", UDim2.new(1, -6, 0, 15), UDim2.fromOffset(3, 71), 13).Text = `+{math.round(relic.Bonus * 100)}%`
		local count = Widgets.createText(card, "Count", UDim2.new(1, -6, 0, 16), UDim2.fromOffset(3, 87), 14)
		count.TextColor3 = Colors.Yellow
		relicLabels[relic.Name] = { Card = card, Count = count }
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
				elseif item.Id == "Level" then `{owned} of {#item.Levels}`
				elseif level then item.Describe(level, owned)
				else "None yet"
		end
		player:GetAttributeChangedSignal(item.Attribute):Connect(update)
		update()
	end

	return function(owned: { HeroesPage.OwnedFighter }, spare: { [string]: number })
		local worn: { [string]: number } = {}
		for _, fighter in owned do
			for _, name in fighter.Relics or {} do
				worn[name] = (worn[name] or 0) + 1
			end
		end
		for name, shown in relicLabels do
			local total = (spare[name] or 0) + (worn[name] or 0)
			shown.Count.Text = if total == 0 then "None" elseif worn[name] then `{total} ({worn[name]} worn)` else tostring(total)
			shown.Card.BackgroundColor3 = if total > 0 then Colors.Blue else Colors.Dark
		end
	end
end

return ItemsPage
