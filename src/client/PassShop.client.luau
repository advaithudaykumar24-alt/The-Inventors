--!strict
-- The Shop button below the tiles, and its menu: the gamepasses, and the server buffs. What they are is
-- in Shared/Passes. Roblox shows the purchase window and takes the Robux. PassService and BuffService on
-- the server check who bought what. The shops in town are in ShopMenus.

local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Economy = require(Shared:WaitForChild("Economy"))
local Luck = require(Shared:WaitForChild("Luck"))
local Passes = require(Shared:WaitForChild("Passes"))
local UiStyle = require(Shared:WaitForChild("UiStyle"))
local Dock = require(script.Parent:WaitForChild("Dock"))
local Menus = require(script.Parent:WaitForChild("Menus"))
local NeonBox = require(script.Parent:WaitForChild("NeonBox"))
local Widgets = require(script.Parent:WaitForChild("Widgets"))

local request = Shared:WaitForChild("Request") :: RemoteEvent
local player = Players.LocalPlayer
local Colors = UiStyle.Colors
local THEME = UiStyle.Themes.Gold

local MENU = "PassShop"
local ROBUX = utf8.char(0xE002) -- Roblox's own sign for it
local TRIES, TRY_AGAIN = 5, 4 -- how often to ask for a price, and the seconds between
local ROW = 54 -- pixels
local SIDE = 12 -- of the chances
local HERO_ROW = 17 -- one line in the list of every hero

local open = Dock.addBottom("Shop", "shopping-basket", "店", THEME)
local content = Menus.create(MENU, "Shop", Vector2.new(480, 430))
local list = Widgets.createList(content, "Items", UDim2.fromScale(1, 1), UDim2.new(), false)

local function addHeading(text: string, order: number)
	local label = Widgets.createText(list, text, UDim2.new(1, -8, 0, 21), UDim2.new(), 18)
	label.LayoutOrder = order
	label.TextXAlignment = Enum.TextXAlignment.Left
	label.TextColor3 = Colors.Accent
	label.Text = text
end

type Item = { Name: string, About: string, Icon: string, Sign: string, Light: string }
local function addRow(item: Item, order: number): (Frame, TextLabel, TextButton)
	local row = Widgets.createRow(list, item.Name, order, THEME)
	row.Size = UDim2.new(1, -8, 0, ROW)
	local square = Widgets.createSquare(row, ROW - 14, UDim2.fromOffset(7, 7))
	NeonBox.hero(square, item.Light)
	local icon = UiStyle.icon(square, item.Icon, item.Sign, 26)
	icon.AnchorPoint = Vector2.new(0.5, 0.5)
	icon.Position = UDim2.fromScale(0.5, 0.5)
	local title = Widgets.createText(row, "Title", UDim2.new(1, -170, 0, 17), UDim2.fromOffset(58, 9), 15)
	title.TextXAlignment = Enum.TextXAlignment.Left
	title.Text = item.Name
	local about = Widgets.createText(row, "About", UDim2.new(1, -170, 0, 15), UDim2.fromOffset(58, 28), 12.5)
	about.TextXAlignment = Enum.TextXAlignment.Left
	about.TextColor3 = Colors.Soft
	about.Text = item.About
	local buy = Widgets.createButton(row, "Buy", UDim2.fromOffset(94, 32), UDim2.new(1, -103, 0, 11), Colors.Grey, 15)
	return row, about, buy
end

-- Asked here and not on the server, because Roblox can give players their own prices. Calls back with
-- nil if it isn't for sale.
local function askPrice(id: number, kind: Enum.InfoType, callback: (price: number?) -> ())
	task.spawn(function()
		for try = 1, TRIES do
			local ok, info = pcall(function()
				return MarketplaceService:GetProductInfoAsync(id, kind)
			end)
			if ok then
				callback(if info.IsForSale then info.PriceInRobux else nil)
				return
			elseif try == TRIES then
				warn(`Could not get the price of {id}: {info}`)
			end
			task.wait(TRY_AGAIN)
		end
	end)
end

