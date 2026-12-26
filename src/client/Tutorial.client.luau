--!strict
-- What a player sees of the tutorial: a small panel at the top with one thing to do, a big arrow in the world, and a
-- ring around the button to press. Server/TutorialService decides which step it is, and Shared/Tutorial has the texts.
-- In town, Client/TutorialGuide shows the way to the portal with its own arrow.

local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Tutorial = require(Shared:WaitForChild("Tutorial"))
local UiStyle = require(Shared:WaitForChild("UiStyle"))
local Chime = require(script.Parent:WaitForChild("Chime"))
local Menus = require(script.Parent:WaitForChild("Menus"))
local Settings = require(script.Parent:WaitForChild("Settings"))
local TravelScreen = require(script.Parent:WaitForChild("TravelScreen"))
local Widgets = require(script.Parent:WaitForChild("Widgets"))
-- A copy of its own, because TutorialGuide keeps putting the other one away.
local Arrow = require((script.Parent:WaitForChild("TutorialArrow") :: ModuleScript):Clone()) :: any

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")
local Colors = UiStyle.Colors

local SIZE = Vector2.new(350, 58) -- pixels
local TOP = -16 -- pixels. Beside the buttons of Roblox, and above the messages of the game
local STAND_HEIGHT = 6 -- studs from the stand to above the head of the hero on it
local TICK_TIME = 1.1 -- seconds that a finished step stays
local SURE_TIME = 3 -- seconds to tap Skip again
local LOOK_TIME = 0.15 -- seconds between two looks at what to point at
local SEARCH_TIME = 1 -- the same for things in the world that weren't there
local RING = 5 -- pixels around a button
local ARROW = 34

local request = Shared:WaitForChild("Request") :: RemoteEvent
local value = player:WaitForChild("Progress"):WaitForChild("Tutorial") :: StringValue

local gui = Instance.new("ScreenGui")
gui.Name = "Tutorial"
gui.ResetOnSpawn = false
gui.DisplayOrder = 8 -- above the menus
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling

local panel = Instance.new("Frame")
panel.Name = "Panel"
panel.AnchorPoint = Vector2.new(0.5, 0)
panel.Position = UDim2.new(0.5, 0, 0, TOP)
panel.Size = UDim2.fromOffset(SIZE.X, SIZE.Y)
UiStyle.box(panel, Colors.Panel, 20, 2)
panel.Visible = false
panel.Parent = gui
local number = Widgets.createText(panel, "Number", UDim2.fromOffset(38, 24), UDim2.fromOffset(10, 17), 21)
number.TextColor3 = Colors.Accent
local title = Widgets.createText(panel, "Title", UDim2.fromOffset(SIZE.X - 116, 21), UDim2.fromOffset(54, 9), 18)
title.TextXAlignment = Enum.TextXAlignment.Left
local hint = Widgets.createText(panel, "Hint", UDim2.fromOffset(SIZE.X - 116, 15), UDim2.fromOffset(54, 33), 13)
hint.TextXAlignment = Enum.TextXAlignment.Left
hint.TextColor3 = Colors.Soft
local skip = Widgets.createButton(panel, "Skip", UDim2.fromOffset(48, 40), UDim2.fromOffset(SIZE.X - 56, 9), Colors.Grey, 13)

-- The ring and the arrow never catch a tap.
local ring = Instance.new("Frame")
ring.Name = "Ring"
ring.BackgroundTransparency = 1
ring.Visible = false
local round = Instance.new("UICorner")
round.CornerRadius = UDim.new(0, 12)
round.Parent = ring
local line = Instance.new("UIStroke")
line.Color = Colors.Yellow
line.Thickness = 3.5
line.Parent = ring
ring.Parent = gui
local pointer = Widgets.createText(gui, "Pointer", UDim2.fromOffset(ARROW, ARROW), UDim2.new(), 34)
pointer.AnchorPoint = Vector2.new(0.5, 0.5)
pointer.TextColor3 = Colors.Yellow
pointer.Visible = false
-- What to do, for when the panel is behind a menu.
local caption = Instance.new("TextLabel")
caption.Name = "Caption"
caption.AnchorPoint = Vector2.new(0.5, 0.5)
caption.AutomaticSize = Enum.AutomaticSize.X
caption.Size = UDim2.fromOffset(0, 28)
caption.TextSize = 16
UiStyle.box(caption, Colors.Dark, 9, 2)
UiStyle.text(caption, 1.5)
local space = Instance.new("UIPadding")
space.PaddingLeft, space.PaddingRight = UDim.new(0, 12), UDim.new(0, 12)
space.Parent = caption
caption.Visible = false
caption.Parent = gui
gui.Parent = playerGui

