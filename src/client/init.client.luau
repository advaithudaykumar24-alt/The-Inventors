--!strict
local Players = game:GetService("Players")
local ProximityPromptService = game:GetService("ProximityPromptService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local CrateOpening = require(script:WaitForChild("CrateOpening"))
local HousePanel = require(script:WaitForChild("HousePanel"))
local Hud = require(script:WaitForChild("Hud"))
local Pets = require(script:WaitForChild("Pets"))
local Portals = require(script:WaitForChild("Portals"))
local ShopMenus = require(script:WaitForChild("ShopMenus"))

local player = Players.LocalPlayer

Hud.start(Shared:WaitForChild("Notify") :: RemoteEvent)
CrateOpening.start(Shared:WaitForChild("Notify") :: RemoteEvent)
Pets.start()
Portals.start()
ShopMenus.start(Shared:WaitForChild("Request") :: RemoteEvent)
HousePanel.start(Shared:WaitForChild("Request") :: RemoteEvent, Shared:WaitForChild("Inventory") :: RemoteEvent)

-- Hide pickup prompts once the player can't carry any more. The server checks this too.
-- PassService sets MaxStack, because a gamepass raises it.

local function updatePrompts()
	local stackCount = player:GetAttribute("StackCount")
	local count = if type(stackCount) == "number"
		then stackCount
		elseif player:GetAttribute("Carrying") then 1
		else 0
	local most = player:GetAttribute("MaxStack")
	ProximityPromptService.Enabled = count < (if type(most) == "number" then most else Config.MaxStack)
end
player:GetAttributeChangedSignal("StackCount"):Connect(updatePrompts)
player:GetAttributeChangedSignal("Carrying"):Connect(updatePrompts)
player:GetAttributeChangedSignal("MaxStack"):Connect(updatePrompts)
updatePrompts()

print(`[{Config.GameName}] Client started`)
