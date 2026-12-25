--!strict
-- The Heroes menu: every hero the player owns as a card, with the ones in the house first, and the
-- chosen one on the right (HeroDetails). In sell mode a tap picks heroes instead, and the right side
-- has the amounts and one button that sells them all. It only sends requests.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Economy = require(Shared:WaitForChild("Economy"))
local Fighters = require(Shared:WaitForChild("Fighters"))
local UiStyle = require(Shared:WaitForChild("UiStyle"))
local Column = require(script.Parent:WaitForChild("Column"))
local HeroCards = require(script.Parent:WaitForChild("HeroCards"))
local HeroDetails = require(script.Parent:WaitForChild("HeroDetails"))
local Menus = require(script.Parent:WaitForChild("Menus"))
local NeonBox = require(script.Parent:WaitForChild("NeonBox"))
local Widgets = require(script.Parent:WaitForChild("Widgets"))

export type OwnedFighter = HeroDetails.OwnedFighter

local player = Players.LocalPlayer
local Colors = UiStyle.Colors

local WIDTH = Menus.Wide.X
local DETAILS = 471 -- where the right side starts
local GAP = 7.25 -- between two cards
local PILL = Vector2.new(83.5, Menus.Pill)
local PILL_GAP = 5
local NOTE_TIME = 3.5 -- seconds
local SELL_CONFIRM_TIME = 3 -- seconds to tap Sell again
local SELL_GUARD = 0.4 -- seconds before that tap counts, so a double tap doesn't sell anything
local MAIN_GUARD = 0.3 -- the same for the big button, when it turns into another one

-- Which heroes to show. The button beside the search field goes from one to the next.
local VIEWS = { { Name = "All", Hint = "Search..." }, { Name = "House", Hint = "Search your house..." }, { Name = "Rest", Hint = "Search outside your house..." } }

local HeroesPage = {}

export type Page = {
	update: ({ OwnedFighter }, { [string]: number }) -> (),
	select: (key: string) -> (),
}

