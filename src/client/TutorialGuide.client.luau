--!strict
-- Shows players the way to the big portal in town with the arrow. Everyone sees it when they join,
-- until they leave town for the first time. New players see it until they own their first hero.
-- Change this script to point at more things.
--
-- The arrow is above the gem on top of the portal. From close by, such as where players join, the
-- gem is above the top of the screen. Then the arrow comes down in front of the portal.

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")

local TutorialArrow = require(script.Parent:WaitForChild("TutorialArrow"))

local GEM_TOP = 32.3 -- studs from the middle of the swirls to the top of the gem, from Client/PortalWorlds
local ARROW_HEIGHT = 9 -- studs from the gem to the top of the arrow at its highest, up close
local FULL_SIZE_WITHIN = 45 -- studs, as in TutorialArrow. Further away the arrow grows
-- Studs from the middle of the nearest swirl, towards the player. Low, so that the message at the top
-- of a phone screen doesn't cover the arrow, and closer to the portal once the player walks up to it.
local IN_FRONT, UP_CLOSE = Vector3.new(0, -9, -14), Vector3.new(0, -7, -5)
local CLOSE = 28 -- studs from the camera to the swirl

local player = Players.LocalPlayer
local wasInTown, hasLeft = false, false
local isLow = true -- in front of the portal, and not above the gem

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

local function findPlace(swirls: { BasePart }, camera: Camera): Vector3
	local eye = camera.CFrame.Position
	local sum, nearest = Vector3.zero, swirls[1]
	for _, swirl in swirls do
		sum += swirl.Position
		if (swirl.Position - eye).Magnitude < (nearest.Position - eye).Magnitude then
			nearest = swirl
		end
	end
	local gem = sum / 4 + Vector3.new(0, GEM_TOP, 0)

	-- Looking away from the portal changes nothing, so the arrow doesn't jump around.
	local height = ARROW_HEIGHT * math.max((eye - gem).Magnitude / FULL_SIZE_WITHIN, 1)
	local top = camera:WorldToViewportPoint(gem + Vector3.new(0, height, 0))
	if top.Z > 0 and top.X > 0 and top.X < camera.ViewportSize.X then
		isLow = top.Y < 0
	end
	if not isLow then
		return gem
	end
	local isClose = (nearest.Position - eye).Magnitude < CLOSE
	return nearest.CFrame * (if isClose then UP_CLOSE else IN_FRONT)
end

while true do
	local inTown = player:GetAttribute("InTown") == true
	hasLeft = hasLeft or (wasInTown and not inTown)
	wasInTown = inTown
	local camera = Workspace.CurrentCamera
	local isWanted = inTown and player:GetAttribute("Yen") ~= nil and (not hasLeft or isNew())
	local swirls = if isWanted then findSwirls() else nil
	if swirls and camera then
		TutorialArrow.pointAt(findPlace(swirls, camera))
	else
		TutorialArrow.hide()
	end
	task.wait(0.2)
end
