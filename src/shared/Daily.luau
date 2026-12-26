--!strict
-- What the hero squad has for every day: three missions, the same ones for everyone, that change at midnight in
-- UTC. The server counts and pays, and the screen shows them. The numbers are in Config.Squad.

local Config = require(script.Parent.Config)

export type Mission = { Id: string, Text: string, Kind: string, Goal: number, Icon: string, Sign: string }

-- What the player has done today, in the save and on the screen.
export type Progress = {
	Day: number,
	Deliveries: number,
	Golden: boolean?, -- today's golden box is open
	Boss: boolean?, -- they got away from the Lantern Maw, which pays one more
	Counts: { [string]: number }, -- by the Kind of a mission
	Claimed: { [string]: boolean }, -- by the Id of a mission
}

local LENGTH = 86400 -- seconds in a day

local Daily = {}

function Daily.getDay(time: number): number
	return time // LENGTH
end

-- How many seconds are left of the day.
function Daily.getLeft(time: number): number
	return LENGTH - time % LENGTH
end

function Daily.new(day: number): Progress
	return { Day = day, Deliveries = 0, Counts = {}, Claimed = {} }
end

-- Two for the squad, and one for playing, which nobody needs for the others.
function Daily.getMissions(day: number): { Mission }
	local play, squad = Config.Squad.Missions.Play, Config.Squad.Missions.Squad
	local first = day % #squad
	local second = (first + 1 + day // #squad % (#squad - 1)) % #squad
	return { squad[first + 1], squad[second + 1], play[day % #play + 1] }
end

-- Today's mission with this id, if there is one.
function Daily.getMission(day: number, id: unknown): Mission?
	for _, mission in Daily.getMissions(day) do
		if mission.Id == id then
			return mission
		end
	end
	return nil
end

function Daily.isDone(progress: Progress, mission: Mission): boolean
	return (progress.Counts[mission.Kind] or 0) >= mission.Goal
end

-- Whether the next delivery pays double.
function Daily.isDouble(progress: Progress): boolean
	return progress.Deliveries < Config.Squad.DoubleDeliveries
end

return Daily
