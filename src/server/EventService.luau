--!strict
-- Runs an event every few minutes: Gravity Surge, Spirit Storm or Slippery Course. The numbers
-- are in Shared/Config. What is happening is kept in attributes on Workspace:
--   Event          the name, from the start of the countdown until the event ends
--   EventStartsAt  in server time
--   EventEndsAt    in server time
--   ActiveEvent    the name, only while it is on
-- Client/EventEffects shows it, and Simulation/PlayerMovement changes how players move.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Config = require(ReplicatedStorage.Shared.Config)

local EventService = {}

local function getActive()
	local name = Workspace:GetAttribute("ActiveEvent")
	for _, event in Config.Events.List do
		if event.Name == name then
			return event
		end
	end
	return nil
end

-- What deliveries are multiplied by right now.
function EventService.getReward(): number
	local event = getActive()
	return if event then event.Reward else 1
end

-- What the chance of a modifier is multiplied by right now.
function EventService.getLuck(): number
	local event = getActive()
	return if event then event.Luck else 1
end

function EventService.onChanged(callback: () -> ())
	Workspace:GetAttributeChangedSignal("ActiveEvent"):Connect(callback)
end

function EventService.start()
	local random = Random.new()
	local events = Config.Events
	local last = 0
	task.spawn(function()
		while true do
			task.wait(events.Every - events.Warning - events.Length)
			-- Never the same one twice in a row.
			local index = random:NextInteger(1, #events.List - (if last > 0 then 1 else 0))
			if last > 0 and index >= last then
				index += 1
			end
			last = index
			local name = events.List[index].Name

			local startsAt = Workspace:GetServerTimeNow() + events.Warning
			Workspace:SetAttribute("EventStartsAt", startsAt)
			Workspace:SetAttribute("EventEndsAt", startsAt + events.Length)
			Workspace:SetAttribute("Event", name)
			task.wait(events.Warning)
			Workspace:SetAttribute("ActiveEvent", name)
			task.wait(events.Length)
			Workspace:SetAttribute("ActiveEvent", nil)
			Workspace:SetAttribute("Event", nil)
		end
	end)
end

return EventService
