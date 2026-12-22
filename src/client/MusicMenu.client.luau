--!strict
-- Starts the music, and the Music button with its menu for choosing a lobby song.
-- The choice isn't saved yet, so it goes back to Shuffle after a rejoin.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Sounds = require(Shared:WaitForChild("Sounds"))
local UiStyle = require(Shared:WaitForChild("UiStyle"))
local Music = require(script.Parent:WaitForChild("Music"))

Music.start()

local Menus = require(script.Parent:WaitForChild("Menus"))
local Widgets = require(script.Parent:WaitForChild("Widgets"))

local Colors = UiStyle.Colors

local gui = Instance.new("ScreenGui")
gui.Name = "MusicButton"
gui.ResetOnSpawn = false
-- Above the Levels button and beside the Yen counter.
local open = Widgets.createButton(gui, "Music", UDim2.fromOffset(110, 36), UDim2.new(1, -240, 0.45, -58), Colors.Green)
open.Text = "Music"
gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")

local content = Menus.create("Music", "Lobby music", Vector2.new(460, 370))
local list = Widgets.createList(content, "List", UDim2.fromScale(1, 1), UDim2.new(), false)

local function addChoice(order: number, choice: string, title: string)
	local row = Widgets.createRow(list, choice, order)
	local name = Widgets.createLabel(row, "SongName", UDim2.new(1, -130, 1, 0), UDim2.fromOffset(6, 0))
	name.TextXAlignment = Enum.TextXAlignment.Left
	name.Text = title
	local button = Widgets.createButton(row, "Choose", UDim2.fromOffset(110, 38), UDim2.new(1, -117, 0, 6), Colors.Blue)

	local function update()
		local isChosen = Music.getChoice() == choice
		name.TextColor3 = if isChosen then Colors.Yellow else Colors.White
		button.Text = if isChosen then "Chosen" else "Choose"
		button.BackgroundColor3 = if isChosen then Colors.Green else Colors.Blue
	end
	button.Activated:Connect(function()
		Music.choose(choice)
	end)
	Music.onChanged(update)
	update()
end

addChoice(1, Music.Shuffle, "Shuffle all")
for index, name in Sounds.Lobby do
	addChoice(index + 1, name, Sounds.List[name].Title)
end
addChoice(#Sounds.Lobby + 2, Music.Off, "Music off")

local function updateButton()
	open.BackgroundColor3 = if Music.getChoice() == Music.Off then Colors.Grey else Colors.Green
end
Music.onChanged(updateButton)
updateButton()

open.Activated:Connect(function()
	Menus.toggle("Music")
end)
