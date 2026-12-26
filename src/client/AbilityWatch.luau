--!strict
-- Notices when this player uses an ability, for cards that react to it (FoxCard and ForestCard). It reads
-- the same attributes as AbilityPoses. A Robot has no button: it helps with every hero that is picked up.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"))

local PowerState = require(ReplicatedStorage.Shared:WaitForChild("Simulation"):WaitForChild("PowerState"))

local AbilityWatch = {}

-- Call what this returns in every frame. It says whether an ability was used since the last time. With only, such as
-- "DeepForest", just that one counts.
function AbilityWatch.start(only: string?): () -> boolean
	local player = Players.LocalPlayer
	local function getNumber(item: Instance?, name: string): number
		local value = item and item:GetAttribute(name)
		return if type(value) == "number" then value else 0
	end
	local last: { [string]: number } = {}
	-- Whether a number went up by more than least since the last time.
	local function hasGrown(item: Instance?, name: string, least: number): boolean
		local value = getNumber(item, name)
		local before = last[name]
		last[name] = value
		return before ~= nil and value > before + least
	end
	-- When any of the abilities of Simulation/Powers was used last.
	local lastPower = 0
	return function(): boolean
		local character = player.Character
		local root = character and character:FindFirstChild("HumanoidRootPart")
		local isUsed = false
		for _, class in { "Ninja", "Swordsman", "Sorcerer" } do
			isUsed = hasGrown(root, `{class}Ready`, 1) and (only == nil or only == class) or isUsed
		end
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		if humanoid then
			for id, ability in Config.Abilities :: any do
				local used = if ability.Power and (only == nil or only == id) then PowerState.get(humanoid, id) else 0
				if used > lastPower + 0.1 then
					lastPower = used
					isUsed = true
				end
			end
		end
		if hasGrown(player, "StackCount", 0) and (only == nil or only == "Robot") then
			for slot = 1, Config.AbilitySlots do
				isUsed = isUsed or player:GetAttribute(`Ability{slot}`) == "Robot"
			end
		end
		return isUsed
	end
end

return AbilityWatch
