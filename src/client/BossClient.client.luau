--!strict
-- The chase of the Lantern Maw on the player's screen: the monster behind them, a bar that says how close it is, a
-- glow at the edges of the screen, and its bite. Server/BossChase decides where it is and whether it catches them.
-- While only the hero squad runs, it chases the squad. That is only for show.
--
-- In low graphics it has no smoke and no light. With reduced motion it glides, and nothing flashes or shuts.

local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Display = require(Shared:WaitForChild("Display"))
local Shurikens = require(Shared:WaitForChild("Simulation"):WaitForChild("Shurikens"))
local UiStyle = require(Shared:WaitForChild("UiStyle"))
local VillageData = require(Shared:WaitForChild("VillageData"))
local LanternMaw = require(script.Parent:WaitForChild("LanternMaw"))
local Settings = require(script.Parent:WaitForChild("Settings"))
local SquadRun = require(script.Parent:WaitForChild("SquadRun"))

local Colors = UiStyle.Colors
local Numbers = Config.Boss
if not Numbers.On then
	return
end
local player = Players.LocalPlayer
local display = Display.of(player) :: Folder

local SIZE = 1.15
local BELOW = -10 -- studs from the height of the start to where it stands: between the houses, with its head above them
local SQUAD_GAP = 34 -- studs behind the last hero of a squad
local RISE_TIME, SINK_TIME = 1.4, 1.1 -- seconds to come up out of the street, and to go back
local DEEP = 46 -- how far below that is
local NEAR, FAR = 14, 44 -- studs: with less than NEAR it is as dangerous as it gets
local CAMERA_ROOM = 22 -- studs around it where the camera could be inside
local BAR_WIDE = 236
local BAR_TOP, EVENT_ROOM = 94, 42 -- below the stack panel, and below the banner of an event
local TEETH = 9 -- in each row on the screen
local BITE_SHUT, BITE_HOLD, BITE_OPEN = 0.16, 0.22, 0.4 -- seconds

----------------------------------------------------------------------
-- What is on the screen
----------------------------------------------------------------------
local gui = Instance.new("ScreenGui")
gui.Name = "BossHud"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = true
gui.DisplayOrder = -1 -- under everything else

local edges: { Frame } = {}
for _, side in { { X = 0, Turn = 0 }, { X = 1, Turn = 180 } } do
	local edge = Instance.new("Frame")
	edge.Name = "Edge"
	edge.AnchorPoint = Vector2.new(side.X, 0)
	edge.Position = UDim2.fromScale(side.X, 0)
	edge.Size = UDim2.fromScale(0.2, 1)
	edge.BackgroundColor3 = Color3.fromRGB(255, 62, 24)
	edge.BackgroundTransparency = 1
	edge.BorderSizePixel = 0
	local fade = Instance.new("UIGradient")
	fade.Rotation = side.Turn
	fade.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.4, 0.62), NumberSequenceKeypoint.new(1, 1) })
	fade.Parent = edge
	edge.Parent = gui
	table.insert(edges, edge)
end
gui.Parent = player:WaitForChild("PlayerGui")

local barGui = Instance.new("ScreenGui")
barGui.Name = "BossBar"
barGui.ResetOnSpawn = false
local bar = Instance.new("Frame")
bar.Name = "Bar"
bar.AnchorPoint = Vector2.new(0.5, 0)
bar.Position = UDim2.new(0.5, 0, 0, BAR_TOP)
bar.Size = UDim2.fromOffset(BAR_WIDE, 14)
bar.Visible = false
UiStyle.box(bar, Colors.Dark, 8, 2)
bar.Parent = barGui
local fill = Instance.new("Frame")
fill.Name = "Fill"
fill.BorderSizePixel = 0
local corner = Instance.new("UICorner")
corner.CornerRadius = UDim.new(0, 8)
corner.Parent = fill
fill.Parent = bar
local function addSign(icon: string, sign: string, color: Color3): Frame
	local plate = Instance.new("Frame")
	plate.AnchorPoint = Vector2.new(0.5, 0.5)
	plate.Size = UDim2.fromOffset(28, 28)
	plate.ZIndex = 3
	UiStyle.box(plate, color, 14, 2)
	UiStyle.round(plate)
	plate.Parent = bar
	local symbol = UiStyle.icon(plate, icon, sign, 17)
	symbol.AnchorPoint = Vector2.new(0.5, 0.5)
	symbol.Position = UDim2.fromScale(0.5, 0.5)
	symbol.ZIndex = 4
	return plate
