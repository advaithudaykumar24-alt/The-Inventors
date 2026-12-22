--!strict
-- Stack display: swaying towers, the wobble meter and the stacking sound. Display only.
-- The server decides wobble, toppling and rewards in CarryService.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local SoundService = game:GetService("SoundService")

local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"))

local player = Players.LocalPlayer

----------------------------------------------------------------------
-- Swaying towers, for every player's stack
----------------------------------------------------------------------
local shownWobble: { [Player]: number } = {}
-- Each joint's straight position. Weak keys, so removed joints are forgotten.
local straight: { [Weld]: CFrame } = setmetatable({}, { __mode = "k" }) :: any

RunService.PreSimulation:Connect(function(deltaTime: number)
	local now = os.clock()
	for _, other in Players:GetPlayers() do
		local character = other.Character
		local count = other:GetAttribute("StackCount") or 0
		if not character or count == 0 then
			shownWobble[other] = nil
			continue
		end

		-- The server sends wobble about 10 times a second, so ease towards it.
		local target = other:GetAttribute("Wobble") or 0
		local wobble = shownWobble[other] or 0
		wobble += (target - wobble) * math.min(deltaTime * 8, 1)
		shownWobble[other] = wobble

		local lean = math.rad(0.8 + 8 * wobble)
		local speed = 2.5
		for index = 1, count do
			local model = character:FindFirstChild(`CarriedFighter{index}`)
			local body = model and model:FindFirstChild("Body")
			local joint = body and body:FindFirstChild("StackJoint")
			if joint and joint:IsA("Weld") then
				local base = straight[joint] or joint.C0
				straight[joint] = base
				local phase = now * speed - index * 0.35
				joint.C0 = base * CFrame.Angles(0, math.sin(phase * 0.7) * lean * 0.5, math.sin(phase) * lean)
			end
		end
	end
end)

Players.PlayerRemoving:Connect(function(other)
	shownWobble[other] = nil
end)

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
panel.Size = UDim2.fromOffset(230, 62)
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

local track = Instance.new("Frame")
track.Name = "WobbleTrack"
track.Position = UDim2.new(0, 12, 0, 38)
track.Size = UDim2.new(1, -24, 0, 12)
track.BackgroundColor3 = Color3.fromRGB(60, 60, 80)
track.BorderSizePixel = 0
track.Parent = panel

local fill = Instance.new("Frame")
fill.Name = "Fill"
fill.Size = UDim2.fromScale(0, 1)
fill.BorderSizePixel = 0
fill.Parent = track

for _, bar in { track, fill } do
	local round = Instance.new("UICorner")
	round.CornerRadius = UDim.new(1, 0)
	round.Parent = bar
end

gui.Parent = player:WaitForChild("PlayerGui")

local STEADY = Color3.fromRGB(80, 220, 120)
local DANGER = Color3.fromRGB(235, 70, 60)

local function updatePanel()
	local count = player:GetAttribute("StackCount") or 0
	local reward = player:GetAttribute("StackReward") or 0
	local wobble = player:GetAttribute("Wobble") or 0

	panel.Visible = count > 0
	track.Visible = count > 1
	fill.Size = UDim2.fromScale(wobble, 1)
	fill.BackgroundColor3 = STEADY:Lerp(DANGER, wobble)

	if wobble >= Config.WobbleWarning then
		label.Text = "STOP to steady it!"
		label.TextColor3 = Color3.fromRGB(255, 150, 130)
	else
		label.Text = `Stack {count}/{Config.MaxStack}  •  ¥{reward}`
		label.TextColor3 = Color3.new(1, 1, 1)
	end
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
player:GetAttributeChangedSignal("Wobble"):Connect(updatePanel)
onCountChanged()
