--!strict
-- The hero squad: three heroes who run the stages of the Ninja Village for their owner and bring back boxes. This
-- works out their chance, where they are at every moment of a trip, and where a rescue starts. The numbers are
-- in Config.Squad, and Config.Squad.On turns everything off.
--
-- Server/SquadService decides what happens. Client/SquadMenu, SquadRun and SquadRescue only show it. Where a
-- squad is going to fall must never be sent to a device before it happens.

local Config = require(script.Parent.Config)
local Economy = require(script.Parent.Economy)
local Fighters = require(script.Parent.Fighters)
local VillageRoutes = require(script.Parent.VillageRoutes)

local Numbers = Config.Squad

export type Leg = {
	Kind: string, -- Rest, Run or Leap
	From: Vector3, -- X, Up and Along, like in VillageRoutes
	To: Vector3,
	High: number, -- how far above the straight line the middle of a leap is
	Starts: number, -- seconds after the start of the trip
	Ends: number,
}
export type Fall = { Time: number, At: Vector3 }
export type Plan = {
	Legs: { Leg },
	Falls: { Fall }, -- where they fall, if they do, in each section
	Spots: { Vector3 }, -- the wide roof before each section, where a rescue starts
}

local ROUTE = "Roofs" -- the one they take
-- Studs from the middle to where they rest, on the side of that route. The big market roof isn't flat, but the
-- ones beside it are.
local REST_SIDE, MARKET_SIDE = 30, 38
local FENCE_HIGH, BEAM_HIGH = 3.2, 4.6 -- like in Server/VillageRoofs
local ROOM = 1.6 -- studs before and after something they jump over
local LEAP_HIGH = 2.2
local LEAST = 5 -- studs that a short leap counts for, so that it isn't too quick
local EDGE = 0.8 -- studs from the edge of a roof where they take off and land
local RUN_SPEED = 18 -- studs per second. They rest with the time that is left, and run faster if there is none
local FIRST_FALL = 2 -- the first section they can fall in. "Partway" is never right at the start

local Squad = {}

function Squad.isOn(): boolean
	return Numbers.On and VillageRoutes.On
end

-- What one hero adds to the chance, from 0 to 1.
function Squad.getShare(id: string): number
	local fighter = Fighters[id]
	return if fighter then (Numbers.RarityChance :: { [string]: number })[fighter.Rarity] or 0 else 0
end

-- The chance that these heroes clear a stage, from 0 to 1.
function Squad.getChance(ids: { string }, stage: number): number
	local chance = Numbers.Chance - Numbers.StageChance * (stage - 1)
	for _, id in ids do
		chance += Squad.getShare(id)
	end
	return math.clamp(chance, Numbers.LeastChance, Numbers.BestChance)
end

-- How many whole seconds a trip takes. best is the player's own fastest run on that stage, if there is one.
function Squad.getTime(best: number?): number
	return if best then math.clamp(math.ceil(best), Numbers.LeastTime, Numbers.TripTime) else Numbers.TripTime
end

-- The boxes that a squad has with it on its way over the stage with this number in a row. A fall drops them.
function Squad.getCarried(row: number): number
	return Numbers.Rows[math.max(row - 1, 1)]
end

function Squad.isStage(stage: unknown): boolean
	return type(stage) == "number" and stage % 1 == 0 and stage >= 1 and stage <= Economy.StagesPerWorld
end

-- The way over a stage, for a trip of this many seconds.
local plans: { [string]: Plan } = {}

