--!strict
-- The Level button and its menu: every level (world) in one list, and a tap goes straight there, also
-- from town. It opens the furthest stage the player has unlocked in that level. Locked levels only
-- say so. Client/LevelPicker is for picking one stage and for unlocking. It only asks: IslandService
-- and Town on the server check everything.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Economy = require(Shared:WaitForChild("Economy"))
local UiStyle = require(Shared:WaitForChild("UiStyle"))
local Dock = require(script.Parent:WaitForChild("Dock"))
local Menus = require(script.Parent:WaitForChild("Menus"))
local TravelScreen = require(script.Parent:WaitForChild("TravelScreen"))
local Widgets = require(script.Parent:WaitForChild("Widgets"))

local chooseEvent = Shared:WaitForChild("ChooseLevel") :: RemoteEvent
local goHome = Shared:WaitForChild("GoHome") :: RemoteEvent
local player = Players.LocalPlayer
local Colors = UiStyle.Colors

local NAME, TITLE = "LevelMenu", "Levels"
local COOLDOWN = 1.7 -- seconds. IslandService ignores a new choice for 1.5.
local ANSWER_TIME = 2 -- seconds to wait for the server
local MESSAGE_TIME = 2.5 -- seconds
local GAP = 6 -- pixels

local open = Dock.addTile("Level", 5, "級", Colors.Blue)
local content, title = Menus.create(NAME, TITLE, Vector2.new(400, 380))

local function getNumber(name: string): number
	local value = player:GetAttribute(name)
	return if type(value) == "number" then value else 1
end

local function isOpen(level: number): boolean
	return getNumber("Progress") >= Economy.getProgress(level, 1)
end

-- The furthest stage the player has in a level.
local function getStage(level: number): number
	local stage = getNumber("Progress") - Economy.getProgress(level, 1) + 1
	return math.clamp(stage, 1, Economy.StagesPerWorld)
end

local rows: { { Button: TextButton, State: TextLabel } } = {}

local function update()
	local playing = getNumber("PlayLevel")
	for level, row in rows do
		local canGo = isOpen(level)
		row.Button.BackgroundColor3 = if level == playing then Colors.Blue elseif canGo then Colors.Green else Colors.Grey
		row.State.Text = if level == playing and not player:GetAttribute("InTown") then "Here" elseif canGo then "Go" else "Locked"
	end
end

-- Says why a locked level doesn't open, in place of the title.
local messages = 0
local function clearMessage()
	messages += 1
	title.Text, title.TextColor3 = TITLE, Colors.White
end
local function refuse(level: number)
	messages += 1
	local mine = messages
	title.Text, title.TextColor3 = `You can't access {Config.Levels[level].World} yet!`, Colors.Accent
	UiStyle.pop(title)
	task.delay(MESSAGE_TIME, function()
		if messages == mine then
			clearMessage()
		end
	end)
end

local isBusy = false
local lastChoice = -math.huge

local function go(level: number)
	if isBusy or TravelScreen.isUp() then
		return
	end
	if not isOpen(level) then
		refuse(level)
		return
	end
	isBusy = true
	Menus.open(nil)
	if level ~= getNumber("PlayLevel") then
		task.wait(math.max(0, COOLDOWN - (os.clock() - lastChoice)))
		lastChoice = os.clock()
		chooseEvent:FireServer(Economy.getProgress(level, getStage(level)))
		while getNumber("PlayLevel") ~= level and os.clock() - lastChoice < ANSWER_TIME do
			task.wait()
		end
	end
	-- If the server refused, it has already told the player why.
	if getNumber("PlayLevel") == level and player:GetAttribute("InTown") == true then
		TravelScreen.goHome()
		goHome:FireServer()
	end
	isBusy = false
end

local count = #Config.Levels
for level, entry in Config.Levels do
	local button = Widgets.createButton(content, `Level{level}`, UDim2.new(1, -12, 1 / count, -GAP), UDim2.new(0, 6, (level - 1) / count, GAP / 2), Colors.Grey)
	button.Text = ""
	local number = Widgets.createText(button, "Number", UDim2.new(0, 40, 0.8, 0), UDim2.fromScale(0, 0.1), 34)
	number.Text = tostring(level)
	number.TextColor3 = Colors.Yellow
	local world = Widgets.createText(button, "World", UDim2.new(1, -140, 0.66, 0), UDim2.new(0, 46, 0.17, 0), 26)
	world.Text = entry.World
	world.TextXAlignment = Enum.TextXAlignment.Left
	local state = Widgets.createText(button, "State", UDim2.new(0, 80, 0.56, 0), UDim2.new(1, -84, 0.22, 0), 22)
	rows[level] = { Button = button, State = state }
	button.Activated:Connect(function()
		go(level)
	end)
end

for _, name in { "Progress", "PlayLevel", "InTown" } do
	player:GetAttributeChangedSignal(name):Connect(update)
end
open.Activated:Connect(function()
	Menus.toggle(NAME)
end)
Menus.onChanged(clearMessage)
update()
