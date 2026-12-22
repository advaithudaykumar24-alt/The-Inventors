--!strict
local Players = game:GetService("Players")
local ProximityPromptService = game:GetService("ProximityPromptService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Hud = require(script:WaitForChild("Hud"))

local player = Players.LocalPlayer

Hud.start(Shared:WaitForChild("Notify") :: RemoteEvent)

-- Hide pickup prompts once the player can't carry any more. The server checks this too.
-- Until Config.MaxStack exists, the limit is one fighter.
local maxStack: number = (Config :: any).MaxStack or 1

local function updatePrompts()
	local stackCount = player:GetAttribute("StackCount")
	local count = if type(stackCount) == "number"
		then stackCount
		elseif player:GetAttribute("Carrying") then 1
		else 0
	ProximityPromptService.Enabled = count < maxStack
end
player:GetAttributeChangedSignal("StackCount"):Connect(updatePrompts)
player:GetAttributeChangedSignal("Carrying"):Connect(updatePrompts)
updatePrompts()

print(`[{Config.GameName}] Client started`)
