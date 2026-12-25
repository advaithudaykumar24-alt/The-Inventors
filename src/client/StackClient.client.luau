--!strict
-- Stack display: the stack panel, the time bar and the stacking sound. Display only.
-- The server decides stacking, the time limit and rewards in CarryService.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local SoundService = game:GetService("SoundService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local UiStyle = require(Shared:WaitForChild("UiStyle"))

local Colors = UiStyle.Colors

local player = Players.LocalPlayer

----------------------------------------------------------------------
-- Stack panel: top centre, where the goal is between runs
----------------------------------------------------------------------
local gui = Instance.new("ScreenGui")
gui.Name = "StackHud"
gui.ResetOnSpawn = false

local panel = Instance.new("Frame")
panel.Name = "Panel"
panel.AnchorPoint = Vector2.new(0.5, 0)
panel.Position = UDim2.new(0.5, 0, 0, 8)
panel.Size = UDim2.fromOffset(300, 78)
panel.Visible = false
UiStyle.box(panel, Colors.Panel, 20, 3)
panel.Parent = gui

local function addText(name: string, size: UDim2, position: UDim2, textSize: number, align: Enum.TextXAlignment): TextLabel
	local label = Instance.new("TextLabel")
	label.Name = name
	label.Size = size
	label.Position = position
	label.BackgroundTransparency = 1
	label.TextSize = textSize
	label.TextXAlignment = align
	UiStyle.text(label, 2)
	label.Parent = panel
	return label
end

local LEFT, RIGHT, CENTER = Enum.TextXAlignment.Left, Enum.TextXAlignment.Right, Enum.TextXAlignment.Center
local stack = addText("Stack", UDim2.new(0.5, -14, 0, 22), UDim2.fromOffset(12, 5), 21, LEFT)
local reward = addText("Reward", UDim2.new(0.5, -14, 0, 22), UDim2.new(0.5, 2, 0, 5), 21, RIGHT)
reward.TextColor3 = Colors.Yellow

-- Drains from full to empty over the run.
local track = Instance.new("Frame")
track.Name = "TimeTrack"
track.Position = UDim2.new(0, 11, 0, 31)
track.Size = UDim2.new(1, -22, 0, 20)
UiStyle.box(track, Colors.Dark, 8, 3)
track.Parent = panel

local fill = Instance.new("Frame")
fill.Name = "Fill"
fill.Size = UDim2.fromScale(1, 1)
fill.BorderSizePixel = 0
fill.Parent = track

local fillCorner = Instance.new("UICorner")
fillCorner.CornerRadius = UDim.new(0, 8)
fillCorner.Parent = fill

local seconds = addText("Seconds", UDim2.fromScale(1, 1), UDim2.new(), 21, CENTER)
seconds.ZIndex = 2
seconds.Parent = track

local hint = addText("Hint", UDim2.new(0.6, -14, 0, 18), UDim2.fromOffset(12, 55), 15, LEFT)
hint.TextColor3 = Colors.Soft
hint.Text = "Reach the green safe zone!"
local luck = addText("Luck", UDim2.new(0.4, -14, 0, 18), UDim2.new(0.6, 2, 0, 55), 15, RIGHT)

gui.Parent = player:WaitForChild("PlayerGui")

local HURRY_SECONDS = 10

-- The course can't change during a run, so this is the level the run is on.
local function getRunTime(): number
	local rescue = player:GetAttribute("RescueTime") -- only while they carry the boxes of their squad
	if type(rescue) == "number" then
		return rescue
	end
	local level = player:GetAttribute("PlayLevel")
	local number: number = if type(level) == "number" then level else 1
	return Config.Levels[number].RunTime
end

RunService.PreRender:Connect(function()
	local endsAt = player:GetAttribute("RunEndsAt")
	if type(endsAt) ~= "number" then
		return
	end
	local runTime = getRunTime()
	local left = math.clamp(endsAt - Workspace:GetServerTimeNow(), 0, runTime)
	local share = left / runTime

	fill.Size = UDim2.fromScale(share, 1)
	fill.BackgroundColor3 = if share > 0.5
		then Colors.Yellow:Lerp(Colors.Green, share * 2 - 1)
		else Colors.Red:Lerp(Colors.Yellow, share * 2)
	seconds.Text = string.format("%.1f", left)
	-- The panel flashes gently when time is short.
	local flash = if left <= HURRY_SECONDS then 0.5 + 0.5 * math.sin(left * math.pi * 2) else 0
	panel.BackgroundColor3 = Colors.Panel:Lerp(Colors.Red, flash * 0.8)
end)

local function updatePanel()
	local count = player:GetAttribute("StackCount") or 0
	panel.Visible = count > 0
	if player:GetAttribute("RescueTime") then
		-- With many boxes, each one in the player's hands stands for several.
		local all = player:GetAttribute("RescueBoxes")
		local boxes = if type(all) == "number" then all * count // math.min(all, Config.Squad.MostCarried) else count
		stack.Text = if boxes == 1 then "1 box" else `{boxes} boxes`
		reward.Text = "Save them!"
		luck.Text = ""
		return
	end
	stack.Text = `Stack {count}/{Config.MaxStack}`
	reward.Text = `¥{player:GetAttribute("StackReward") or 0}`
	luck.Text = `Luck {math.round((player:GetAttribute("ModifierChance") or 0) * 100)}%`
end

----------------------------------------------------------------------
-- Sound: the pitch rises as the tower grows
----------------------------------------------------------------------
local output = Instance.new("AudioDeviceOutput")
output.Name = "StackOutput"
output.Parent = SoundService

local ping = Instance.new("AudioPlayer")
ping.Name = "StackPing"
ping.Asset = "rbxasset://sounds/electronicpingshort.wav"
ping.Volume = 0.5
ping.Parent = output

local wire = Instance.new("Wire")
wire.SourceInstance = ping
wire.TargetInstance = output
wire.Parent = ping

local lastCount = 0

local function onCountChanged()
	local count = player:GetAttribute("StackCount") or 0
	if count > lastCount then
		ping.PlaybackSpeed = 0.85 + 0.15 * count
		ping.TimePosition = 0
		ping:Play()
		UiStyle.pop(panel)
	end
	lastCount = count
	updatePanel()
end

player:GetAttributeChangedSignal("StackCount"):Connect(onCountChanged)
player:GetAttributeChangedSignal("StackReward"):Connect(updatePanel)
player:GetAttributeChangedSignal("ModifierChance"):Connect(updatePanel)
player:GetAttributeChangedSignal("Carrying"):Connect(updatePanel)
player:GetAttributeChangedSignal("RescueTime"):Connect(updatePanel)
onCountChanged()
