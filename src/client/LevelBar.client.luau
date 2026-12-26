--!strict
-- The player's level: a bar above the Yen that fills up with XP, a small celebration for every new level, and the menu
-- that a tap on it opens. PlayerData counts the XP, and Shared/Levels has the rules.

local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Levels = require(Shared:WaitForChild("Levels"))
local UiStyle = require(Shared:WaitForChild("UiStyle"))
local Chime = require(script.Parent:WaitForChild("Chime"))
local Column = require(script.Parent:WaitForChild("Column"))
local Dock = require(script.Parent:WaitForChild("Dock"))
local Menus = require(script.Parent:WaitForChild("Menus"))
local Settings = require(script.Parent:WaitForChild("Settings"))
local TravelScreen = require(script.Parent:WaitForChild("TravelScreen"))
local Widgets = require(script.Parent:WaitForChild("Widgets"))

local player = Players.LocalPlayer
local Colors = UiStyle.Colors
local Numbers = Config.PlayerLevels
local BLUE, GREEN = Color3.fromRGB(70, 150, 255), Color3.fromRGB(110, 240, 190)

local BAR = Vector2.new(190, 15) -- pixels, the widest
local FILL_TIME = 0.5 -- seconds
local GAIN_TIME, PARTY_TIME = 1.6, 3.2 -- seconds that the words stay
local WIDE, HIGH = 412, 269 -- pixels, the inside of the menu

local request = Shared:WaitForChild("Request") :: RemoteEvent
local progress = player:WaitForChild("Progress")
local xpValue = progress:WaitForChild("XP") :: IntValue
local levelValue = player:WaitForChild("leaderstats"):WaitForChild("Level") :: IntValue

local function isCalm(): boolean
	return Settings.get("LowGraphics") or GuiService.ReducedMotionEnabled
end

local function getShare(level: number, xp: number): number
	local needed = Levels.getNeeded(level)
	return if needed then math.clamp(xp / needed, 0, 1) else 1
end

local function addFill(track: Frame): Frame
	local fill = Instance.new("Frame")
	fill.Name = "Fill"
	fill.BackgroundColor3 = Colors.White
	fill.BorderSizePixel = 0
	fill.Size = UDim2.fromScale(0, 1)
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0.5, 0)
	corner.Parent = fill
	local shade = Instance.new("UIGradient")
	shade.Color = ColorSequence.new(BLUE, GREEN)
	shade.Parent = fill
	fill.Parent = track
	return fill
end

local function addTrack(parent: Instance): Frame
	local track = Instance.new("Frame")
	track.Name = "Track"
	track.BackgroundColor3 = Color3.fromRGB(12, 14, 24)
	track.BackgroundTransparency = 0.2
	track.BorderSizePixel = 0
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0.5, 0)
	corner.Parent = track
	local rim = Instance.new("UIStroke")
	rim.Color = Colors.Outline
	rim.Thickness = 2
	rim.Parent = track
	track.Parent = parent
	return track
end

-- The bar -----------------------------------------------------------------------------------------------------------

local yen = Dock.Yen
local above = yen.Parent :: Frame -- the whole screen, so places in it are the same as for the Yen
local button = Instance.new("TextButton") -- also over the Yen, because the bar alone is too low for a finger
button.Name = "LevelButton"
button.Text = ""
button.BackgroundTransparency = 1
button.ZIndex = 3
button.Parent = above
local track = addTrack(button)
local fill = addFill(track)
local label = Widgets.createText(track, "Level", UDim2.new(1, 0, 1, 6), UDim2.fromOffset(0, -3), 15)
label.ZIndex = 4
-- Words above the bar.
local words = Widgets.createText(button, "Words", UDim2.fromOffset(BAR.X + 60, 20), UDim2.fromOffset(0, -24), 17)
words.TextColor3 = GREEN
words.Visible = false

local function place()
	local size = yen.Size
	local width = math.min(size.X.Offset, BAR.X)
	button.AnchorPoint = yen.AnchorPoint
	button.Position = yen.Position
	button.Size = UDim2.fromOffset(width, size.Y.Offset + BAR.Y + 3)
	track.Size = UDim2.fromOffset(width, BAR.Y)
	words.Position = UDim2.new(0.5, -(BAR.X + 60) / 2, 0, -24)
