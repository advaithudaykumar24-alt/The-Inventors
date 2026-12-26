--!strict
-- The hero squad: three heroes who run the stages of the Ninja Village for their owner and bring back boxes. This
-- works out how strong they are, their chance, where they are at every moment of a trip, and where a rescue
-- starts. The numbers are in Config.Squad, and Config.Squad.On turns everything off.
--
-- Server/SquadService decides what happens. Client/SquadMenu, SquadRun and SquadRescue only show it. Where a
-- squad is going to fall must never be sent to a device before it happens.

local Config = require(script.Parent.Config)
local Daily = require(script.Parent.Daily)
local Economy = require(script.Parent.Economy)
local Fighters = require(script.Parent.Fighters)
local VillageRoutes = require(script.Parent.VillageRoutes)
local Weekly = require(script.Parent.Weekly)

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
local SOAR_HIGH = 18 -- over a gorge
local LEAST = 5 -- studs that a short leap counts for, so that it isn't too quick
local EDGE = 0.8 -- studs from the edge of a roof where they take off and land
local RUN_SPEED = 18 -- studs per second. They rest with the time that is left, and run faster if there is none
local FIRST_FALL = 2 -- the first section they can fall in. "Partway" is never right at the start

local Squad = {}

function Squad.isOn(): boolean
	return Numbers.On and VillageRoutes.On
end

----------------------------------------------------------------------
-- How strong heroes are: rarity, training, relics, evolving, and a skill for the whole squad
----------------------------------------------------------------------
export type Hero = Economy.Owned
export type OwnedHero = Hero & { Key: string, Spot: number? }

-- What SquadService sends to the player's screen.
export type State = {
	Owned: { OwnedHero },
	Boxes: number,
	Unlocked: number, -- the highest stage that they can go to
	Times: { number }, -- how many seconds a trip takes on each stage, before the skills of the squad
	Promise: number, -- the most boxes until an Arcane hero
	Trip: { Heroes: { string }, StartedAt: number, Stage: number, Row: number, Time: number, Cleared: boolean }?,
	Fallen: { Boxes: number, Stage: number }?,
	Daily: Daily.Progress,
	Golden: number, -- golden boxes, with today's
	Week: Weekly.Progress,
	Board: { Weekly.Place }?, -- friends and the players here, the best one first. Nothing until it has loaded
	OfferEndsAt: number?, -- in server time, like the next one
	ChoiceEndsAt: number?,
	News: News?,
}
-- What just happened: Sent, Slipped, Cleared, Back, Fell, Gift, Saved, Lost, LetGo, Faster, Evolved, Found or
-- Mission. Next is a stage that they could have gone on to, if the player had bought it. Free and Caught are boxes
-- that a skill of the squad added. Away means that it happened while the player was away.
export type News = {
	Kind: string,
	Key: string?,
	Boxes: number?,
	Stage: number?,
	Section: number?,
	Time: number?,
	Next: number?,
	Away: boolean?,
	Free: number?,
	Caught: number?,
}

Squad.MostTraining = #Numbers.TrainingPrices

-- What one hero adds to the chance, from 0 to 1.
function Squad.getShare(hero: Hero): number
	local fighter = Fighters[hero.Id]
	if not fighter then
		return 0
	end
	return ((Numbers.RarityChance :: { [string]: number })[fighter.Rarity] or 0)
		+ (hero.Training or 0) * Numbers.TrainingChance
		+ Economy.getRelicPower(hero) * Numbers.RelicChance
		+ (if hero.Evolved then Numbers.EvolvedChance else 0)
end

-- What the next level of training costs, or nothing if there is no next one.
function Squad.getTrainingPrice(hero: Hero): number?
	return Numbers.TrainingPrices[(hero.Training or 0) + 1]
end

-- How many of this hero it takes to evolve one, with that one itself.
function Squad.getCopies(id: string): number
	local fighter = Fighters[id]
	return if fighter then (Numbers.Copies :: { [string]: number })[fighter.Rarity] or math.huge else math.huge
end

-- Whether this fighter may merge into another one: a plain one that nobody is using. Whoever calls this also has
-- to check that it isn't on a trip.
function Squad.isSpare(fighter: Hero & { Spot: number? }): boolean
	return not (fighter.Evolved or fighter.Training or Economy.hasStats(fighter :: any) or fighter.Spot or fighter.Pet or fighter.Ability or Economy.getModifier(fighter.Modifier))
end

