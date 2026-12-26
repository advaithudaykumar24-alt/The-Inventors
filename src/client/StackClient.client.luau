--!strict
-- The stacking sound: the pitch rises as the tower grows. The panel with the stack, the time and the
-- reward is gone until Crisp1237 has a new design. Its numbers are still player attributes: StackCount,
-- StackReward, ModifierChance and RunEndsAt, and RescueTime and RescueBoxes for the squad.
-- The server decides stacking, the time limit and rewards in CarryService.

local Players = game:GetService("Players")
local SoundService = game:GetService("SoundService")

local player = Players.LocalPlayer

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
end

player:GetAttributeChangedSignal("StackCount"):Connect(onCountChanged)
onCountChanged()
