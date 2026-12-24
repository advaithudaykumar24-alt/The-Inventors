--!strict
-- The two shops in Town: upgrades, and relic chests with their exact chances. The server's
-- Town script marks each shop's prompt with the menu it opens. It only sends requests.

local Players = game:GetService("Players")
local ProximityPromptService = game:GetService("ProximityPromptService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Economy = require(Shared:WaitForChild("Economy"))
local UiStyle = require(Shared:WaitForChild("UiStyle"))
local Menus = require(script.Parent:WaitForChild("Menus"))
local NeonBox = require(script.Parent:WaitForChild("NeonBox"))
local Widgets = require(script.Parent:WaitForChild("Widgets"))

local player = Players.LocalPlayer
local Colors = UiStyle.Colors

local WALK_AWAY = 24 -- studs from the counter before the shop closes
-- The rarity whose neon colours are behind each kind of chest.
local LIGHTS = { Wooden = "Common", Silver = "Rare", Golden = "Divine" } :: { [string]: string }

local SPACE = utf8.char(160) -- keeps a rarity and its chance on the same line

local ShopMenus = {}

-- Each rarity's chance in its own colour, then the chances of the stars. The text is RichText.
local function describeOdds(kind: { Odds: { number }, Stars: { number } }): string
	local rarities, stars = {}, {}
	for index, chance in kind.Odds do
		if chance > 0 then
			local rarity = Config.RelicRarities[index]
			table.insert(rarities, `<font color="#{rarity.Color:ToHex()}">{rarity.Name}{SPACE}{chance}%</font>`)
		end
	end
	for count, chance in kind.Stars do
		table.insert(stars, `{string.rep("★", count)} {chance}%`)
	end
	return `{table.concat(rarities, "  ")}\n{table.concat(stars, "   ")}`
end

-- A row with a picture in a square on the left, and a button with a price on the right.
local function addItem(list: ScrollingFrame, name: string, order: number, height: number, theme: UiStyle.Theme): (Frame, Frame, TextButton)
	local row = Widgets.createRow(list, name, order, theme)
	row.Size = UDim2.new(1, -8, 0, height)
	local square = Widgets.createSquare(row, height - 14, UDim2.fromOffset(7, 7))
	local title = Widgets.createText(row, "Title", UDim2.new(1, -height - 116, 0, 17), UDim2.fromOffset(height + 4, 9), 15)
	title.TextXAlignment = Enum.TextXAlignment.Left
	title.Text = name
	local buy = Widgets.createButton(row, "Buy", UDim2.fromOffset(94, 32), UDim2.new(1, -103, 0.5, -16), Colors.Grey, 15)
	return row, square, buy
end

local function createUpgrades(request: RemoteEvent)
	local content = Menus.create("Upgrades", "Upgrades", Vector2.new(470, 408))
	local list = Widgets.createList(content, "Items", UDim2.fromScale(1, 1), UDim2.new(), false)

	-- One row for each thing in the shop. Green when it can be bought, grey when it can't.
	for order, item in Economy.Shop do
		local row, square, buy = addItem(list, item.Name, order, 54, UiStyle.Themes.Blue)
		NeonBox.hero(square, "Rare")
		local icon = UiStyle.icon(square, Widgets.ShopIcons[item.Id] or "star", "強", 26)
		icon.AnchorPoint = Vector2.new(0.5, 0.5)
		icon.Position = UDim2.fromScale(0.5, 0.5)
		local about = Widgets.createText(row, "About", UDim2.new(1, -170, 0, 15), UDim2.fromOffset(58, 28), 12.5)
		about.TextXAlignment = Enum.TextXAlignment.Left
		about.TextColor3 = Colors.Soft
		buy.Activated:Connect(function()
			request:FireServer("Buy", item.Id)
		end)

		local function update()
			local owned = player:GetAttribute(item.Attribute)
			local yen = player:GetAttribute("Yen")
			if type(owned) ~= "number" or type(yen) ~= "number" then
				about.Text = ""
				buy.Text = "Loading..."
				buy.BackgroundColor3 = Colors.Grey
				return
			end
			local nextLevel = item.Levels[owned + 1]
			if nextLevel then
				about.Text = item.Describe(nextLevel, owned + 1)
				buy.Text = `¥{Widgets.shortNumber(nextLevel.Price)}`
				buy.BackgroundColor3 = if yen >= nextLevel.Price then Colors.Green else Colors.Grey
			else
				about.Text = "You have the best one!"
				buy.Text = "MAX"
				buy.BackgroundColor3 = Colors.Grey
			end
		end
		player:GetAttributeChangedSignal(item.Attribute):Connect(update)
		player:GetAttributeChangedSignal("Yen"):Connect(update)
		update()
	end
end

local function createCrates(request: RemoteEvent)
	local content = Menus.create("Crates", "Relic chests", Vector2.new(500, 396))
	local list = Widgets.createList(content, "Items", UDim2.fromScale(1, 1), UDim2.new(), false)

	for order, crate in Config.Crates do
		local row, square, buy = addItem(list, crate.Name, order, 88, UiStyle.Themes.Sunset)
		NeonBox.relic(square, LIGHTS[crate.Kind] or "Common")
		Widgets.createIcon(square, crate.Name, UDim2.new(1, 4, 1, 4), UDim2.fromOffset(-2, -2))
		local odds = Widgets.createText(row, "Odds", UDim2.new(1, -204, 0, 50), UDim2.fromOffset(92, 29), 12.5)
		odds.TextXAlignment = Enum.TextXAlignment.Left
		odds.TextYAlignment = Enum.TextYAlignment.Top
		odds.TextWrapped = true
		odds.RichText = true
		odds.Text = describeOdds((Config.ChestKinds :: any)[crate.Kind])
		buy.Text = `¥{Widgets.shortNumber(crate.Price)}`
		buy.Activated:Connect(function()
			request:FireServer("OpenCrate", crate.Name)
		end)
		local function update()
			local yen = player:GetAttribute("Yen")
			buy.BackgroundColor3 = if type(yen) == "number" and yen >= crate.Price then Colors.Green else Colors.Grey
		end
		player:GetAttributeChangedSignal("Yen"):Connect(update)
		update()
	end
end

local function closeWhenFar(menu: string, point: Attachment)
	while Menus.getOpen() == menu do
		local character = player.Character
		local root = character and character:FindFirstChild("HumanoidRootPart")
		if not root or not root:IsA("BasePart") or (root.Position - point.WorldPosition).Magnitude > WALK_AWAY then
			Menus.open(nil)
			return
		end
		task.wait(0.3)
	end
end

function ShopMenus.start(request: RemoteEvent)
	createUpgrades(request)
	createCrates(request)

	ProximityPromptService.PromptTriggered:Connect(function(prompt: ProximityPrompt)
		local menu = prompt:GetAttribute("Menu")
		local point = prompt.Parent
		if type(menu) == "string" and point and point:IsA("Attachment") and Menus.getOpen() ~= menu then
			Menus.open(menu)
			closeWhenFar(menu, point)
		end
	end)
end

return ShopMenus
