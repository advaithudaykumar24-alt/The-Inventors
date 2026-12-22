--!strict
-- The Relics tab: crates with their exact chances, spare relics, and who is wearing what.
-- It only sends requests. The server takes the Yen and rolls the relic.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Economy = require(Shared:WaitForChild("Economy"))
local UiStyle = require(Shared:WaitForChild("UiStyle"))
local Widgets = require(script.Parent:WaitForChild("Widgets"))

type OwnedFighter = { Key: string, Id: string, Modifier: string?, Spot: number?, Relics: { string }? }

local player = Players.LocalPlayer
local Colors = UiStyle.Colors

local RelicPage = {}

local function describeOdds(odds: { number }): string
	local parts = {}
	for index, chance in odds do
		if chance > 0 then
			table.insert(parts, `{Config.Relics[index].Name} {chance}%`)
		end
	end
	return table.concat(parts, ", ")
end

local function clearRows(list: Instance)
	for _, child in list:GetChildren() do
		if child:IsA("Frame") and child:GetAttribute("Temporary") then
			child:Destroy()
		end
	end
end

local function createTextRow(list: Instance, name: string, order: number, text: string, button: string, color: Color3, icon: string?): TextButton
	local row = Widgets.createRow(list, name, order)
	row:SetAttribute("Temporary", true)
	local left = if icon then 48 else 4
	if icon then
		Widgets.createIcon(row, icon, UDim2.fromOffset(42, 42), UDim2.fromOffset(4, 4))
	end
	local label = Widgets.createLabel(row, "Info", UDim2.new(1, -left - 104, 1, 0), UDim2.fromOffset(left, 0))
	label.TextXAlignment = Enum.TextXAlignment.Left
	label.Text = text
	local action = Widgets.createButton(row, "Action", UDim2.fromOffset(92, 40), UDim2.new(1, -98, 0, 5), color)
	action.Text = button
	return action
end

-- Returns a function that shows the player's latest fighters and spare relics.
function RelicPage.create(page: Frame, request: RemoteEvent): ({ OwnedFighter }, { [string]: number }) -> ()
	local main = Widgets.createList(page, "Main", UDim2.fromScale(1, 1), UDim2.new(), false)
	local chooser = Widgets.createList(page, "Chooser", UDim2.fromScale(1, 1), UDim2.new(), false)
	chooser.Visible = false

	for order, crate in Config.Crates do
		local row = Widgets.createRow(main, crate.Name, order)
		row.Size = UDim2.new(1, -8, 0, 74)
		Widgets.createIcon(row, crate.Name, UDim2.fromOffset(60, 60), UDim2.fromOffset(4, 7))
		local name = Widgets.createLabel(row, "Info", UDim2.new(1, -168, 0, 28), UDim2.fromOffset(66, 2))
		name.TextXAlignment = Enum.TextXAlignment.Left
		name.Text = crate.Name
		local odds = Widgets.createLabel(row, "Odds", UDim2.new(1, -168, 0, 44), UDim2.fromOffset(66, 28))
		odds.TextXAlignment = Enum.TextXAlignment.Left
		odds.Text = describeOdds(crate.Odds)
		local buy = Widgets.createButton(row, "Buy", UDim2.fromOffset(92, 44), UDim2.new(1, -98, 0, 15), Colors.Grey)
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

	local fighters: { OwnedFighter } = {}
	local spare: { [string]: number } = {}
	local choosing: string? = nil -- the relic being given to a fighter

	local show: () -> ()

	local function showChooser(relicName: string)
		clearRows(chooser)
		local back = createTextRow(chooser, "Back", -2000000000, `Give the {relicName} to...`, "Back", Colors.Blue, relicName)
		back.Activated:Connect(function()
			choosing = nil
			show()
		end)

		-- One row for matching fighters. Placed ones are kept apart, because only they earn.
		local seen: { [string]: boolean } = {}
		for _, fighter in fighters do
			local worn = if fighter.Relics then #fighter.Relics else 0
			local kind = `{Widgets.getKind(fighter)}/{fighter.Spot ~= nil}`
			if worn < Config.RelicsPerFighter and not seen[kind] then
				seen[kind] = true
				local earns = Economy.getIncome(fighter)
				local where = if fighter.Spot then "In house" else "Inventory"
				local text = `{Widgets.describe(fighter)}\n{where}  +¥{Widgets.shortNumber(earns)}/s  {worn}/{Config.RelicsPerFighter} relics`
				-- Placed fighters first, then the best earners.
				local order = -math.min(math.round(earns * 100), 1e8) - (if fighter.Spot then 1e9 else 0)
				local give = createTextRow(chooser, "Fighter", order, text, "Give", Colors.Green)
				give.Activated:Connect(function()
					request:FireServer("EquipRelic", fighter.Key, relicName)
					choosing = nil
					show()
				end)
			end
		end
	end

	function show()
		if choosing and not spare[choosing] then
			choosing = nil
		end
		main.Visible = choosing == nil
		chooser.Visible = choosing ~= nil
		if choosing then
			showChooser(choosing)
			return
		end

		clearRows(main)
		for index, relic in Config.Relics do
			local count = spare[relic.Name]
			if count then
				local text = `{relic.Name} x{count}\n+{math.round(relic.Bonus * 100)}% income`
				-- Best first, under the crates.
				local equip = createTextRow(main, "Relic", 100 - index, text, "Equip", Colors.Green, relic.Name)
				equip.Activated:Connect(function()
					choosing = relic.Name
					show()
				end)
			end
		end
		for index, fighter in fighters do
			if fighter.Relics and #fighter.Relics > 0 then
				local text = `{Widgets.describe(fighter)}\n{table.concat(fighter.Relics, ", ")}`
				local remove = createTextRow(main, "Wearing", 200 + index, text, "Take off", Colors.Orange)
				remove.Activated:Connect(function()
					request:FireServer("RemoveRelics", fighter.Key)
				end)
			end
		end
	end

	return function(owned: { OwnedFighter }, relics: { [string]: number })
		fighters = owned
		spare = relics
		show()
	end
end

return RelicPage
