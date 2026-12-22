--!strict
local Players = game:GetService("Players")
local ProximityPromptService = game:GetService("ProximityPromptService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Hud = require(script:WaitForChild("Hud"))

local player = Players.LocalPlayer

Hud.start(Shared:WaitForChild("Notify") :: RemoteEvent)

-- Hide pickup prompts while already carrying. The server checks this too.
local function updatePrompts()
	ProximityPromptService.Enabled = player:GetAttribute("Carrying") == nil
end
player:GetAttributeChangedSignal("Carrying"):Connect(updatePrompts)
updatePrompts()

print(`[{Config.GameName}] Client started`)
