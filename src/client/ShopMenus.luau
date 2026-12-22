--!strict
-- The two shops in Town: upgrades, and relic crates with their exact chances. The server's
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

local ShopMenus = {}

local function describeOdds(odds: { number }): string
	local parts = {}
	for index, chance in odds do
		if chance > 0 then
			table.insert(parts, `{Config.Relics[index].Name} {chance}%`)
		end
	end
	return table.concat(parts, ", ")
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
	local content = Menus.create("Crates", "Relic crates", Vector2.new(460, 360))
	local list = Widgets.createList(content, "Items", UDim2.fromScale(1, 1), UDim2.new(), false)

	for order, crate in Config.Crates do
		local row = Widgets.createRow(list, crate.Name, order)
		row.Size = UDim2.new(1, -8, 0, 82)
		Widgets.createIcon(row, crate.Name, UDim2.fromOffset(66, 66), UDim2.fromOffset(4, 8))
		local name = Widgets.createLabel(row, "Info", UDim2.new(1, -174, 0, 30), UDim2.fromOffset(72, 2))
		name.TextXAlignment = Enum.TextXAlignment.Left
		name.Text = crate.Name
		local odds = Widgets.createLabel(row, "Odds", UDim2.new(1, -174, 0, 50), UDim2.fromOffset(72, 30))
		odds.TextXAlignment = Enum.TextXAlignment.Left
		odds.Text = describeOdds(crate.Odds)
		local buy = Widgets.createButton(row, "Buy", UDim2.fromOffset(92, 44), UDim2.new(1, -98, 0, 19), Colors.Grey)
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
