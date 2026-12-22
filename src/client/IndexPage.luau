--!strict
-- The Index tab: every fighter by level. Ones the player hasn't found are dark shapes, and
-- the rarest stay a complete secret. Display only.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Fighters = require(Shared:WaitForChild("Fighters"))
local UiStyle = require(Shared:WaitForChild("UiStyle"))
local Widgets = require(script.Parent:WaitForChild("Widgets"))

local Colors = UiStyle.Colors
local SECRET = Config.Rarities[#Config.Rarities].Name
local UNKNOWN = Color3.fromRGB(45, 32, 85) -- card behind a dark shape
local TAP_HINT = "Tap a hero to learn more!"

local IndexPage = {}

-- Returns a function that shows which fighters the player has found.
function IndexPage.create(page: Frame): ({ [string]: boolean }) -> ()
	local found: { [string]: boolean } = {}
	local updates: { () -> () } = {}

	local info = Widgets.createLabel(page, "Info", UDim2.new(1, -8, 0, 44), UDim2.fromOffset(4, 0))
	local list = Widgets.createList(page, "Levels", UDim2.new(1, 0, 1, -46), UDim2.fromOffset(0, 46), false)

	local function addCard(row: Frame, column: number, rarity: { Name: string, Color: Color3 }, fighter: Fighters.Fighter)
		local card = Widgets.createButton(row, fighter.Id, UDim2.new(0.2, -6, 0, 84), UDim2.new((column - 1) * 0.2, 3, 0, 28), UNKNOWN)
		card.Text = ""
		local name = Widgets.createLabel(card, "FighterName", UDim2.new(1, 8, 0, 32), UDim2.new(0, -4, 1, -30))
		name.ZIndex = 2
		local picture: ViewportFrame? = nil

		local function update()
			local isFound = found[fighter.Id] == true
			local isSecret = rarity.Name == SECRET and not isFound
			card.BackgroundColor3 = if isFound then rarity.Color else UNKNOWN
			name.Text = if isFound then fighter.Name else "???"
			if picture then
				picture.Visible = not isSecret
				picture.ImageColor3 = if isFound then Colors.White else Color3.new(0, 0, 0)
			end
		end
		table.insert(updates, update)
		update()

		card.Activated:Connect(function()
			if found[fighter.Id] then
				local ability = (Config.Abilities :: any)[fighter.Class]
				info.Text = `{fighter.Name}: {rarity.Name} {fighter.Class}, Level {fighter.Level}\n{ability.Name}. {ability.Hint}`
				info.TextColor3 = rarity.Color
			else
				info.Text = if rarity.Name == SECRET
					then `A secret hero is hiding on Level {fighter.Level}...`
					else `??? {rarity.Name} {fighter.Class}\nDeliver one from Level {fighter.Level} to find it!`
				info.TextColor3 = Colors.White
			end
		end)

		-- The models can arrive after this screen is built.
		task.spawn(function()
			local model = ReplicatedStorage:WaitForChild("FighterPictures"):WaitForChild(fighter.Id)
			picture = Widgets.createPicture(card, model:Clone(), UDim2.new(1, 0, 0, 58), UDim2.new(), 11)
			update()
		end)
	end

	for level = 1, #Config.Levels do
		local row = Instance.new("Frame")
		row.Name = `Level{level}`
		row.LayoutOrder = level
		row.Size = UDim2.new(1, -8, 0, 116)
		row.BackgroundTransparency = 1
		row.Parent = list
		local heading = Widgets.createLabel(row, "Heading", UDim2.new(1, 0, 0, 28), UDim2.new())

		local ids: { string } = {}
		for column, rarity in Config.Rarities do
			for id, fighter in Fighters do
				if fighter.Level == level and fighter.Rarity == rarity.Name then
					table.insert(ids, id)
					addCard(row, column, rarity, fighter)
				end
			end
		end
		table.insert(updates, function()
			local count = 0
			for _, id in ids do
				count += if found[id] then 1 else 0
			end
			heading.Text = `Level {level}   {count}/{#ids}`
			heading.TextColor3 = if count == #ids then Colors.Yellow else Colors.White
		end)
	end

	local lastCount = -1
	return function(index: { [string]: boolean })
		found = index
		for _, update in updates do
			update()
		end

		local count, total = 0, 0
		for id in Fighters do
			total += 1
			count += if found[id] then 1 else 0
		end
		if count ~= lastCount then
			lastCount = count
			info.Text = `{count}/{total} heroes found\n{TAP_HINT}`
			info.TextColor3 = Colors.White
		end
	end
end

return IndexPage