-- What to press ------------------------------------------------------------------------------------------------------

local function find(root: Instance?, ...: string): GuiObject?
	local item = root
	for _, name in { ... } do
		item = if item then item:FindFirstChild(name) else nil
	end
	return if item and item:IsA("GuiObject") then item else nil
end

local function isShown(item: GuiObject): boolean
	local parent: Instance? = item
	while parent and parent ~= playerGui do
		if (parent:IsA("GuiObject") and not parent.Visible) or (parent:IsA("ScreenGui") and not parent.Enabled) then
			return false
		end
		parent = parent.Parent
	end
	return true
end

-- The menu that a step needs, the button in Dock that opens it, and what to press in it.
type Goal = { Menu: string, Open: { string }, Find: (content: Instance) -> GuiObject? }
local GOALS: { [string]: Goal } = {
	Place = {
		Menu = "House",
		Open = { "Buttons", "Heroes" },
		Find = function(content)
			return find(content, "Strip", "Actions", "EquipBest")
		end,
	},
	Ability = {
		Menu = "House",
		Open = { "Buttons", "Heroes" },
		Find = function(content)
			return find(content, "Details", "Info", "Slot1")
		end,
	},
	Reroll = {
		Menu = "House",
		Open = { "Buttons", "Heroes" },
		Find = function(content)
			local info = find(content, "Details", "Info")
			local stats = find(info, "StatsPanel")
			return if stats and stats.Visible then find(stats, "Yen", "Roll") else find(info, "StatsButton")
		end,
	},
	Level = {
		Menu = "House",
		Open = { "Buttons", "Heroes" },
		Find = function(content)
			local info = find(content, "Details", "Info")
			local stats = find(info, "StatsPanel")
			return if stats and stats.Visible then find(stats, "Level", "Raise") else find(info, "LevelButton")
		end,
	},
	Squad = {
		Menu = "Squad",
		Open = { "AboveHotbar", "Squad" },
		Find = function(content)
			local page = find(content, "Squad")
			local send = find(page, "Send")
			return if send and send.BackgroundColor3 == Colors.Green then send else find(page, "Best")
		end,
	},
}

local function getButton(id: string): GuiObject?
	local goal, open = GOALS[id], Menus.getOpen()
	local item: GuiObject? = nil
	if goal and open == nil then
		item = find(playerGui:FindFirstChild("Dock"), table.unpack(goal.Open))
	elseif goal and open == goal.Menu then
		local content = find(playerGui:FindFirstChild("Menus"), goal.Menu, "Body", "Content")
		item = if content then goal.Find(content) else nil
	end
	return if item and isShown(item) then item else nil
end

-- Things on the player's own island.
local known: { [string]: BasePart } = {}
local searched: { [string]: number } = {}
local function findOnIsland(name: string): BasePart?
	local map = Workspace:FindFirstChild("Map")
	local island = map and map:FindFirstChild(tostring(player:GetAttribute("Island")))
	local part = known[name]
	if part and island and part:IsDescendantOf(island) then
		return part
	end
	known[name] = nil :: any
	if island and os.clock() - (searched[name] or -math.huge) > SEARCH_TIME then
		searched[name] = os.clock()
		local new = island:FindFirstChild(name, true)
		if new and new:IsA("BasePart") then
			known[name] = new
			return new
		end
	end
	return nil
end

-- What to say, and where in the world to point.
local function getTask(step: Tutorial.Step): (string, string, (BasePart | Vector3)?)
	local input = UserInputService.PreferredInput
	local isTouch, isGamepad = input == Enum.PreferredInput.Touch, input == Enum.PreferredInput.Gamepad
	local hold = if isTouch then "Hold its button when you are close" elseif isGamepad then "Hold X when you are close" else "Hold E when you are close"
	local inTown = player:GetAttribute("InTown") == true
	if step.Id == "Portal" then
		return step.Text, hold, nil
	elseif step.Id == "PickUp" or step.Id == "Deliver" then
		if inTown then
			return Tutorial.Steps[1].Text, hold, nil
		elseif not player:GetAttribute("Carrying") then
			local isAgain = step.Id == "Deliver"
			local stand = findOnIsland("FighterStand")
			return if isAgain then "Pick up another hero" else step.Text,
				if isAgain then "Falling only costs what you carry" else step.Hint,
				if stand then stand.Position + Vector3.new(0, STAND_HEIGHT, 0) else nil
		end
		local moves = if isTouch then "Jump twice in the air, or tap Dash"
			elseif isGamepad then "A twice to double jump, R2 to dash"
			else "Space twice to double jump, Q to dash"
		return Tutorial.Steps[3].Text, moves, findOnIsland("SafeZone")
	end
	return step.Text, step.Hint, nil
