--!strict
-- The Heroes, Items and Index buttons and their menus, and everything that shows the player's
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

local player = Players.LocalPlayer
local Themes = UiStyle.Themes

local HousePanel = {}

function HousePanel.start(request: RemoteEvent, inventoryEvent: RemoteEvent)
	-- The Heroes menu is still called House inside the game, because other scripts use that name.
	local open = Dock.addMain("Heroes", "ninja", "忍", Themes.Sakura)
	local heroes = HeroesPage.create(Menus.create("House", "Heroes", Menus.Wide, "Wide"), request)
	open.Activated:Connect(function()
		Menus.toggle("House")
	end)

	local openItems = Dock.addTile("Items", 1, "backpack", "袋", Themes.Green)
	local updateItems = ItemsPage.create(Menus.create("Items", "Items", Menus.Wide, "Wide"))
	openItems.Activated:Connect(function()
		Menus.toggle("Items")
	end)

	local openIndex = Dock.addTile("Index", 2, "book-open", "図", Themes.Yellow)
	local updateIndex = IndexPage.create(Menus.create("Index", "Anime Index", Menus.Wide, "Wide"))
	openIndex.Activated:Connect(function()
		Menus.toggle("Index")
	end)

	local updateHotbar = Hotbar.create(function()
		Menus.open("House")
	end)

	local function updateAlert()
		Dock.setAlert(open, player:GetAttribute("CanPlace") == true or player:GetAttribute("CanEquip") == true)
	end
	player:GetAttributeChangedSignal("CanPlace"):Connect(updateAlert)
	player:GetAttributeChangedSignal("CanEquip"):Connect(updateAlert)
	updateAlert()

	inventoryEvent.OnClientEvent:Connect(function(owned: { HeroesPage.OwnedFighter }, relics: { [string]: number }, index: { [string]: boolean })
		heroes.update(owned, relics)
		updateItems(owned, relics)
		updateIndex(index)
		updateHotbar(owned)
	end)
end

return HousePanel
