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
local Widgets = require(script.Parent:WaitForChild("Widgets"))

local player = Players.LocalPlayer
local Colors = UiStyle.Colors

local WALK_AWAY = 24 -- studs from the counter before the shop closes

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

local function createUpgrades(request: RemoteEvent)
	local content = Menus.create("Upgrades", "Upgrades", Vector2.new(460, 360))
	local list = Widgets.createList(content, "Items", UDim2.fromScale(1, 1), UDim2.new(), false)

	-- One row for each thing in the shop. Green when it can be bought, grey when it can't.
	for order, item in Economy.Shop do
		local row = Widgets.createRow(list, item.Id, order)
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
end

local function createCrates(request: RemoteEvent)
	local content = Menus.create("Crates", "Relic chests", Vector2.new(500, 360))
	local list = Widgets.createList(content, "Items", UDim2.fromScale(1, 1), UDim2.new(), false)

	for order, crate in Config.Crates do
		local row = Widgets.createRow(list, crate.Name, order)
		row.Size = UDim2.new(1, -8, 0, 96)
		Widgets.createIcon(row, crate.Name, UDim2.fromOffset(70, 70), UDim2.fromOffset(2, 12))
		local name = Widgets.createLabel(row, "Info", UDim2.new(1, -174, 0, 26), UDim2.fromOffset(74, 2))
		name.TextXAlignment = Enum.TextXAlignment.Left
		name.Text = crate.Name
		local odds = Widgets.createText(row, "Odds", UDim2.new(1, -174, 0, 62), UDim2.fromOffset(74, 28), 16)
		odds.TextXAlignment = Enum.TextXAlignment.Left
		odds.TextWrapped = true
		odds.RichText = true
		odds.Text = describeOdds((Config.ChestKinds :: any)[crate.Kind])
		local buy = Widgets.createButton(row, "Buy", UDim2.fromOffset(92, 44), UDim2.new(1, -98, 0, 26), Colors.Grey)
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
