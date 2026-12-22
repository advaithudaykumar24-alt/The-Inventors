--!strict
-- Stack display: the stack panel and the stacking sound. Display only.
-- The server decides stacking, the time limit and rewards in CarryService.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SoundService = game:GetService("SoundService")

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
panel.Size = UDim2.fromOffset(230, 38)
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

gui.Parent = player:WaitForChild("PlayerGui")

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
