--!strict
-- The hero squad: sends three of a player's heroes over Stage 1 of the Ninja Village, and gives out what they
-- bring back. All decided here. Shared/Squad has the chance and the way they take, and Config.Squad the numbers.
--
-- The result of a trip is rolled when it starts and saved with it, so rejoining can't change it. It isn't sent to
-- the player's device before it happens. A box in a save is only a number: who is inside is rolled when it is
-- opened. Nothing here waits between taking something and giving something, so nothing pays twice.

local AnalyticsService = game:GetService("AnalyticsService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Config = require(ReplicatedStorage.Shared.Config)
local Squad = require(ReplicatedStorage.Shared.Squad)
local VillageData = require(ReplicatedStorage.Shared.VillageData)
local CarryService = require(script.Parent.CarryService)
local HeroRolls = require(script.Parent.HeroRolls)
local HouseService = require(script.Parent.HouseService)
local PlayerData = require(script.Parent.PlayerData)
local VillageCourse = require(script.Parent.VillageCourse)

local notify = ReplicatedStorage.Shared:WaitForChild("Notify") :: RemoteEvent
local reveal = ReplicatedStorage.Shared:WaitForChild("Reveal") :: RemoteEvent
local stateEvent = ReplicatedStorage.Shared:WaitForChild("SquadState") :: RemoteEvent

local Numbers = Config.Squad
local CHECK_INTERVAL = 0.25
local LATE = 0.5 -- seconds that an answer may be late, for slow connections
local NEAR_HOME = 1000 -- studs. Town is much farther away
local FLOOR_BELOW = 8 -- studs to look for the roof where a rescue starts

-- What just happened, for the player's screen: Sent, Back, Fell, Gift, Saved, Lost or LetGo.
type News = { Kind: string, Boxes: number?, Section: number?, Away: boolean? }

local SquadService = {}

local random = Random.new()
local isRunning = false
local offers: { [Player]: number } = {} -- when the offer to save the boxes ends, in os.clock()
local isReady: { [Player]: boolean } = {} -- their save has loaded, and they have been told

-- Counts for Creator Hub. The names of the fields must stay the same, or the charts split.
local function log(player: Player, event: string, value: number, field: string)
	pcall(function()
		AnalyticsService:LogCustomEvent(player, event, value, { [Enum.AnalyticsCustomFieldKeys.CustomField01.Name] = field })
	end)
end

local function send(player: Player, news: News?)
	local saved = PlayerData.getSquad(player)
	if not saved then
		return
	end
	local owned: { { Key: string, Id: string } } = {}
	for _, fighter in PlayerData.getFighters(player) do
		table.insert(owned, { Key = fighter.Key, Id = fighter.Id })
	end
	local offer = offers[player]
	stateEvent:FireClient(player, {
		Owned = owned,
		Boxes = saved.Boxes,
		Heroes = if saved.Trip then saved.Trip.Heroes else nil,
		StartedAt = if saved.Trip then saved.Trip.At else nil,
		Fallen = if saved.Fallen then saved.Fallen.Boxes else 0,
		OfferEndsAt = if offer then Workspace:GetServerTimeNow() + offer - os.clock() else nil,
		News = news,
	})
end

-- Ends a trip when its time has come. It also does this for trips that ended while the player was away.
local function finishTrip(player: Player, saved: PlayerData.SquadSave, isAway: boolean)
	local trip = saved.Trip
	if not trip then
		return
	end
	local fall = trip.Fall
	local length = if fall then Squad.getPlan().Falls[fall].Time else Numbers.TripTime
	if os.time() - trip.At < length then
		return
	end
	saved.Trip = nil
	if fall then
		saved.Fallen = { Boxes = Numbers.Boxes, Section = fall }
		send(player, { Kind = "Fell", Boxes = Numbers.Boxes, Section = fall, Away = isAway })
	else
		saved.Boxes += Numbers.Boxes
		send(player, { Kind = "Back", Boxes = Numbers.Boxes, Away = isAway })
	end
end

-- Whether the player could start a rescue right now: at home on the stage of the squad, and not on a run.
local function isFree(player: Player): boolean
	local plot = HouseService.getPlot(player)
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	return plot ~= nil
		and character ~= nil
		and humanoid ~= nil
		and humanoid.Health > 0
		and plot.Level == Numbers.Level
		and plot.Stage == Numbers.Stage
		and not player:GetAttribute("Carrying")
		and not player:GetAttribute("Travelling")
		and (character:GetPivot().Position - plot.Spawn.Position).Magnitude < NEAR_HOME
end

local function updateOffer(player: Player, saved: PlayerData.SquadSave)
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
	send(player)
end

-- Where the roof before this section is on the player's own course, or nothing if it isn't there.
local function findRoof(player: Player, section: number): (Vector3?, number)
	local plot = HouseService.getPlot(player)
	local spot, seconds = Squad.getRescue(section)
	if not plot then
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

-- keys are the fighters that go. The player's own fighters, all different.
function SquadService.send(player: Player, keys: unknown)
	local saved = PlayerData.getSquad(player)
	if not isRunning or not saved or saved.Trip or type(keys) ~= "table" then
		return
	end
	local list = keys :: { unknown }
	if #list ~= Numbers.Size then
		return
	end
	local owned: { [string]: string } = {}
	for _, fighter in PlayerData.getFighters(player) do
		owned[fighter.Key] = fighter.Id
	end
	local heroes: { string }, ids: { string } = {}, {}
	for index = 1, Numbers.Size do
		local key = list[index]
		if type(key) ~= "string" or not owned[key] or table.find(heroes, key) then
			return
		end
		table.insert(heroes, key)
		table.insert(ids, owned[key])
	end
	if saved.Boxes >= Numbers.MostBoxes then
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
	local isSafe = random:NextNumber() < Squad.getChance(ids)
	saved.Trip = { Heroes = heroes, At = os.time(), Fall = if isSafe then nil else Squad.pickFall(random) }
	saved.Sent += 1
	log(player, "SquadSent", 1, if saved.Sent == 1 then "Trip - First" else "Trip - Again")
	send(player, { Kind = "Sent" })
end

-- Opens as many boxes as fit on the screen and in the inventory.
function SquadService.open(player: Player)
	local saved = PlayerData.getSquad(player)
	if not isRunning or not saved or saved.Boxes < 1 then
		return
	end
	if player:GetAttribute("Carrying") then
		notify:FireClient(player, "Fail", "Finish your run before you open a box.")
		return
	end
	local count = math.min(saved.Boxes, Numbers.OpenAtOnce)
	while count > 0 and not PlayerData.canHold(player, count) do
		count -= 1
	end
	if count == 0 then
		notify:FireClient(player, "Fail", "Your inventory is full, so the box stays closed. Sell or place a hero first.")
		return
	end

	local index = PlayerData.getIndex(player)
	local heroes: { PlayerData.NewFighter } = {}
	local shown: { { Id: string, New: boolean, Level: number, Stage: number } } = {}
	for _ = 1, count do
		local fighter = HeroRolls.fighter(Numbers.Level, Numbers.Stage)
		table.insert(heroes, { Id = fighter.Id })
		table.insert(shown, { Id = fighter.Id, New = not index[fighter.Id], Level = Numbers.Level, Stage = Numbers.Stage })
		index[fighter.Id] = true
	end
	saved.Boxes -= count
	if PlayerData.addFighters(player, heroes) then
		reveal:FireClient(player, shown)
	else
		saved.Boxes += count
	end
	send(player)
end

-- The answer to "Save them!".
function SquadService.rescue(player: Player, wants: unknown)
	local saved = PlayerData.getSquad(player)
	local fallen = if saved then saved.Fallen else nil
	local offer = offers[player]
	if not isRunning or not saved or not fallen or not offer or type(wants) ~= "boolean" or os.clock() > offer + LATE then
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
	local roof, seconds = findRoof(player, fallen.Section)
	if not roof then
		warn("The squad's rescue has no roof to start on")
		return
	end
	local function onEnd(count: number)
		local now = PlayerData.getSquad(player)
		if now and count > 0 then
			now.Boxes += count
			notify:FireClient(player, "Success", if count == 1 then "You saved a box!" else `You saved {count} boxes!`)
		end
		log(player, "SquadRescueEnd", count, if count > 0 then "Result - Saved" else "Result - Lost")
		send(player, { Kind = if count > 0 then "Saved" else "Lost", Boxes = count })
	end
	if CarryService.startRescue(player, roof, fallen.Boxes, seconds, onEnd) then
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
	Workspace:SetAttribute("Squad", true) -- the menu and the button only exist with this

	PlayerData.onChanged(function(player)
		if isReady[player] then
			send(player) -- their heroes have changed
		end
	end)
	Players.PlayerRemoving:Connect(function(player)
		offers[player] = nil
		isReady[player] = nil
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
					updateOffer(player, saved)
				end
			end
			task.wait(CHECK_INTERVAL)
		end
	end)
end

return SquadService
