--!strict
-- The Levels button and its menu, for choosing which unlocked level to play. It only asks:
-- IslandService on the server checks the level and changes the course.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local UiStyle = require(Shared:WaitForChild("UiStyle"))
local Menus = require(script.Parent:WaitForChild("Menus"))
local Widgets = require(script.Parent:WaitForChild("Widgets"))

local chooseEvent = Shared:WaitForChild("ChooseLevel") :: RemoteEvent
local player = Players.LocalPlayer
local Colors = UiStyle.Colors

local gui = Instance.new("ScreenGui")
gui.Name = "LevelButton"
gui.ResetOnSpawn = false
-- Beside the House button. Under the Index button it would cover jump on a small phone.
local open = Widgets.createButton(gui, "Levels", UDim2.fromOffset(110, 44), UDim2.new(1, -240, 0.45, -10), Colors.Orange)
gui.Parent = player:WaitForChild("PlayerGui")

local content = Menus.create("Levels", "Choose a level", Vector2.new(460, 370))
local list = Widgets.createList(content, "List", UDim2.fromScale(1, 1), UDim2.new(), false)

local function getNumber(name: string): number
	local value = player:GetAttribute(name)
	return if type(value) == "number" then value else 1
end

local updates: { () -> () } = {}
for level, info in Config.Levels do
	local row = Widgets.createRow(list, `Level{level}`, level)
	local name = Widgets.createLabel(row, "LevelName", UDim2.new(1, -130, 1, 0), UDim2.fromOffset(6, 0))
	name.TextXAlignment = Enum.TextXAlignment.Left
	local play = Widgets.createButton(row, "Play", UDim2.fromOffset(110, 38), UDim2.new(1, -117, 0, 6), Colors.Green)

	play.Activated:Connect(function()
		if level <= getNumber("HighestLevel") and level ~= getNumber("PlayLevel") then
			chooseEvent:FireServer(level)
			Menus.open(nil)
		end
	end)

	table.insert(updates, function()
		local isUnlocked = level <= getNumber("HighestLevel")
		local isPlaying = level == getNumber("PlayLevel")
		name.Text = if isUnlocked then `{level}. {info.World}` else `{level}. Locked: ¥{Widgets.shortNumber(info.Price)} in Town`
		name.TextColor3 = if isPlaying then Colors.Yellow elseif isUnlocked then Colors.White else Colors.Grey
		play.Text = if isPlaying then "Playing" elseif isUnlocked then "Play" else "Locked"
		play.BackgroundColor3 = if isPlaying then Colors.Blue elseif isUnlocked then Colors.Green else Colors.Grey
		play.AutoButtonColor = isUnlocked and not isPlaying
	end)
end

local function update()
	open.Text = `Levels\nLevel {getNumber("PlayLevel")}`
	for _, refresh in updates do
		refresh()
	end
end
player:GetAttributeChangedSignal("HighestLevel"):Connect(update)
player:GetAttributeChangedSignal("PlayLevel"):Connect(update)
update()

open.Activated:Connect(function()
	Menus.toggle("Levels")
end)
