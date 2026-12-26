--!strict
-- The hero squad: sends three of a player's heroes over a stage of the Ninja Village, and gives out what they
-- bring back. All decided here. Shared/Squad has the chance and the way they take, and Config.Squad the numbers.
--
-- After a cleared stage the player chooses: Bank takes the boxes, and Push sends the squad on to the next stage
-- for more. They can only go to stages that the player has bought.
--
-- The result of a stage is rolled when it starts and saved with it, so rejoining can't change it. It isn't sent to
-- the player's device before it happens. A box in a save is only a number: who is inside is rolled when it is
-- opened. Nothing here waits between taking something and giving something, so nothing pays twice.

local AnalyticsService = game:GetService("AnalyticsService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Config = require(ReplicatedStorage.Shared.Config)
local Daily = require(ReplicatedStorage.Shared.Daily)
local Economy = require(ReplicatedStorage.Shared.Economy)
local Fighters = require(ReplicatedStorage.Shared.Fighters)
local Squad = require(ReplicatedStorage.Shared.Squad)
local Weekly = require(ReplicatedStorage.Shared.Weekly)
local VillageData = require(ReplicatedStorage.Shared.VillageData)
local CarryService = require(script.Parent.CarryService)
local HeroRolls = require(script.Parent.HeroRolls)
local HouseService = require(script.Parent.HouseService)
local IslandService = require(script.Parent.IslandService)
local PlayerData = require(script.Parent.PlayerData)
local Reveals = require(script.Parent.Reveals)
local SquadBoard = require(script.Parent.SquadBoard)
local VillageCourse = require(script.Parent.VillageCourse)

local notify = ReplicatedStorage.Shared:WaitForChild("Notify") :: RemoteEvent
local stateEvent = ReplicatedStorage.Shared:WaitForChild("SquadState") :: RemoteEvent

local Numbers = Config.Squad
local CHECK_INTERVAL = 0.25
local LATE = 0.5 -- seconds that an answer may be late, for slow connections
local NEAR_HOME = 1000 -- studs. Town is much farther away
local FLOOR_BELOW = 8 -- studs to look for the roof where a rescue starts

local COURSE_TIME = 1.2 -- seconds for a new course to reach the player's device, before a rescue on it starts
local JOIN_TIME = 15 -- seconds after joining before a choice starts, because of the loading screen

local SquadService = {}

local random = Random.new()
local isRunning = false
local offers: { [Player]: number } = {} -- when the offer to save the boxes ends, in os.clock()
local isReady: { [Player]: boolean } = {} -- their save has loaded, and they have been told
local choices: { [Player]: number } = {} -- when the choice between Bank and Push ends, in os.clock()
local joinedAt: { [Player]: number } = {}
local isMoving: { [Player]: boolean } = {} -- a rescue is about to start on another course
local times: { [Player]: { number } } = {} -- how long trips take on each stage
local days: { [Player]: number } = {} -- the day that their screen shows

-- Counts for Creator Hub. The names of the fields must stay the same, or the charts split.
local function log(player: Player, event: string, value: number, field: string)
	pcall(function()
		AnalyticsService:LogCustomEvent(player, event, value, { [Enum.AnalyticsCustomFieldKeys.CustomField01.Name] = field })
	end)
end

local function countBoxes(saved: PlayerData.SquadSave): number
	local count = 0
	for _, boxes in saved.Boxes do
		count += boxes
	end
	return count
end

local function addBoxes(saved: PlayerData.SquadSave, stage: number, count: number)
	local name = tostring(stage)
	saved.Boxes[name] = (saved.Boxes[name] or 0) + count
end

local function isUnlocked(player: Player, stage: number): boolean
	return Squad.isStage(stage) and Economy.getProgress(Numbers.Level, stage) <= PlayerData.getUpgrades(player).Progress
end

-- The highest stage that they have bought.
local function getHighest(player: Player): number
	local highest = 1
	while isUnlocked(player, highest + 1) do
		highest += 1
	end
	return highest
end

local function getTimes(player: Player): { number }
	local list: { number } = {}
	for stage = 1, Economy.StagesPerWorld do
		list[stage] = Squad.getTime(PlayerData.getBestTime(player, Economy.getProgress(Numbers.Level, stage)), {})
	end
	return list
end

-- The fighters with these keys, as they are now.
local function getHeroes(player: Player, keys: { string }): { Squad.Hero }
	local heroes: { Squad.Hero } = {}
	for _, fighter in PlayerData.getFighters(player) do
		if table.find(keys, fighter.Key) then
			table.insert(heroes, fighter :: Squad.Hero)
		end
	end
	return heroes
end

-- Whether the squad could go on after this stage, if the player has bought the next one.
local function hasNext(trip: PlayerData.SquadTrip): boolean
	return trip.Row < #Numbers.Rows and Squad.isStage(trip.Stage + 1)
end

local function send(player: Player, news: Squad.News?)
	local saved = PlayerData.getSquad(player)
	local today, week = PlayerData.getDaily(player), PlayerData.getWeek(player)
	if not saved or not today or not week then
		return
	end
	days[player] = today.Day
	local offer, choice = offers[player], choices[player]
	local trip = saved.Trip
	player:SetAttribute("SquadStage", if trip and not trip.Cleared then trip.Stage else nil) -- for Simulation/Shelter
	local state: Squad.State = {
		Owned = PlayerData.getFighters(player) :: { any },
		Boxes = countBoxes(saved),
		Unlocked = getHighest(player),
		Daily = today,
		Golden = saved.Golden + (if today.Golden then 0 else 1),
		Week = week,
		Board = SquadBoard.get(player),
		Times = getTimes(player), -- before the skills of a squad
		Promise = Numbers.Promise - saved.SinceArcane,
		-- Never the section where they fall.
		Trip = if trip
			then { Heroes = trip.Heroes, StartedAt = trip.At, Stage = trip.Stage, Row = trip.Row, Time = trip.Time, Cleared = trip.Cleared == true }
			else nil,
		Fallen = if saved.Fallen then { Boxes = saved.Fallen.Boxes, Stage = saved.Fallen.Stage } else nil,
		OfferEndsAt = if offer then Workspace:GetServerTimeNow() + offer - os.clock() else nil,
		ChoiceEndsAt = if choice then Workspace:GetServerTimeNow() + choice - os.clock() else nil,
		News = news,
	}
	stateEvent:FireClient(player, state)
end

-- Boxes that the squad brought home, or that the player saved for it: for the board and the missions.
local function countHome(player: Player, boxes: number)
	local week = PlayerData.getWeek(player)
	if week then
		week.Score += boxes
	end
	PlayerData.countDaily(player, "Banked", boxes)
end

-- The board of friends in the Squad menu.
function SquadService.refreshBoard(player: Player)
	if isRunning then
		SquadBoard.refresh(player, function()
			send(player)
		end)
	end
end

-- Rolls the next stage and sends them over it.
local function startStage(player: Player, saved: PlayerData.SquadSave, keys: { string }, stage: number, row: number, hasSlipped: boolean)
	local heroes = getHeroes(player, keys)
	local isSafe = random:NextNumber() < Squad.getChance(heroes, stage)
	local section = if isSafe then nil else Squad.pickFall(random, stage)
	local isSaved = section ~= nil and not hasSlipped and Squad.canRecover(heroes)
	saved.Trip = {
		Heroes = keys,
		At = os.time(),
		Stage = stage,
		Row = row,
		Time = Squad.getTime(PlayerData.getBestTime(player, Economy.getProgress(Numbers.Level, stage)), heroes),
		Fall = if isSaved then nil else section,
		Slip = if isSaved then section else nil,
		HasSlipped = hasSlipped or isSaved,
	}
end

-- The squad comes home with its boxes.
local function bank(player: Player, saved: PlayerData.SquadSave, trip: PlayerData.SquadTrip, isAway: boolean)
	local heroes = getHeroes(player, trip.Heroes)
	local free = if random:NextNumber() < Squad.getFreeTrip(heroes) then Numbers.Rows[1] else 0
	local boxes = Squad.getBoxes(trip.Row, heroes) + free
	saved.Trip = nil
	choices[player] = nil
	addBoxes(saved, trip.Stage, boxes)
	countHome(player, boxes)
	log(player, "SquadBank", boxes, `Stages - {trip.Row}`)
	send(player, {
		Kind = "Back",
		Boxes = boxes,
		Free = free,
		Stage = trip.Stage,
		Next = if hasNext(trip) and not isUnlocked(player, trip.Stage + 1) then trip.Stage + 1 else nil,
		Away = isAway,
	})
end

-- Ends a trip when its time has come. It also does this for trips that ended while the player was away.
local function finishTrip(player: Player, saved: PlayerData.SquadSave, isAway: boolean)
	local trip = saved.Trip
	if not trip or trip.Cleared then
		return
	end
	local fall, slip = trip.Fall, trip.Slip
	if slip and os.time() - trip.At >= Squad.getPlan(trip.Stage, trip.Time).Falls[slip].Time then
		trip.Slip = nil
		send(player, { Kind = "Slipped", Stage = trip.Stage, Section = slip, Away = isAway })
	end
	local length = if fall then Squad.getPlan(trip.Stage, trip.Time).Falls[fall].Time else trip.Time
	if os.time() - trip.At < length then
		return
	end
	if not fall then
		PlayerData.countDaily(player, "Cleared", 1)
		PlayerData.addHeroXP(player, Config.HeroLevels.XP.Squad, trip.Heroes)
	end
	if fall then
		local heroes = getHeroes(player, trip.Heroes)
		local caught = if Squad.canCatch(heroes) then 1 else 0
		local boxes = Squad.getCarried(trip.Row, heroes) - caught
		saved.Trip = nil
		saved.Fallen = { Boxes = boxes, Stage = trip.Stage, Section = fall }
		if caught > 0 then
			addBoxes(saved, trip.Stage, caught)
		end
		send(player, { Kind = "Fell", Boxes = boxes, Caught = caught, Stage = trip.Stage, Section = fall, Away = isAway })
	elseif hasNext(trip) and isUnlocked(player, trip.Stage + 1) then
		trip.Cleared = true
		send(player, { Kind = "Cleared", Stage = trip.Stage, Away = isAway })
	else
		bank(player, saved, trip, isAway)
	end
end

-- The choice waits while the player is on a run, travels or has just joined, so nobody misses it.
local function updateChoice(player: Player, saved: PlayerData.SquadSave)
	local trip, choice = saved.Trip, choices[player]
	if not trip or not trip.Cleared then
		choices[player] = nil
		return
	end
	local isBusy = player:GetAttribute("Carrying") or player:GetAttribute("Travelling") or os.clock() - (joinedAt[player] or 0) < JOIN_TIME
	if isBusy then
		if choice then
			choices[player] = nil
			send(player)
		end
	elseif not choice then
		choices[player] = os.clock() + Numbers.PushTime
		send(player)
	elseif os.clock() > choice + LATE then
		log(player, "SquadChoice", trip.Row, "Answer - None")
		bank(player, saved, trip, false)
	end
end

-- Whether the player could start a rescue right now: at home in the world of the squad, and not on a run.
local function isFree(player: Player): boolean
	local plot = HouseService.getPlot(player)
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	return plot ~= nil
		and character ~= nil
		and humanoid ~= nil
		and humanoid.Health > 0
		and plot.Level == Numbers.Level
		and not player:GetAttribute("Carrying")
		and not player:GetAttribute("Travelling")
		and (character:GetPivot().Position - plot.Spawn.Position).Magnitude < NEAR_HOME
end

local function updateOffer(player: Player, saved: PlayerData.SquadSave)
	if isMoving[player] then
		return
	end
	local offer = offers[player]
	if not saved.Fallen then
		if offer then
			offers[player] = nil
			send(player)
		end
	elseif not isFree(player) then
		-- The boxes wait until the player is back. Then the offer starts again.
		if offer then
			offers[player] = nil
			send(player)
		end
	elseif not offer then
		offers[player] = os.clock() + Numbers.OfferTime
		send(player)
	elseif os.clock() > offer + LATE then
		offers[player] = nil
		saved.Fallen = nil
		log(player, "SquadRescue", 1, "Answer - Ignored")
		send(player, { Kind = "LetGo" })
	end
end

local function begin(player: Player, saved: PlayerData.SquadSave)
	isReady[player] = true
	joinedAt[player] = os.clock()
	times[player] = getTimes(player)
	if not saved.HadGift and #PlayerData.getFighters(player) == 0 then
		local gift: { PlayerData.NewFighter } = {}
		for _, id in Numbers.Gift do
			table.insert(gift, { Id = id })
		end
		if PlayerData.addFighters(player, gift) then
			saved.HadGift = true
			send(player, { Kind = "Gift" })
			return
		end
	end
	-- What their heroes found while they were away.
	local found = math.min(PlayerData.takeAway(player) // Numbers.FindTime, Numbers.FindMost)
	if found > 0 and #PlayerData.getFighters(player) >= Numbers.Size then
		addBoxes(saved, getHighest(player), found)
		log(player, "SquadFound", found, "Found")
		send(player, { Kind = "Found", Boxes = found })
		return
	end
	send(player)
end

-- Where the roof before this section is on the player's own course, or nothing if it isn't there.
local function findRoof(player: Player, stage: number, section: number): (Vector3?, number)
	local plot = HouseService.getPlot(player)
	local spot, seconds = Squad.getRescue(stage, section)
	if not plot or plot.Stage ~= stage then
		return nil, seconds
	end
	local start = VillageData.Start
	local place = Vector3.new(plot.X + spot.X, start.Y + spot.Y, start.Z - spot.Z)
	local filter = RaycastParams.new()
	filter.FilterType = Enum.RaycastFilterType.Include
	filter.FilterDescendantsInstances = { plot.Course }
	filter.RespectCanCollide = true
	local hit = Workspace:Raycast(place + Vector3.new(0, 4, 0), Vector3.new(0, -FLOOR_BELOW, 0), filter)
	return if hit then hit.Position else nil, seconds
end

----------------------------------------------------------------------
-- What players can ask for. Requests calls these.
----------------------------------------------------------------------

-- keys are the fighters that go. The player's own fighters, all different. stage is one that they have bought.
function SquadService.send(player: Player, keys: unknown, stage: unknown)
	local saved = PlayerData.getSquad(player)
	if not isRunning or not saved or saved.Trip or isMoving[player] or type(keys) ~= "table" then
		return
	end
	if not Squad.isStage(stage) or not isUnlocked(player, stage :: number) then
		return
	end
	local list = keys :: { unknown }
	if #list ~= Numbers.Size then
		return
	end
	local heroes: { string } = {}
	for index = 1, Numbers.Size do
		local key = list[index]
		if type(key) ~= "string" or table.find(heroes, key) then
			return
		end
		table.insert(heroes, key)
	end
	if #getHeroes(player, heroes) < Numbers.Size then
		return -- not all of them are the player's
	end
	if countBoxes(saved) >= Numbers.MostBoxes then
		notify:FireClient(player, "Fail", "You have too many boxes. Open some first!")
		return
	end

	if saved.Fallen then
		saved.Fallen = nil -- they let those go
		if offers[player] then
			offers[player] = nil
			log(player, "SquadRescue", 1, "Answer - Ignored")
		end
	end
	startStage(player, saved, heroes, stage :: number, 1, false)
	saved.Sent += 1
	PlayerData.countDaily(player, "Sent", 1)
	log(player, "SquadSent", 1, if saved.Sent == 1 then "Trip - First" else "Trip - Again")
	send(player, { Kind = "Sent" })
end

-- The answer to Bank or Push.
function SquadService.choose(player: Player, wantsPush: unknown)
	local saved = PlayerData.getSquad(player)
	local trip = if saved then saved.Trip else nil
	local choice = choices[player]
	if not isRunning or not saved or not trip or not trip.Cleared or not choice or type(wantsPush) ~= "boolean" then
		return
	end
	if not wantsPush then
		log(player, "SquadChoice", trip.Row, "Answer - Bank")
		bank(player, saved, trip, false)
		return
	end
	if not hasNext(trip) or not isUnlocked(player, trip.Stage + 1) then
		return
	end
	choices[player] = nil
	log(player, "SquadChoice", trip.Row, "Answer - Push")
	startStage(player, saved, trip.Heroes, trip.Stage + 1, trip.Row + 1, trip.HasSlipped == true)
	send(player, { Kind = "Sent" })
end

-- How many of these boxes the player can open now. Says why if it is none.
local function countOpening(player: Player, wanted: number): number
	if player:GetAttribute("Carrying") then
		notify:FireClient(player, "Fail", "Finish your run before you open a box.")
		return 0
	elseif Reveals.isUp(player) then
		notify:FireClient(player, "Fail", "Put your cards away first!")
		return 0
	end
	local count = math.min(wanted, Numbers.OpenAtOnce)
	while count > 0 and not PlayerData.canHold(player, count) do
		count -= 1
	end
	if count == 0 then
		notify:FireClient(player, "Fail", "Your inventory is full, so the box stays closed. Sell or place a hero first.")
	end
	return count
end

-- Who is in a box. After enough boxes without one, it is an Arcane hero.
local function roll(saved: PlayerData.SquadSave, rollHero: () -> Fighters.Fighter): Fighters.Fighter
	saved.SinceArcane += 1
	local fighter = if saved.SinceArcane >= Numbers.Promise then HeroRolls.ofRarity(Numbers.Level, "Arcane") else rollHero()
	-- The hero of the week takes the place of most others of the same rarity.
	local featured = (Fighters :: { [string]: Fighters.Fighter })[Weekly.getFeatured(Weekly.getWeek(os.time()))]
	if featured and fighter.Rarity == featured.Rarity then
		if random:NextNumber() < Numbers.FeaturedShare then
			fighter = featured
		else
			for _ = 1, 20 do
				if fighter ~= featured then
					break
				end
				fighter = HeroRolls.ofRarity(Numbers.Level, featured.Rarity)
			end
		end
	end
	if fighter.Rarity == "Arcane" then
		saved.SinceArcane = 0
	end
	return fighter
end

-- Today's golden box, or one that the player has won.
function SquadService.openGolden(player: Player)
	local saved, today = PlayerData.getSquad(player), PlayerData.getDaily(player)
	if not isRunning or not saved or not today or (today.Golden and saved.Golden < 1) or countOpening(player, 1) == 0 then
		return
	end
	local index, since = PlayerData.getIndex(player), saved.SinceArcane
	local fighter = roll(saved, function()
		return HeroRolls.withOdds(Numbers.Level, Numbers.GoldenOdds)
	end)
	local isAdded, sold = PlayerData.addFighters(player, { { Id = fighter.Id } })
	if not isAdded then
		saved.SinceArcane = since
		return
	end
	if today.Golden then
		saved.Golden -= 1
	else
		today.Golden = true
	end
	PlayerData.countDaily(player, "Opened", 1)
	log(player, "SquadGolden", 1, `Rarity - {fighter.Rarity}`)
	Reveals.show(player, { { Id = fighter.Id, New = not index[fighter.Id], Level = Numbers.Level, Stage = getHighest(player), Sold = sold[1] } })
	send(player)
end

-- The boxes for one of today's missions, once.
function SquadService.claim(player: Player, id: unknown)
	local saved, today = PlayerData.getSquad(player), PlayerData.getDaily(player)
	local mission = if today then Daily.getMission(today.Day, id) else nil
	if not isRunning or not saved or not today or not mission or today.Claimed[mission.Id] or not Daily.isDone(today, mission) then
		return
	end
	today.Claimed[mission.Id] = true
	addBoxes(saved, getHighest(player), Numbers.MissionBoxes)
	log(player, "SquadMission", 1, `Mission - {mission.Id}`)
	send(player, { Kind = "Mission", Boxes = Numbers.MissionBoxes })
end

-- Opens as many boxes as fit on the screen and in the inventory, the ones from the highest stages first.
function SquadService.open(player: Player)
	local saved = PlayerData.getSquad(player)
	if not isRunning or not saved or countBoxes(saved) < 1 then
		return
	end
	local count = countOpening(player, countBoxes(saved))
	if count == 0 then
		return
	end

	local index = PlayerData.getIndex(player)
	local heroes: { PlayerData.NewFighter } = {}
	local shown: { Reveals.Hero } = {}
	local before, since = table.clone(saved.Boxes), saved.SinceArcane
	local stage = Economy.StagesPerWorld
	for _ = 1, count do
		while not saved.Boxes[tostring(stage)] do
			stage -= 1
		end
		local name = tostring(stage)
		saved.Boxes[name] = if saved.Boxes[name] > 1 then saved.Boxes[name] - 1 else nil
		local fighter = roll(saved, function()
			return (HeroRolls.fighter(Numbers.Level, stage))
		end)
		table.insert(heroes, { Id = fighter.Id })
		table.insert(shown, { Id = fighter.Id, New = not index[fighter.Id], Level = Numbers.Level, Stage = stage })
		index[fighter.Id] = true
	end
	local isAdded, sold = PlayerData.addFighters(player, heroes)
	if isAdded then
		for place, price in sold do
			shown[place].Sold = price
		end
		PlayerData.countDaily(player, "Opened", count)
		Reveals.show(player, shown)
	else
		saved.Boxes, saved.SinceArcane = before, since
	end
	send(player)
end

-- Yen for the next level of a hero, also without a squad. key is one of the player's fighters.
function SquadService.train(player: Player, key: unknown)
	if type(key) == "string" and PlayerData.raiseFighter(player, key) and isRunning then
		PlayerData.countDaily(player, "Trained", 1)
		log(player, "SquadTrain", getHeroes(player, { key })[1].Level or 1, "Train")
		send(player)
	end
end

-- Merges copies into a hero. The player's screen shows it.
function SquadService.evolve(player: Player, key: unknown)
	if not isRunning or type(key) ~= "string" then
		return
	end
	if player:GetAttribute("Carrying") then
		notify:FireClient(player, "Fail", "Finish your run before you evolve a hero.")
	elseif PlayerData.evolveFighter(player, key) then
		local hero = getHeroes(player, { key })[1]
		log(player, "SquadEvolve", 1, `Rarity - {Fighters[hero.Id].Rarity}`)
		send(player, { Kind = "Evolved", Key = key })
	end
end

-- The answer to "Save them!".
function SquadService.rescue(player: Player, wants: unknown)
	local saved = PlayerData.getSquad(player)
	local fallen = if saved then saved.Fallen else nil
	local offer = offers[player]
	if not isRunning or isMoving[player] or not saved or not fallen or not offer or type(wants) ~= "boolean" or os.clock() > offer + LATE then
		return
	end
	if not wants then
		offers[player] = nil
		saved.Fallen = nil
		log(player, "SquadRescue", 1, "Answer - Ignored")
		send(player, { Kind = "LetGo" })
		return
	end
	if not isFree(player) then
		return -- updateOffer takes the offer away in a moment
	end
	local plot = HouseService.getPlot(player)
	if plot and plot.Stage ~= fallen.Stage then
		-- The boxes are on another course. The offer is accepted, so its time doesn't matter any more.
		isMoving[player] = true
		local isThere = IslandService.play(player, Numbers.Level, fallen.Stage)
		task.wait(COURSE_TIME)
		isMoving[player] = nil
		if not isThere or not player.Parent or saved.Fallen ~= fallen or not isFree(player) then
			offers[player] = nil -- updateOffer makes a new one when they are free
			return
		end
	end
	local roof, seconds = findRoof(player, fallen.Stage, fallen.Section)
	if not roof then
		warn("The squad's rescue has no roof to start on")
		return
	end
	-- Three pairs of arms carried them, so with many boxes each one that the player holds stands for several.
	local held = math.min(fallen.Boxes, Numbers.MostCarried)
	local function onEnd(heldNow: number)
		local count = fallen.Boxes * heldNow // held
		local now = PlayerData.getSquad(player)
		if now and count > 0 then
			addBoxes(now, fallen.Stage, count)
			countHome(player, count)
			notify:FireClient(player, "Success", if count == 1 then "You saved a box!" else `You saved {count} boxes!`)
		end
		log(player, "SquadRescueEnd", count, if count > 0 then "Result - Saved" else "Result - Lost")
		send(player, { Kind = if count > 0 then "Saved" else "Lost", Boxes = count })
	end
	player:SetAttribute("RescueBoxes", fallen.Boxes) -- for StackClient
	if CarryService.startRescue(player, roof, held, seconds, onEnd) then
		-- From here on the boxes are only in the player's hands. Leaving loses them.
		saved.Fallen = nil
		offers[player] = nil
		log(player, "SquadRescue", 1, "Answer - Accepted")
		send(player)
	end
end

function SquadService.start()
	if not Squad.isOn() then
		return
	end
	if not VillageCourse.isReady() then
		warn("The hero squad is off, because the models of the Ninja Village are missing")
		return
	end
	isRunning = true
	SquadBoard.start()
	Workspace:SetAttribute("Squad", true) -- the menu and the button only exist with this

	PlayerData.onChanged(function(player)
		if not isReady[player] then
			return
		end
		-- Their heroes or stages have changed, or they were faster than ever.
		local before, after = times[player], getTimes(player)
		times[player] = after
		for stage, time in after do
			if before and time < before[stage] then
				send(player, { Kind = "Faster", Stage = stage, Time = time })
				return
			end
		end
		send(player)
	end)
	Players.PlayerRemoving:Connect(function(player)
		offers[player] = nil
		isReady[player] = nil
		choices[player] = nil
		joinedAt[player] = nil
		isMoving[player] = nil
		times[player] = nil
		days[player] = nil
	end)

	task.spawn(function()
		while true do
			for _, player in Players:GetPlayers() do
				local saved = PlayerData.getSquad(player)
				if saved then
					local isNew = not isReady[player]
					if isNew then
						begin(player, saved)
					end
					finishTrip(player, saved, isNew)
					local today = PlayerData.getDaily(player)
					if today and days[player] ~= today.Day then
						send(player) -- a new day
					end
					updateChoice(player, saved)
					updateOffer(player, saved)
				end
			end
			task.wait(CHECK_INTERVAL)
		end
	end)
end

return SquadService