function Squad.getPlan(stage: number, time: number): Plan
	local name = `{stage} {time}`
	if plans[name] then
		return plans[name]
	end
	local layout = VillageRoutes.get(stage)

	local side = 1
	for _, lane in layout.Sections[1].Lanes do
		if lane.Name == ROUTE then
			side = math.sign(lane.Ways[1].X)
		end
	end
	local spots: { Vector3 } = {}
	local things: { VillageRoutes.Piece } = {} -- what they have to jump over
	for _, piece in layout.Pieces do
		if piece.Kind == "Terrace" or piece.Kind == "Market" then
			local x = side * (if piece.Kind == "Market" then MARKET_SIDE else REST_SIDE)
			table.insert(spots, Vector3.new(x, piece.Up, piece.Along + piece.Long / 2))
		elseif piece.Route == ROUTE and (piece.Kind == "Fence" or piece.Kind == "Beam" or piece.Kind == "Block") then
			table.insert(things, piece)
		end
	end
	table.sort(things, function(a: VillageRoutes.Piece, b: VillageRoutes.Piece): boolean
		return a.Along < b.Along
	end)

	local legs: { Leg } = {}
	local costs: { number } = {}
	local at = spots[1]
	local function go(kind: string, to: Vector3, high: number): Leg
		local flat = (to - at) * Vector3.new(1, 0, 1)
		local leg: Leg = { Kind = kind, From = at, To = to, High = high, Starts = 0, Ends = 0 }
		table.insert(legs, leg)
		table.insert(costs, if kind == "Rest" then 0 elseif kind == "Leap" then math.max(flat.Magnitude, LEAST) else flat.Magnitude)
		at = to
		return leg
	end
	-- Runs over a roof, and jumps over whatever is in the way.
	local function run(to: Vector3)
		local from = at
		for _, thing in things do
			local near, far = thing.Along - thing.Long / 2 - ROOM, thing.Along + thing.Long / 2 + ROOM
			if near <= at.Z or far >= to.Z then
				continue
			end
			local function getPlace(along: number): Vector3
				return from:Lerp(to, (along - from.Z) / (to.Z - from.Z))
			end
			if math.abs(getPlace(thing.Along).X - thing.X) > thing.Wide / 2 + 1 then
				continue
			end
			local high = if thing.Kind == "Fence" then FENCE_HIGH elseif thing.Kind == "Beam" then BEAM_HIGH else thing.High or FENCE_HIGH
			go("Run", getPlace(near), 0)
			go("Leap", getPlace(far), high + 0.8)
		end
		go("Run", to, 0)
	end

	local fallLegs: { Leg } = {}
	for number, section in layout.Sections do
		go("Rest", at, 0)
		local ways: { VillageRoutes.Way } = {}
		for _, lane in section.Lanes do
			if lane.Name == ROUTE then
				ways = lane.Ways
			end
		end
		local middle = math.ceil(#ways / 2)
		for index, way in ways do
			run(Vector3.new(way.X, way.Up, way.From - EDGE))
			for _, spot in way.Spots or {} do
				go("Leap", Vector3.new(spot.X, spot.Y, spot.Z), LEAP_HIGH)
			end
			local leg = go("Leap", Vector3.new(way.ToX, way.ToUp, way.To + EDGE), LEAP_HIGH)
			if index == middle then
				fallLegs[number] = leg
			end
		end
		if number < #layout.Sections then
			run(spots[number + 1])
		end
	end
	run(at + Vector3.new(0, 0, 12)) -- into the safe zone

	-- They rest on the wide roofs if there is time, and run at the speed that fills the rest of it.
	local total = 0
	for _, cost in costs do
		total += cost
	end
	local rest = math.clamp((time - total / RUN_SPEED) / #layout.Sections, 0, Numbers.RestTime)
	local pace = (time - rest * #layout.Sections) / total -- seconds for each stud
	local now = 0
	for index, leg in legs do
		leg.Starts = now
		now += if leg.Kind == "Rest" then rest else costs[index] * pace
		leg.Ends = now
	end

	local falls: { Fall } = {}
	for number, leg in fallLegs do
		falls[number] = { Time = (leg.Starts + leg.Ends) / 2, At = leg.From:Lerp(leg.To, 0.5) + Vector3.new(0, leg.High, 0) }
	end
	local made: Plan = { Legs = legs, Falls = falls, Spots = spots }
	plans[name] = made
	return made
end

-- Where they are at this many seconds after the start, and in which leg.
function Squad.getPlace(way: Plan, time: number): (Vector3, Leg)
	local legs = way.Legs
	local found = legs[#legs]
	for _, leg in legs do
		if time < leg.Ends then
			found = leg
			break
		end
	end
	local share = math.clamp((time - found.Starts) / math.max(found.Ends - found.Starts, 0.001), 0, 1)
	return found.From:Lerp(found.To, share) + Vector3.new(0, found.High * 4 * share * (1 - share), 0), found
end

-- The section where a squad falls. random gives a whole number between two others.
function Squad.pickFall(random: Random, stage: number): number
	return random:NextInteger(FIRST_FALL, #Squad.getPlan(stage, Numbers.TripTime).Falls)
end

function Squad.isSection(stage: number, section: unknown): boolean
	return type(section) == "number" and Squad.getPlan(stage, Numbers.TripTime).Falls[section] ~= nil
end

-- Where a rescue starts after a fall in this section, and how many seconds the player gets.
function Squad.getRescue(stage: number, section: number): (Vector3, number)
	local spot = Squad.getPlan(stage, Numbers.TripTime).Spots[section]
	local share = (VillageRoutes.Finish - spot.Z) / (VillageRoutes.Finish - VillageRoutes.Start)
	local seconds = Config.Levels[Numbers.Level].RunTime * share
	return spot, math.max(math.round(seconds), Numbers.LeastRescueTime)
end

return Squad
