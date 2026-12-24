--!strict
-- The Heroes tab: fighters in the house and in the inventory as moving cards, and the
-- selected one's details, with its relics and the hotbar slot its ability is in. It only sends requests.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Economy = require(Shared:WaitForChild("Economy"))
local Fighters = require(Shared:WaitForChild("Fighters"))
local UiStyle = require(Shared:WaitForChild("UiStyle"))
local HeroCards = require(script.Parent:WaitForChild("HeroCards"))
local Widgets = require(script.Parent:WaitForChild("Widgets"))

export type OwnedFighter = { Key: string, Id: string, Modifier: string?, Spot: number?, Relics: { string }?, Pet: boolean?, Ability: number? }

local player = Players.LocalPlayer
local Colors = UiStyle.Colors

local CARD = UDim2.fromOffset(76, 86)
local DETAILS_WIDTH = 276
local SELL_CONFIRM_TIME = 3 -- seconds to tap Sell again

local HeroesPage = {}

local function getAbility(fighter: OwnedFighter): any
	local design = Fighters[fighter.Id]
	return if design then (Config.Abilities :: any)[design.Class] else nil
end

local function createSection(list: Instance, name: string, order: number): (TextLabel, Frame)
	local heading = Widgets.createLabel(list, `{name}Heading`, UDim2.new(1, -8, 0, 28), UDim2.new())
	heading.LayoutOrder = order
	heading.TextXAlignment = Enum.TextXAlignment.Left

	local grid = Instance.new("Frame")
	grid.Name = name
	grid.LayoutOrder = order + 1
	grid.Size = UDim2.new(1, -8, 0, 0)
	grid.AutomaticSize = Enum.AutomaticSize.Y
	grid.BackgroundTransparency = 1
	local layout = Instance.new("UIGridLayout")
	layout.CellSize = CARD
	layout.CellPadding = UDim2.fromOffset(14, HeroCards.Above + 6)
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Parent = grid
	-- Room for the heroes, which are bigger than their cards.
	local room = Instance.new("UIPadding")
	room.PaddingTop = UDim.new(0, HeroCards.Above - 8)
	room.PaddingLeft = UDim.new(0, 8)
	room.Parent = grid
	grid.Parent = list
	return heading, grid
end

-- A small red box with a white cross, on the corner of a slot that a tap will empty.
local function addCross(slot: GuiObject)
	local badge = Instance.new("Frame")
	badge.Name = "TakeOff"
	badge.AnchorPoint = Vector2.new(0.5, 0.5)
	badge.Size = UDim2.fromOffset(20, 20)
	badge.Position = UDim2.new(1, -1, 0, 3)
	badge.ZIndex = 3 -- above the relic
	UiStyle.box(badge, Colors.Red, 7, 2.5)
	for _, angle in { 45, -45 } do
		local bar = Instance.new("Frame")
		bar.Name = "Bar"
		bar.AnchorPoint = Vector2.new(0.5, 0.5)
		bar.Position = UDim2.fromScale(0.5, 0.5)
		bar.Size = UDim2.fromOffset(12, 3)
		bar.Rotation = angle
		bar.BackgroundColor3 = Colors.White
		bar.BorderSizePixel = 0
		bar.ZIndex = 4
		local round = Instance.new("UICorner")
		round.CornerRadius = UDim.new(1, 0)
		round.Parent = bar
		bar.Parent = badge
	end
	badge.Parent = slot
end

export type Page = {
	update: ({ OwnedFighter }, { [string]: number }) -> (),
	select: (key: string) -> (),
}

