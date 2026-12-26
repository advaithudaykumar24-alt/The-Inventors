--!strict
-- The style meter on the right: the rank of this run, the flow bar, and the moves of the combo that goes on.
-- Simulation/Parkour counts everything, and CarryService pays for the rank. Display only.
-- It also switches on the setting "Easy parkour", with which moves start by themselves.

local Players = game:GetService("Players")
local GuiService = game:GetService("GuiService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Display = require(Shared:WaitForChild("Display"))
local Parkour = require(Shared:WaitForChild("Simulation"):WaitForChild("Parkour")) :: any
local UiStyle = require(Shared:WaitForChild("UiStyle"))
local Menus = require(script.Parent:WaitForChild("Menus"))
local Settings = require(script.Parent:WaitForChild("Settings"))
local TravelScreen = require(script.Parent:WaitForChild("TravelScreen"))
local Widgets = require(script.Parent:WaitForChild("Widgets"))

local Colors = UiStyle.Colors
local WHITE = Colors.White

local SIZE = Vector2.new(210, 196)
local FULL_HEIGHT, SMALLEST = 640, 0.66 -- it gets smaller in windows that aren't this high
local LINES = 4 -- moves that are shown at once
local LINE = 21 -- pixels from one to the next
local STAYS = 3 -- seconds that the meter stays when nothing happens
local FULL = 99.5 -- flow that is enough for a burst

-- The two colours of each rank, from the top of its letter to the bottom, and a word for it.
type Look = { Word: string, Top: Color3, Bottom: Color3 }
local RANKS: { Look } = {
	{ Word = "Rookie", Top = Color3.fromHex("e8ecff"), Bottom = Color3.fromHex("8f9ac0") },
	{ Word = "Swift", Top = Color3.fromHex("c8ff9a"), Bottom = Color3.fromHex("4fc36a") },
	{ Word = "Sharp", Top = Color3.fromHex("a8e4ff"), Bottom = Color3.fromHex("3f7fe0") },
	{ Word = "Master", Top = Color3.fromHex("ffe27a"), Bottom = Color3.fromHex("f0823a") },
	{ Word = "Legend", Top = Color3.fromHex("ffd27a"), Bottom = Color3.fromHex("ff3f7c") },
}
local FLOW_LOW, FLOW_HIGH, FLOW_BURST = Color3.fromHex("54beff"), Color3.fromHex("ffbe38"), Color3.fromHex("ff5c74")

local player = Players.LocalPlayer
local display = Display.of(player) :: Folder

local gui = Instance.new("ScreenGui")
gui.Name = "ParkourHud"
gui.ResetOnSpawn = false
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling

local meter = Instance.new("CanvasGroup")
meter.Name = "Style"
meter.AnchorPoint = Vector2.new(1, 0)
meter.Size = UDim2.fromOffset(SIZE.X, SIZE.Y)
meter.BackgroundTransparency = 1
meter.GroupTransparency = 1
meter.Visible = false
local scale = Instance.new("UIScale")
scale.Parent = meter
meter.Parent = gui

local function addText(name: string, size: UDim2, position: UDim2, textSize: number, outline: number): TextLabel
	local label = Instance.new("TextLabel")
	label.Name = name
	label.Size = size
	label.Position = position
	label.BackgroundTransparency = 1
	label.TextSize = textSize
	label.TextXAlignment = Enum.TextXAlignment.Right
	UiStyle.text(label, outline)
	label.Parent = meter
	return label
end

----------------------------------------------------------------------
-- The rank
----------------------------------------------------------------------
local letter = addText("Rank", UDim2.fromOffset(64, 64), UDim2.new(1, -70, 0, 0), 66, 4)
letter.TextXAlignment = Enum.TextXAlignment.Center
letter.Rotation = -7
local letterColor = Instance.new("UIGradient")
letterColor.Rotation = 90
letterColor.Parent = letter
local letterScale = Instance.new("UIScale")
letterScale.Parent = letter
local word = addText("Word", UDim2.fromOffset(120, 24), UDim2.new(1, -194, 0, 13), 23, 2.5)
local bonus = addText("Bonus", UDim2.fromOffset(120, 16), UDim2.new(1, -194, 0, 37), 14, 2)
bonus.TextColor3 = Colors.Yellow

----------------------------------------------------------------------
-- The flow bar
----------------------------------------------------------------------
local track = Instance.new("Frame")
track.Name = "Flow"
track.Size = UDim2.fromOffset(SIZE.X - 16, 17)
track.Position = UDim2.fromOffset(8, 70)
UiStyle.box(track, Colors.Dark, 8, 2.5)
UiStyle.leaf(track, 9, 3)
track.Parent = meter
local fill = Instance.new("Frame")
fill.Name = "Fill"
fill.AnchorPoint = Vector2.new(1, 0)
fill.Position = UDim2.fromScale(1, 0)
fill.Size = UDim2.fromScale(0, 1)
fill.BorderSizePixel = 0
fill.BackgroundColor3 = FLOW_LOW
UiStyle.leaf(fill, 9, 3)
local shine = Instance.new("UIGradient") -- slanted lines that run along it
shine.Rotation = 24
shine.TileMode = Enum.GradientTileMode.Repeat
shine.Scale = 0.16
shine.Color = ColorSequence.new({
	ColorSequenceKeypoint.new(0, WHITE),
	ColorSequenceKeypoint.new(0.5, WHITE),
	ColorSequenceKeypoint.new(0.52, Color3.fromRGB(206, 206, 206)),
	ColorSequenceKeypoint.new(0.98, Color3.fromRGB(206, 206, 206)),
	ColorSequenceKeypoint.new(1, WHITE),
})
shine.Parent = fill
fill.Parent = track
local flowText = Instance.new("TextLabel")
flowText.Name = "FlowText"
flowText.Size = UDim2.new(1, -16, 1, 0)
flowText.Position = UDim2.fromOffset(8, 0)
flowText.BackgroundTransparency = 1
flowText.TextSize = 13
flowText.TextXAlignment = Enum.TextXAlignment.Left
flowText.ZIndex = 3
UiStyle.text(flowText, 1.8)
flowText.Parent = track

----------------------------------------------------------------------
-- The combo
----------------------------------------------------------------------
local times = addText("Times", UDim2.fromOffset(100, 28), UDim2.new(1, -104, 0, 90), 27, 3)
times.TextColor3 = Colors.Yellow
local timesScale = Instance.new("UIScale")
timesScale.Parent = times
local points = addText("Points", UDim2.fromOffset(100, 24), UDim2.new(1, -196, 0, 93), 19, 2.5)
points.TextXAlignment = Enum.TextXAlignment.Left

type Line = { Label: TextLabel, Until: number, Place: number }
local lines: { Line } = {}

local function placeLine(line: Line, place: number, isNew: boolean)
	line.Place = place
	local to = UDim2.new(1, -SIZE.X + 8, 0, 119 + (place - 1) * LINE)
	if isNew and not GuiService.ReducedMotionEnabled then
		line.Label.Position = to + UDim2.fromOffset(60, 0)
		line.Label.TextTransparency = 1
	elseif isNew then
		line.Label.Position = to
	end
	local fades = if place > LINES then 1 else (place - 1) * 0.2
	TweenService:Create(line.Label, TweenInfo.new(0.16, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Position = to, TextTransparency = fades }):Play()
end

local function addLine(text: string, color: Color3)
	local label = addText("Move", UDim2.fromOffset(SIZE.X - 16, LINE), UDim2.new(), 18, 2.2)
	label.RichText = true
	label.TextColor3 = color
	label.Text = text
	table.insert(lines, 1, { Label = label, Until = os.clock() + STAYS, Place = 1 })
	for place = #lines, 1, -1 do
		if place > LINES then
			lines[place].Label:Destroy()
			table.remove(lines, place)
		else
			placeLine(lines[place], place, place == 1)
		end
	end
end

local function clearLines()
	for _, line in lines do
		line.Label:Destroy()
	end
	table.clear(lines)
end

local function pop(target: UIScale, size: number)
	if not GuiService.ReducedMotionEnabled then
		target.Scale = size
		TweenService:Create(target, TweenInfo.new(0.22, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
	end
end

----------------------------------------------------------------------
-- Showing it
----------------------------------------------------------------------
local function place()
	local screen = gui.AbsoluteSize
	local size = math.clamp(screen.Y / FULL_HEIGHT, SMALLEST, 1)
	scale.Scale = size
	-- Phones have buttons in the lower half, and computers the player list at the top.
	local isPhone = UserInputService.PreferredInput == Enum.PreferredInput.Touch and screen.Y < 500
	meter.Position = if isPhone then UDim2.new(1, -8, 0, 8) else UDim2.new(1, -14, 0.36, 0)
end
gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(place)
UserInputService:GetPropertyChangedSignal("PreferredInput"):Connect(place)
place()
gui.Parent = player:WaitForChild("PlayerGui")

local shownRank, shownWord = 0, ""
local lastMove, lastPoints, lastCount, lastScore = 0, 0, 0, 0
local activeUntil = 0
local person: Humanoid? = nil

local function showRank(rank: number)
	local look, rule = RANKS[rank], Parkour.Ranks[rank]
	letter.Text = rule.Name
	letterColor.Color = ColorSequence.new(look.Top, look.Bottom)
	word.Text = look.Word
	word.TextColor3 = look.Top
	shownWord = if rule.Bonus > 0 then `+{math.round(rule.Bonus * 100)}% Yen` else "Do moves for Yen!"
	bonus.Text = shownWord
	if rank > shownRank and shownRank > 0 then
		pop(letterScale, 1.9)
	end
	shownRank = rank
end
showRank(1)

local function showCombo(state: any, now: number)
	local count, at, worth = state.Combo.X, state.Combo.Y, state.Combo.Z
	if count > 0 and at > lastMove + 0.02 then
		local reward = Parkour.Rewards[state.Last]
		local gained = if count > lastCount and worth > lastPoints then worth - lastPoints else worth
		if count == 1 then
			clearLines()
			gained = worth
		end
		if reward then
			local isBig = reward.Points >= 90
			addLine(`{reward.Name}  <font color="#{Colors.Yellow:ToHex()}">+{gained}</font>`, if isBig then FLOW_HIGH else WHITE)
		end
		pop(timesScale, 1.35)
		lastMove, lastPoints, lastCount = at, worth, count
		activeUntil = now + STAYS
	elseif count == 0 and lastCount > 0 then
		if state.Score > lastScore then
			if lastCount >= 3 then
				addLine(`Combo!  <font color="#{Colors.Yellow:ToHex()}">+{state.Score - lastScore}</font>`, Colors.Green)
			end
		else
			clearLines()
			addLine("Combo lost!", Colors.Red)
		end
		lastPoints, lastCount = 0, 0
		activeUntil = now + STAYS
	end
	lastScore = state.Score
	local isOn = lastCount >= 2
	times.Visible, points.Visible = isOn, isOn
	if isOn then
		times.Text = string.format("x%.1f", Parkour.getMultiplier(lastCount)):gsub("%.0$", "")
		points.Text = Widgets.shortNumber(lastPoints)
	end
end

local dashKey = "Q"
local function updateKey()
	local input = UserInputService.PreferredInput
	dashKey = if input == Enum.PreferredInput.Touch then "tap Dash" elseif input == Enum.PreferredInput.Gamepad then "press R2" else "press Q"
end
UserInputService:GetPropertyChangedSignal("PreferredInput"):Connect(updateKey)
updateKey()

local shownFlow = 0
local function showFlow(flow: Vector3, now: number, deltaTime: number)
	local isBurst, isFull = now < flow.Z, flow.X >= FULL
	shownFlow += (flow.X / 100 - shownFlow) * (1 - math.exp(-deltaTime * 14))
	fill.Size = UDim2.fromScale(math.clamp(shownFlow, 0, 1), 1)
	fill.Visible = shownFlow > 0.03
	local color = if isBurst then FLOW_BURST else FLOW_LOW:Lerp(FLOW_HIGH, math.clamp((flow.X - 45) / 35, 0, 1))
	if isFull and not isBurst then
		color = color:Lerp(WHITE, 0.3 + 0.3 * math.sin(os.clock() * 9))
	end
	fill.BackgroundColor3 = color
	flowText.Text = if isBurst then "BURST!" elseif isFull then `FULL: {dashKey}!` else "FLOW"
	if not GuiService.ReducedMotionEnabled then
		shine.Offset = Vector2.new(-os.clock() * (0.2 + shownFlow * 0.9) % 1 * shine.Scale, 0)
	end
end

RunService.PreRender:Connect(function(deltaTime)
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if humanoid ~= person then
		person = humanoid
		lastMove, lastPoints, lastCount, lastScore = 0, 0, 0, 0
		clearLines()
	end
	local now = os.clock()
	local isRun = player:GetAttribute("Carrying") == true
	if humanoid then
		local state = Parkour.look(humanoid)
		showCombo(state, now)
		showFlow(state.Flow, time(), deltaTime)
		local from = display:GetAttribute("StyleFrom")
		if isRun and type(from) == "number" then
			local rank = Parkour.getRank(state.Score + state.Combo.Z - from)
			if rank ~= shownRank then
				showRank(rank)
			end
		elseif shownRank ~= 1 then
			showRank(1)
		end
		if state.Flow.X > 45 then
			activeUntil = math.max(activeUntil, now + 0.6)
		end
	end
	local hasStyle = isRun and not display:GetAttribute("RescueTime") -- the squad's boxes don't pay
	letter.Visible, word.Visible, bonus.Visible = hasStyle, hasStyle, hasStyle
	for index = #lines, 1, -1 do
		local line = lines[index]
		if now > line.Until then
			line.Label.TextTransparency = math.min(line.Label.TextTransparency + deltaTime * 4, 1)
			if line.Label.TextTransparency >= 1 then
				line.Label:Destroy()
				table.remove(lines, index)
			end
		end
	end

	local isShown = (isRun or now < activeUntil) and Parkour.isAllowed(player) and Menus.getOpen() == nil and not TravelScreen.isUp()
	local faded = math.clamp(meter.GroupTransparency + (if isShown then -8 else 4) * deltaTime, 0, 1)
	if faded ~= meter.GroupTransparency then
		meter.GroupTransparency = faded
		meter.Visible = faded < 1
	end
end)

----------------------------------------------------------------------
-- Moves that start by themselves
----------------------------------------------------------------------
-- The server makes this once its map is built, so a slow start needs a long wait.
local context = player:WaitForChild("GameplayContext", 600) :: InputContext
local action = context:WaitForChild("AutoParkourAction") :: InputAction
local switch = Instance.new("InputBinding")
switch.Name = "Setting"
switch.Type = Enum.InputBindingType.Scriptable
switch.Parent = action
RunService.PreRender:Connect(function()
	local wanted = Settings.get("EasyParkour")
	if action:GetState() ~= wanted then
		switch:Fire(wanted)
	end
end)