end
local runner = addSign("person-running", "走", Colors.Blue)
runner.Position = UDim2.fromScale(1, 0.5)
-- The monster itself, as a small round face with an eye and teeth.
local face = Instance.new("Frame")
face.Name = "Face"
face.AnchorPoint = Vector2.new(0.5, 0.5)
face.Size = UDim2.fromOffset(34, 34)
face.ZIndex = 5
UiStyle.box(face, Colors.Orange, 17, 2.5)
UiStyle.round(face)
face.Parent = bar
local function addPiece(name: string, size: Vector2, x: number, y: number, color: Color3, turn: number, isRound: boolean)
	local piece = Instance.new("Frame")
	piece.Name = name
	piece.AnchorPoint = Vector2.new(0.5, 0.5)
	piece.Size = UDim2.fromOffset(size.X, size.Y)
	piece.Position = UDim2.fromScale(x, y)
	piece.BackgroundColor3 = color
	piece.BorderSizePixel = 0
	piece.Rotation = turn
	piece.ZIndex = 6
	if isRound then
		local round = Instance.new("UICorner")
		round.CornerRadius = UDim.new(0.5, 0)
		round.Parent = piece
	end
	piece.Parent = face
end
addPiece("Eye", Vector2.new(12, 10), 0.36, 0.34, Colors.White, 0, true)
addPiece("Pupil", Vector2.new(4, 8), 0.4, 0.36, Colors.Outline, 0, true)
addPiece("Stitch", Vector2.new(9, 2), 0.7, 0.34, Colors.Outline, 40, false)
addPiece("Stitch", Vector2.new(9, 2), 0.7, 0.34, Colors.Outline, -40, false)
addPiece("Mouth", Vector2.new(22, 9), 0.5, 0.68, Colors.Outline, 0, true)
for index = -1, 1 do
	addPiece("Tooth", Vector2.new(4, 4), 0.5 + index * 0.17, 0.6, Colors.White, 45, false)
end

local title = Instance.new("TextLabel")
title.Name = "Title"
title.AnchorPoint = Vector2.new(0.5, 0.5)
title.Position = UDim2.fromScale(0.5, 0.36)
title.Size = UDim2.fromOffset(520, 46)
title.BackgroundTransparency = 1
title.TextSize = 38
title.Visible = false
UiStyle.text(title, 3)
title.TextColor3 = Colors.Orange
title.Text = "The Lantern Maw is awake!"
title.Parent = barGui
local under = Instance.new("TextLabel")
under.Name = "Under"
under.AnchorPoint = Vector2.new(0.5, 0)
under.Position = UDim2.new(0.5, 0, 1, 0)
under.Size = UDim2.fromOffset(520, 26)
under.BackgroundTransparency = 1
under.TextSize = 21
UiStyle.text(under, 2)
under.Text = "Keep moving!"
under.Parent = title
barGui.Parent = player:WaitForChild("PlayerGui")

