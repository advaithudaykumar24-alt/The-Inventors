--!strict
-- Legacy: a gold button in the Worlds menu, and a menu that says what a player keeps and what starts again. The
-- button only shows once every stage is unlocked, or after the first Legacy. PlayerData.startLegacy checks it.

local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Economy = require(Shared:WaitForChild("Economy"))
local UiStyle = require(Shared:WaitForChild("UiStyle"))
local Menus = require(script.Parent:WaitForChild("Menus"))
local Widgets = require(script.Parent:WaitForChild("Widgets"))

local Numbers = Config.Legacy
if not Numbers.On then
	return
end
local Colors = UiStyle.Colors
local player = Players.LocalPlayer
local request = Shared:WaitForChild("Request") :: RemoteEvent

local SIZE = Vector2.new(500, 344)
local INSIDE = SIZE.X - 28
local HALF = (INSIDE - 10) / 2
local SURE_TIME = 5 -- seconds to tap again
local SURE_WAIT = 0.8 -- before that, so that a double tap isn't enough
local KEPT = { { "star", "星", "All heroes and relics" }, { "house", "家", "Your house and upgrades" }, { "gift-box", "箱", "Your boxes" } }
local LOST = { { "globe-detailed", "界", "All worlds and stages" }, { "piggy-bank", "円", "All your Yen" } }

local function getNumber(name: string): number
	local value = player:GetAttribute(name)
	return if type(value) == "number" then value else 0
end

local function getBonus(count: number): string
	return `+{math.round(Numbers.Yen * count * 100)}%`
end

local function canStart(): boolean
	return getNumber("Progress") >= #Economy.Stages and getNumber("Legacy") < Numbers.Most
end

----------------------------------------------------------------------
-- The menu
----------------------------------------------------------------------
local content = Menus.create("Legacy", "Legacy", SIZE)

-- What it gives: from now to next.
local prize = Widgets.createRow(content, "Prize", 1, UiStyle.Themes.Gold)
prize.Size = UDim2.fromOffset(INSIDE, 96)
prize.ClipsDescendants = true
local rays = UiStyle.addRays(prize, UDim2.new(0.5, 0, 0, 52), 330, 9, 0.3, Colors.Yellow, Colors.Accent)
local small = Widgets.createText(prize, "Words", UDim2.new(1, -20, 0, 18), UDim2.fromOffset(10, 9), 14)
small.ZIndex = 3
local big = Widgets.createText(prize, "Bonus", UDim2.new(1, -20, 0, 48), UDim2.fromOffset(10, 32), 40)
big.TextColor3 = Colors.Yellow
big.ZIndex = 3
Menus.animate("Legacy", function(time)
	rays.Rotation = time * 8
end)

local function addColumn(name: string, title: string, x: number, color: Color3, theme: UiStyle.Theme, lines: { { string } })
	local box = Widgets.createRow(content, name, 1, theme)
	box.Position = UDim2.fromOffset(x, 104)
	box.Size = UDim2.fromOffset(HALF, 112)
	local head = Widgets.createText(box, "Head", UDim2.new(1, -20, 0, 18), UDim2.fromOffset(12, 8), 16)
	head.TextXAlignment = Enum.TextXAlignment.Left
	head.TextColor3 = color
	head.Text = title
	for index, line in lines do
		local y = 8 + index * 25
		local icon = UiStyle.icon(box, line[1], line[2], 17, color)
		icon.Position = UDim2.fromOffset(12, y)
		local words = Widgets.createText(box, `Line{index}`, UDim2.new(1, -46, 0, 17), UDim2.fromOffset(37, y), 13.5)
		words.TextXAlignment = Enum.TextXAlignment.Left
		words.Text = line[3]
	end
end
addColumn("Kept", "You keep", 0, Colors.Green, UiStyle.Themes.Green, KEPT)
addColumn("Lost", "Starts again", HALF + 10, Colors.Orange, UiStyle.Themes.Red, LOST)

local start = Widgets.createButton(content, "Start", UDim2.fromOffset(INSIDE, 46), UDim2.fromOffset(0, 224), Colors.Accent, 20)

-- The way in, above the Yen in the Worlds menu.
local worlds = player:WaitForChild("PlayerGui"):WaitForChild("Menus"):WaitForChild("Levels"):WaitForChild("Body"):WaitForChild("Content")
local open = Widgets.createButton(worlds:WaitForChild("Tabs"), "Legacy", UDim2.fromOffset(118, 32), UDim2.new(0, 13, 1, -78), Colors.Accent, 15)
open.Text = "Legacy"
open.Activated:Connect(function()
	Menus.open("Legacy")
end)

local askedAt = -math.huge