local function setButton(button: TextButton, text: string, color: Color3)
	button.Text = text
	button.BackgroundColor3 = color
end

-- Passes ------------------------------------------------------------------------------------

local function addPass(pass: Passes.Pass, order: number)
	local _, _, buy = addRow(pass, order)
	local price: number? = nil
	local isForSale = pass.Ready
	local attribute = Passes.getAttribute(pass)

	local function update()
		if player:GetAttribute(attribute) == true and pass.Ready then
			setButton(buy, "Owned", Colors.Blue)
		elseif not isForSale then
			setButton(buy, "Soon", Colors.Grey)
		elseif price then
			setButton(buy, `{ROBUX} {price}`, Colors.Green)
		else
			setButton(buy, "Loading...", Colors.Grey)
		end
	end
	buy.Activated:Connect(function()
		if isForSale and price and player:GetAttribute(attribute) ~= true then
			MarketplaceService:PromptGamePassPurchase(player, pass.Id)
		end
	end)
	player:GetAttributeChangedSignal(attribute):Connect(update)
	update()
	if pass.Ready then
		askPrice(pass.Id, Enum.InfoType.GamePass, function(answer)
			price, isForSale = answer, answer ~= nil
			update()
		end)
	end
end

-- Server Buffs ------------------------------------------------------------------------------

local function getNumber(name: string): number
	local value = player:GetAttribute(name)
	return if type(value) == "number" then value else 1
end

-- 12.5 instead of 12.500. Small chances get more digits, so none of them becomes 0.
local function percent(chance: number): string
	local digits = if chance < 1 then 1000 else 100
	return `{math.round(chance * digits) / digits}%`
end