----------------------------------------------------------------------
-- The bite: two rows of teeth that shut over the screen
----------------------------------------------------------------------
local jawGui = Instance.new("ScreenGui")
jawGui.Name = "BossBite"
jawGui.ResetOnSpawn = false
jawGui.IgnoreGuiInset = true
jawGui.DisplayOrder = 60
jawGui.Enabled = false
local jaws: { Frame } = {}
for _, isUpper in { true, false } do
	local jaw = Instance.new("Frame")
	jaw.Name = if isUpper then "Upper" else "Lower"
	jaw.AnchorPoint = Vector2.new(0, if isUpper then 1 else 0)
	jaw.Size = UDim2.fromScale(1, 0.62)
	jaw.BackgroundColor3 = Color3.fromRGB(20, 8, 14)
	jaw.BorderSizePixel = 0
	for index = 0, TEETH - 1 do
		local tooth = Instance.new("Frame")
		tooth.Name = "Tooth"
		tooth.AnchorPoint = Vector2.new(0.5, 0.5)
		tooth.Position = UDim2.fromScale((index + (if isUpper then 0.5 else 0)) / (TEETH - 0.5), if isUpper then 1 else 0)
		tooth.Size = UDim2.fromScale(0.078, 0.078)
		tooth.SizeConstraint = Enum.SizeConstraint.RelativeXX
		tooth.Rotation = 45
		tooth.BackgroundColor3 = Color3.fromRGB(255, 238, 206)
		tooth.BorderSizePixel = 0
		tooth.ZIndex = if isUpper then 2 else 1
		local ink = Instance.new("UIStroke")
		ink.Color = Color3.fromRGB(20, 8, 14)
		ink.Thickness = 4
		ink.Parent = tooth
		tooth.Parent = jaw
	end
	-- The gum covers the other half of each square, so only a triangle is left.
	local gum = Instance.new("Frame")
	gum.Name = "Gum"
	gum.Size = UDim2.fromScale(1, 1)
	gum.BackgroundColor3 = jaw.BackgroundColor3
	gum.BorderSizePixel = 0
	gum.ZIndex = 3
	gum.Parent = jaw
	local edge = Instance.new("Frame")
	edge.Name = "Edge"
	edge.AnchorPoint = Vector2.new(0, if isUpper then 1 else 0)
	edge.Position = UDim2.fromScale(0, if isUpper then 1 else 0)
	edge.Size = UDim2.new(1, 0, 0.05, 0)
	edge.BackgroundColor3 = Color3.fromRGB(150, 28, 38)
	edge.BorderSizePixel = 0
	edge.ZIndex = 4
	edge.Parent = jaw
	jaw.Parent = jawGui
	table.insert(jaws, jaw)
end
jawGui.Parent = player:WaitForChild("PlayerGui")

local bites = 0
local function bite()
	bites += 1
	local mine = bites
	local isCalm = GuiService.ReducedMotionEnabled
	local function move(shut: boolean, time: number, style: Enum.EasingStyle)
		for index, jaw in jaws do
			local away = if index == 1 then UDim2.fromScale(0, -0.1) else UDim2.fromScale(0, 1.1)
			TweenService:Create(jaw, TweenInfo.new(time, style, if shut then Enum.EasingDirection.In else Enum.EasingDirection.Out), {
				Position = if shut then UDim2.fromScale(0, 0.5) else away,
				BackgroundTransparency = 0,
			}):Play()
		end
	end
	for index, jaw in jaws do
		jaw.Position = if isCalm then UDim2.fromScale(0, 0.5) elseif index == 1 then UDim2.fromScale(0, -0.1) else UDim2.fromScale(0, 1.1)
	end
	jawGui.Enabled = true
	if isCalm then
		task.wait(BITE_SHUT + BITE_HOLD) -- only dark for a moment
	else
		move(true, BITE_SHUT, Enum.EasingStyle.Quad)
		task.wait(BITE_SHUT + BITE_HOLD)
		move(false, BITE_OPEN, Enum.EasingStyle.Quad)
		task.wait(BITE_OPEN)
	end
	if mine == bites then
		jawGui.Enabled = false
	end
end

----------------------------------------------------------------------
-- The chase
----------------------------------------------------------------------
local maw: LanternMaw.Maw? = nil
local along, aside = 0, 0 -- where it is drawn: studs along the course, and from the middle
local risen = 0 -- from 0, down in the street, to 1
local clock = 0
local danger = 0
local wasChasing = false
local titles = 0

local function announce()
	titles += 1
	local mine = titles
	title.Visible = true
	UiStyle.pop(title)
	task.wait(2.6)
	if mine == titles then
		title.Visible = false
	end
end

local function getRoot(): BasePart?
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	return if root and root:IsA("BasePart") then root else nil
end

