--!strict
-- The Heroes and Index buttons and their menus, and everything that shows the player's
-- fighters. The server decides, then sends back the new inventory.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local UiStyle = require(Shared:WaitForChild("UiStyle"))
local Dock = require(script.Parent:WaitForChild("Dock"))
local HeroesPage = require(script.Parent:WaitForChild("HeroesPage"))
local Hotbar = require(script.Parent:WaitForChild("Hotbar"))
local IndexPage = require(script.Parent:WaitForChild("IndexPage"))
local ItemsPage = require(script.Parent:WaitForChild("ItemsPage"))
local Menus = require(script.Parent:WaitForChild("Menus"))
local Widgets = require(script.Parent:WaitForChild("Widgets"))

local player = Players.LocalPlayer
local Colors = UiStyle.Colors

local HousePanel = {}

function HousePanel.start(request: RemoteEvent, inventoryEvent: RemoteEvent)
	local open, earning = Dock.addMain("Heroes", "star", "忍", UiStyle.Themes.Sunset)
	earning.Name = "Income"
	earning.TextColor3 = Colors.White
	local openIndex = Dock.addTile("Index", 1, "book-open", "図", UiStyle.Themes.Yellow)

	-- Still called House inside the game, because other scripts use that name.
	local content = Menus.create("House", "Heroes", Vector2.new(690, 420))
	local panel = content.Parent :: Frame
	local pages: { [string]: { Page: Frame, Tab: TextButton } } = {}
	local themes = { Heroes = UiStyle.Themes.Gold, Items = UiStyle.Themes.Green }
	local function showPage(name: string)
		Menus.setLook("House", if name == "Items" then "Items" else "Heroes", themes[name])
		for pageName, entry in pages do
			entry.Page.Visible = pageName == name
			entry.Tab.BackgroundColor3 = if pageName ~= name then Colors.Grey elseif name == "Items" then Colors.Green else Colors.Accent
		end
	end
	local function addPage(name: string, text: string, x: number): Frame
		local tab = Widgets.createButton(panel, `{name}Tab`, UDim2.fromOffset(98, 36), UDim2.fromOffset(x, 9), Colors.Dark)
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
	local heroes = HeroesPage.create(addPage("Heroes", "Heroes", 148), request)
	local updateItems = ItemsPage.create(addPage("Items", "My Items", 252))
	showPage("Heroes")

	local updateIndex = IndexPage.create((Menus.create("Index", "Anime Index", Vector2.new(520, 420))))
	local updateHotbar = Hotbar.create(function()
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
		earning.Text = `+¥{Widgets.shortNumber(if type(income) == "number" then income else 0)}/s`
	end
	local function updateAlert()
		Dock.setAlert(open, player:GetAttribute("CanPlace") == true or player:GetAttribute("CanEquip") == true)
	end
	player:GetAttributeChangedSignal("Income"):Connect(updateIncome)
	player:GetAttributeChangedSignal("CanPlace"):Connect(updateAlert)
	player:GetAttributeChangedSignal("CanEquip"):Connect(updateAlert)
	updateIncome()
	updateAlert()

	inventoryEvent.OnClientEvent:Connect(function(owned: { HeroesPage.OwnedFighter }, relics: { [string]: number }, index: { [string]: boolean })
		heroes.update(owned, relics)
		updateItems(owned, relics)
		updateIndex(index)
		updateHotbar(owned)
	end)
end

return HousePanel
