--!strict
-- Starts the music, and the Music button with its menu: the volume, an on and off button, and
-- choosing a lobby song. Nothing here is saved yet, so it starts fresh after a rejoin.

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
local VOLUME_STEP = 10 -- percent for each press

local gui = Instance.new("ScreenGui")
gui.Name = "MusicButton"
gui.ResetOnSpawn = false
-- Above the Levels button and beside the Yen counter.
local open = Widgets.createButton(gui, "Music", UDim2.fromOffset(110, 36), UDim2.new(1, -240, 0.45, -58), Colors.Green)
open.Text = "Music"
gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")

local content = Menus.create("Music", "Music", Vector2.new(460, 370))

-- Always in view, above the songs.
local controls = Widgets.createRow(content, "Controls", 0)
controls.Position = UDim2.fromOffset(4, 4)
local quieter = Widgets.createButton(controls, "Quieter", UDim2.fromOffset(48, 38), UDim2.fromOffset(7, 6), Colors.Blue)
quieter.Text = "-"
local volumeLabel = Widgets.createLabel(controls, "Volume", UDim2.fromOffset(160, 50), UDim2.fromOffset(58, 0))
local louder = Widgets.createButton(controls, "Louder", UDim2.fromOffset(48, 38), UDim2.fromOffset(221, 6), Colors.Blue)
louder.Text = "+"
local switch = Widgets.createButton(controls, "Switch", UDim2.fromOffset(110, 38), UDim2.new(1, -117, 0, 6), Colors.Red)

quieter.Activated:Connect(function()
	Music.setVolume(Music.getVolume() - VOLUME_STEP)
end)
louder.Activated:Connect(function()
	Music.setVolume(Music.getVolume() + VOLUME_STEP)
end)
switch.Activated:Connect(function()
	Music.setOn(not Music.isOn())
end)

local list = Widgets.createList(content, "List", UDim2.new(1, 0, 1, -62), UDim2.fromOffset(0, 62), false)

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

addChoice(1, Music.Shuffle, "Shuffle lobby songs")
for index, name in Sounds.Lobby do
	addChoice(index + 1, name, Sounds.List[name].Title)
end

local function updateControls()
	local isOn, volume = Music.isOn(), Music.getVolume()
	open.BackgroundColor3 = if isOn then Colors.Green else Colors.Grey
	switch.Text = if isOn then "Turn off" else "Turn on"
	switch.BackgroundColor3 = if isOn then Colors.Red else Colors.Green
	volumeLabel.Text = `Volume {volume}%`
	volumeLabel.TextColor3 = if isOn then Colors.White else Colors.Grey
	quieter.BackgroundColor3 = if volume > 0 then Colors.Blue else Colors.Grey
	louder.BackgroundColor3 = if volume < Music.MaxVolume then Colors.Blue else Colors.Grey
end
Music.onChanged(updateControls)
updateControls()

open.Activated:Connect(function()
	Menus.toggle("Music")
end)