-- Luck changes what players get by chance, so the menu shows every chance, without it and with it.
local function addLuck(order: number)
	local row, about, buy = addRow({ Name = Passes.Luck.Name, About = Passes.Luck.About, Icon = "three-stars", Sign = "運", Light = "Arcane" }, order)
	local where = Widgets.createText(row, "Where", UDim2.new(1, -SIDE * 2 - 100, 0, 14), UDim2.fromOffset(SIDE, ROW + 5), 12)
	where.TextXAlignment = Enum.TextXAlignment.Left
	local more = Widgets.createButton(row, "More", UDim2.fromOffset(94, 22), UDim2.new(1, -103, 0, ROW + 1), Colors.Blue, 12)
	local isLong = false

	type Chance = { Before: TextLabel, After: TextLabel }
	local chances: { Chance } = {}
	for index, rarity in Config.Rarities do
		local share = 1 / #Config.Rarities
		local column = Instance.new("Frame")
		column.Name = rarity.Name
		column.BackgroundTransparency = 1
		column.Position = UDim2.new((index - 1) * share, 0, 0, ROW + 27)
		column.Size = UDim2.new(share, 0, 0, 48)
		column.Parent = row
		local name = Widgets.createText(column, "Rarity", UDim2.new(1, -6, 0, 15), UDim2.fromOffset(3, 0), 13)
		name.Text = rarity.Name
		name.TextColor3 = rarity.Color
		local before = Widgets.createText(column, "Before", UDim2.new(1, -6, 0, 13), UDim2.fromOffset(3, 16), 12)
		before.TextColor3 = Colors.Soft
		local after = Widgets.createText(column, "After", UDim2.new(1, -6, 0, 16), UDim2.fromOffset(3, 30), 14)
		chances[index] = { Before = before, After = after }
	end

	local heroes = Instance.new("Frame")
	heroes.Name = "Heroes"
	heroes.BackgroundTransparency = 1
	heroes.Position = UDim2.fromOffset(SIDE, ROW + 84)
	heroes.Visible = false
	heroes.Parent = row
	local function addLine(text: string, size: UDim2, position: UDim2, color: Color3, isRight: boolean)
		local label = Widgets.createText(heroes, "Line", size, position, 12)
		label.TextXAlignment = if isRight then Enum.TextXAlignment.Right else Enum.TextXAlignment.Left
		label.TextColor3 = color
		label.Text = text
	end

	local function showChances()
		local level, stage = getNumber("PlayLevel"), getNumber("PlayStage")
		where.Text = `Chances on your stand ({Economy.getStage(level, stage).World}, Stage {stage}):`
		local normal, lucky = Economy.getOdds(level, stage, false), Economy.getOdds(level, stage, true)
		for index, chance in chances do
			chance.Before.Text = `Normal {percent(normal[index])}`
			chance.After.Text = `Luck {percent(lucky[index])}`
			chance.After.TextColor3 = if lucky[index] > normal[index] then Colors.Green else Colors.White
		end

		heroes:ClearAllChildren()
		heroes.Visible = isLong
		more.Text = if isLong then "Hide" else "Every hero"
		local height = ROW + 82
		if isLong then
			local before, after = Luck.getHeroes(level, stage, false), Luck.getHeroes(level, stage, true)
			local usual: { [string]: number } = {}
			for _, hero in before do
				usual[hero.Id] = hero.Chance
			end
			for place, hero in after do
				local y = (place - 1) * HERO_ROW
				addLine(Widgets.getFullName(hero.Id), UDim2.new(0.5, 0, 0, 14), UDim2.fromOffset(0, y), Config.Rarities[hero.Rarity].Color, false)
				addLine(percent(usual[hero.Id]), UDim2.new(0.22, 0, 0, 14), UDim2.new(0.5, 0, 0, y), Colors.Soft, true)
				addLine(`Luck {percent(hero.Chance)}`, UDim2.new(0.28, 0, 0, 14), UDim2.new(0.72, 0, 0, y), Colors.White, true)
			end
			addLine("Rounded. Relic chests in town keep their normal chances.", UDim2.new(1, 0, 0, 14), UDim2.fromOffset(0, #after * HERO_ROW + 3), Colors.Soft, false)
			heroes.Size = UDim2.new(1, -SIDE * 2, 0, (#after + 1) * HERO_ROW + 3)
			height += (#after + 1) * HERO_ROW + 10
		end
		row.Size = UDim2.new(1, -8, 0, height)
	end
	more.Activated:Connect(function()
		isLong = not isLong
		showChances()
	end)
	for _, name in { "PlayLevel", "PlayStage" } do
		player:GetAttributeChangedSignal(name):Connect(showChances)
	end
	showChances()

	local price: number? = nil
	local isForSale = true
	local function update()
		local left = math.ceil(Luck.getLeft())
		about.Text = if left > 0 then `On for {left // 60}:{string.format("%02d", left % 60)}! Buy it again for more time.` else Passes.Luck.About
		about.TextColor3 = if left > 0 then Colors.Green else Colors.Soft
		local canBuy = player:GetAttribute("CanBuyLuck")
		if canBuy == false then
			setButton(buy, "Unavailable", Colors.Grey)
			about.Text = if left > 0 then about.Text else "Not available in your region."
		elseif not isForSale then
			setButton(buy, "Soon", Colors.Grey)
		elseif price and canBuy then
			setButton(buy, `{ROBUX} {price}`, Colors.Green)
		else
			setButton(buy, "Loading...", Colors.Grey)
		end
	end
	buy.Activated:Connect(function()
		if price and isForSale and player:GetAttribute("CanBuyLuck") == true then
			request:FireServer("BuyLuck") -- the server checks it again, and asks Roblox for the window
		end
	end)
	player:GetAttributeChangedSignal("CanBuyLuck"):Connect(update)
	Luck.onChanged(update)
	update()
	askPrice(Passes.Luck.Id, Enum.InfoType.Product, function(answer)
		price, isForSale = answer, answer ~= nil
		update()
	end)
	task.spawn(function()
		while true do
			task.wait(0.5)
			if Luck.isOn() and Menus.getOpen() == MENU then
				update()
			end
		end
	end)
end

addHeading("Passes", 1)
for index, pass in Passes.List do
	addPass(pass, 1 + index)
end
addHeading("Server Buffs", 100)
addLuck(101)

open.Activated:Connect(function()
	Menus.toggle(MENU)
end)
