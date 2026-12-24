--!strict
-- The Worlds button and its menu: one world at a time with its ten stages, the hero chances of
-- the stage that is picked, and a button to play or unlock it. It only asks: IslandService and
-- PlayerData on the server check everything.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Economy = require(Shared:WaitForChild("Economy"))
local UiStyle = require(Shared:WaitForChild("UiStyle"))
local Dock = require(script.Parent:WaitForChild("Dock"))
local Menus = require(script.Parent:WaitForChild("Menus"))
local Widgets = require(script.Parent:WaitForChild("Widgets"))

local chooseEvent = Shared:WaitForChild("ChooseLevel") :: RemoteEvent
local request = Shared:WaitForChild("Request") :: RemoteEvent
local player = Players.LocalPlayer
local Colors = UiStyle.Colors

local PER_WORLD = Economy.StagesPerWorld
local COLUMNS = 5
local GAP = 8 -- pixels
local HEADER, DETAILS = 36, 90 -- heights in pixels. The stages get the rest.

local open = Dock.addTile("Worlds", 2, "globe-detailed", "界", UiStyle.Themes.Teal)
local content = Menus.create("Levels", "Worlds", Vector2.new(500, 380))

-- The world that is shown, and the stage that is picked, as a place in Economy.Stages.
local shownWorld, picked = 1, 1

local function getNumber(name: string): number
	local value = player:GetAttribute(name)
	return if type(value) == "number" then value else 1
end

local function getPlaying(): number
	return Economy.getProgress(getNumber("PlayLevel"), getNumber("PlayStage"))
end

local back = Widgets.createButton(content, "Back", UDim2.fromOffset(50, HEADER - 4), UDim2.fromOffset(4, 0), Colors.Purple)
back.Text = "<"
local forward = Widgets.createButton(content, "Forward", UDim2.fromOffset(50, HEADER - 4), UDim2.new(1, -54, 0, 0), Colors.Purple)
forward.Text = ">"
local worldName = Widgets.createLabel(content, "WorldName", UDim2.new(1, -124, 0, HEADER - 2), UDim2.fromOffset(62, 0))

local grid = Instance.new("Frame")
grid.Name = "Stages"
grid.Position = UDim2.fromOffset(4, HEADER + 4)
grid.Size = UDim2.new(1, -8, 1, -(HEADER + DETAILS + 12))
grid.BackgroundTransparency = 1
grid.Parent = content

local details = Instance.new("Frame")
details.Name = "Details"
details.AnchorPoint = Vector2.new(0, 1)
details.Position = UDim2.new(0, 4, 1, -2)
details.Size = UDim2.new(1, -8, 0, DETAILS)
UiStyle.box(details, Colors.Dark, 14, 3)
details.Parent = content
local stageName = Widgets.createLabel(details, "StageName", UDim2.new(1, -164, 0, 30), UDim2.fromOffset(6, 0))
stageName.TextXAlignment = Enum.TextXAlignment.Left
local odds = Widgets.createLabel(details, "Odds", UDim2.new(1, -164, 1, -29), UDim2.fromOffset(6, 27))
odds.TextXAlignment = Enum.TextXAlignment.Left
odds.TextYAlignment = Enum.TextYAlignment.Top
odds.RichText = true
local action = Widgets.createButton(details, "Action", UDim2.fromOffset(140, 60), UDim2.new(1, -150, 0.5, -31), Colors.Green)

type Tile = { Button: TextButton, Number: TextLabel, State: TextLabel, Border: UIStroke }
local tiles: { Tile } = {}

local function update()
	local owned, playing = getNumber("Progress"), getPlaying()
	worldName.Text = `{Config.Levels[shownWorld].World}  ({shownWorld}/{#Config.Levels})`
	back.Visible = shownWorld > 1
	forward.Visible = shownWorld < #Config.Levels

	for number, tile in tiles do
		local progress = Economy.getProgress(shownWorld, number)
		local isOwned, isNext = progress <= owned, progress == owned + 1
		tile.Button.BackgroundColor3 = if progress == playing then Colors.Blue elseif isOwned then Colors.Green elseif isNext then Colors.Orange else Colors.Grey
		tile.State.Text = if progress == playing
			then "Playing"
			elseif isOwned then "Open"
			else `¥{Widgets.shortNumber(Economy.Stages[progress].Price)}`
		tile.Border.Color = if progress == picked then Colors.White else UiStyle.getRim(tile.Button.BackgroundColor3)
		tile.Border.Thickness = if progress == picked then 3 else 1.8
	end

	local stage = Economy.Stages[picked]
	stageName.Text = `Stage {stage.Stage}`
	local lines = {}
	for index, rarity in Config.Rarities do
		table.insert(lines, `<font color="#{rarity.Color:ToHex()}">{rarity.Name} {stage.Odds[index]}%</font>`)
	end
	odds.Text = `{lines[1]}   {lines[2]}\n{lines[3]}   {lines[4]}\n{lines[5]}`

	local color = Colors.Grey
	if picked == playing then
		action.Text = "Playing"
		color = Colors.Blue
	elseif picked <= owned then
		action.Text = "Play"
		color = Colors.Green
	elseif picked == owned + 1 then
		action.Text = `Unlock\n¥{Widgets.shortNumber(stage.Price)}`
		color = if getNumber("Yen") >= stage.Price then Colors.Green else Colors.Grey
	else
		action.Text = "Unlock the stage before it first"
	end
	action.BackgroundColor3 = color
end

local function show(world: number)
	shownWorld = math.clamp(world, 1, #Config.Levels)
	-- The stage being played, or the next one to unlock, or the first.
	local playing, following = getPlaying(), getNumber("Progress") + 1
	picked = Economy.getProgress(shownWorld, 1)
	for _, progress in { playing, following } do
		local stage = Economy.Stages[progress]
		if stage and stage.Level == shownWorld then
			picked = progress
			break
		end
	end
	update()
end

local rows = math.ceil(PER_WORLD / COLUMNS)
for number = 1, PER_WORLD do
	local column, row = (number - 1) % COLUMNS, (number - 1) // COLUMNS
	local button = Widgets.createButton(
		grid,
		`Stage{number}`,
		UDim2.new(1 / COLUMNS, -GAP, 1 / rows, -GAP),
		UDim2.new(column / COLUMNS, GAP / 2, row / rows, GAP / 2),
		Colors.Grey
	)
	button.Text = ""
	local label = Widgets.createText(button, "Number", UDim2.new(1, 0, 0.6, 0), UDim2.new(), 34)
	label.Text = tostring(number)
	local state = Widgets.createText(button, "State", UDim2.new(1, 0, 0.36, 0), UDim2.fromScale(0, 0.62), 17)
	tiles[number] = { Button = button, Number = label, State = state, Border = button:FindFirstChild("Border") :: UIStroke }
	button.Activated:Connect(function()
		picked = Economy.getProgress(shownWorld, number)
		update()
	end)
end

back.Activated:Connect(function()
	show(shownWorld - 1)
end)
forward.Activated:Connect(function()
	show(shownWorld + 1)
end)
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
open.Activated:Connect(function()
	Menus.toggle("Levels")
end)
Menus.onChanged(function(name)
	if name == "Levels" then
		show(getNumber("PlayLevel")) -- always starts at the world being played
	end
end)
update()
