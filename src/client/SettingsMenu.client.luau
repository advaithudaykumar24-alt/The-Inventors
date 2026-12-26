--!strict
-- The gear in the corner and its menu: a switch for the music, and for everything in Settings.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local UiStyle = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("UiStyle"))
local Dock = require(script.Parent:WaitForChild("Dock"))
local Menus = require(script.Parent:WaitForChild("Menus"))
local Music = require(script.Parent:WaitForChild("Music"))
local Settings = require(script.Parent:WaitForChild("Settings"))
local Widgets = require(script.Parent:WaitForChild("Widgets"))

local request = ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Request") :: RemoteEvent

local SIDE = 17 -- pixels on both sides of the rows

local open = Dock.addCorner("Settings", "gear", "設", UiStyle.Themes.Violet)
local content = Menus.create("Settings", "Settings", Vector2.new(362, 340), "Plain")
local search = Widgets.createSearch(content, "Search", UDim2.new(1, -8, 0, 27), UDim2.fromOffset(4, 2), "Search...", UiStyle.Themes.Gold)
local list = Widgets.createList(content, "List", UDim2.new(1, 0, 1, -34), UDim2.fromOffset(0, 34), false)

type Row = { Frame: Frame, Heading: TextLabel, Text: string }
local rows: { Row } = {}

local function addHeading(order: number, text: string): TextLabel
	local heading = Widgets.createText(list, text, UDim2.new(1, 0, 0, 24), UDim2.new(), 12.5)
	heading.LayoutOrder = order
	heading.TextXAlignment = Enum.TextXAlignment.Left
	heading.TextColor3 = UiStyle.Colors.Soft
	heading.Text = text
	local space = Instance.new("UIPadding")
	space.PaddingLeft, space.PaddingTop, space.PaddingBottom = UDim.new(0, SIDE), UDim.new(0, 5), UDim.new(0, 5)
	space.Parent = heading
	return heading
end

-- A row with its words, and room for something on the right.
local function addPlain(heading: TextLabel, order: number, name: string, about: string): Frame
	local row = Widgets.createRow(list, name, order)
	row.Size = UDim2.new(1, -8, 0, 44.5)
	local title = Widgets.createText(row, "SettingName", UDim2.new(1, -78, 0, 14), UDim2.fromOffset(SIDE, 9), 13)
	title.TextXAlignment = Enum.TextXAlignment.Left
	title.Text = name
	local text = Widgets.createText(row, "About", UDim2.new(1, -78, 0, 13), UDim2.fromOffset(SIDE, 23), 11.5)
	text.TextXAlignment = Enum.TextXAlignment.Left
	text.TextColor3 = Widgets.Hint
	text.Text = about
	table.insert(rows, { Frame = row, Heading = heading, Text = string.lower(`{heading.Text} {name} {about}`) })
	return row
end

-- tap is what the switch does. Returns a function that shows whether it is on.
local function addRow(heading: TextLabel, order: number, name: string, about: string, tap: () -> ()): (on: boolean) -> ()
	local row = addPlain(heading, order, name, about)
	local switch, setSwitch = Widgets.createSwitch(row, "Switch", UDim2.new(1, -54, 0.5, -10.5))
	switch.Activated:Connect(function()
		tap()
	end)
	return setSwitch
end

local general = addHeading(0, "General")
for index, kind in { "Lobby", "Run" } do
	local about = if kind == "Lobby" then "Songs at home and in Town" else "Songs while you carry heroes"
	local setSwitch = addRow(general, index, `{kind} music`, about, function()
		Music.setOn(kind, not Music.isOn(kind))
	end)
	local function update()
		setSwitch(Music.isOn(kind))
	end
	Music.onChanged(update)
	update()
end

-- The server ignores this while the tutorial is running.
local replay = Widgets.createButton(addPlain(general, 90, "Tutorial", "Shows you the first steps again"), "Play", UDim2.fromOffset(52, 28), UDim2.new(1, -62, 0.5, -14), UiStyle.Colors.Blue, 13)
replay.Text = "Play"
replay.Activated:Connect(function()
	request:FireServer("Tutorial", "Replay")
	Menus.open(nil)
end)

local graphics = addHeading(100, "Graphics")
for index, setting in Settings.List do
	local isGeneral = setting.Group == "General"
	local setSwitch = addRow(if isGeneral then general else graphics, (if isGeneral then 10 else 100) + index, setting.Name, setting.About, function()
		Settings.set(setting.Key, not Settings.get(setting.Key))
	end)
	Settings.onChanged(setting.Key, setSwitch)
	setSwitch(Settings.get(setting.Key))
end

search:GetPropertyChangedSignal("Text"):Connect(function()
	local wanted = string.lower(search.Text)
	general.Visible, graphics.Visible = false, false
	for _, row in rows do
		row.Frame.Visible = string.find(row.Text, wanted, 1, true) ~= nil
		row.Heading.Visible = row.Heading.Visible or row.Frame.Visible
	end
end)

open.Activated:Connect(function()
	Menus.toggle("Settings")
end)