function HeroesPage.create(content: Frame, request: RemoteEvent): Page
	-- Above the cards: searching, which heroes to show, and how many fit in the house.
	local search = Widgets.createSearch(content, "Search", UDim2.fromOffset(281, 28), UDim2.fromOffset(18, 61.5), VIEWS[1].Hint, UiStyle.Themes.Sakura)
	local viewButton = Widgets.createRound(content, "View", 29.5, UDim2.fromOffset(304.75, 60.75), "three-sliders-horizontal", "選", Colors.Grey)
	local plate, spotsText = Widgets.createPlate(content, "Spots", UDim2.fromOffset(108, 29), UDim2.fromOffset(344, 61), 14)
	UiStyle.icon(plate, "house", "家", 16, Colors.Soft).Position = UDim2.fromOffset(12, 6)
	spotsText.Position, spotsText.Size = UDim2.fromOffset(30, 4), UDim2.fromOffset(46, 21)
	local biggerButton = Widgets.createRound(content, "Bigger", 29.5, UDim2.fromOffset(422.75, 60.75), "plus-large", "+", Colors.Grey)

	local list = Widgets.createList(content, "List", UDim2.new(0, 454.5, 1, -(100 + Menus.Strip + Menus.Edge)), UDim2.fromOffset(10, 100), false)
	local room = list:FindFirstChildOfClass("UIPadding")
	if room then -- for the hair and arms that stand out of the cards
		room.PaddingLeft, room.PaddingTop, room.PaddingBottom = UDim.new(0, 19), UDim.new(0, 15.5), UDim.new(0, 12)
	end
	local grid = Widgets.createGrid(list, "Heroes", HeroCards.Size, GAP)
	local nothing = Widgets.createLabel(content, "Nothing", UDim2.fromOffset(300, 60), UDim2.fromOffset(87, 190))
	local note, noteText = Widgets.createPlate(content, "Note", UDim2.fromOffset(330, 28), UDim2.new(0, 72, 1, -(Menus.Strip + Menus.Edge + 38)), 13)
	note.Visible = false
	note.ZIndex = 6

	-- The black strip: what to do with all heroes on the left, and with the chosen one on the right.
	local strip = Menus.addStrip(content, "Strip", Menus.Strip, 0, WIDTH, true, true)
	local top = (Menus.Strip - PILL.Y) / 2
	local function addButtons(name: string): Frame
		local frame = Instance.new("Frame")
		frame.Name = name
		frame.Position = UDim2.fromOffset(14, top)
		frame.Size = UDim2.fromOffset(PILL.X * 2 + PILL_GAP, PILL.Y)
		frame.BackgroundTransparency = 1
		frame.Parent = strip
		return frame
	end
	local function addPill(parent: Frame, name: string, place: number, text: string, color: Color3): TextButton
		local button = Widgets.createButton(parent, name, UDim2.fromOffset(PILL.X, PILL.Y), UDim2.fromOffset((place - 1) * (PILL.X + PILL_GAP), 0), color, 13)
		button.Text = text
		return button
	end
	local actions = addButtons("Actions") -- Client/EquipBest puts its button here too
	local sellMode = addPill(actions, "SellMode", 1, "Sell Mode", Colors.Accent)
	local sellActions = addButtons("SellActions")
	local cancel = addPill(sellActions, "Cancel", 1, "Cancel", Colors.Red)
	local pickAll = addPill(sellActions, "PickAll", 2, "Pick All", Colors.Blue)
	-- Numbers, on plates of the same height.
	local function addFact(name: string, place: number, icon: string, sign: string, color: Color3): TextLabel
		local fact, label = Widgets.createPlate(strip, name, UDim2.fromOffset(PILL.X, 29.5), UDim2.fromOffset(14 + (place - 1) * (PILL.X + PILL_GAP), (Menus.Strip - 29.5) / 2), 13)
		fact.BackgroundColor3 = Color3.fromRGB(26, 24, 28)
		UiStyle.icon(fact, icon, sign, 15, color).Position = UDim2.fromOffset(9, 7)
		label.Position, label.Size = UDim2.fromOffset(26, 4), UDim2.new(1, -34, 1, -8)
		return label
	end
	local countText = addFact("Inventory", 3, "backpack", "袋", Colors.Soft)
	local incomeText = addFact("Income", 4, "house", "家", Colors.Yellow)
	incomeText.TextColor3 = Colors.Yellow
	local yenText = addFact("Yen", 5, "wallet", "円", Colors.Yellow)
	Menus.showYen(yenText)
	local right = DETAILS + Column.Side - Menus.Edge
	local sellButton = Widgets.createRound(strip, "Sell", PILL.Y, UDim2.fromOffset(right, top), "tag", "売", Colors.Accent)
	local main = Widgets.createButton(strip, "Main", UDim2.fromOffset(100, PILL.Y), UDim2.new(), Colors.Green, 15)
	local mainJob, mainSince = "", 0 -- what a tap on it does, and since when
	local function showMain(job: string, text: string, color: Color3, hasSell: boolean)
		if job ~= mainJob then
			mainJob, mainSince = job, os.clock()
		end
		local left = right + (if hasSell then PILL.Y + 6 else 0)
		local width = WIDTH - Menus.Edge * 2 - Column.Side - left
		main.Size = UDim2.fromOffset(width, PILL.Y)
		main.Position = UDim2.fromOffset(left + width / 2, top + PILL.Y / 2)
		main.Text = text
		main.BackgroundColor3 = color
		main.Visible = true
		sellButton.Visible = hasSell
	end

	local column = Column.create(content, DETAILS, WIDTH - Menus.Edge - DETAILS, Menus.Strip)

	local fighters: { OwnedFighter } = {}
	local spare: { [string]: number } = {}
	local view = 1 -- a place in VIEWS
	local selected: string? = nil -- a key that is gone means nothing is selected
	local choosing = false -- picking a relic for the selected fighter
	local looking: string? = nil -- the id of a relic that the selected fighter wears, to upgrade it or take it off
	local expected: string? = nil -- its id after the upgrade that was just asked for
	local selling = false -- sell mode
	local picks: { [string]: number } = {} -- how many to sell of each kind (Widgets.getKind)
	local sureAt, sureTotal = -math.huge, 0 -- the first tap on Sell, and the Yen it was for
	local show: () -> ()

	local function getSelected(): OwnedFighter?
		for _, fighter in fighters do
			if fighter.Key == selected then
				return fighter
			end
		end
		return nil
	end

	local notes = 0
	local function say(text: string)
		notes += 1
		local mine = notes
		noteText.Text = text
		note.Visible = true
		UiStyle.pop(note)
		task.delay(NOTE_TIME, function()
			if notes == mine then
				note.Visible = false
			end
		end)
	end

	local info, showHero = HeroDetails.create(column, {
		follow = function()
			local fighter = getSelected()
			if fighter then
				request:FireServer("Follow", fighter.Key, not fighter.Pet)
			end
		end,
		tapRelic = function(relic: Economy.Relic?)
			local fighter = getSelected()
			if fighter then
				choosing = true
				looking, expected = if relic then relic.Id else nil, nil
				show()
			end
		end,
		tapSlot = function(slot: number)
			local fighter = getSelected()
			if fighter then
				request:FireServer("EquipAbility", fighter.Key, if fighter.Ability == slot then false else slot)
			end
		end,
	})

	-- Spare relics to put in a slot, and what is picked in sell mode. Both take the place of the hero.
	local function addList(name: string): (ScrollingFrame, TextLabel)
		local rows = Widgets.createList(column.Frame, name, UDim2.new(1, -8, 1, -52), UDim2.fromOffset(4, 48), false)
		local empty = Widgets.createLabel(column.Frame, `{name}Empty`, UDim2.new(1, -40, 0, 70), UDim2.new(0, 20, 0.45, -35))
		return rows, empty
	end
	local relicList, noRelics = addList("Relics")
	noRelics.Text = "No spare relics. Open chests in Town!"
	local pickList, noPicks = addList("Picks")
	noPicks.Text = "Tap the heroes you want to sell!"
	local tapHint = Widgets.createLabel(column.Frame, "TapHint", UDim2.new(1, -40, 0, 70), UDim2.new(0, 20, 0.45, -35))
	tapHint.Text = "Tap a hero!"

	-- The player's highest world. Upgrades cost more in the later ones.
	local function getWorld(): number
		local progress = player:GetAttribute("Progress")
		local stage = if type(progress) == "number" then Economy.Stages[progress] else nil
		return if stage then stage.Level else 1
	end

	-- A green button with the price of the next upgrade. Upgrades never end, but each costs more.
	local function addUpgrade(parent: GuiObject, relic: Economy.Relic, key: string | false, size: UDim2, position: UDim2, words: string): TextButton
		local price, better = Economy.getUpgrade(relic, getWorld())
		local yen = player:GetAttribute("Yen")
		local canPay = type(yen) == "number" and yen >= price
		local button = Widgets.createButton(parent, "Upgrade", size, position, if canPay then Colors.Green else Colors.Grey, 13)
		button.Text = `{words}¥{Widgets.shortNumber(price)}`
		button.ZIndex = 4
		button.Activated:Connect(function()
			if canPay then
				expected = better
				request:FireServer("UpgradeRelic", relic.Id, key)
			else
				say(`An upgrade costs ¥{Widgets.shortNumber(price)}.`)
			end
		end)
		return button
	end

	-- One relic that the hero wears.
	local function showRelic(fighter: OwnedFighter, relic: Economy.Relic)
		local card = Instance.new("Frame")
		card.Name = "Worn"
		card.Size = UDim2.new(1, -8, 0, 270)
		card.BackgroundTransparency = 1
		card.Parent = relicList
		local square = Widgets.createSquare(card, 96, UDim2.new(0.5, -48, 0, 6))
		NeonBox.relic(square, relic.Rarity.Name)
		Widgets.createIcon(square, relic.Name, UDim2.new(1, 4, 1, 4), UDim2.fromOffset(-2, -2))
		local title = Widgets.createText(card, "RelicName", UDim2.new(1, -12, 0, 20), UDim2.fromOffset(6, 110), 16)
		title.Text = relic.Title
		local about = Widgets.createText(card, "About", UDim2.new(1, -12, 0, 17), UDim2.fromOffset(6, 133), 13)
		about.TextColor3 = Colors.Yellow
		about.Text = Widgets.describeRelic(relic, fighter.Id)
		local _, better = Economy.getUpgrade(relic, getWorld())
		local after = Economy.getRelic(better)
		local following = Widgets.createText(card, "Next", UDim2.new(1, -12, 0, 17), UDim2.fromOffset(6, 153), 13)
		following.TextColor3 = Colors.Green
		following.Text = if after then `Next: {Widgets.describeRelic(after, fighter.Id)}` else ""
		addUpgrade(card, relic, fighter.Key, UDim2.new(1, -24, 0, 40), UDim2.fromOffset(12, 180), "Upgrade  ")
		local off = Widgets.createButton(card, "TakeOff", UDim2.new(1, -24, 0, 34), UDim2.fromOffset(12, 228), Colors.Red, 13)
		off.Text = "Take off"
		off.Activated:Connect(function()
			request:FireServer("RemoveRelic", fighter.Key, relic.Id)
			choosing, looking = false, nil
			show()
		end)
	end

	local function showChooser(fighter: OwnedFighter)
		for _, child in relicList:GetChildren() do
			if child:IsA("TextButton") or child:IsA("Frame") then
				child:Destroy()
			end
		end
		local worn = if looking then Economy.getRelic(looking) else nil
		if worn then
			showRelic(fighter, worn)
			return
		end
		noRelics.Visible = next(spare) == nil
		local relics: { Economy.Relic } = {}
		for id in spare do
			local relic = Economy.getRelic(id)
			if relic then
				table.insert(relics, relic)
			end
		end
		table.sort(relics, function(a: Economy.Relic, b: Economy.Relic) -- best first
			return if a.Yen == b.Yen then a.Id < b.Id else a.Yen > b.Yen
		end)
		for index, relic in relics do
			local count = spare[relic.Id]
			if count then
				local row = Widgets.createButton(relicList, relic.Id, UDim2.new(1, -8, 0, 50), UDim2.new(), Colors.Dark)
				Widgets.makeCard(row)
				row.LayoutOrder = index
				addUpgrade(row, relic, false, UDim2.fromOffset(62, 32), UDim2.new(1, -68, 0, 9), "▲ ")
				local square = Widgets.createSquare(row, 40, UDim2.fromOffset(6, 5))
				NeonBox.relic(square, relic.Rarity.Name)
				Widgets.createIcon(square, relic.Name, UDim2.new(1, 4, 1, 4), UDim2.fromOffset(-2, -2))
				local title = Widgets.createText(row, "RelicName", UDim2.new(1, -128, 0, 17), UDim2.fromOffset(54, 6), 14)
				title.TextXAlignment = Enum.TextXAlignment.Left
				title.Text = `{relic.Title} x{count}`
				local about = Widgets.createText(row, "About", UDim2.new(1, -128, 0, 16), UDim2.fromOffset(54, 26), 12)
				about.TextXAlignment = Enum.TextXAlignment.Left
				about.TextColor3 = Colors.Yellow
				about.Text = Widgets.describeRelic(relic, fighter.Id)
				row.Activated:Connect(function()
					request:FireServer("EquipRelic", fighter.Key, relic.Id)
					choosing = false
					show()
				end)
			end
		end
	end

	type Waiting = { Fighter: OwnedFighter, Count: number }
	-- The fighters in the inventory by kind. Those in the house have to be taken out first, so nobody
	-- sells one by accident.
	local function getWaiting(): { [string]: Waiting }
		local kinds: { [string]: Waiting } = {}
		for _, fighter in fighters do
			if not fighter.Spot then
				local kind = Widgets.getKind(fighter)
				local entry = kinds[kind]
				if entry then
					entry.Count += 1
				else
					kinds[kind] = { Fighter = fighter, Count = 1 }
				end
			end
		end
		return kinds
	end

	local function setPick(kind: string, amount: number)
		local entry = getWaiting()[kind]
		local new = math.clamp(amount, 0, if entry then entry.Count else 0)
		picks[kind] = if new > 0 then new else nil
		sureAt = -math.huge
		show()
	end

	local function setSelling(on: boolean)
		selling = on
		choosing = false
		sureAt = -math.huge
		table.clear(picks)
		show()
	end

	-- Everything that nobody is using: not following the player, and not in the hotbar.
	local function getUnused(): { [string]: number }
		local unused = {}
		for kind, entry in getWaiting() do
			if not entry.Fighter.Pet and not entry.Fighter.Ability then
				unused[kind] = entry.Count
			end
		end
		return unused
	end
	local function hasAllUnused(): boolean
		for kind, count in getUnused() do
			if picks[kind] ~= count then
				return false
			end
		end
		return next(picks) ~= nil
	end

	-- Rows are kept while their kind is picked, so a tap is never lost during an update.
	type Row = { Frame: Frame, Amount: TextBox, Price: TextLabel, Plus: TextButton }
	local rows: { [string]: Row } = {}
	local rowsMade = 0
	local function createRow(kind: string, fighter: OwnedFighter): Row
		rowsMade += 1
		local frame = Widgets.createRow(pickList, "Pick", -rowsMade) -- the newest on top
		local heroName = Widgets.createText(frame, "FighterName", UDim2.new(1, -122, 0, 17), UDim2.fromOffset(9, 8), 14)
		heroName.TextXAlignment = Enum.TextXAlignment.Left
		heroName.Text = Widgets.describe(fighter)
		heroName.TextColor3 = Widgets.getColor(fighter)
		local price = Widgets.createText(frame, "Price", UDim2.new(1, -122, 0, 15), UDim2.fromOffset(9, 27), 12)
		price.TextXAlignment = Enum.TextXAlignment.Left
		price.TextColor3 = Colors.Yellow

		local minus = Widgets.createRound(frame, "Minus", 30, UDim2.new(1, -106, 0, 10), "minus", "-", Colors.Grey)
		local plus = Widgets.createRound(frame, "Plus", 30, UDim2.new(1, -38, 0, 10), "plus-large", "+", Colors.Grey)
		local amount = Widgets.createSearch(frame, "Amount", UDim2.fromOffset(34, 26), UDim2.new(1, -74, 0, 12), "", UiStyle.Themes.Sakura)
		amount.TextXAlignment = Enum.TextXAlignment.Center
		amount.TextSize = 15
		amount.ClearTextOnFocus = true
		local padding = amount:FindFirstChildOfClass("UIPadding")
		if padding then
			padding:Destroy()
		end

		minus.Activated:Connect(function()
			setPick(kind, (picks[kind] or 0) - 1)
		end)
		plus.Activated:Connect(function()
			setPick(kind, (picks[kind] or 0) + 1)
		end)
		amount.FocusLost:Connect(function()
			local typed = tonumber(amount.Text)
			-- Nonsense changes nothing. Written so that "nan" counts as nonsense too.
			setPick(kind, if typed and typed >= 0 then math.floor(math.min(typed, Config.InventoryLimit * 10)) else picks[kind] or 0)
		end)
		return { Frame = frame, Amount = amount, Price = price, Plus = plus }
	end

	local function getTotal(): (number, number)
		local count, total = 0, 0
		local waiting = getWaiting()
		for kind, amount in picks do
			count += amount
			total += amount * Economy.getSellPrice(waiting[kind].Fighter)
		end
		return count, total
	end

	local function showSelling()
		local waiting = getWaiting()
		for kind, row in rows do
			if not picks[kind] then
				rows[kind] = nil
				row.Frame:Destroy()
			end
		end
		for kind, amount in picks do
			local entry = waiting[kind]
			local row = rows[kind]
			if not row then
				row = createRow(kind, entry.Fighter)
				rows[kind] = row
			end
			if not row.Amount:IsFocused() then
				row.Amount.Text = tostring(amount)
			end
			row.Price.Text = `¥{Widgets.shortNumber(amount * Economy.getSellPrice(entry.Fighter))}   You have {entry.Count}`
			row.Plus.BackgroundColor3 = if amount < entry.Count then Colors.Green else Colors.Grey
		end

		local count, total = getTotal()
		noPicks.Visible = count == 0
		pickAll.Text = if hasAllUnused() then "Clear" else "Pick All"
		local sure = os.clock() - sureAt < SELL_CONFIRM_TIME and total == sureTotal
		if count == 0 then
			showMain("Sell", "Sell", Colors.Grey, false)
		elseif sure then
			showMain("Sell", `Sure? Tap to sell {count}!`, Colors.Red, false)
		else
			showMain("Sell", `Sell {count} for ¥{Widgets.shortNumber(total)}`, Colors.Accent, false)
		end
	end

	local function getSpotCount(): number
		local houseSize = player:GetAttribute("HouseSize")
		return Economy.getHouseSpots(if type(houseSize) == "number" then houseSize else 1)
	end

	local function countPlaced(): number
		local count = 0
		for _, fighter in fighters do
			count += if fighter.Spot then 1 else 0
		end
		return count
	end

	local function showDetails()
		local fighter = getSelected()
		local isHero = fighter ~= nil and not selling
		info.Visible = isHero and not choosing
		relicList.Visible, noRelics.Visible = isHero and choosing, false
		pickList.Visible, noPicks.Visible = selling, false
		tapHint.Visible = not isHero and not selling
		main.Visible, sellButton.Visible = false, false
		if selling then
			column.setColor(Colors.Red)
			column.Name.Text = "Sell heroes"
			column.Kind.Text = "Heroes in your house can't be sold"
			column.Kind.TextColor3 = Colors.Soft
			showSelling()
			return
		elseif not fighter then
			column.setColor(nil)
			column.Name.Text, column.Kind.Text = "", ""
			return
		end

		local rarity = Economy.getRarity(fighter.Id)
		local rarityName = if rarity then rarity.Name else "Rare"
		column.setColor(NeonBox.getColor(rarityName, false), if choosing then nil else Column.Vibrant)
		column.Kind.TextColor3 = Widgets.getColor(fighter)
		if choosing then
			column.Name.Text = if looking then "Relic" else "Choose a relic"
			column.Kind.Text = `{if looking then "of" else "for"} {Widgets.describe(fighter)}`
			showChooser(fighter)
			showMain("Back", "Back", Colors.Grey, false)
			return
		end
		column.Name.Text = Widgets.getFullName(fighter.Id)
		column.Kind.Text = rarityName
		showHero(fighter, fighters)
		if fighter.Spot then
			showMain("Move", "Take out", Colors.Blue, false)
		elseif countPlaced() >= getSpotCount() then
			showMain("Move", "House full", Colors.Grey, true)
		else
			showMain("Move", "Place", Colors.Green, true)
		end
	end

	-- Whether the search and the view let this one through.
	local function isWanted(fighter: OwnedFighter): boolean
		if (selling or VIEWS[view].Name == "Rest") and fighter.Spot then
			return false
		elseif not selling and VIEWS[view].Name == "House" and not fighter.Spot then
			return false
		end
		local rarity, design = Economy.getRarity(fighter.Id), Fighters[fighter.Id]
		local text = `{Widgets.getFullName(fighter.Id)} {if rarity then rarity.Name else ""} {if design then design.Role else ""} {fighter.Modifier or ""}`
		return string.find(string.lower(text), string.lower(search.Text), 1, true) ~= nil
	end

	-- Cards are kept while they still match, so a tap is never lost during an update.
	local cards: { [string]: { Card: HeroCards.Card, Key: string } } = {}

	function show()
		local chosen = getSelected()
		if not chosen then
			choosing = false
		elseif looking and not table.find(chosen.Relics or {}, looking) then
			-- It was upgraded, so it has another id now. Or it is gone.
			looking = if expected and table.find(chosen.Relics or {}, expected) then expected else nil
			choosing = choosing and looking ~= nil
		end
		-- The inventory may have changed.
		local kinds = getWaiting()
		for kind, amount in picks do
			picks[kind] = if kinds[kind] then math.min(amount, kinds[kind].Count) else nil
		end
		selling = selling and next(kinds) ~= nil
		-- Only the first time. After a sale nothing is selected, so another quick tap can't
		-- take a different fighter out of the house.
		if not selected then
			-- Best earner first, so there is always something to look at.
			local best: OwnedFighter? = nil
			for _, fighter in fighters do
				if not best or Economy.getIncome(fighter) > Economy.getIncome(best) then
					best = fighter
				end
			end
			selected = if best then best.Key else nil
		end

		-- Placed fighters get a card each. Matching ones in the inventory share one.
		local wanted: { [string]: { Fighter: OwnedFighter, Count: number, Selected: boolean } } = {}
		local placed, waiting, income = 0, 0, 0
		for _, fighter in fighters do
			local id = if fighter.Spot then `Placed/{fighter.Key}/{Widgets.getKind(fighter)}` else Widgets.getKind(fighter)
			if fighter.Spot then
				placed += 1
				income += Widgets.getIncome(fighter)
			else
				waiting += 1
			end
			local entry = wanted[id]
			if entry then
				entry.Count += 1
				entry.Selected = entry.Selected or fighter.Key == selected
			else
				wanted[id] = { Fighter = fighter, Count = 1, Selected = fighter.Key == selected }
			end
		end

		for id, shown in cards do
			if not wanted[id] then
				shown.Card.Cell:Destroy()
				cards[id] = nil
			end
		end
		local shownCards = 0
		for id, entry in wanted do
			local fighter = entry.Fighter
			local shown = cards[id]
			if not shown then
				local created = { Card = HeroCards.create(grid, fighter.Id, fighter, fighter.Spot ~= nil), Key = fighter.Key }
				created.Card.Button.Activated:Connect(function()
					if selling then
						setPick(id, if picks[id] then 0 else 1) -- the id of a card in the inventory is its kind
						return
					end
					selected = created.Key
					choosing = false
					show()
				end)
				cards[id] = created
				shown = created
			end
			if not entry.Selected then
				shown.Key = fighter.Key
			end
			local isPicked = selling and picks[id] ~= nil
			shown.Card.Cell.Visible = isWanted(fighter)
			shownCards += if shown.Card.Cell.Visible then 1 else 0
			-- The house first, then the best ones.
			shown.Card.Cell.LayoutOrder = if fighter.Spot then fighter.Spot else 2e9 - math.min(math.round(Economy.getIncome(fighter) * 100), 1.9e9)
			shown.Card.setCount(entry.Count)
			shown.Card.setPicked(isPicked)
			shown.Card.setSelected(if selling then isPicked else entry.Selected)
		end
		nothing.Visible = shownCards == 0
		nothing.Text = if #fighters == 0 then "Deliver fighters to collect them!" else "No heroes found"

		actions.Visible, sellActions.Visible = not selling, selling
		viewButton.BackgroundColor3 = if view > 1 and not selling then Colors.Accent else Colors.Grey
		search.PlaceholderText = if selling then VIEWS[1].Hint else VIEWS[view].Hint
		spotsText.Text = `{placed}/{getSpotCount()}`
		countText.Text = `{waiting}/{Config.InventoryLimit}`
		incomeText.Text = `¥{Widgets.shortNumber(income)}/s`
		showDetails()
	end

	search:GetPropertyChangedSignal("Text"):Connect(function()
		show()
	end)
	viewButton.Activated:Connect(function()
		view = view % #VIEWS + 1
		if selling then
			view = 1
		end
		show()
	end)
	biggerButton.Activated:Connect(function()
		local size = player:GetAttribute("HouseSize")
		local isBiggest = type(size) == "number" and size >= #Config.Houses
		say(if isBiggest then "You already have the biggest house!" else "Buy a bigger house at the Upgrades shop in Town!")
	end)
	sellMode.Activated:Connect(function()
		if next(getWaiting()) then
			setSelling(true)
		else
			say("Take a hero out of your house first!")
		end
	end)
	sellButton.Activated:Connect(function()
		local fighter = getSelected()
		if fighter and not fighter.Spot then
			setSelling(true)
			setPick(Widgets.getKind(fighter), 1)
		end
	end)
	cancel.Activated:Connect(function()
		setSelling(false)
	end)
	pickAll.Activated:Connect(function()
		picks = if hasAllUnused() then {} else getUnused()
		sureAt = -math.huge
		show()
	end)

	local function sellPicks()
		local count, total = getTotal()
		if count == 0 then
			return
		end
		-- Selling can't be undone, so the first tap only asks.
		local waited = os.clock() - sureAt
		if waited >= SELL_CONFIRM_TIME or total ~= sureTotal then
			sureAt, sureTotal = os.clock(), total
			show()
			task.delay(SELL_CONFIRM_TIME + 0.1, show)
		elseif waited > SELL_GUARD then
			local left = table.clone(picks)
			local keys = {}
			for _, fighter in fighters do
				local kind = Widgets.getKind(fighter)
				if not fighter.Spot and (left[kind] or 0) > 0 then
					left[kind] -= 1
					table.insert(keys, fighter.Key)
				end
			end
			request:FireServer("Sell", keys)
			table.clear(picks)
			sureAt = -math.huge
			show()
		end
	end
	main.Activated:Connect(function()
		local fighter = getSelected()
		if os.clock() - mainSince < MAIN_GUARD then
			return
		elseif selling then
			sellPicks()
		elseif choosing then
			choosing = false
			show()
		elseif fighter then
			request:FireServer(if fighter.Spot then "Remove" else "Place", fighter.Key)
		end
	end)
	Menus.onChanged(function(menu)
		if selling and menu ~= "House" then
			setSelling(false)
		end
	end)
	player:GetAttributeChangedSignal("HouseSize"):Connect(show)
	player:GetAttributeChangedSignal("Yen"):Connect(function()
		if choosing then
			show() -- the colour of the upgrade buttons
		end
	end)
	show()

	return {
		update = function(owned: { OwnedFighter }, relics: { [string]: number })
			fighters = owned
			spare = relics
			show()
		end,
		select = function(key: string)
			selected = key
			selling = false
			choosing = false
			show()
		end,
	}
end

return HeroesPage
