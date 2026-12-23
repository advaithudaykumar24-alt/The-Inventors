--!strict
-- The Heroes and Index buttons and their menus, and everything that shows the player's
-- fighters. The server decides, then sends back the new inventory.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Economy = require(Shared:WaitForChild("Economy"))
local UiStyle = require(Shared:WaitForChild("UiStyle"))
local Dock = require(script.Parent:WaitForChild("Dock"))
local HeroCards = require(script.Parent:WaitForChild("HeroCards"))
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
	-- The best earner's picture, with the name and the income beside it.
	local open = Dock.addMain("Heroes", Colors.Purple)
	local caption = Widgets.createText(open, "Caption", UDim2.new(1, -52, 0, 24), UDim2.fromOffset(48, 5), 23)
	caption.Text = "Heroes"
	local earning = Widgets.createText(open, "Income", UDim2.new(1, -52, 0, 17), UDim2.fromOffset(48, 30), 16)
	earning.TextColor3 = Colors.Yellow
	local sign = Widgets.createText(open, "Sign", UDim2.fromOffset(44, 34), UDim2.fromOffset(4, 9), 32)
	sign.Text = "忍"
	local openIndex = Dock.addTile("Index", 1, "図", Colors.Yellow)

	-- Still called House inside the game, because other scripts use that name.
	local content, title = Menus.create("House", "", Vector2.new(690, 420))
	title.Visible = false -- the tabs go here instead
	local panel = content.Parent :: Frame
	local pages: { [string]: { Page: Frame, Tab: TextButton } } = {}
	local function showPage(name: string)
		for pageName, entry in pages do
			entry.Page.Visible = pageName == name
			entry.Tab.BackgroundColor3 = if pageName == name then Colors.Accent else Colors.Dark
		end
	end
	local function addPage(name: string, text: string, x: number): Frame
		local tab = Widgets.createButton(panel, `{name}Tab`, UDim2.fromOffset(120, 38), UDim2.fromOffset(x, 8), Colors.Dark)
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

	local shown = ""
	local picture: ViewportFrame? = nil
	local function updatePicture(owned: { HeroesPage.OwnedFighter })
		local best: HeroesPage.OwnedFighter? = nil
		for _, fighter in owned do
			if not best or Economy.getIncome(fighter) > Economy.getIncome(best) then
				best = fighter
			end
		end
		local wanted = if best then `{best.Id}/{best.Modifier or ""}` else ""
		if wanted == shown then
			return
		end
		shown = wanted
		if picture then
			picture:Destroy()
		end
		sign.Visible = best == nil
		picture = if best then HeroCards.createPicture(open, best.Id, best.Modifier, UDim2.fromOffset(72, 72), UDim2.new(0, -14, 1, -73)) else nil
	end

	inventoryEvent.OnClientEvent:Connect(function(owned: { HeroesPage.OwnedFighter }, relics: { [string]: number }, index: { [string]: boolean })
		heroes.update(owned, relics)
		updateItems(owned, relics)
		updateIndex(index)
		updateHotbar(owned)
		updatePicture(owned)
	end)
end

return HousePanel
