--!strict
-- Shows our own loading screen as soon as someone joins, instead of Roblox's (SenzTenBoi's request).
-- ReplicatedFirst arrives before the rest of the game, so nothing in this folder may wait for
-- anything outside it. Client/TravelScreen takes the screen away once the town is there.

local ReplicatedFirst = game:GetService("ReplicatedFirst")

local TravelLook = require(script.Parent:WaitForChild("TravelLook"))

local LONGEST = 60 -- seconds. If TravelScreen never starts, nobody may stay stuck behind this.

local screen = TravelLook.getScreen()
if screen.IsBooting then
	screen.Show("Loading...", "Town", "Festival Plaza", 0)
end
ReplicatedFirst:RemoveDefaultLoadingScreen()

task.wait(LONGEST)
if screen.IsBooting then
	screen.IsBooting = false
	screen.Hide(0.4)
end
