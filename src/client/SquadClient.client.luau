--!strict
-- The hero squad on the player's screen: its menu, the heroes running over the course, and the question whether
-- the player wants to save the boxes. The server decides everything, in SquadService.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Squad = require(Shared:WaitForChild("Squad"))

export type News = { Kind: string, Boxes: number?, Section: number?, Away: boolean? }
export type State = {
	Owned: { { Key: string, Id: string } },
	Boxes: number, -- unopened
	Heroes: { string }?, -- keys of the ones on a trip
	StartedAt: number?, -- in server time
	Fallen: number, -- boxes that the last trip dropped, and that can still be saved
	OfferEndsAt: number?, -- in server time
	News: News?,
}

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
event.OnClientEvent:Connect(function(state: State)
	SquadMenu.update(state)
	SquadRescue.update(state)
	SquadRun.update(state)
end)
