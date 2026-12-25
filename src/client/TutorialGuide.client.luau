--!strict
-- Shows players the way to the big portal in town with the arrow. Everyone sees it when they join,
-- until they leave town for the first time. New players see it until they own their first hero.
-- Change this script to point at more things.
--
-- The arrow always stays above the gem on top of the portal, wherever the player looks.

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")

local TutorialArrow = require(script.Parent:WaitForChild("TutorialArrow"))

local GEM_TOP = 32.3 -- studs from the middle of the swirls to the top of the gem, from Client/PortalWorlds

local player = Players.LocalPlayer
local wasInTown, hasLeft = false, false

-- Owns no hero yet: nothing earns in the house, and nothing is waiting to be placed.
local function isNew(): boolean
	return player:GetAttribute("Income") == 0 and player:GetAttribute("CanPlace") == false
end

-- The big portal has a swirl on each of its four sides. There are fewer while it loads.
local function findSwirls(): { BasePart }?
	local town = Workspace:FindFirstChild("Town")
	local swirls: { BasePart } = {}
	if town then
		for _, swirl in CollectionService:GetTagged("PortalSurface") do
			if swirl:IsA("BasePart") and swirl:IsDescendantOf(town) then
				table.insert(swirls, swirl)
			end
		end
	end
	return if #swirls == 4 then swirls else nil
end

local function findGem(swirls: { BasePart }): Vector3
	local sum = Vector3.zero
	for _, swirl in swirls do
		sum += swirl.Position
	end
	return sum / 4 + Vector3.new(0, GEM_TOP, 0)
end

while true do
	local inTown = player:GetAttribute("InTown") == true
	hasLeft = hasLeft or (wasInTown and not inTown)
	wasInTown = inTown
	local isWanted = inTown and player:GetAttribute("Yen") ~= nil and (not hasLeft or isNew())
	local swirls = if isWanted then findSwirls() else nil
	if swirls then
		TutorialArrow.pointAt(findGem(swirls))
	else
		TutorialArrow.hide()
	end
	task.wait(0.2)
end
