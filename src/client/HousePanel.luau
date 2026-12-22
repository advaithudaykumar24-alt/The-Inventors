--!strict
-- The House and Index buttons and their menus, and everything that shows the player's
-- fighters. The server decides, then sends back the new inventory.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local UiStyle = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("UiStyle"))
local HeroesPage = require(script.Parent:WaitForChild("HeroesPage"))
local IndexPage = require(script.Parent:WaitForChild("IndexPage"))
local ItemsPage = require(script.Parent:WaitForChild("ItemsPage"))
local Menus = require(script.Parent:WaitForChild("Menus"))
local QuickBar = require(script.Parent:WaitForChild("QuickBar"))
local Widgets = require(script.Parent:WaitForChild("Widgets"))

local player = Players.LocalPlayer
local Colors = UiStyle.Colors

local HousePanel = {}

function HousePanel.start(request: RemoteEvent, inventoryEvent: RemoteEvent)
	local gui = Instance.new("ScreenGui")
	gui.Name = "HouseButtons"
	gui.ResetOnSpawn = false
	-- Under the Yen counter, clear of the chat, thumbstick and jump button.
	local open = Widgets.createButton(gui, "House", UDim2.fromOffset(110, 44), UDim2.new(1, -122, 0.45, -10), Colors.Blue)
	local openIndex = Widgets.createButton(gui, "Index", UDim2.fromOffset(110, 36), UDim2.new(1, -122, 0.45, 41), Colors.Purple)
	openIndex.Text = "Index"
	gui.Parent = player:WaitForChild("PlayerGui")

	local content, title = Menus.create("House", "", Vector2.new(570, 370))
	title.Visible = false -- the tabs go here instead
	local panel = content.Parent :: Frame
	local pages: { [string]: { Page: Frame, Tab: TextButton } } = {}
	local function showPage(name: string)
		for pageName, entry in pages do
			entry.Page.Visible = pageName == name
			entry.Tab.BackgroundColor3 = if pageName == name then Colors.Blue else Colors.Dark
		end
	end
	local function addPage(name: string, text: string, x: number): Frame
		local tab = Widgets.createButton(panel, `{name}Tab`, UDim2.fromOffset(120, 40), UDim2.fromOffset(x, 7), Colors.Dark)
		tab.Text = text
		tab.Activated:Connect(function()
			showPage(name)
		end)
		local page = Instance.new("Frame")
		page.Name = name
		page.Size = UDim2.fromScale(1, 1)
		page.BackgroundTransparency = 1
		page.Parent = content
		pages[name] = { Page = page, Tab = tab }
		return page
	end
	local heroes = HeroesPage.create(addPage("Heroes", "Heroes", 10), request)
	local updateItems = ItemsPage.create(addPage("Items", "My Items", 138))
	showPage("Heroes")

	local updateIndex = IndexPage.create((Menus.create("Index", "Anime Index", Vector2.new(460, 370))))
	local updateQuickBar = QuickBar.create(function(key: string)
		heroes.select(key)
		showPage("Heroes")
		Menus.open("House")
	end)

	open.Activated:Connect(function()
		Menus.toggle("House")
	end)
	openIndex.Activated:Connect(function()
		Menus.toggle("Index")
	end)

	local function updateIncome()
		local income = player:GetAttribute("Income")
		open.Text = `House\n+¥{Widgets.shortNumber(if type(income) == "number" then income else 0)}/s`
	end
	local function updateCanPlace()
		open.BackgroundColor3 = if player:GetAttribute("CanPlace") then Colors.Green else Colors.Blue
	end
	player:GetAttributeChangedSignal("Income"):Connect(updateIncome)
	player:GetAttributeChangedSignal("CanPlace"):Connect(updateCanPlace)
	updateIncome()
	updateCanPlace()

	inventoryEvent.OnClientEvent:Connect(function(owned: { HeroesPage.OwnedFighter }, relics: { [string]: number }, index: { [string]: boolean })
		heroes.update(owned, relics)
		updateItems(owned, relics)
		updateIndex(index)
		updateQuickBar(owned)
	end)
end

return HousePanel
