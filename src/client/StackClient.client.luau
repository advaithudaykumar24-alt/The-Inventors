--!strict
-- Stack display: the stack panel, the time bar and the stacking sound. Display only.
-- The server decides stacking, the time limit and rewards in CarryService.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local SoundService = game:GetService("SoundService")
local Workspace = game:GetService("Workspace")

local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"))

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
panel.Position = UDim2.new(0.5, 0, 1, -16)
panel.Size = UDim2.fromOffset(260, 70)
panel.BackgroundColor3 = Color3.fromRGB(25, 25, 40)
panel.BackgroundTransparency = 0.2
panel.Visible = false
panel.Parent = gui

local corner = Instance.new("UICorner")
corner.CornerRadius = UDim.new(0, 10)
corner.Parent = panel

local label = Instance.new("TextLabel")
label.Name = "Stack"
label.Position = UDim2.fromOffset(8, 6)
label.Size = UDim2.new(1, -16, 0, 26)
label.BackgroundTransparency = 1
label.Font = Enum.Font.GothamBold
label.TextColor3 = Color3.new(1, 1, 1)
label.TextScaled = true
label.Parent = panel

local limit = Instance.new("UITextSizeConstraint")
limit.MaxTextSize = 18
limit.Parent = label

-- Drains from full to empty over the run.
local track = Instance.new("Frame")
track.Name = "TimeTrack"
track.Position = UDim2.new(0, 10, 0, 36)
track.Size = UDim2.new(1, -20, 0, 24)
track.BackgroundColor3 = Color3.fromRGB(60, 60, 80)
track.Parent = panel

local fill = Instance.new("Frame")
fill.Name = "Fill"
fill.Size = UDim2.fromScale(1, 1)
fill.Parent = track

for _, bar in { track, fill } do
	local round = Instance.new("UICorner")
	round.CornerRadius = UDim.new(0, 8)
	round.Parent = bar
end

local seconds = Instance.new("TextLabel")
seconds.Name = "Seconds"
seconds.Size = UDim2.fromScale(1, 1)
seconds.BackgroundTransparency = 1
seconds.Font = Enum.Font.GothamBold
seconds.TextSize = 18
seconds.TextColor3 = Color3.new(1, 1, 1)
seconds.TextStrokeTransparency = 0.4
seconds.ZIndex = 2
seconds.Parent = track

gui.Parent = player:WaitForChild("PlayerGui")

local PLENTY = Color3.fromRGB(70, 200, 110)
local HALF = Color3.fromRGB(240, 180, 50)
local URGENT = Color3.fromRGB(230, 60, 50)
local HURRY_SECONDS = 10

RunService.PreRender:Connect(function()
	local endsAt = player:GetAttribute("RunEndsAt")
	if type(endsAt) ~= "number" then
		return
	end
	local left = math.clamp(endsAt - Workspace:GetServerTimeNow(), 0, Config.RunTime)
	local share = left / Config.RunTime

	fill.Size = UDim2.fromScale(share, 1)
	fill.BackgroundColor3 = if share > 0.5 then HALF:Lerp(PLENTY, share * 2 - 1) else URGENT:Lerp(HALF, share * 2)
	seconds.Text = string.format("%.1fs", left)
	-- The whole panel flashes gently when time is short.
	local flash = if left <= HURRY_SECONDS then 0.5 + 0.5 * math.sin(left * math.pi * 2) else 0
	panel.BackgroundColor3 = Color3.fromRGB(25, 25, 40):Lerp(Color3.fromRGB(150, 30, 30), flash)
end)

local function updatePanel()
	local count = player:GetAttribute("StackCount") or 0
	local reward = player:GetAttribute("StackReward") or 0

	panel.Visible = count > 0
	label.Text = `Stack {count}/{Config.MaxStack}  •  ¥{reward}`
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
	end
	lastCount = count
	updatePanel()
end

player:GetAttributeChangedSignal("StackCount"):Connect(onCountChanged)
player:GetAttributeChangedSignal("StackReward"):Connect(updatePanel)
onCountChanged()
