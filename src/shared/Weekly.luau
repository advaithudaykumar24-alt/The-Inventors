--!strict
-- What changes every week for the hero squad: the hero of the week, who comes out of boxes far more often, and a
-- new count of boxes for the board of friends. A week starts on Monday at midnight in UTC. The numbers are in
-- Config.Squad.

local Config = require(script.Parent.Config)
local Daily = require(script.Parent.Daily)

export type Progress = { Week: number, Score: number } -- in the save. The score is how many boxes the squad brought home
export type Place = { UserId: number, Score: number } -- on the board

local FIRST = 3 -- day 0 was a Thursday, so this makes Monday the first day

local Weekly = {}

function Weekly.getWeek(time: number): number
	return (Daily.getDay(time) + FIRST) // 7
end

-- How many seconds are left of the week.
function Weekly.getLeft(time: number): number
	return (6 - (Daily.getDay(time) + FIRST) % 7) * 86400 + Daily.getLeft(time)
end

-- The id of the hero of that week.
function Weekly.getFeatured(week: number): string
	local list = Config.Squad.Featured
	return list[week % #list + 1]
end

return Weekly