function HeroesPage.create(page: Frame, request: RemoteEvent): Page
	local list = Widgets.createList(page, "List", UDim2.new(1, -DETAILS_WIDTH - 8, 1, 0), UDim2.new(), false)
	local houseHeading, houseGrid = createSection(list, "House", 1)
	local waitingHeading, waitingGrid = createSection(list, "Inventory", 3)

	local details = Instance.new("Frame")
	details.Name = "Details"
	details.Size = UDim2.new(0, DETAILS_WIDTH, 1, -8)
	details.Position = UDim2.new(1, -DETAILS_WIDTH - 2, 0, 4)
	UiStyle.box(details, Colors.Dark, 16, 3)
	details.Parent = page

	local fighters: { OwnedFighter } = {}
	local spare: { [string]: number } = {}
	local selected: string? = nil -- a key that is gone means nothing is selected
	local choosing = false -- picking a relic for the selected fighter
	local sellKey, sellUntil = "", 0
	local shownPicture = "" -- what the big picture shows, so it isn't rebuilt every time
	local show: () -> ()

	-- Everything about one fighter
	local info = Instance.new("Frame")
	info.Name = "Info"
	info.Size = UDim2.fromScale(1, 1)
	info.BackgroundTransparency = 1
	info.Parent = details
	-- The picture on the left, with the words beside it.
	local stage = Instance.new("Frame")
	stage.Name = "Stage"
	stage.Position = UDim2.fromOffset(2, 4)
	stage.Size = UDim2.new(0, 116, 1, -118)
	stage.BackgroundTransparency = 1
	stage.Parent = info
	local function addLine(lineName: string, y: number, height: number): TextLabel
		local line = Widgets.createText(info, lineName, UDim2.new(1, -128, 0, height), UDim2.fromOffset(120, y), height)
		line.TextXAlignment = Enum.TextXAlignment.Left
		return line
	end
	local name = addLine("FighterName", 7, 23)
	local heroTitle = addLine("HeroTitle", 31, 14)
	heroTitle.TextColor3 = Colors.Soft
	local stats = addLine("Stats", 48, 17)
	local abilityName = addLine("AbilityName", 70, 18)
	abilityName.TextColor3 = Colors.Yellow
	local abilityHint = addLine("AbilityHint", 89, 14)
	abilityHint.TextColor3 = Colors.Soft

	-- Relics on the left, and the hotbar on the right.
	local function addRow(rowName: string, title: string, x: number): Frame
		Widgets.createText(info, `{rowName}Title`, UDim2.new(0.5, -12, 0, 15), UDim2.new(x, 6, 1, -112), 15).Text = title
		local row = Instance.new("Frame")
		row.Name = rowName
		row.Size = UDim2.new(0.5, -10, 0, 42)
		row.Position = UDim2.new(x, 5, 1, -95)
		row.BackgroundTransparency = 1
		row.Parent = info
		return row
	end
	local slotRow = addRow("Relics", "Relics", 0)
	local abilityRow = addRow("Abilities", "Ability slot", 0.5)
	local move = Widgets.createButton(info, "Move", UDim2.new(), UDim2.new(0, 7, 1, -46), Colors.Green)
	local sell = Widgets.createButton(info, "Sell", UDim2.new(1 / 3, -8, 0, 39), UDim2.new(1 / 3, 4, 1, -46), Colors.Orange)
	local follow = Widgets.createButton(info, "Follow", UDim2.new(1 / 3, -8, 0, 39), UDim2.new(2 / 3, 1, 1, -46), Colors.Green)

	-- Tapping a slot puts this hero's ability in it, and tapping its own slot takes it out.
	local abilityButtons: { TextButton } = {}
	for slot = 1, Config.AbilitySlots do
		local size = UDim2.new(1 / Config.AbilitySlots, -5, 1, 0)
		local button = Widgets.createButton(abilityRow, `Ability{slot}`, size, UDim2.new((slot - 1) / Config.AbilitySlots, 2, 0, 0), Colors.Panel)
		abilityButtons[slot] = button
	end

	local empty = Widgets.createLabel(details, "Empty", UDim2.new(1, -16, 0, 80), UDim2.new(0, 8, 0.5, -40))

	-- Spare relics to put in a slot
	local chooser = Instance.new("Frame")
	chooser.Name = "Chooser"
	chooser.Size = UDim2.fromScale(1, 1)
	chooser.BackgroundTransparency = 1
	chooser.Parent = details
	local back = Widgets.createButton(chooser, "Back", UDim2.new(1, -16, 0, 38), UDim2.fromOffset(8, 8), Colors.Blue)
	back.Text = "Back"
	local relicList = Widgets.createList(chooser, "Relics", UDim2.new(1, -8, 1, -54), UDim2.fromOffset(4, 50), false)
	local noRelics = Widgets.createLabel(chooser, "NoRelics", UDim2.new(1, -16, 0, 90), UDim2.fromOffset(8, 70))
	noRelics.Text = "No spare relics. Open chests in Town!"

	local function getSelected(): OwnedFighter?
		for _, fighter in fighters do
			if fighter.Key == selected then
				return fighter
			end
		end
		return nil
	end

	local function showSlots(fighter: OwnedFighter)
		for _, child in slotRow:GetChildren() do
			child:Destroy()
		end
		local worn = fighter.Relics or {}
		for index = 1, Config.RelicsPerFighter do
			local relic = if worn[index] then Economy.getRelic(worn[index]) else nil
			local size = UDim2.new(1 / Config.RelicsPerFighter, -6, 1, 0)
			local position = UDim2.new((index - 1) / Config.RelicsPerFighter, 3, 0, 0)
			local slot = Widgets.createButton(slotRow, `Slot{index}`, size, position, if relic then Colors.Blue else Colors.Panel)
			if relic then
				slot.Text = ""
				Widgets.createIcon(slot, relic.Name, UDim2.new(1, 4, 1, 4), UDim2.fromOffset(-2, -2))
				local stars = Widgets.createText(slot, "Stars", UDim2.new(1, 6, 0, 13), UDim2.new(0, -3, 1, -9), 13)
				stars.Text = string.rep("★", relic.Star)
				stars.TextColor3 = relic.Rarity.Color
				stars.ZIndex = 3 -- above the relic
				addCross(slot)
			else
				slot.Text = "+"
				local big = slot:FindFirstChildOfClass("UITextSizeConstraint")
				if big then
					big.MaxTextSize = 28
				end
			end
			slot.Activated:Connect(function()
				if relic then
					request:FireServer("RemoveRelic", fighter.Key, relic.Id)
				else
					choosing = true
					show()
				end
			end)
		end
	end

	local function showAbility(fighter: OwnedFighter)
		local ability = getAbility(fighter)
		local power = Economy.getAbilityPower(fighter)
		local most = if power >= Config.MaxAbilityPower then " max" else ""
		abilityName.Text = if ability then `{ability.Name} x{math.floor(power * 100 + 0.5) / 100}{most}` else ""
		abilityHint.Text = if ability then ability.Hint else ""
		for slot, button in abilityButtons do
			local mine = fighter.Ability == slot
			-- Slots that another hero is in show the sign of that ability.
			local text = tostring(slot)
			for _, other in fighters do
				if other.Ability == slot then
					local used = getAbility(other)
					text ..= if used then ` {used.Sign}` else ""
				end
			end
			button.Text = text
			button.BackgroundColor3 = if mine then Colors.Accent else Colors.Panel
		end
	end

	local function showChooser(fighter: OwnedFighter)
		for _, child in relicList:GetChildren() do
			if child:IsA("TextButton") then
				child:Destroy()
			end
		end
		noRelics.Visible = next(spare) == nil
		for index, relic in Economy.Relics do
			local count = spare[relic.Id]
			if count then
				local row = Widgets.createButton(relicList, relic.Id, UDim2.new(1, -8, 0, 52), UDim2.new(), Colors.Green)
				row.LayoutOrder = -index -- best first
				row.Text = ""
				Widgets.createIcon(row, relic.Name, UDim2.fromOffset(42, 42), UDim2.fromOffset(-2, 1))
				local text = Widgets.createText(row, "RelicName", UDim2.new(1, -42, 1, 0), UDim2.fromOffset(42, 0), 16)
				text.Text = `{relic.Title} x{count}\n{Widgets.describeRelic(relic, fighter.Id)}`
				row.Activated:Connect(function()
					request:FireServer("EquipRelic", fighter.Key, relic.Id)
					choosing = false
					show()
				end)
			end
		end
	end

	local function showSell(fighter: OwnedFighter)
		local sure = sellKey == fighter.Key and os.clock() < sellUntil
		sell.Visible = fighter.Spot == nil -- take it out first, so nobody sells one by accident
		sell.Text = if sure then "Sell? Tap!" else `Sell ¥{Widgets.shortNumber(Economy.getSellPrice(fighter))}`
		sell.BackgroundColor3 = if sure then Colors.Red else Colors.Orange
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
		empty.Visible = fighter == nil
		empty.Text = if #fighters == 0 then "Deliver fighters to collect them!" else "Tap a hero!"
		info.Visible = fighter ~= nil and not choosing
		chooser.Visible = fighter ~= nil and choosing
		if not fighter then
			return
		end
		if choosing then
			showChooser(fighter)
			return
		end

		local picture = `{fighter.Id}/{fighter.Modifier or ""}`
		if picture ~= shownPicture then
			shownPicture = picture
			stage:ClearAllChildren()
			HeroCards.createPicture(stage, fighter.Id, fighter.Modifier, UDim2.fromOffset(200, 200), UDim2.new(0, -28, 1, -198))
		end
		local rarity = Economy.getRarity(fighter.Id)
		name.Text = Widgets.describe(fighter)
		name.TextColor3 = Widgets.getColor(fighter)
		heroTitle.Text = Widgets.getTitle(fighter.Id) or fighter.Modifier or ""
		stats.Text = `{if rarity then rarity.Name else ""}  +¥{Widgets.shortNumber(Economy.getIncome(fighter))}/s`
		showSlots(fighter)
		showAbility(fighter)
		follow.Text = if fighter.Pet then "Stop" else "Follow"
		follow.BackgroundColor3 = if fighter.Pet then Colors.Orange else Colors.Green

		local full = countPlaced() >= getSpotCount()
		move.Size = if fighter.Spot then UDim2.new(2 / 3, -11, 0, 39) else UDim2.new(1 / 3, -8, 0, 39)
		move.Text = if fighter.Spot then "Take out" elseif full then "House full" else "Place"
		move.BackgroundColor3 = if fighter.Spot then Colors.Blue elseif full then Colors.Grey else Colors.Green
		showSell(fighter)
	end

	-- Cards are kept while they still match, so a tap is never lost during an update.
	local cards: { [string]: { Card: HeroCards.Card, Key: string } } = {}
	-- One card for all the empty spots, so the inventory stays close.
	local emptyCard = Instance.new("Frame")
	emptyCard.Name = "EmptySpots"
	emptyCard.LayoutOrder = 1000
	UiStyle.box(emptyCard, Colors.Dark, 14, 3)
	emptyCard.Parent = houseGrid
	local emptyLabel = Widgets.createText(emptyCard, "Label", UDim2.new(1, -8, 0, 40), UDim2.new(0, 4, 0.5, -20), 15)
	emptyLabel.TextWrapped = true

	function show()
		if not getSelected() then
			choosing = false
		end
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
				income += Economy.getIncome(fighter)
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
				shown.Card.Button:Destroy()
				cards[id] = nil
			end
		end
		for id, entry in wanted do
			local fighter = entry.Fighter
			local shown = cards[id]
			if not shown then
				local created = { Card = HeroCards.create(if fighter.Spot then houseGrid else waitingGrid, fighter.Id, fighter, CARD), Key = fighter.Key }
				created.Card.Button.Activated:Connect(function()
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
			shown.Card.Button.LayoutOrder = if fighter.Spot then fighter.Spot else -math.min(math.round(Economy.getIncome(fighter) * 100), 1e9)
			shown.Card.setCount(entry.Count)
			shown.Card.setSelected(entry.Selected)
		end

		local spots = getSpotCount()
		emptyCard.Visible = placed < spots
		emptyLabel.Text = if spots - placed == 1 then "1 empty spot" else `{spots - placed} empty spots`

		houseHeading.Text = `House {placed}/{spots}   +¥{Widgets.shortNumber(income)}/s`
		local pets = 0
		for _, fighter in fighters do
			pets += if fighter.Pet then 1 else 0
		end
		waitingHeading.Text = `Inventory {waiting}/{Config.InventoryLimit}   Pets {pets}/{Config.MaxPets}`
		showDetails()
	end

	back.Activated:Connect(function()
		choosing = false
		show()
	end)
	for slot, button in abilityButtons do
		button.Activated:Connect(function()
			local fighter = getSelected()
			if fighter then
				request:FireServer("EquipAbility", fighter.Key, if fighter.Ability == slot then false else slot)
			end
		end)
	end
	follow.Activated:Connect(function()
		local fighter = getSelected()
		if fighter then
			request:FireServer("Follow", fighter.Key, not fighter.Pet)
		end
	end)
	move.Activated:Connect(function()
		local fighter = getSelected()
		if fighter then
			request:FireServer(if fighter.Spot then "Remove" else "Place", fighter.Key)
		end
	end)
	sell.Activated:Connect(function()
		local fighter = getSelected()
		if not fighter or fighter.Spot then
			return
		end
		-- Selling can't be undone, so the first tap only asks.
		if sellKey == fighter.Key and os.clock() < sellUntil then
			sellUntil = 0
			-- Stay on a matching fighter, to sell several quickly.
			for _, other in fighters do
				if other.Key ~= fighter.Key and not other.Spot and Widgets.getKind(other) == Widgets.getKind(fighter) then
					selected = other.Key
					sellKey, sellUntil = other.Key, os.clock() + SELL_CONFIRM_TIME
					break
				end
			end
			request:FireServer("Sell", fighter.Key)
		else
			sellKey, sellUntil = fighter.Key, os.clock() + SELL_CONFIRM_TIME
		end
		showDetails()
		task.delay(SELL_CONFIRM_TIME + 0.1, function()
			local now = getSelected()
			if now then
				showSell(now)
			end
		end)
	end)
	player:GetAttributeChangedSignal("HouseSize"):Connect(show)
	show()

	return {
		update = function(owned: { OwnedFighter }, relics: { [string]: number })
			fighters = owned
			spare = relics
			show()
		end,
		select = function(key: string)
			selected = key
			choosing = false
			show()
		end,
	}
end

return HeroesPage
