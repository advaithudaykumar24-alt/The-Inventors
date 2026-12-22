--!strict
-- The House button and panel. The House tab has placed fighters and the inventory, the Shop
-- tab sells everything in Economy.Shop, and RelicPage and IndexPage fill the other two.
-- It only sends requests. The server decides, then sends back the new inventory.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Economy = require(Shared:WaitForChild("Economy"))
local UiStyle = require(Shared:WaitForChild("UiStyle"))
local IndexPage = require(script.Parent:WaitForChild("IndexPage"))
local RelicPage = require(script.Parent:WaitForChild("RelicPage"))
local Widgets = require(script.Parent:WaitForChild("Widgets"))

type OwnedFighter = { Key: string, Id: string, Modifier: string?, Spot: number?, Relics: { string }? }

local player = Players.LocalPlayer

local Colors = UiStyle.Colors

local SELL_CONFIRM_TIME = 3 -- seconds to tap Sell again

local HousePanel = {}

function HousePanel.start(request: RemoteEvent, inventoryEvent: RemoteEvent)
	local gui = Instance.new("ScreenGui")
	gui.Name = "HouseGui"
	gui.ResetOnSpawn = false
	gui.DisplayOrder = 5 -- above the other panels

	-- Under the Yen counter, clear of the chat, thumbstick and jump button.
	local open = Widgets.createButton(gui, "Open", UDim2.fromOffset(110, 44), UDim2.new(1, -122, 0.45, 6), Colors.Blue)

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

	local houseTab = Widgets.createButton(panel, "HouseTab", UDim2.fromOffset(62, 44), UDim2.fromOffset(8, 8), Colors.Blue)
	houseTab.Text = "House"
	local shopTab = Widgets.createButton(panel, "ShopTab", UDim2.fromOffset(62, 44), UDim2.fromOffset(76, 8), Colors.Dark)
	shopTab.Text = "Shop"
	local relicTab = Widgets.createButton(panel, "RelicTab", UDim2.fromOffset(62, 44), UDim2.fromOffset(144, 8), Colors.Dark)
	relicTab.Text = "Relics"
	local indexTab = Widgets.createButton(panel, "IndexTab", UDim2.fromOffset(62, 44), UDim2.fromOffset(212, 8), Colors.Dark)
	indexTab.Text = "Index"
	local title = Widgets.createLabel(panel, "Title", UDim2.new(1, -334, 0, 44), UDim2.fromOffset(276, 8))
	local close = Widgets.createButton(panel, "Close", UDim2.fromOffset(44, 44), UDim2.new(1, -54, 0, 8), Colors.Red)
	close.Text = "X"

	local function createPage(name: string): Frame
		local page = Instance.new("Frame")
		page.Name = name
		page.Size = UDim2.new(1, -12, 1, -66)
		page.Position = UDim2.fromOffset(6, 60)
		page.BackgroundTransparency = 1
		page.Parent = panel
		return page
	end
	local housePage = createPage("House")
	local shopPage = createPage("Shop")
	local relicPage = createPage("Relics")
	local updateRelics = RelicPage.create(relicPage, request)
	local indexPage = createPage("Index")
	local updateIndex = IndexPage.create(indexPage)

	-- Scrolls sideways once there are more than five spots.
	local spots = Widgets.createList(housePage, "Spots", UDim2.new(1, 0, 0, 76), UDim2.new(), true)
	local list = Widgets.createList(housePage, "Inventory", UDim2.new(1, 0, 1, -80), UDim2.fromOffset(0, 80), false)
	local empty = Widgets.createLabel(housePage, "Empty", UDim2.new(1, -32, 0, 40), UDim2.fromOffset(16, 90))
	empty.Text = "Deliver fighters to add them here!"

	local shop = Widgets.createList(shopPage, "Items", UDim2.fromScale(1, 1), UDim2.new(), false)

	gui.Parent = player:WaitForChild("PlayerGui")

	local function showPage(page: Frame)
		housePage.Visible = page == housePage
		shopPage.Visible = page == shopPage
		relicPage.Visible = page == relicPage
		indexPage.Visible = page == indexPage
		houseTab.BackgroundColor3 = if page == housePage then Colors.Blue else Colors.Dark
		shopTab.BackgroundColor3 = if page == shopPage then Colors.Blue else Colors.Dark
		relicTab.BackgroundColor3 = if page == relicPage then Colors.Blue else Colors.Dark
		indexTab.BackgroundColor3 = if page == indexPage then Colors.Blue else Colors.Dark
	end
	showPage(housePage)

	-- Built once and reused, so a tap is never lost while the panel updates.
	local shownInSpot: { [number]: OwnedFighter } = {}
	local spotButtons: { TextButton } = {}
	local function getSpotButton(spot: number): TextButton
		local button = spotButtons[spot]
		if not button then
			button = Widgets.createButton(spots, `Spot{spot}`, UDim2.fromOffset(78, 58), UDim2.new(), Colors.Dark)
			button.LayoutOrder = spot
			button.Activated:Connect(function()
				local fighter = shownInSpot[spot]
				if fighter then
					request:FireServer("Remove", fighter.Key)
				end
			end)
			spotButtons[spot] = button
		end
		return button
	end

	-- One row for each thing in the shop. Green when it can be bought, grey when it can't.
	for order, item in Economy.Shop do
		local row = Widgets.createRow(shop, item.Id, order)
		local label = Widgets.createLabel(row, "Info", UDim2.new(1, -122, 1, 0), UDim2.fromOffset(4, 0))
		label.TextXAlignment = Enum.TextXAlignment.Left
		local buy = Widgets.createButton(row, "Buy", UDim2.fromOffset(108, 40), UDim2.new(1, -114, 0, 5), Colors.Grey)
		buy.Activated:Connect(function()
			request:FireServer("Buy", item.Id)
		end)

		local function update()
			local owned = player:GetAttribute(item.Attribute)
			local yen = player:GetAttribute("Yen")
			if type(owned) ~= "number" or type(yen) ~= "number" then
				label.Text = item.Name
				buy.Text = "Loading..."
				buy.BackgroundColor3 = Colors.Grey
				return
			end
			local nextLevel = item.Levels[owned + 1]
			if nextLevel then
				label.Text = `{item.Name}\n{item.Describe(nextLevel, owned + 1)}`
				buy.Text = `¥{Widgets.shortNumber(nextLevel.Price)}`
				buy.BackgroundColor3 = if yen >= nextLevel.Price then Colors.Green else Colors.Grey
			else
				label.Text = item.Name
				buy.Text = "MAX"
				buy.BackgroundColor3 = Colors.Grey
			end
		end
		player:GetAttributeChangedSignal(item.Attribute):Connect(update)
		player:GetAttributeChangedSignal("Yen"):Connect(update)
		update()
	end

	local function updateIncome()
		local income = player:GetAttribute("Income")
		open.Text = `House\n+¥{Widgets.shortNumber(if type(income) == "number" then income else 0)}/s`
	end

	local function updateCanPlace()
		open.BackgroundColor3 = if player:GetAttribute("CanPlace") then Colors.Green else Colors.Blue
	end

	-- Selling can't be undone, so the first tap only asks. After that, each tap sells one
	-- more of the same fighter until the player stops for a few seconds.
	local sellKind, sellUntil = "", 0

	local latest: { OwnedFighter } = {}
	local showInventory: () -> ()
	function showInventory()
		local houseSize = player:GetAttribute("HouseSize")
		local spotCount = Economy.getHouseSpots(if type(houseSize) == "number" then houseSize else 1)

		table.clear(shownInSpot)
		-- Matching fighters share one row, so a big inventory stays short.
		local groups: { [string]: { First: OwnedFighter, Count: number } } = {}
		local placedCount, waitingCount, income = 0, 0, 0
		for _, fighter in latest do
			if fighter.Spot then
				shownInSpot[fighter.Spot] = fighter
				placedCount += 1
				income += Economy.getIncome(fighter)
			else
				waitingCount += 1
				local kind = Widgets.getKind(fighter)
				local group = groups[kind]
				if group then
					group.Count += 1
				else
					groups[kind] = { First = fighter, Count = 1 }
				end
			end
		end

		title.Text = `{placedCount}/{spotCount}  +¥{Widgets.shortNumber(income)}/s\nInventory {waitingCount}/{Config.InventoryLimit}`
		for spot = 1, spotCount do
			local button = getSpotButton(spot)
			local fighter = shownInSpot[spot]
			button.Text = if fighter then `{Widgets.describe(fighter)}\nTake out` else "Empty"
			button.BackgroundColor3 = if fighter then Widgets.getColor(fighter) else Colors.Dark
		end

		for _, child in list:GetChildren() do
			if child:IsA("Frame") then
				child:Destroy()
			end
		end
		local full = placedCount >= spotCount
		for kind, group in groups do
			local earns = Economy.getIncome(group.First)
			local rarity = Economy.getRarity(group.First.Id)
			local row = Widgets.createRow(list, "Row", -math.round(earns * 100)) -- best earners first

			local label = Widgets.createLabel(row, "Fighter", UDim2.new(1, -206, 1, 0), UDim2.fromOffset(4, 0))
			label.TextXAlignment = Enum.TextXAlignment.Left
			label.Text = `{Widgets.describe(group.First)} x{group.Count}\n{if rarity then rarity.Name else ""}  +¥{Widgets.shortNumber(earns)}/s`
			label.TextColor3 = Widgets.getColor(group.First)

			local color = if full then Colors.Grey else Colors.Green
			local place = Widgets.createButton(row, "Place", UDim2.fromOffset(92, 40), UDim2.new(1, -200, 0, 5), color)
			place.Text = if full then "House full" else "Place"
			place.Activated:Connect(function()
				if not full then
					request:FireServer("Place", group.First.Key)
				end
			end)

			local sell = Widgets.createButton(row, "Sell", UDim2.fromOffset(92, 40), UDim2.new(1, -98, 0, 5), Colors.Orange)
			local function showSell()
				local sure = sellKind == kind and os.clock() < sellUntil
				sell.Text = if sure then "Sell? Tap!" else `Sell ¥{Widgets.shortNumber(Economy.getSellPrice(group.First))}`
				sell.BackgroundColor3 = if sure then Colors.Red else Colors.Orange
			end
			showSell()
			sell.Activated:Connect(function()
				if sellKind == kind and os.clock() < sellUntil then
					request:FireServer("Sell", group.First.Key)
				end
				sellKind = kind
				sellUntil = os.clock() + SELL_CONFIRM_TIME
				showSell()
				task.delay(SELL_CONFIRM_TIME + 0.1, function()
					if os.clock() >= sellUntil then
						showInventory()
					end
				end)
			end)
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
	houseTab.Activated:Connect(function()
		showPage(housePage)
	end)
	shopTab.Activated:Connect(function()
		showPage(shopPage)
	end)
	relicTab.Activated:Connect(function()
		showPage(relicPage)
	end)
	indexTab.Activated:Connect(function()
		showPage(indexPage)
	end)

	player:GetAttributeChangedSignal("Income"):Connect(updateIncome)
	player:GetAttributeChangedSignal("CanPlace"):Connect(updateCanPlace)
	player:GetAttributeChangedSignal("HouseSize"):Connect(showInventory)
	updateIncome()
	updateCanPlace()
	showInventory()
	inventoryEvent.OnClientEvent:Connect(function(owned: { OwnedFighter }, relics: { [string]: number }, index: { [string]: boolean })
		latest = owned
		showInventory()
		updateRelics(owned, relics)
		updateIndex(index)
	end)
end

return HousePanel