local function refresh()
	local count = getNumber("Legacy")
	open.Visible = canStart() or count > 0
	open.Text = if count > 0 then `Legacy {count}` else "Legacy"
	local isDone = count >= Numbers.Most
	small.Text = if isDone then "The highest Legacy! You earn" elseif count > 0 then `Legacy {count} gives you {getBonus(count)}. The next one:` else "Start your journey again, and earn more for good:"
	big.Text = `{getBonus(if isDone then count else count + 1)} Yen`
	local since = os.clock() - askedAt
	if isDone then
		start.Text, start.BackgroundColor3 = "Finished", Colors.Grey
	elseif not canStart() then
		start.Text, start.BackgroundColor3 = `Unlock every stage first ({math.max(getNumber("Progress"), 1)}/{#Economy.Stages})`, Colors.Grey
	elseif player:GetAttribute("Carrying") then
		start.Text, start.BackgroundColor3 = "Finish your run first", Colors.Grey
	elseif since < SURE_TIME then
		start.Text = "Sure? Your Yen and worlds start again"
		start.BackgroundColor3 = if since < SURE_WAIT then Colors.Grey else Colors.Red
	else
		start.Text, start.BackgroundColor3 = `Start Legacy {count + 1}`, Colors.Accent
	end
end

start.Activated:Connect(function()
	if not canStart() or player:GetAttribute("Carrying") then
		return
	end
	local since = os.clock() - askedAt
	if since < SURE_WAIT then
		return
	elseif since < SURE_TIME then
		askedAt = -math.huge
		request:FireServer("Legacy")
	else
		askedAt = os.clock()
		task.delay(SURE_WAIT + 0.02, refresh)
		task.delay(SURE_TIME + 0.02, refresh)
	end
	refresh()
end)

----------------------------------------------------------------------
-- A short golden moment when one begins
----------------------------------------------------------------------
local gui = Instance.new("ScreenGui")
gui.Name = "LegacyMoment"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = true
gui.DisplayOrder = 55
gui.Enabled = false
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
gui.Parent = player:WaitForChild("PlayerGui")

local function celebrate(count: number)
	gui:ClearAllChildren()
	gui.Enabled = true
	local isCalm = GuiService.ReducedMotionEnabled
	local shade = Instance.new("Frame")
	shade.Size = UDim2.fromScale(1, 1)
	shade.BackgroundColor3 = Color3.fromRGB(16, 9, 2)
	shade.BackgroundTransparency = 1
	shade.BorderSizePixel = 0
	shade.Parent = gui
	local middle = Instance.new("CanvasGroup")
	middle.AnchorPoint = Vector2.new(0.5, 0.5)
	middle.Position = UDim2.fromScale(0.5, 0.46)
	middle.Size = UDim2.fromOffset(560, 420)
	middle.BackgroundTransparency = 1
	middle.GroupTransparency = 1
	middle.Parent = gui
	local light = UiStyle.addRays(middle, UDim2.fromScale(0.5, 0.5), 410, 12, 0.55, Colors.Yellow, Colors.Accent)
	local title = Widgets.createText(middle, "Title", UDim2.new(1, 0, 0, 72), UDim2.new(0, 0, 0.5, -66), 62)
	title.Text = `Legacy {count}`
	title.TextColor3 = Colors.Yellow
	title.ZIndex = 3
	local under = Widgets.createText(middle, "Under", UDim2.new(1, 0, 0, 30), UDim2.new(0, 0, 0.5, 14), 24)
	under.Text = `{getBonus(count)} Yen, for good`
	under.ZIndex = 3
	TweenService:Create(shade, TweenInfo.new(0.35), { BackgroundTransparency = 0.25 }):Play()
	TweenService:Create(middle, TweenInfo.new(0.35), { GroupTransparency = 0 }):Play()
	if not isCalm then
		UiStyle.pop(title)
		TweenService:Create(light, TweenInfo.new(3.6, Enum.EasingStyle.Linear), { Rotation = 50 }):Play()
	end
	task.wait(3)
	TweenService:Create(shade, TweenInfo.new(0.5), { BackgroundTransparency = 1 }):Play()
	TweenService:Create(middle, TweenInfo.new(0.5), { GroupTransparency = 1 }):Play()
	task.wait(0.5)
	gui.Enabled = false
	gui:ClearAllChildren()
end

local last = player:GetAttribute("Legacy") -- nothing until the save has loaded
player:GetAttributeChangedSignal("Legacy"):Connect(function()
	local count = player:GetAttribute("Legacy")
	if type(count) == "number" and type(last) == "number" and count > last then
		Menus.open(nil)
		task.spawn(celebrate, count)
	end
	last = count
end)
for _, name in { "Legacy", "Progress", "Carrying" } do
	player:GetAttributeChangedSignal(name):Connect(refresh)
end
Menus.onChanged(function(name)
	if name == "Legacy" or name == "Levels" then
		askedAt = -math.huge
		refresh()
	end
end)
refresh()
