--!strict
-- Shows new players the way: the arrow floats above the gem on the big portal in town, until they
-- own their first hero. Change this script to point at more things.

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")

local TutorialArrow = require(script.Parent:WaitForChild("TutorialArrow"))

local GEM_TOP = 32.3 -- studs from the middle of the swirls to the top of the gem, from Client/PortalWorlds

local player = Players.LocalPlayer

-- Owns no hero yet: nothing earns in the house, and nothing is waiting to be placed.
local function isNew(): boolean
	return player:GetAttribute("Yen") ~= nil and player:GetAttribute("Income") == 0 and player:GetAttribute("CanPlace") == false
end

-- The big portal has a swirl on each of its four sides, so their middle is the middle of the building.
local function findGem(): Vector3?
	local town = Workspace:FindFirstChild("Town")
	local sum, count = Vector3.zero, 0
	if town then
		for _, swirl in CollectionService:GetTagged("PortalSurface") do
			if swirl:IsA("BasePart") and swirl:IsDescendantOf(town) then
				sum += swirl.Position
				count += 1
			end
		end
	end
	return if count == 4 then sum / count + Vector3.new(0, GEM_TOP, 0) else nil -- fewer while it loads
end

while true do
	local gem = if isNew() and player:GetAttribute("InTown") then findGem() else nil
	if gem then
		TutorialArrow.pointAt(gem)
	else
		TutorialArrow.hide()
	end
	task.wait(0.5)
end
