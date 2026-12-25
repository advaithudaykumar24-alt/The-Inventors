--!strict
-- Notices when this player uses the ability of a hero, for cards that react to it (FoxCard and ForestCard).
-- It reads the same attributes as PlayerAnimator.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local HeroPowers = require(Shared:WaitForChild("Simulation"):WaitForChild("HeroPowers"))

local AbilityWatch = {}

-- Call what this returns in every frame. It says whether an ability was used since the last time.
function AbilityWatch.start(): () -> boolean
	local player = Players.LocalPlayer
	local last: { [number]: number } = {}
	return function(): boolean
		local character = player.Character
		local root = character and character:FindFirstChild("HumanoidRootPart")
		local isUsed = false
		for slot = 1, Config.MaxAbilitySlots do
			local at = if root then HeroPowers.getUsed(root, slot) else 0
			local before = last[slot]
			last[slot] = at
			-- The server can correct the time by a tiny bit. That isn't another use.
			isUsed = isUsed or (before ~= nil and at > before + 1)
		end
		return isUsed
	end
end

return AbilityWatch
