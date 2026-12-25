--!strict
-- The Worlds button and its menu: a tab for each world with its ten stages, the hero chances of the
-- stage that is picked, and a button to play or unlock it. It only asks: IslandService and
-- PlayerData on the server check everything.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Economy = require(Shared:WaitForChild("Economy"))
local Luck = require(Shared:WaitForChild("Luck"))
local UiStyle = require(Shared:WaitForChild("UiStyle"))
local Catalog = require(script.Parent:WaitForChild("Catalog"))
local Column = require(script.Parent:WaitForChild("Column"))
local Dock = require(script.Parent:WaitForChild("Dock"))
local Menus = require(script.Parent:WaitForChild("Menus"))
local Widgets = require(script.Parent:WaitForChild("Widgets"))

local chooseEvent = Shared:WaitForChild("ChooseLevel") :: RemoteEvent
local request = Shared:WaitForChild("Request") :: RemoteEvent
local player = Players.LocalPlayer
local Colors = UiStyle.Colors

local ROW, ROW_GAP = 32, 5 -- pixels, of the chances

local open = Dock.addTile("Worlds", 3, "globe-detailed", "界", UiStyle.Themes.Teal)
local catalog = Catalog.create(Menus.create("Levels", "Worlds", Menus.Wide, "Wide"), UiStyle.Themes.Teal, Colors.Blue)
catalog.Search.PlaceholderText = "Search a stage..."

local picked = 1 -- a place in Economy.Stages

local function getNumber(name: string): number
	local value = player:GetAttribute(name)
	return if type(value) == "number" then value else 1
end

local function getPlaying(): number
	return Economy.getProgress(getNumber("PlayLevel"), getNumber("PlayStage"))
end

-- The player's Yen, below the worlds.
local yen, yenText = Widgets.createPlate(catalog.Tabs, "Yen", UDim2.fromOffset(118, 29.5), UDim2.new(0, 13, 1, -39), 15)
yen.BackgroundColor3 = Color3.fromRGB(26, 24, 28)
Menus.showYen(yenText)

-- The chance of each rarity, with the rarest at the bottom.
local chances: { TextLabel } = {}
for index, rarity in Config.Rarities do
	local place = UDim2.fromOffset(Column.Side, 56 + (index - 1) * (ROW + ROW_GAP))
	local box = Column.addBox(catalog.Column.Frame, rarity.Name, UDim2.new(1, -Column.Side * 2, 0, ROW), place, rarity.Color)
	local name = Widgets.createText(box, "Rarity", UDim2.new(0.6, -12, 0, 18), UDim2.fromOffset(12, 7), 14)
	name.TextXAlignment = Enum.TextXAlignment.Left
	name.TextColor3 = rarity.Color
	name.Text = rarity.Name
	local chance = Widgets.createText(box, "Chance", UDim2.new(0.4, -12, 0, 18), UDim2.new(0.6, 0, 0, 7), 14)
	chance.TextXAlignment = Enum.TextXAlignment.Right
	chances[index] = chance
end

local action = Widgets.createButton(catalog.Strip, "Action", UDim2.new(1, -30, 0, Menus.Pill), UDim2.fromOffset(15, (Menus.Strip - Menus.Pill) / 2), Colors.Green, 15)

local function showStage(progress: number)
	picked = progress
	local stage, owned, playing = Economy.Stages[progress], getNumber("Progress"), getPlaying()
	catalog.Column.setColor(Colors.Blue)
	catalog.Column.Name.Text = `Stage {stage.Stage}`
	catalog.Column.Kind.Text = stage.World
	catalog.Column.Kind.TextColor3 = UiStyle.Themes.Teal.Bright
	local odds, isLucky = Luck.getOdds(stage.Level, stage.Stage), Luck.isOn()
	for index, chance in chances do
		chance.Text = `{odds[index]}%`
		(chance.Parent :: GuiObject).Visible = odds[index] > 0 -- Secret only exists in some worlds
		chance.TextColor3 = if isLucky and odds[index] > stage.Odds[index] then Colors.Green else Colors.White
	end
	if progress == playing then
		catalog.About.Text = "You are playing this one."
		action.Text, action.BackgroundColor3 = "Playing", Colors.Blue
	elseif progress <= owned then
		catalog.About.Text = "These are the chances of each hero on the stand."
		action.Text, action.BackgroundColor3 = "Play", Colors.Green
	elseif progress == owned + 1 then
		catalog.About.Text = "Better chances than the stage before it!"
		action.Text = `Unlock for ¥{Widgets.shortNumber(stage.Price)}`
		action.BackgroundColor3 = if getNumber("Yen") >= stage.Price then Colors.Green else Colors.Grey
	else
		catalog.About.Text = "Unlock the stage before it first."
		action.Text, action.BackgroundColor3 = `¥{Widgets.shortNumber(stage.Price)}`, Colors.Grey
	end
end

local tiles: { [number]: Catalog.Card } = {}
for level, world in Config.Levels do
	local tab = `World{level}`
	catalog.addTab(tab, world.World)
	for number = 1, Economy.StagesPerWorld do
		local progress = Economy.getProgress(level, number)
		local card = catalog.addCard(tab, `Stage{number}`, number, "", function()
			showStage(progress)
		end)
		card.Search = `Stage {number}`
		local label = Widgets.createText(card.Button, "Number", UDim2.new(1, 0, 0, 34), UDim2.new(0, 0, 0.5, -24), 32)
		UiStyle.fadeLetters(label)
		label.Text = tostring(number)
		tiles[progress] = card
	end
end

local function update()
	local owned, playing = getNumber("Progress"), getPlaying()
	for progress, card in tiles do
		local isOwned = progress <= owned
		card.Name.Text = if progress == playing
			then "Playing"
			elseif isOwned then "Open"
			else `¥{Widgets.shortNumber(Economy.Stages[progress].Price)}`
		card.Button.BackgroundColor3 = if progress == playing
			then Colors.Blue
			elseif isOwned then Colors.Green
			elseif progress == owned + 1 then Colors.Accent
			else Colors.Grey
	end
	catalog.refresh()
end

-- Picks the stage being played in each world, or the next one to unlock, or the first.
local function pickStages()
	local playing, following = getPlaying(), getNumber("Progress") + 1
	for level = 1, #Config.Levels do
		local number = 1
		for _, progress in { following, playing } do
			local stage = Economy.Stages[progress]
			if stage and stage.Level == level then
				number = stage.Stage
			end
		end
		catalog.choose(`World{level}`, `Stage{number}`)
	end
end

action.Activated:Connect(function()
	local owned = getNumber("Progress")
	if picked == getPlaying() then
		return
	elseif picked <= owned then
		chooseEvent:FireServer(picked)
		Menus.open(nil)
	elseif picked == owned + 1 then
		request:FireServer("Buy", "Level")
	end
end)

for _, name in { "Progress", "PlayLevel", "PlayStage", "Yen" } do
	player:GetAttributeChangedSignal(name):Connect(function()
		if Menus.getOpen() == "Levels" then
			update()
		end
	end)
end
Luck.onChanged(function()
	showStage(picked)
end)
open.Activated:Connect(function()
	Menus.toggle("Levels")
end)
Menus.onChanged(function(name)
	if name == "Levels" then
		pickStages()
		catalog.showTab(`World{getNumber("PlayLevel")}`) -- always starts at the world being played
		update()
	end
end)
pickStages()
catalog.showTab("World1")
update()
