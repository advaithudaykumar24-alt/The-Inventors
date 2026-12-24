--!strict
-- The Shop button, under Music, and its menu with the gamepasses in Shared/Passes. Roblox shows the
-- purchase window and takes the Robux. PassService on the server checks who has what.

local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Passes = require(Shared:WaitForChild("Passes"))
local UiStyle = require(Shared:WaitForChild("UiStyle"))
local Dock = require(script.Parent:WaitForChild("Dock"))
local Menus = require(script.Parent:WaitForChild("Menus"))
local Widgets = require(script.Parent:WaitForChild("Widgets"))

local player = Players.LocalPlayer
local Colors = UiStyle.Colors

local ROBUX = utf8.char(0xE002) -- Roblox's own sign for it
local TRIES, TRY_AGAIN = 5, 4 -- how often to ask for a price, and the seconds between

local open = Dock.addBottom("Shop", Colors.Orange)
local sign = Widgets.createText(open, "Sign", UDim2.fromOffset(44, 34), UDim2.fromOffset(4, 9), 32)
sign.Text = "店"
Widgets.createText(open, "Caption", UDim2.new(1, -52, 0, 30), UDim2.fromOffset(46, 11), 28).Text = "Shop"

local content = Menus.create("PassShop", "Shop", Vector2.new(490, 330))
local list = Widgets.createList(content, "Passes", UDim2.fromScale(1, 1), UDim2.new(), false)

local function addPass(order: number, pass: Passes.Pass)
	local row = Widgets.createRow(list, pass.Key, order)
	row.Size = UDim2.new(1, -8, 0, 76)

	local badge = Instance.new("Frame")
	badge.Name = "Badge"
	badge.Size = UDim2.fromOffset(58, 58)
	badge.Position = UDim2.fromOffset(9, 9)
	UiStyle.box(badge, Colors.Panel, 14, 3)
	badge.Parent = row
	local symbol = Widgets.createText(badge, "Sign", UDim2.new(1, 0, 1, -8), UDim2.fromOffset(0, 4), 44)
	symbol.Text = pass.Sign
	symbol.TextColor3 = pass.Color

	local name = Widgets.createText(row, "Title", UDim2.new(1, -200, 0, 28), UDim2.fromOffset(78, 10), 25)
	name.TextXAlignment = Enum.TextXAlignment.Left
	name.Text = pass.Name
	local about = Widgets.createText(row, "About", UDim2.new(1, -200, 0, 20), UDim2.fromOffset(78, 42), 17)
	about.TextXAlignment = Enum.TextXAlignment.Left
	about.TextColor3 = Colors.Soft
	about.Text = pass.About

	local buy = Widgets.createButton(row, "Buy", UDim2.fromOffset(104, 46), UDim2.new(1, -112, 0, 15), Colors.Grey)
	local price: number? = nil
	local isForSale = pass.Ready
	local attribute = Passes.getAttribute(pass)

	local function update()
		if player:GetAttribute(attribute) == true and pass.Ready then
			buy.Text = "Owned"
			buy.BackgroundColor3 = Colors.Blue
		elseif not isForSale then
			buy.Text = "Soon"
			buy.BackgroundColor3 = Colors.Grey
		elseif price then
			buy.Text = `{ROBUX} {price}`
			buy.BackgroundColor3 = Colors.Green
		else
			buy.Text = "Loading..."
			buy.BackgroundColor3 = Colors.Grey
		end
	end
	buy.Activated:Connect(function()
		if isForSale and price and player:GetAttribute(attribute) ~= true then
			MarketplaceService:PromptGamePassPurchase(player, pass.Id)
		end
	end)
	player:GetAttributeChangedSignal(attribute):Connect(update)
	update()

	-- Asked here and not on the server, because Roblox can give players their own prices.
	if pass.Ready then
		task.spawn(function()
			for try = 1, TRIES do
				local ok, info = pcall(function()
					return MarketplaceService:GetProductInfoAsync(pass.Id, Enum.InfoType.GamePass)
				end)
				if ok then
					price = info.PriceInRobux
					isForSale = info.IsForSale and price ~= nil
					update()
					return
				end
				if try == TRIES then
					warn(`Could not get the price of {pass.Name}: {info}`)
				end
				task.wait(TRY_AGAIN)
			end
		end)
	end
end

for order, pass in Passes.List do
	addPass(order, pass)
end

open.Activated:Connect(function()
	Menus.toggle("PassShop")
end)
