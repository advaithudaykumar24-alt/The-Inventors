--!strict
-- Starts the music, and the Music button with its menu: the volume, on and off switches for lobby
-- and run music, and choosing a lobby song. MusicSave remembers them all.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Sounds = require(Shared:WaitForChild("Sounds"))
local UiStyle = require(Shared:WaitForChild("UiStyle"))
local Music = require(script.Parent:WaitForChild("Music"))

Music.start()

local Column = require(script.Parent:WaitForChild("Column"))
local Dock = require(script.Parent:WaitForChild("Dock"))
local Menus = require(script.Parent:WaitForChild("Menus"))
local Widgets = require(script.Parent:WaitForChild("Widgets"))

local Colors = UiStyle.Colors
local THEME = UiStyle.Themes.Pink
local VOLUME_STEP = 10 -- percent for each press

local open = Dock.addTile("Music", 4, "music-note", "音", THEME)
local openSign = open:WaitForChild("Sign") :: TextLabel

local content = Menus.create("Music", "Music", Vector2.new(430, 372))

local function addName(row: Frame, x: number, width: number, text: string): TextLabel
	local name = Widgets.createText(row, "SongName", UDim2.new(1, width, 0, 16), UDim2.new(0, x, 0.5, -8), 14)
	name.TextXAlignment = Enum.TextXAlignment.Left
	name.Text = text
	return name
end

-- Always in view, above the songs.
local controls = Widgets.createRow(content, "Controls", 0, THEME)
controls.Position, controls.Size = UDim2.fromOffset(4, 2), UDim2.new(1, -8, 0, 44)
addName(controls, 14, -330, "Volume")
local quieter = Widgets.createRound(controls, "Quieter", 30, UDim2.fromOffset(86, 7), "minus", "-", Colors.Blue)
local setBar = Column.addBar(controls, "Bar", UDim2.new(1, -168, 0, 18), UDim2.fromOffset(124, 13), THEME.Bright)
local volumeLabel = Widgets.createText(controls, "Volume", UDim2.new(1, -168, 0, 15), UDim2.new(0, 124, 0, 14.5), 13)
local louder = Widgets.createRound(controls, "Louder", 30, UDim2.new(1, -38, 0, 7), "plus-large", "+", Colors.Blue)
quieter.Activated:Connect(function()
	Music.setVolume(Music.getVolume() - VOLUME_STEP)
end)
louder.Activated:Connect(function()
	Music.setVolume(Music.getVolume() + VOLUME_STEP)
end)

local setSwitches: { ["Lobby" | "Run"]: (on: boolean) -> () } = {}
for index, kind in { "Lobby", "Run" } do
	local row = Widgets.createRow(content, kind, 0, THEME)
	row.Position = UDim2.new((index - 1) / 2, if index == 1 then 4 else 3, 0, 51)
	row.Size = UDim2.new(0.5, -7, 0, 38)
	addName(row, 14, -76, `{kind} music`)
	local switch, setSwitch = Widgets.createSwitch(row, "Switch", UDim2.new(1, -54, 0.5, -10.5))
	switch.Activated:Connect(function()
		Music.setOn(kind, not Music.isOn(kind))
	end)
	setSwitches[kind] = setSwitch
end

local list = Widgets.createList(content, "List", UDim2.new(1, 0, 1, -94), UDim2.fromOffset(0, 94), false)

local function addChoice(order: number, choice: string, title: string)
	local row = Widgets.createRow(list, choice, order, THEME)
	row.Size = UDim2.new(1, -8, 0, 42)
	local icon = UiStyle.icon(row, if choice == Music.Shuffle then "two-arrows-switch-right" else "music-note", "音", 20)
	icon.Position = UDim2.new(0, 12, 0.5, -10)
	addName(row, 42, -150, title)
	local button = Widgets.createButton(row, "Choose", UDim2.fromOffset(88, 29.5), UDim2.new(1, -96, 0.5, -14.75), Colors.Blue, 13)

	local function update()
		local isChosen = Music.getChoice() == choice
		Widgets.chooseRow(row, THEME, isChosen)
		icon.TextColor3 = if isChosen then THEME.Bright else Colors.Soft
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
	local isOn, volume = false, Music.getVolume()
	for kind, setSwitch in setSwitches do
		setSwitch(Music.isOn(kind))
		isOn = isOn or Music.isOn(kind)
	end
	openSign.TextColor3 = if isOn then Colors.White else Colors.Grey
	setBar(volume / Music.MaxVolume)
	volumeLabel.Text = `{volume}%`
	quieter.BackgroundColor3 = if volume > 0 then Colors.Blue else Colors.Grey
	louder.BackgroundColor3 = if volume < Music.MaxVolume then Colors.Blue else Colors.Grey
end
Music.onChanged(updateControls)
updateControls()

open.Activated:Connect(function()
	Menus.toggle("Music")
end)