end
yen:GetPropertyChangedSignal("Position"):Connect(place)
yen:GetPropertyChangedSignal("Size"):Connect(place)
place()

local gui = player:WaitForChild("PlayerGui")
-- The cards of new heroes take the place of the bar.
local function hasCards(): boolean
	local cards = gui:FindFirstChild("HeroReveal")
	local moment = cards and cards:GetAttribute("Moment")
	return moment ~= nil and moment ~= "Away"
end

local isLoaded = false
local function showButton()
	button.Visible = isLoaded and yen.Visible and not hasCards()
end
yen:GetPropertyChangedSignal("Visible"):Connect(showButton)
task.spawn(function()
	gui:WaitForChild("HeroReveal"):GetAttributeChangedSignal("Moment"):Connect(showButton)
end)

local function canSee(): boolean
	local screen = above.Parent :: ScreenGui
	return button.Visible and above.Visible and screen.Enabled and not TravelScreen.isUp()
end

local latest = 0
local function say(text: string, seconds: number, color: Color3)
	latest += 1
	local mine = latest
	words.Text, words.TextColor3 = text, color
	words.Visible = true
	UiStyle.pop(words)
	task.delay(seconds, function()
		if latest == mine then
			words.Visible = false
		end
	end)
end

local function party(from: number, to: number)
	local bonus = `+{math.round(Numbers.Yen * (to - from) * 100)}% Yen`
	local golden = Levels.countGolden(from, to)
	if golden > 0 then
		bonus ..= if golden == 1 then " and a golden box!" else ` and {golden} golden boxes!`
	end
	say(`Level {to}! {bonus}`, PARTY_TIME, Colors.Yellow)
	UiStyle.pop(track)
	Chime.play("RelicTaDah")
	if not isCalm() then
		local rays = UiStyle.addRays(button, UDim2.new(0.5, 0, 0, BAR.Y / 2), 170, 7, 0.7, Color3.fromRGB(255, 236, 150), Color3.fromRGB(255, 170, 60))
		rays.ZIndex = 0
		local grow = Instance.new("UIScale")
		grow.Scale = 0.3
		grow.Parent = rays
		TweenService:Create(grow, TweenInfo.new(0.5, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
		TweenService:Create(rays, TweenInfo.new(PARTY_TIME, Enum.EasingStyle.Linear), { Rotation = 90 }):Play()
		task.delay(PARTY_TIME - 0.4, function()
			TweenService:Create(grow, TweenInfo.new(0.4, Enum.EasingStyle.Back, Enum.EasingDirection.In), { Scale = 0 }):Play()
			task.wait(0.4)
			rays:Destroy()
		end)
	end
end

local shownLevel, shownXP = 1, 0
local function fillTo(share: number)
	local size = UDim2.fromScale(share, 1)
	if isCalm() then
		fill.Size = size
	else
		local tween = TweenService:Create(fill, TweenInfo.new(FILL_TIME, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Size = size })
		tween:Play()
		tween.Completed:Wait()
	end
end

local isPlaying = false
-- Shows what has changed, once the player can see it.
local function catchUp()
	if isPlaying or not isLoaded then
		return
	end
	isPlaying = true
	while shownLevel ~= levelValue.Value or shownXP ~= xpValue.Value do
		while not canSee() do
			task.wait(0.2)
		end
		task.wait(0.1) -- both values arrive one after the other
		local level, xp = levelValue.Value, xpValue.Value
		local before = shownLevel
		local gained = xp - shownXP
		for passed = before, level - 1 do
			gained += Levels.getNeeded(passed) or 0
		end
		shownLevel, shownXP = level, xp
		if level > before then
			fillTo(1)
			label.Text = `Level {level}`
			party(before, level)
			fill.Size = UDim2.fromScale(0, 1)
		else
			label.Text = `Level {level}`
			if gained > 0 then
				say(`+{gained} XP`, GAIN_TIME, GREEN)
			end
		end
		fillTo(getShare(level, xp))
	end
	isPlaying = false
end

-- The menu ----------------------------------------------------------------------------------------------------------

local content = Menus.create("Level", "Level", Vector2.new(WIDE + 28, HIGH + 71))
local big = Widgets.createText(content, "Big", UDim2.fromOffset(200, 28), UDim2.fromOffset(0, 0), 26)
big.TextXAlignment = Enum.TextXAlignment.Left
local bonus = Widgets.createText(content, "Bonus", UDim2.fromOffset(200, 20), UDim2.fromOffset(WIDE - 200, 6), 17)
bonus.TextXAlignment = Enum.TextXAlignment.Right
bonus.TextColor3 = Colors.Yellow
local wide = addTrack(content)
wide.Position, wide.Size = UDim2.fromOffset(0, 34), UDim2.fromOffset(WIDE, 16)
local wideFill = addFill(wide)
local count = Widgets.createText(wide, "Count", UDim2.new(1, 0, 1, 2), UDim2.fromOffset(0, -1), 13)
count.ZIndex = 4
local nextBox = Widgets.createText(content, "NextBox", UDim2.fromOffset(WIDE, 16), UDim2.fromOffset(0, 57), 13)
nextBox.TextXAlignment = Enum.TextXAlignment.Left
nextBox.TextColor3 = Colors.Soft

local XP = Numbers.XP
local WAYS = {
	{ "Finish a run", `+{XP.Run}` },
	{ "Each hero in it", `+{XP.Hero}` },
	{ "Find a new hero", `+{Numbers.NewHero.Rare} to {Numbers.NewHero.Arcane}` },
	{ "Squad clears a stage", `+{XP.Cleared}` },
	{ "Open a box", `+{XP.Opened}` },
	{ "Finish a mission", `+{XP.Mission}` },
}
for index, way in WAYS do
	local width = (WIDE - 8) / 2
	local x, y = (index - 1) % 2 * (width + 8), 82 + (index - 1) // 2 * 42
	local box = Column.addBox(content, `Way{index}`, UDim2.fromOffset(width, 36), UDim2.fromOffset(x, y), BLUE)
	local text = Widgets.createText(box, "Text", UDim2.new(1, -92, 0, 16), UDim2.fromOffset(10, 10), 13)
	text.TextXAlignment = Enum.TextXAlignment.Left
	text.Text = way[1]
	local amount = Widgets.createText(box, "Amount", UDim2.fromOffset(74, 16), UDim2.new(1, -83, 0, 10), 13.5)
	amount.TextXAlignment = Enum.TextXAlignment.Right
	amount.TextColor3 = GREEN
	amount.Text = way[2]
end
local again = Widgets.createButton(content, "Replay", UDim2.fromOffset(WIDE, 40), UDim2.fromOffset(0, 216), Colors.Blue, 16)
again.Text = "Play the tutorial again"
again.Activated:Connect(function()
	request:FireServer("Tutorial", "Replay")
	Menus.open(nil)
end)

local function showMenu()
	local level, xp = levelValue.Value, xpValue.Value
	local needed = Levels.getNeeded(level)
	big.Text = `Level {level}`
	bonus.Text = `+{math.round((Levels.getYen(level) - 1) * 100)}% Yen from everything`
	wideFill.Size = UDim2.fromScale(getShare(level, xp), 1)
	count.Text = if needed then `{xp} / {needed} XP` else "Highest level!"
	local goal = (level // Numbers.GoldenEvery + 1) * Numbers.GoldenEvery
	nextBox.Text = if goal <= Numbers.Most then `Every level: +{math.round(Numbers.Yen * 100)}% Yen. Golden box at level {goal}!` else "You have it all."
	local tutorial = progress:FindFirstChild("Tutorial")
	again.Visible = not (tutorial and tutorial:IsA("StringValue") and tutorial.Value ~= "")
end
Menus.onChanged(function(name)
	if name == "Level" then
		showMenu()
	end
end)
button.Activated:Connect(function()
	Menus.toggle("Level")
end)

-- The level only counts once the save has loaded. The Yen are the sign for that.
while player:GetAttribute("Yen") == nil do
	player:GetAttributeChangedSignal("Yen"):Wait()
end
task.wait(0.5)
shownLevel, shownXP = levelValue.Value, xpValue.Value
label.Text = `Level {shownLevel}`
fill.Size = UDim2.fromScale(getShare(shownLevel, shownXP), 1)
isLoaded = true
showButton()

local function onChanged()
	if Menus.getOpen() == "Level" then
		showMenu()
	end
	catchUp()
end
levelValue.Changed:Connect(onChanged)
xpValue.Changed:Connect(onChanged)
onChanged()