end

-- Showing it ---------------------------------------------------------------------------------------------------------

local shownId = ""
local tickUntil = 0
local sureUntil = 0
local target: GuiObject? = nil
local since = 0 -- when the ring went to this target

local function setTarget(item: GuiObject?)
	if item ~= target then
		target = item
		since = os.clock()
	end
end

local function hide()
	panel.Visible = false
	setTarget(nil)
	Arrow.hide()
end

local function update()
	local dock = playerGui:FindFirstChild("Dock")
	-- Cutscenes and the loading screen put the other screens away too.
	local isFree = dock ~= nil and (dock :: ScreenGui).Enabled and not TravelScreen.isUp() and player:GetAttribute("Yen") ~= nil
	if not isFree then
		hide()
		return
	end
	local id = value.Value
	if id ~= shownId then
		-- The step before this one is done, unless the player skipped it or has just joined.
		if Tutorial.find(shownId) and id ~= "" then
			tickUntil = os.clock() + TICK_TIME
			number.Text, number.TextColor3 = "✓", Colors.Green
			title.Text, hint.Text = "Well done!", ""
			skip.Visible = false
			UiStyle.pop(panel)
			Chime.play(if id == Tutorial.Finished then "RelicTaDah" else "RelicShimmer")
		end
		shownId = id
		sureUntil = 0
	end
	local place = Tutorial.find(id)
	if os.clock() < tickUntil then
		setTarget(nil)
		Arrow.hide()
		return
	elseif id == Tutorial.Finished then
		panel.Visible = Menus.getOpen() == nil
		number.Text, number.TextColor3 = "★", Colors.Yellow
		title.Text, hint.Text = "You are ready!", "Your golden box is under Squad, Daily"
		skip.Visible = false
		setTarget(nil)
		Arrow.hide()
		return
	elseif not place then
		hide()
		return
	end

	local text, more, part = getTask(Tutorial.Steps[place])
	local isSure = os.clock() < sureUntil
	number.Text, number.TextColor3 = `{place}/{#Tutorial.Steps}`, Colors.Accent
	title.Text = if isSure then "Skip the whole tutorial?" else text
	hint.Text = if isSure then "You would miss its golden box" else more
	skip.Text = if isSure then "Yes" else "Skip"
	skip.BackgroundColor3 = if isSure then Colors.Red else Colors.Grey
	skip.Visible = true
	panel.Visible = Menus.getOpen() == nil
	caption.Text = text
	setTarget(getButton(id))
	if part then
		Arrow.pointAt(part)
	else
		Arrow.hide()
	end
end

skip.Activated:Connect(function()
	if os.clock() < tickUntil then
		return
	elseif os.clock() < sureUntil then
		sureUntil = 0
		request:FireServer("Tutorial", "Skip")
	else
		sureUntil = os.clock() + SURE_TIME
	end
	update()
end)

RunService.RenderStepped:Connect(function()
	local item = target
	local isOn = item ~= nil and item.Parent ~= nil and item.AbsoluteSize.X > 0
	ring.Visible, pointer.Visible = isOn, isOn
	caption.Visible = isOn and Menus.getOpen() ~= nil
	if not isOn or not item then
		return
	end
	local isStill = Settings.get("LowGraphics") or GuiService.ReducedMotionEnabled
	local wave = if isStill then 0 else math.sin((os.clock() - since) * 6)
	local from, size = item.AbsolutePosition - gui.AbsolutePosition, item.AbsoluteSize
	local room = RING + wave * 1.5
	ring.Position = UDim2.fromOffset(from.X - room, from.Y - room)
	ring.Size = UDim2.fromOffset(size.X + room * 2, size.Y + room * 2)

	-- Above the button, or below it if there is no room.
	local isAbove = from.Y > ARROW + 46
	local way = if isAbove then -1 else 1
	local edge = if isAbove then from.Y else from.Y + size.Y
	local x = from.X + size.X / 2
	pointer.Text = if isAbove then "▼" else "▲"
	pointer.Position = UDim2.fromOffset(x, edge + way * (ARROW / 2 + 8 + wave * 5))
	local half = caption.AbsoluteSize.X / 2 + 6
	caption.Position = UDim2.fromOffset(math.clamp(x, half, math.max(gui.AbsoluteSize.X - half, half)), edge + way * (ARROW + 30))
end)

while true do
	update()
	task.wait(LOOK_TIME)
end
