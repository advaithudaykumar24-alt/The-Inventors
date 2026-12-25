--!strict
-- The Items menu: every relic with how many the player has, and their house, stage and boosts.
-- Display only. Relics are put on in the Heroes menu, and everything is bought in Town.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Economy = require(Shared:WaitForChild("Economy"))
local UiStyle = require(Shared:WaitForChild("UiStyle"))
local Catalog = require(script.Parent:WaitForChild("Catalog"))
local HeroesPage = require(script.Parent:WaitForChild("HeroesPage"))
local Menus = require(script.Parent:WaitForChild("Menus"))
local NeonBox = require(script.Parent:WaitForChild("NeonBox"))
local Widgets = require(script.Parent:WaitForChild("Widgets"))

local player = Players.LocalPlayer
local Colors = UiStyle.Colors

local BRIGHT = 0.55 -- of the colour behind the big picture

local ItemsPage = {}

function ItemsPage.create(content: Frame): ({ HeroesPage.OwnedFighter }, { [string]: number }) -> ()
	local catalog = Catalog.create(content, UiStyle.Themes.Green, Colors.Green)
	catalog.addTab("Relics", "Relics")
	catalog.addTab("Upgrades", "Upgrades")

	-- The big picture stands in the light, in the middle of the space above the text.
	local rays = UiStyle.addRays(catalog.Stage, UDim2.new(0.5, 0, 0.5, -14), 250, 9, 0.7, Colors.White, Colors.White)
	rays.ZIndex = 0
	Menus.animate("Items", function(time)
		rays.Rotation = time * 6 % 360
	end)
	local picture = Instance.new("Frame")
	picture.Name = "Picture"
	picture.AnchorPoint = Vector2.new(0.5, 0.5)
	picture.Position = UDim2.new(0.5, 0, 0.5, -14)
	picture.Size = UDim2.fromOffset(150, 130)
	picture.BackgroundTransparency = 1
	picture.Parent = catalog.Stage

	local use = Widgets.createButton(catalog.Strip, "Use", UDim2.new(1, -30, 0, Menus.Pill), UDim2.fromOffset(15, (Menus.Strip - Menus.Pill) / 2), Colors.Green, 14)
	use.Text = "Put on a hero"
	use.Activated:Connect(function()
		Menus.open("House")
	end)

	local owned: { [string]: number } = {} -- by the id of a relic
	local shownPicture = ""
	local function showPicture(key: string, draw: () -> ())
		if key ~= shownPicture then
			shownPicture = key
			picture:ClearAllChildren()
			draw()
		end
	end

	-- One card for each relic. Its stars are in the details.
	local relicCards: { [string]: { Card: Catalog.Card, Neon: NeonBox.Neon, Stars: { Economy.Relic } } } = {}
	for index, relic in Economy.Relics do
		local known = relicCards[relic.Name]
		if known then
			table.insert(known.Stars, relic)
			continue
		end
		local stars: { Economy.Relic } = { relic }
		local card = catalog.addCard("Relics", relic.Name, index, relic.Name, function()
			local total, lines = 0, {}
			local versions = table.clone(stars)
			for id in owned do -- the upgraded ones
				local version = Economy.getRelic(id)
				if version and version.Name == relic.Name and version.Upgrades > 0 then
					table.insert(versions, version)
				end
			end
			table.sort(versions, function(a: Economy.Relic, b: Economy.Relic)
				return a.Yen < b.Yen
			end)
			for _, version in versions do
				local count = owned[version.Id] or 0
				total += count
				local color = if count > 0 then "#FFFFFF" else "#8C8C92"
				table.insert(lines, `<font color="{color}">{string.rep("★", version.Star)}{if version.Upgrades > 0 then ` +{version.Upgrades}` else ""}  {Widgets.describeRelic(version, nil)}{if count > 0 then `  x{count}` else ""}</font>`)
			end
			catalog.Column.setColor(NeonBox.getColor(relic.Rarity.Name, true), BRIGHT)
			catalog.Column.Name.Text = relic.Name
			catalog.Column.Kind.Text = `{relic.Rarity.Name} relic`
			catalog.Column.Kind.TextColor3 = relic.Rarity.Color
			catalog.About.Text = `{if total > 0 then `You have {total}.` else "None yet. Open chests in Town!"}\n\n{table.concat(lines, "\n")}`
			showPicture(relic.Name, function()
				Widgets.createIcon(picture, relic.Name, UDim2.fromScale(1, 1), UDim2.new())
			end)
			use.Visible = total > 0
		end)
		card.Search = `{relic.Name} {relic.Rarity.Name}`
		local neon = NeonBox.relic(card.Button, relic.Rarity.Name)
		Widgets.createIcon(card.Button, relic.Name, UDim2.fromOffset(74, 58), UDim2.new(0.5, -37, 0, 1))
		relicCards[relic.Name] = { Card = card, Neon = neon, Stars = stars }
	end

	for order, item in Economy.Shop do
		local function getLevel(): number?
			local level = player:GetAttribute(item.Attribute)
			return if type(level) == "number" then level else nil
		end
		local card = catalog.addCard("Upgrades", item.Id, order, item.OwnedName, function()
			local level = getLevel() or 0
			local now, following = item.Levels[level], item.Levels[level + 1]
			catalog.Column.setColor(Colors.Blue, BRIGHT)
			catalog.Column.Name.Text = item.OwnedName
			catalog.Column.Kind.Text = `{level} of {#item.Levels}`
			catalog.Column.Kind.TextColor3 = Colors.Yellow
			local text = `Now: {if now then item.Describe(now, level) else "nothing yet"}`
			if following then
				text ..= `\nNext: {item.Describe(following, level + 1)}, for ¥{Widgets.shortNumber(following.Price)}\n\nBuy it at the Upgrades shop in Town.`
			else
				text ..= "\n\nThis is the best one!"
			end
			catalog.About.Text = text
			showPicture(item.Id, function()
				local icon = UiStyle.icon(picture, Widgets.ShopIcons[item.Id] or "star", "強", 96)
				icon.AnchorPoint = Vector2.new(0.5, 0.5)
				icon.Position = UDim2.fromScale(0.5, 0.5)
			end)
			use.Visible = false
		end)
		NeonBox.relic(card.Button, "Rare")
		local icon = UiStyle.icon(card.Button, Widgets.ShopIcons[item.Id] or "star", "強", 34)
		icon.AnchorPoint = Vector2.new(0.5, 0.5)
		icon.Position = UDim2.new(0.5, 0, 0.5, -4)
		local function update()
			card.Corner.Text = `Lvl {getLevel() or 0}`
			if catalog.getTab() == "Upgrades" then
				catalog.refresh()
			end
		end
		player:GetAttributeChangedSignal(item.Attribute):Connect(update)
		update()
	end

	catalog.choose("Relics", Economy.Relics[1].Name)
	catalog.choose("Upgrades", Economy.Shop[1].Id)
	catalog.showTab("Relics")

	local isFirst = true
	return function(heroes: { HeroesPage.OwnedFighter }, spare: { [string]: number })
		owned = table.clone(spare)
		for _, fighter in heroes do
			for _, id in fighter.Relics or {} do
				owned[id] = (owned[id] or 0) + 1
			end
		end
		for _, entry in relicCards do
			local total = 0
			for id, count in owned do
				if id:split("|")[1] == entry.Stars[1].Name then
					total += count
				end
			end
			entry.Card.Corner.Text = if total > 0 then `{total}x` else ""
			entry.Neon.setLit(total > 0)
		end
		if isFirst and next(owned) then
			isFirst = false
			local best: Economy.Relic? = nil -- starts with the best one the player has
			for id in owned do
				local relic = Economy.getRelic(id)
				if relic and (not best or relic.Yen > best.Yen) then
					best = relic
				end
			end
			if best then
				catalog.choose("Relics", best.Name)
			end
		end
		catalog.refresh()
	end
end

return ItemsPage