-- 0 if none of these heroes has the skill of this class, 1 if one does, and 2 if that one has evolved.
local function getSkill(heroes: { Hero }, class: string): number
	local best = 0
	for _, hero in heroes do
		local fighter = Fighters[hero.Id]
		if fighter and fighter.Class == class then
			best = math.max(best, if hero.Evolved then 2 else 1)
		end
	end
	return best
end

-- The chance that these heroes clear a stage, from 0 to 1.
function Squad.getChance(heroes: { Hero }, stage: number): number
	local harder = Numbers.StageChance - (if getSkill(heroes, "Ninja") > 0 then Numbers.Gaps else 0)
	local chance = Numbers.Chance - harder * (stage - 1) + (if getSkill(heroes, "Sorcerer") > 0 then Numbers.GlideChance else 0)
	for _, hero in heroes do
		chance += Squad.getShare(hero)
	end
	return math.clamp(chance, Numbers.LeastChance, Numbers.BestChance)
end

-- Whether they get up again after their first fall, whether they catch a box when they fall, and the chance of a
-- free trip when they come home.
function Squad.canRecover(heroes: { Hero }): boolean
	return getSkill(heroes, "Ninja") == 2
end

function Squad.canCatch(heroes: { Hero }): boolean
	return getSkill(heroes, "Sorcerer") == 2
end

function Squad.getFreeTrip(heroes: { Hero }): number
	return if getSkill(heroes, "Swordsman") == 2 then Numbers.FreeTrip else 0
end

-- How many whole seconds a trip takes. best is the player's own fastest run on that stage, if there is one.
function Squad.getTime(best: number?, heroes: { Hero }): number
	local seconds = if best then math.clamp(math.ceil(best), Numbers.LeastTime, Numbers.TripTime) else Numbers.TripTime
	return Squad.shorten(seconds, heroes)
end

function Squad.shorten(seconds: number, heroes: { Hero }): number
	return math.ceil(seconds * (if getSkill(heroes, "Swordsman") > 0 then 1 - Numbers.Shorter else 1))
end

-- The time of a trip in a save, if it could be right.
function Squad.repairTime(seconds: unknown): number
	if type(seconds) ~= "number" or seconds ~= seconds then
		return Numbers.TripTime
	end
	return math.clamp(math.ceil(seconds), math.ceil(Numbers.LeastTime * (1 - Numbers.Shorter)), Numbers.TripTime)
end

-- The boxes for this many cleared stages in a row.
function Squad.getBoxes(row: number, heroes: { Hero }): number
	return Numbers.Rows[row] + (Numbers.MoreBoxes[getSkill(heroes, "Robot")] or 0)
end

-- The boxes that a squad has with it on its way over the stage with this number in a row. A fall drops them.
function Squad.getCarried(row: number, heroes: { Hero }): number
	return Squad.getBoxes(math.max(row - 1, 1), heroes)
end

-- The heroes that bring the most boxes from this stage in the same time.
local CHECKED = 3 -- the best ones of each skill, and the best ones of all
function Squad.pickBest(heroes: { OwnedHero }, stage: number): { OwnedHero }
	local sorted = table.clone(heroes)
	table.sort(sorted, function(a: OwnedHero, b: OwnedHero): boolean
		local first, second = Squad.getShare(a), Squad.getShare(b)
		if first ~= second then
			return first > second
		elseif (a.Evolved == true) ~= (b.Evolved == true) then
			return a.Evolved == true
		end
		return a.Key < b.Key
	end)
	local checked: { OwnedHero } = {}
	local counts: { [string]: number } = {}
	for index, hero in sorted do
		local fighter = Fighters[hero.Id]
		local group = if fighter then `{fighter.Class} {hero.Evolved}` else ""
		counts[group] = (counts[group] or 0) + 1
		if fighter and (index <= CHECKED or counts[group] <= CHECKED) then
			table.insert(checked, hero)
		end
	end
	local best: { OwnedHero }, most = {}, -1
	for first = 1, #checked do
		for second = first + 1, #checked do
			for third = second + 1, #checked do
				local three: { Hero } = { checked[first], checked[second], checked[third] }
				local boxes = Squad.getBoxes(1, three) + Squad.getFreeTrip(three) * Numbers.Rows[1]
				local worth = Squad.getChance(three, stage) * boxes / Squad.shorten(100, three)
				if worth > most + 1e-9 then
					best, most = { checked[first], checked[second], checked[third] }, worth
				end
			end
		end
	end
	return if #best > 0 then best else checked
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
			local leg = go("Leap", Vector3.new(way.ToX, way.ToUp, way.To + EDGE), if way.Do == "Soar" then SOAR_HIGH else LEAP_HIGH)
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
