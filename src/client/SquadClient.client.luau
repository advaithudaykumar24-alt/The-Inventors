--!strict
-- The hero squad on the player's screen: its menu, the heroes running over the course, and the question whether
-- the player wants to save the boxes or push on. The server decides everything, in SquadService.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Squad = require(Shared:WaitForChild("Squad"))

-- SquadMenu, SquadRescue and SquadRun each list the parts of the state that they use. SquadService sends it.

if not Squad.isOn() then
	return
end
-- The server sets this once the map is built. Without the models of the village it never does.
while not Workspace:GetAttribute("Squad") do
	Workspace:GetAttributeChangedSignal("Squad"):Wait()
end

local client = script.Parent
local SquadMenu = require(client:WaitForChild("SquadMenu"))
local SquadRescue = require(client:WaitForChild("SquadRescue"))
local SquadRun = require(client:WaitForChild("SquadRun"))

local request = Shared:WaitForChild("Request") :: RemoteEvent
SquadMenu.start(request)
SquadRescue.start(request)
SquadRun.start()

local event = Shared:WaitForChild("SquadState") :: RemoteEvent
event.OnClientEvent:Connect(function(state: any)
	SquadMenu.update(state)
	SquadRescue.update(state)
	SquadRun.update(state)
end)
