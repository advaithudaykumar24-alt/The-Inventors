--!strict
-- The Anime Index: every fighter by level. Ones the player hasn't found are dark shapes, and
-- the rarest stay a complete secret. Display only.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Fighters = require(Shared:WaitForChild("Fighters"))
local UiStyle = require(Shared:WaitForChild("UiStyle"))
local HeroCards = require(script.Parent:WaitForChild("HeroCards"))
local Widgets = require(script.Parent:WaitForChild("Widgets"))

local Colors = UiStyle.Colors
local SECRET = Config.Rarities[#Config.Rarities].Name
local CARD = Color3.fromRGB(58, 44, 104) -- light enough to see a dark shape on it
local PICTURE = 110 -- pixels, bigger than the card
local TAP_HINT = "Tap a hero to learn more!"
local COLUMNS = 5

local rank: { [string]: number } = {}
for index, rarity in Config.Rarities do
	rank[rarity.Name] = index
end

local IndexPage = {}

-- Returns a function that shows which fighters the player has found.
function IndexPage.create(page: Frame): ({ [string]: boolean }) -> ()
	local found: { [string]: boolean } = {}
	local updates: { () -> () } = {}

	local info = Widgets.createLabel(page, "Info", UDim2.new(1, -8, 0, 44), UDim2.fromOffset(4, 0))
	local list = Widgets.createList(page, "Levels", UDim2.new(1, 0, 1, -46), UDim2.fromOffset(0, 46), false)

	local function addCard(grid: Frame, order: number, rarity: { Name: string, Color: Color3 }, fighter: Fighters.Fighter)
		local card = Widgets.createButton(grid, fighter.Id, UDim2.new(), UDim2.new(), CARD)
		card.LayoutOrder = order
		card.Text = ""
		local name = Widgets.createLabel(card, "FighterName", UDim2.new(1, 8, 0, 32), UDim2.new(0, -4, 1, -30))
		name.ZIndex = 2
		local picture = HeroCards.createPicture(card, fighter.Id, nil, UDim2.fromOffset(PICTURE, PICTURE), UDim2.new(0.5, -PICTURE / 2, 1, -PICTURE - 6))

		local function update()
			local isFound = found[fighter.Id] == true
			local isSecret = rarity.Name == SECRET and not isFound
			name.TextColor3 = if isFound then rarity.Color else Colors.White
			name.Text = if isFound then fighter.Name else "???"
			picture.Visible = not isSecret
			picture.ImageColor3 = if isFound then Colors.White else Color3.new(0, 0, 0)
		end
		table.insert(updates, update)
		update()

		card.Activated:Connect(function()
			if found[fighter.Id] then
				local ability = (Config.Abilities :: any)[fighter.Class]
				info.Text = `{Widgets.getFullName(fighter.Id)}\n{rarity.Name} {fighter.Class}. {ability.Name}: {ability.Hint}`
				info.TextColor3 = rarity.Color
			else
				info.Text = if rarity.Name == SECRET
					then `A secret hero is hiding in {Config.Levels[fighter.Level].World}...`
					else `??? {rarity.Name} {fighter.Class}\nDeliver one from {Config.Levels[fighter.Level].World} to find it!`
				info.TextColor3 = Colors.White
			end
		end)
	end

	for level = 1, #Config.Levels do
		local heroes: { Fighters.Fighter } = {}
		for _, fighter in Fighters do
			if fighter.Level == level and not fighter.Retired then
				table.insert(heroes, fighter)
			end
		end
		-- Most common first. Any number of each rarity fits, because the cards wrap.
		table.sort(heroes, function(a: Fighters.Fighter, b: Fighters.Fighter)
			local rankA: number, rankB: number = rank[a.Rarity], rank[b.Rarity]
			return if rankA == rankB then a.Name < b.Name else rankA < rankB
		end)

		local heading = Widgets.createLabel(list, `Heading{level}`, UDim2.new(1, -8, 0, 28), UDim2.new())
		heading.LayoutOrder = level * 2 - 1
		local grid = Instance.new("Frame")
		grid.Name = `Level{level}`
		grid.LayoutOrder = level * 2
		grid.Size = UDim2.new(1, -8, 0, 0)
		grid.AutomaticSize = Enum.AutomaticSize.Y
		grid.BackgroundTransparency = 1
		local layout = Instance.new("UIGridLayout")
		layout.CellSize = UDim2.new(1 / COLUMNS, -7, 0, 84)
		layout.CellPadding = UDim2.fromOffset(7, HeroCards.Above + 4)
		layout.SortOrder = Enum.SortOrder.LayoutOrder
		layout.HorizontalAlignment = Enum.HorizontalAlignment.Center
		layout.Parent = grid
		local room = Instance.new("UIPadding") -- for the heads, which stick out of the cards
		room.PaddingTop = UDim.new(0, HeroCards.Above - 8)
		room.Parent = grid
		grid.Parent = list
		for order, fighter in heroes do
			addCard(grid, order, Config.Rarities[rank[fighter.Rarity]], fighter)
		end

		table.insert(updates, function()
			local count = 0
			for _, fighter in heroes do
				count += if found[fighter.Id] then 1 else 0
			end
			heading.Text = `{Config.Levels[level].World}   {count}/{#heroes}`
			heading.TextColor3 = if count == #heroes then Colors.Yellow else Colors.White
		end)
	end

	local lastCount = -1
	return function(index: { [string]: boolean })
		found = index
		for _, update in updates do
			update()
		end

		local count, total = 0, 0
		for id, fighter in Fighters do
			if not fighter.Retired then
				total += 1
				count += if found[id] then 1 else 0
			end
		end
		if count ~= lastCount then
			lastCount = count
			info.Text = `{count}/{total} heroes found\n{TAP_HINT}`
			info.TextColor3 = Colors.White
		end
	end
end

return IndexPage
