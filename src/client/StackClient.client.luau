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
-- Stack panel: bottom centre, between the thumbstick and the jump button
----------------------------------------------------------------------
local gui = Instance.new("ScreenGui")
gui.Name = "StackHud"
gui.ResetOnSpawn = false

local panel = Instance.new("Frame")
panel.Name = "Panel"
panel.AnchorPoint = Vector2.new(0.5, 1)
panel.Position = UDim2.new(0.5, 0, 1, -18)
panel.Size = UDim2.fromOffset(270, 132)
panel.Visible = false
UiStyle.box(panel, Colors.Purple, 20)
panel.Parent = gui

local label = Instance.new("TextLabel")
label.Name = "Stack"
label.Position = UDim2.fromOffset(8, 6)
label.Size = UDim2.new(1, -16, 0, 30)
label.BackgroundTransparency = 1
label.TextSize = 24
UiStyle.text(label)
label.Parent = panel

-- Drains from full to empty over the run.
local track = Instance.new("Frame")
track.Name = "TimeTrack"
track.Position = UDim2.new(0, 12, 0, 42)
track.Size = UDim2.new(1, -24, 0, 28)
UiStyle.box(track, Colors.Dark, 14, 3)
track.Parent = panel

local fill = Instance.new("Frame")
fill.Name = "Fill"
fill.Size = UDim2.fromScale(1, 1)
fill.BorderSizePixel = 0
fill.Parent = track

local fillCorner = Instance.new("UICorner")
fillCorner.CornerRadius = UDim.new(0, 14)
fillCorner.Parent = fill

local seconds = Instance.new("TextLabel")
seconds.Name = "Seconds"
seconds.Size = UDim2.fromScale(1, 1)
seconds.BackgroundTransparency = 1
seconds.TextSize = 24
seconds.ZIndex = 2
UiStyle.text(seconds)
seconds.Parent = track

local luck = Instance.new("TextLabel")
luck.Name = "Luck"
luck.Position = UDim2.fromOffset(8, 76)
luck.Size = UDim2.new(1, -16, 0, 24)
luck.BackgroundTransparency = 1
luck.TextSize = 19
UiStyle.text(luck, 2)
luck.TextColor3 = Colors.Yellow
luck.Parent = panel

local ability = Instance.new("TextLabel")
ability.Name = "Ability"
ability.Position = UDim2.fromOffset(8, 101)
ability.Size = UDim2.new(1, -16, 0, 22)
ability.BackgroundTransparency = 1
ability.TextScaled = true
UiStyle.text(ability, 2)
ability.Parent = panel

gui.Parent = player:WaitForChild("PlayerGui")

local HURRY_SECONDS = 10

RunService.PreRender:Connect(function()
	local endsAt = player:GetAttribute("RunEndsAt")
	if type(endsAt) ~= "number" then
		return
	end
	local left = math.clamp(endsAt - Workspace:GetServerTimeNow(), 0, Config.RunTime)
	local share = left / Config.RunTime

	fill.Size = UDim2.fromScale(share, 1)
	fill.BackgroundColor3 = if share > 0.5
		then Colors.Yellow:Lerp(Colors.Green, share * 2 - 1)
		else Colors.Red:Lerp(Colors.Yellow, share * 2)
	seconds.Text = string.format("%.1fs", left)
	-- The panel wiggles and flashes gently when time is short.
	local hurry = left <= HURRY_SECONDS
	local flash = if hurry then 0.5 + 0.5 * math.sin(left * math.pi * 2) else 0
	panel.BackgroundColor3 = Colors.Purple:Lerp(Colors.Red, flash)
	panel.Rotation = if hurry then math.sin(left * math.pi * 4) * 2 else 0
end)

local function updatePanel()
	local count = player:GetAttribute("StackCount") or 0
	local reward = player:GetAttribute("StackReward") or 0

	panel.Visible = count > 0
	label.Text = `Stack {count}/{Config.MaxStack}  •  ¥{reward}`
	-- The ability is the only clue about who is being carried.
	local character = player.Character
	local power = character and Config.Abilities[character:GetAttribute("Ability") or ""]
	ability.Text = if power then `{power.Name}: {power.Hint}` else ""
	luck.Text = `Modifier luck: {math.round((player:GetAttribute("ModifierChance") or 0) * 100)}%`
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
onCountChanged()