local function setHud(isOn: boolean, gap: number, deltaTime: number)
	local wanted = if isOn then 1 - math.clamp((gap - NEAR) / (FAR - NEAR), 0, 1) else 0
	danger += (wanted - danger) * (1 - math.exp(-6 * deltaTime))
	local pulse = if GuiService.ReducedMotionEnabled then 1 else 0.8 + 0.2 * math.sin(clock * (5 + danger * 5))
	for _, edge in edges do
		edge.BackgroundTransparency = 1 - danger * 0.75 * pulse
		edge.Visible = danger > 0.02
	end
	bar.Visible = isOn
	if isOn then
		local share = 1 - math.clamp((gap - Numbers.Reach) / (Numbers.Behind - Numbers.Reach), 0, 1)
		bar.Position = UDim2.new(0.5, 0, 0, BAR_TOP + (if Workspace:GetAttribute("Event") then EVENT_ROOM else 0) + 10)
		fill.Size = UDim2.fromScale(share, 1)
		fill.BackgroundColor3 = Colors.Yellow:Lerp(Colors.Red, danger)
		face.Position = UDim2.fromScale(share * 0.86, 0.5)
		face.Rotation = if GuiService.ReducedMotionEnabled then 0 else math.sin(clock * (6 + danger * 10)) * (4 + danger * 8)
	end
end

RunService.PreRender:Connect(function(deltaTime)
	deltaTime = math.min(deltaTime, 0.1)
	local isCalm = GuiService.ReducedMotionEnabled
	clock += if isCalm then 0 else deltaTime
	local middle = Shurikens.getMiddle(player)
	local camera = Workspace.CurrentCamera
	local root = getRoot()
	local start = VillageData.Start

	-- Whom it chases.
	local at = display:GetAttribute("BossAt")
	local prey: Vector3? = nil -- X from the middle, height, and along
	local target: number? = nil
	local isChasing = type(at) == "number" and root ~= nil and middle ~= nil
	if isChasing and root and middle then
		prey = Vector3.new(root.Position.X - middle, root.Position.Y, start.Z - root.Position.Z)
		target = at :: number
	elseif middle and Settings.get("LowGraphics") ~= true and not isCalm and not player:GetAttribute("Carrying") then
		local last, stage = SquadRun.getLast()
		if last and stage == Numbers.Stage then
			prey = Vector3.new(0, start.Y, last)
			target = last - SQUAD_GAP
		end
	end
	if isChasing and not wasChasing then
		task.spawn(announce)
	elseif not isChasing and wasChasing then
		titles += 1
		title.Visible = false
	end
	wasChasing = isChasing
	setHud(isChasing, if prey and target then prey.Z - along else math.huge, deltaTime)

	if not middle or not camera or (not target and risen <= 0) then
		if maw then
			maw.Model:Destroy()
			maw = nil
			risen = 0
		end
		return
	end
	local now: LanternMaw.Maw
	if maw then
		now = maw
	else
		now = LanternMaw.create(SIZE)
		now.Model.Parent = Workspace
		maw = now
		along = target or 0
		aside = 0
	end
	if target and prey then
		-- The server says where it is five times a second. In between it goes on at its own speed.
		along += Numbers.Speed * deltaTime
		along += (target - along) * (1 - math.exp(-5 * deltaTime))
		aside += (math.clamp(prey.X, -40, 40) * 0.85 - aside) * (1 - math.exp(-1.6 * deltaTime))
	end
	risen = math.clamp(risen + (if target then deltaTime / RISE_TIME else -deltaTime / SINK_TIME), 0, 1)
	local up = 1 - (1 - risen) ^ 3
	local place = Vector3.new(middle + aside, start.Y + BELOW - (1 - up) * DEEP, start.Z - along)
	local look = if prey then Vector3.new(middle + prey.X, prey.Y, start.Z - prey.Z) else place + Vector3.new(0, 10, -40)
	local turn = math.clamp(math.atan2(look.X - place.X, math.max(place.Z - look.Z, 8)), -0.6, 0.6)
	now.pose(CFrame.new(place) * CFrame.Angles(0, -turn, 0), clock, danger, look, 0)
	now.setSmoke(Settings.get("LowGraphics") ~= true)
	local near = ((camera.CFrame.Position - place - Vector3.new(0, 16, 0)) * Vector3.new(1, 0.7, 1)).Magnitude
	now.setFaded(math.clamp((CAMERA_ROOM + 6 - near) / 10, 0, 0.8))
end)

display:GetAttributeChangedSignal("BossBite"):Connect(function()
	task.spawn(bite)
end)
