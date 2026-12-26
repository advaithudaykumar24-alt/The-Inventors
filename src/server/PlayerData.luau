--!strict
-- Owns each player's saved progress. The server's private table is the truth; the
-- leaderboard and the "Yen" attribute are only copies for display.
--
-- The "Yen" attribute stays empty until the save has loaded. Yen earned before then
-- is held in Pending and added once loading finishes.

local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Config = require(ReplicatedStorage.Shared.Config)
local Daily = require(ReplicatedStorage.Shared.Daily)
local Display = require(ReplicatedStorage.Shared.Display)
local Economy = require(ReplicatedStorage.Shared.Economy)
local Fighters = require(ReplicatedStorage.Shared.Fighters)
local Levels = require(ReplicatedStorage.Shared.Levels)
local Squad = require(ReplicatedStorage.Shared.Squad)
local Tutorial = require(ReplicatedStorage.Shared.Tutorial)
local Weekly = require(ReplicatedStorage.Shared.Weekly)
local SaveStore = require(script.Parent.SaveStore)

export type NewFighter = {
	Id: string, -- a key in Shared/Fighters
	Modifier: string?,
}

export type OwnedFighter = {
	Key: string, -- which one it is in this player's save
	Id: string,
	Modifier: string?,
	Spot: number?, -- its place in the house, or nil if it's in the inventory
	Relics: { string }?, -- ids from Economy.Relics
	Pet: boolean?, -- a small copy follows the player
	Ability: number?, -- the hotbar slot its ability is in, or nil
	Evolved: boolean?, -- other copies have merged into it
	Level: number?, -- nil is 1. Shared/Levels has the rules
	XP: number?, -- since that level
	Stats: Economy.Stats?, -- its Money and Power, or nil if they were never rerolled
}

export type Music = {
	Choice: string, -- Shuffle, or a song in Shared/Sounds
	Volume: number, -- in percent
	Lobby: boolean, -- whether lobby music is on
	Run: boolean, -- whether run music is on
}

export type Upgrades = {
	Speed: number,
	Jump: number,
	DeliveryBonus: number,
	House: number, -- 1 is the first house
	HighestLevel: number, -- the number of the highest world
	HighestStage: number, -- and how far they are in it
	Progress: number, -- both in one number: the place in Economy.Stages
}

-- One stage of a trip of the hero squad.
export type SquadTrip = {
	Heroes: { string }, -- keys of fighters
	At: number, -- when it began, in os.time()
	Stage: number,
	Row: number, -- how many stages in a row, with this one
	Time: number, -- seconds that it takes
	Fall: number?, -- the section where they fall
	Cleared: boolean?, -- they made it, and wait for the player to choose: Bank or Push
	Slip: number?, -- the section where a skill saves them from a fall, until they are past it
	HasSlipped: boolean?, -- that only works once for all stages in a row
}
-- The hero squad in a save. SquadService changes it, and Shared/Squad explains it.
export type SquadSave = {
	Boxes: { [string]: number }, -- unopened ones by stage: { ["3"] = 4 }. Who is inside is rolled when one is opened
	Trip: SquadTrip?,
	Fallen: { Boxes: number, Stage: number, Section: number }?, -- what the last trip dropped, until the player saves it or lets it go
	Sent: number, -- how many trips there were
	SinceArcane: number, -- boxes opened since the last Arcane hero
	Golden: number, -- golden boxes, without the one of today
	Daily: Daily.Progress,
	Week: Weekly.Progress,
	HadGift: boolean?, -- the first heroes, for players without any
}

type Visit = {
	Id: string,
	Player: Player,
	Data: SaveStore.Data?, -- nil until loaded
	Pending: number,
	CanSave: boolean,
	Closed: boolean, -- the player has left
	Away: number, -- seconds since they last played, until the squad has used it
	Deliveries: number, -- in this visit
}

local AUTOSAVE_TIME = 60
local LOCKED_RETRY_TIME = 6
local MAX_LOAD_ERRORS = 5
local FINAL_SAVE_TRIES = 4
local MAX_NAME = 50 -- characters. Roblox allows no more in an attribute while Server Authority is on.
local MIN_AWAY_MESSAGE = 60 -- a quick rejoin is paid, but not announced
local SHUTDOWN_TIME = 25 -- Roblox allows 30 seconds

local ABILITY_SLOTS: { number } = {}
for slot = 1, Config.AbilitySlots do
	table.insert(ABILITY_SLOTS, slot)
end

local MOST_SOLD = 500 -- fighters in one request. More than an inventory holds.

local PlayerData = {}

local random = Random.new() -- for the chests and the stats of heroes

local visits: { [Player]: Visit } = {}
local listeners: { (Player) -> () } = {}
local unfinished = 0 -- visits that are still loading or making their final save

local function getOwnedLevel(data: SaveStore.Data, itemId: string): number
	return if itemId == "Level" then Economy.getProgress(data.HighestLevel, data.HighestStage) else data.Upgrades[itemId]
end

-- Checked music settings, or nil if there are none or something is wrong with them.
local function readMusic(value: any): Music?
	if type(value) ~= "table" then
		return nil
	end
	local choice, volume, lobby, run = value.Choice, value.Volume, value.Lobby, value.Run
	if type(choice) ~= "string" or #choice > MAX_NAME or type(volume) ~= "number" or volume ~= volume then
		return nil
	end
	if type(lobby) ~= "boolean" or type(run) ~= "boolean" then
		return nil
	end
	return { Choice = choice, Volume = math.clamp(math.round(volume), 0, 100), Lobby = lobby, Run = run }
end

-- The rarities that sell by themselves, for the player's screen: "Rare,Epic"
local function listAutoSell(data: SaveStore.Data): string
	local list: { string } = {}
	for _, rarity in Config.AutoSell do
		if data.AutoSell[rarity] then
			table.insert(list, rarity)
		end
	end
	return table.concat(list, ",")
end

-- Sets a number or text that the player's screen reads. These aren't attributes, because all of a player's
-- attributes together have to fit in 1,024 bytes.
local function setValue(player: Player, folder: string, name: string, value: number | string)
	local values = player:FindFirstChild(folder)
	local item = values and values:FindFirstChild(name)
	if item then
		(item :: any).Value = value
	end
end

local function show(visit: Visit)
	local data = visit.Data
	if not data then
		return
	end
	local player = visit.Player
	-- Before Yen, because the player's screen takes Yen as the sign that the save has loaded.
	local music = readMusic(data.Music)
	if music then
		Display.set(player, "MusicChoice", music.Choice)
		Display.set(player, "MusicVolume", music.Volume)
		Display.set(player, "MusicLobby", music.Lobby)
		Display.set(player, "MusicRun", music.Run)
	end
	Display.set(player, "Loaded", true) -- after the music, for Client/MusicSave
	player:SetAttribute("AutoSell", listAutoSell(data))
	player:SetAttribute("Legacy", data.Legacy)
	player:SetAttribute("Yen", data.Yen)
	for _, item in Economy.Shop do
		player:SetAttribute(item.Attribute, getOwnedLevel(data, item.Id))
	end
	setValue(player, "leaderstats", "Yen", data.Yen)
end

local function announceChange(player: Player)
	for _, listener in listeners do
		task.spawn(listener, player)
	end
end

local function wholeNumber(value: any, minimum: number): number
	if type(value) ~= "number" or value ~= value or value == math.huge then
		return minimum
	end
	return math.max(math.floor(value), minimum)
end

-- The stats of a fighter in a save, if they could be right.
local function readStats(value: any): Economy.Stats?
	if type(value) ~= "table" then
		return nil
	end
	local highest = #Config.Stats.Grades
	return {
		Yen = math.min(wholeNumber(value.Yen, 1), highest),
		Power = math.min(wholeNumber(value.Power, 1), highest),
		Rolls = wholeNumber(value.Rolls, 1),
	}
end

-- Repairs the squad in a save. With the feature off nothing is touched, so it is all still there afterwards.
local function prepareSquad(data: SaveStore.Data)
	if not Squad.isOn() then
		return
	end
	local saved: { [string]: any } = if type(data.Squad) == "table" then data.Squad :: any else {}
	-- Saves from before there were more stages only have a number, all from the first one.
	local boxes: { [string]: number } = {}
	if type(saved.Boxes) == "table" then
		for stage, count in saved.Boxes do
			if Squad.isStage(tonumber(stage)) and wholeNumber(count, 0) > 0 then
				boxes[tostring(tonumber(stage))] = wholeNumber(count, 0)
			end
		end
	elseif wholeNumber(saved.Boxes, 0) > 0 then
		boxes["1"] = wholeNumber(saved.Boxes, 0)
	end
	saved.Boxes = boxes
	saved.Sent = wholeNumber(saved.Sent, 0)
	saved.SinceArcane = wholeNumber(saved.SinceArcane, 0)
	saved.Golden = wholeNumber(saved.Golden, 0)
	local week = saved.Week
	saved.Week = if type(week) == "table" and type(week.Week) == "number"
		then { Week = week.Week, Score = wholeNumber(week.Score, 0) }
		else { Week = -1, Score = 0 } -- renewed as soon as someone asks for it
	local day = saved.Daily
	if type(day) ~= "table" or type(day.Counts) ~= "table" or type(day.Claimed) ~= "table" then
		saved.Daily = Daily.new(-1) -- renewed as soon as someone asks for it
	else
		day.Day = if type(day.Day) == "number" then day.Day else -1
		day.Deliveries = wholeNumber(day.Deliveries, 0)
		for kind, count in day.Counts do
			day.Counts[kind] = wholeNumber(count, 0)
		end
	end
	local trip = saved.Trip
	if type(trip) ~= "table" or type(trip.Heroes) ~= "table" or type(trip.At) ~= "number" then
		saved.Trip = nil
	else
		trip.At = math.min(trip.At, os.time()) -- a server with a wrong clock can't make a trip last for days
		trip.Stage = if Squad.isStage(trip.Stage) then trip.Stage else 1
		trip.Row = math.clamp(wholeNumber(trip.Row, 1), 1, #Config.Squad.Rows)
		trip.Time = Squad.repairTime(trip.Time)
		if trip.Fall ~= nil and not Squad.isSection(trip.Stage, trip.Fall) then
			trip.Fall = 1 -- the course has changed since
		end
		trip.Slip = if Squad.isSection(trip.Stage, trip.Slip) then trip.Slip else nil
	end
	local fallen = saved.Fallen
	if type(fallen) ~= "table" or wholeNumber(fallen.Boxes, 0) < 1 then
		saved.Fallen = nil
	else
		fallen.Stage = if Squad.isStage(fallen.Stage) then fallen.Stage else 1
		if not Squad.isSection(fallen.Stage, fallen.Section) then
			fallen.Section = 1
		end
	end
	data.Squad = saved
end

-- Fills in anything missing. Fields it doesn't know about are kept, so an older
-- server can't erase progress added by a newer version of the game.
local function prepare(data: SaveStore.Data)
	data.Yen = wholeNumber(data.Yen, 0)

	-- Owned fighters, stored by a number that is never reused: { ["1"] = { Id = "RookieNinja", Spot = 2 } }
	data.Fighters = if type(data.Fighters) == "table" then data.Fighters else {}
	data.NextFighter = wholeNumber(data.NextFighter, 1)
	-- Relics nobody is wearing, by id: { ["Stray Scroll|2"] = 3 }. The ones from before the ninja
	-- relics are gone.
	data.Relics = if type(data.Relics) == "table" then data.Relics else {}
	for id in data.Relics do
		if not Economy.getRelic(id) then
			data.Relics[id] = nil
		end
	end
	-- Every fighter they have ever owned: { RookieNinja = true }. Selling one keeps it here.
	data.Index = if type(data.Index) == "table" then data.Index else {}
	local usedSpots: { [number]: boolean } = {}
	local usedSlots: { [any]: boolean } = {}
	local pets = 0
	for key, fighter in data.Fighters do
		-- One hero for each hotbar slot, and one slot for each kind of ability.
		local slot, design = fighter.Ability, Fighters[fighter.Id]
		if slot ~= nil then
			if design and table.find(ABILITY_SLOTS, slot) and not usedSlots[slot] and not usedSlots[design.Ability] then
				usedSlots[slot], usedSlots[design.Ability] = true, true
			else
				fighter.Ability = nil
			end
		end
		if fighter.Pet == true and pets < Config.MaxPets then
			pets += 1
		else
			fighter.Pet = nil
		end
		if Fighters[fighter.Id] then
			data.Index[fighter.Id] = true -- also fills it in for saves from before the Index
		end
		fighter.Evolved = if fighter.Evolved == true then true else nil
		-- Saves from before heroes had levels can have up to 10 levels of training, each worth five of these.
		local level = math.max(wholeNumber(fighter.Level, 1), 1 + math.min(wholeNumber(fighter.Training, 0), 10) * 5)
		local xp = wholeNumber(fighter.XP, 0)
		fighter.Level, fighter.XP, fighter.Training = level, nil, nil
		Levels.add(fighter, xp)
		fighter.Stats = readStats(fighter.Stats)
		local worn: { string } = {}
		for _, id in if type(fighter.Relics) == "table" then fighter.Relics else {} do
			if Economy.getRelic(id) and #worn < Config.RelicsPerFighter then
				table.insert(worn, id)
			end
		end
		fighter.Relics = if #worn > 0 then worn else nil
		data.NextFighter = math.max(data.NextFighter, (tonumber(key) or 0) + 1)
		if fighter.Spot then
			if usedSpots[fighter.Spot] then
				fighter.Spot = nil -- two fighters can't share a spot
			else
				usedSpots[fighter.Spot] = true
			end
		end
	end

	local upgrades: { [string]: any } = if type(data.Upgrades) == "table" then data.Upgrades :: any else {}
	upgrades.Speed = wholeNumber(upgrades.Speed, 0)
	upgrades.Jump = wholeNumber(upgrades.Jump, 0)
	upgrades.DeliveryBonus = wholeNumber(upgrades.DeliveryBonus, 0)
	upgrades.House = wholeNumber(upgrades.House, 1)
	data.Upgrades = upgrades
	data.HighestLevel = wholeNumber(data.HighestLevel, 1)
	-- Saves from before there were stages start at the first one of their highest world.
	data.HighestStage = math.min(wholeNumber(data.HighestStage, 1), Economy.StagesPerWorld)
	data.Legacy = math.min(wholeNumber(data.Legacy, 0), Config.Legacy.Most)
	data.PlayerLevel, data.XP = nil, nil -- players had a level themselves for one day
	-- The step of the tutorial they are at. Saves from before it existed have already played.
	if type(data.Tutorial) ~= "string" then
		data.Tutorial = if next(data.Index) then Tutorial.Done else Tutorial.Steps[1].Id
	end
	-- The stage they were playing, by its place in Economy.Stages. Empty in saves from before this existed.
	data.LastStage = if type(data.LastStage) == "number" then wholeNumber(data.LastStage, 1) else nil
	-- Rarities whose new heroes are sold straight away: { Rare = true }
	local autoSell: { [string]: boolean } = {}
	for _, rarity in Config.AutoSell do
		if type(data.AutoSell) == "table" and data.AutoSell[rarity] == true then
			autoSell[rarity] = true
		end
	end
	data.AutoSell = autoSell
	-- Their fastest delivery on each stage, in seconds, by its place in Economy.Stages: { ["1"] = 41.7 }
	local times: { [string]: number } = {}
	for progress, seconds in if type(data.BestTimes) == "table" then data.BestTimes :: any else {} do
		if type(progress) == "string" and type(seconds) == "number" and seconds > 0 then
			times[progress] = seconds
		end
	end
	data.BestTimes = times
	prepareSquad(data)
end

-- Pays for the time since the last save, and returns the Yen and the seconds away.
-- Only the server's clock is used, so changing a phone's clock does nothing.
local function payOffline(data: SaveStore.Data): (number, number)
	local lastSeen = data.LastSeen
	if type(lastSeen) ~= "number" then
		return 0, 0 -- a new player, or a save from before this existed
	end

	local income = 0
	for _, fighter in data.Fighters do
		if fighter.Spot then
			income += Economy.getIncome(fighter)
		end
	end
	income *= 1 + Config.Legacy.Yen * data.Legacy
	local away = math.clamp(os.time() - lastSeen, 0, Config.OfflineHours * 3600)
	local earned = math.floor(income * away * Config.OfflineShare)
	data.Yen += earned
	return earned, away
end

local function finalSave(visit: Visit)
	local data = visit.Data
	if not data or not visit.CanSave then
		return
	end
	data.LastSeen = os.time()
	for try = 1, FINAL_SAVE_TRIES do
		-- "lost" also ends this: the save was already released, or another server has it.
		if SaveStore.save(visit.Player.UserId, visit.Id, data, true) ~= "error" then
			return
		end
		if try < FINAL_SAVE_TRIES then
			task.wait(2 ^ (try - 1))
		end
	end
	warn(`Final save failed for {visit.Player.UserId}`)
end

local function loadData(visit: Visit): SaveStore.Data?
	local errors = 0
	local deadline = os.clock() + SaveStore.LockExpiry + 30

	while not visit.Closed and os.clock() < deadline do
		local result, data = SaveStore.load(visit.Player.UserId, visit.Id)
		if result == "ok" then
			visit.CanSave = true
			return data or {}
		elseif result == "locked" then
			task.wait(LOCKED_RETRY_TIME)
		else
			errors += 1
			if RunService:IsStudio() then
				warn("Playing without saving. Publish the game and turn on Studio Access to API Services to test saves.")
				return {}
			elseif errors >= MAX_LOAD_ERRORS then
				break
			end
			task.wait(2 ^ (errors - 1))
		end
	end
	return nil
end

local function open(visit: Visit)
	local data = loadData(visit)
	if data then
		prepare(data)
		local earned, away = payOffline(data)
		data.Yen += visit.Pending
		visit.Pending = 0
		visit.Away = if type(data.LastSeen) == "number" then math.max(os.time() - data.LastSeen, 0) else 0
		visit.Data = data
		if visit.Closed then
			finalSave(visit) -- they left while it was loading
		else
			show(visit)
			announceChange(visit.Player)
			if earned > 0 and away >= MIN_AWAY_MESSAGE then
				visit.Player:SetAttribute("OfflineYen", earned) -- the screen shows a message
			end
		end
	elseif not visit.Closed then
		-- Never start someone on an empty save, or it could replace their real one.
		visit.Player:Kick("Your save couldn't be loaded, so nothing was changed. Please rejoin in a few minutes.")
	end
end

local function close(player: Player)
	local visit = visits[player]
	if not visit then
		return
	end
	visits[player] = nil
	visit.Closed = true

	-- If it's still loading, open() makes the final save instead.
	if visit.Data then
		unfinished += 1
		task.spawn(function()
			finalSave(visit)
			unfinished -= 1
		end)
	end
end

local function onPlayerAdded(player: Player)
	if visits[player] then
		return
	end
	local visit: Visit = {
		Id = HttpService:GenerateGUID(false),
		Player = player,
		Data = nil,
		Pending = 0,
		CanSave = false,
		Closed = false,
		Away = 0,
		Deliveries = 0,
	}
	visits[player] = visit

	local leaderstats = Instance.new("Folder")
	leaderstats.Name = "leaderstats"
	local yen = Instance.new("IntValue")
	yen.Name = "Yen"
	yen.Parent = leaderstats
	leaderstats.Parent = player
	local progress = Instance.new("Folder")
	progress.Name = "Progress"
	local tutorial = Instance.new("StringValue") -- TutorialService sets it
	tutorial.Name = "Tutorial"
	tutorial.Parent = progress
	progress.Parent = player

	unfinished += 1
	task.spawn(function()
		open(visit)
		unfinished -= 1
	end)
end

local function autosave(visit: Visit)
	local data = visit.Data
	if not data or not visit.CanSave then
		return
	end
	data.LastSeen = os.time()
	local result = SaveStore.save(visit.Player.UserId, visit.Id, data, false)
	if result == "lost" and not visit.Closed then
		visit.CanSave = false
		visit.Player:Kick("Your save was opened on another server. Please rejoin.")
	end
end

function PlayerData.addYen(player: Player, amount: number): boolean
	local visit = visits[player]
	if not visit then
		return false
	end
	local data = visit.Data
	if data then
		data.Yen += amount
		show(visit)
	else
		visit.Pending += amount
	end
	return true
end

local function getData(player: Player): SaveStore.Data?
	local visit = visits[player]
	return visit and visit.Data
end

-- True once the save is ready. Block pickups and purchases until then.
function PlayerData.isLoaded(player: Player): boolean
	return getData(player) ~= nil
end

-- Gives XP to these heroes, or to every hero that the player uses: in the house, in the hotbar or following them.
-- Returns how many went up a level.
function PlayerData.addHeroXP(player: Player, amount: number, keys: { string }?): number
	local data = getData(player)
	local raised = 0
	if not data or amount <= 0 then
		return raised
	end
	for key, fighter in data.Fighters do
		local isMeant = if keys then table.find(keys, key) ~= nil else fighter.Spot ~= nil or fighter.Ability ~= nil or fighter.Pet == true
		if isMeant and Fighters[fighter.Id] and Levels.add(fighter, amount) > 0 then
			raised += 1
		end
	end
	announceChange(player)
	return raised
end

-- Whether the inventory has room for this many more fighters. Placed ones don't count.
function PlayerData.canHold(player: Player, count: number): boolean
	local data = getData(player)
	if not data then
		return false
	end
	local waiting = 0
	for _, fighter in data.Fighters do
		if not fighter.Spot then
			waiting += 1
		end
	end
	return waiting + count <= Config.InventoryLimit
end

-- Adds a whole delivery, or nothing if any part of it is wrong or won't fit.
-- Never waits, so calling it straight after addYen saves both together.
-- Heroes of a rarity that the player auto-sells are sold here instead, except the first one they ever get of
-- a hero. The list has the Yen paid for each of those, by its place in fighters.
function PlayerData.addFighters(player: Player, fighters: { NewFighter }): (boolean, { [number]: number })
	local visit = visits[player]
	local data = visit and visit.Data
	local sold: { [number]: number } = {}
	if not visit or not data or #fighters == 0 or not PlayerData.canHold(player, #fighters) then
		return false, sold
	end
	for _, fighter in fighters do
		if not Fighters[fighter.Id] or (fighter.Modifier ~= nil and type(fighter.Modifier) ~= "string") then
			warn(`Rejected a delivery with an unknown fighter: {fighter.Id}`)
			return false, sold
		end
	end

	for place, fighter in fighters do
		if data.Index[fighter.Id] and data.AutoSell[Fighters[fighter.Id].Rarity] then
			sold[place] = Economy.getSellPrice({ Id = fighter.Id, Modifier = fighter.Modifier })
			data.Yen += sold[place]
		else
			data.Fighters[tostring(data.NextFighter)] = { Id = fighter.Id, Modifier = fighter.Modifier }
			data.NextFighter += 1
			data.Index[fighter.Id] = true
		end
	end
	if next(sold) then
		show(visit)
	end
	announceChange(player)
	return true, sold
end

-- Turns auto-sell on or off for new heroes of a rarity. It never touches heroes that the player already has.
function PlayerData.setAutoSell(player: Player, rarity: string, on: boolean): boolean
	local visit = visits[player]
	local data = visit and visit.Data
	if not visit or not data or not table.find(Config.AutoSell, rarity) then
		return false
	end
	data.AutoSell[rarity] = if on then true else nil
	show(visit)
	return true
end

-- The stage that the player was playing last, by its place in Economy.Stages, or nothing if it isn't known.
function PlayerData.getLastStage(player: Player): number?
	local data = getData(player)
	return if data then data.LastStage else nil
end

-- IslandService calls this when a course changes. It is saved with everything else.
function PlayerData.setLastStage(player: Player, progress: number)
	local data = getData(player)
	if data then
		data.LastStage = progress
	end
end

-- The player's fastest delivery on a stage, by its place in Economy.Stages.
function PlayerData.getBestTime(player: Player, progress: number): number?
	local data = getData(player)
	return if data then data.BestTimes[tostring(progress)] else nil
end

-- Keeps the time of a delivery if it is the fastest one. addFighters comes right after it and tells everyone.
function PlayerData.addTime(player: Player, progress: number, seconds: number)
	local data = getData(player)
	local best = PlayerData.getBestTime(player, progress)
	if data and seconds > 0 and (not best or seconds < best) then
		data.BestTimes[tostring(progress)] = math.floor(seconds * 100) / 100
	end
end

-- Everything the player owns, oldest first. These are copies.
function PlayerData.getFighters(player: Player): { OwnedFighter }
	local data = getData(player)
	local owned: { OwnedFighter } = {}
	if data then
		for key, fighter in data.Fighters do
			table.insert(owned, {
				Key = key,
				Id = fighter.Id,
				Modifier = Economy.getModifier(fighter.Modifier),
				Spot = fighter.Spot,
				Relics = if fighter.Relics then table.clone(fighter.Relics) else nil,
				Pet = fighter.Pet,
				Ability = fighter.Ability,
				Evolved = fighter.Evolved,
				Level = fighter.Level,
				XP = fighter.XP,
				Stats = if fighter.Stats then table.clone(fighter.Stats) else nil,
			})
		end
		table.sort(owned, function(a, b)
			return (tonumber(a.Key) or 0) < (tonumber(b.Key) or 0)
		end)
	end
	return owned
end

-- Moves a fighter from the inventory to the first free spot in the house.
function PlayerData.placeFighter(player: Player, key: string): boolean
	local data = getData(player)
	local chosen = data and data.Fighters[key]
	if not data or not chosen or chosen.Spot then
		return false
	end
	local usedSpots: { [number]: boolean } = {}
	for _, fighter in data.Fighters do
		if fighter.Spot then
			usedSpots[fighter.Spot] = true
		end
	end
	for spot = 1, Economy.getHouseSpots(data.Upgrades.House) do
		if not usedSpots[spot] then
			chosen.Spot = spot
			announceChange(player)
			return true
		end
	end
	return false
end

-- Moves a fighter from the house back to the inventory.
function PlayerData.removeFighter(player: Player, key: string): boolean
	local data = getData(player)
	local chosen = data and data.Fighters[key]
	if not chosen or not chosen.Spot then
		return false
	end
	chosen.Spot = nil
	announceChange(player)
	return true
end

-- Makes a fighter follow the player, or stops it. Works for placed fighters too. Each one
-- counts separately, so matching fighters can follow together.
function PlayerData.setPet(player: Player, key: string, follow: boolean): boolean
	local data = getData(player)
	local chosen = data and data.Fighters[key]
	if not data or not chosen or (chosen.Pet == true) == follow then
		return false
	end
	if follow then
		local pets = 0
		for _, fighter in data.Fighters do
			pets += if fighter.Pet then 1 else 0
		end
		if pets >= Config.MaxPets then
			return false
		end
	end
	chosen.Pet = if follow then true else nil
	announceChange(player)
	return true
end

-- Puts an owned hero's ability in a hotbar slot, or takes it out with nil. Works for placed
-- heroes too. Whoever was in that slot leaves it, and so does another hero of the same class.
function PlayerData.setAbility(player: Player, key: string, slot: number?): boolean
	local data = getData(player)
	local chosen = data and data.Fighters[key]
	local design = chosen and Fighters[chosen.Id]
	if not data or not chosen or not design or chosen.Ability == slot then
		return false
	end
	if slot ~= nil then
		if not table.find(ABILITY_SLOTS, slot) then
			return false
		end
		for _, fighter in data.Fighters do
			local other = Fighters[fighter.Id]
			if fighter.Ability == slot or (fighter.Ability and other and other.Ability == design.Ability) then
				fighter.Ability = nil
			end
		end
	end
	chosen.Ability = slot
	announceChange(player)
	return true
end

-- The player's squad, or nothing while the save is loading. This is the save itself, not a copy: only SquadService
-- changes it.
function PlayerData.getSquad(player: Player): SquadSave?
	local data = getData(player)
	return if data then data.Squad else nil
end

-- How many seconds the player was away before this visit. Only once: the next time it is 0.
function PlayerData.takeAway(player: Player): number
	local visit = visits[player]
	local away = if visit and visit.Data then visit.Away else 0
	if visit then
		visit.Away = 0
	end
	return away
end

-- What the player has done today, or nothing without a squad. It starts again every day.
function PlayerData.getDaily(player: Player): Daily.Progress?
	local squad = PlayerData.getSquad(player)
	if not squad or not Squad.isOn() then
		return nil
	end
	local today = Daily.getDay(os.time())
	if squad.Daily.Day ~= today then
		squad.Daily = Daily.new(today)
	end
	return squad.Daily
end

-- The player's count for the board of this week, or nothing without a squad. It starts again every week.
function PlayerData.getWeek(player: Player): Weekly.Progress?
	local squad = PlayerData.getSquad(player)
	if not squad or not Squad.isOn() then
		return nil
	end
	local week = Weekly.getWeek(os.time())
	if squad.Week.Week ~= week then
		squad.Week = { Week = week, Score = 0 }
	end
	return squad.Week
end

-- Counts something for today's missions.
function PlayerData.countDaily(player: Player, kind: string, count: number)
	local progress = PlayerData.getDaily(player)
	if progress then
		progress.Counts[kind] = (progress.Counts[kind] or 0) + count
	end
end

-- Whether the next delivery pays double, as the first ones of a day do.
function PlayerData.isDouble(player: Player): boolean
	local progress = PlayerData.getDaily(player)
	return progress ~= nil and Daily.isDouble(progress)
end

-- Call it once for every delivery, after its Yen has been worked out. Returns how many heroes went up a level.
function PlayerData.countDelivery(player: Player, heroes: number): number
	local visit = visits[player]
	if visit then
		visit.Deliveries += 1
	end
	local progress = PlayerData.getDaily(player)
	if progress then
		progress.Deliveries += 1
		PlayerData.countDaily(player, "Runs", 1)
		PlayerData.countDaily(player, "Heroes", heroes)
		if heroes >= 2 then
			PlayerData.countDaily(player, "Pairs", 1)
		end
	end
	return PlayerData.addHeroXP(player, Config.HeroLevels.XP.Run + Config.HeroLevels.XP.Hero * heroes)
end

-- How many deliveries they have made in this visit.
function PlayerData.getDeliveries(player: Player): number
	local visit = visits[player]
	return if visit then visit.Deliveries else 0
end

-- The step of the tutorial in the save: an Id in Shared/Tutorial, or Tutorial.Done. TutorialService sets it.
function PlayerData.getTutorial(player: Player): string?
	local data = getData(player)
	return if data then data.Tutorial else nil
end

function PlayerData.setTutorial(player: Player, id: string)
	local data = getData(player)
	if data then
		data.Tutorial = id
	end
end

-- They got away from the Lantern Maw. The first time every day it pays a golden box. Returns whether it did.
function PlayerData.countBoss(player: Player): boolean
	local progress, squad = PlayerData.getDaily(player), PlayerData.getSquad(player)
	if not progress or not squad or progress.Boss then
		return false
	end
	progress.Boss = true
	squad.Golden += 1
	return true
end

-- Golden boxes that they found on a course. The Squad menu opens them.
function PlayerData.addGolden(player: Player, count: number): boolean
	local squad = PlayerData.getSquad(player)
	if not squad then
		return false
	end
	squad.Golden += count
	return true
end

-- Whether this fighter is on a trip. Then it can't be sold.
local function isAway(data: SaveStore.Data, key: string): boolean
	local squad: SquadSave? = data.Squad
	local trip = if squad and Squad.isOn() then squad.Trip else nil
	return trip ~= nil and table.find(trip.Heroes, key) ~= nil
end

-- Moves a fighter's relics back to the player's spare ones.
local function returnRelics(data: SaveStore.Data, fighter: { [string]: any })
	for _, name in fighter.Relics or {} do
		data.Relics[name] = (data.Relics[name] or 0) + 1
	end
	fighter.Relics = nil
end

-- Pays for the rest of a hero's level. Works for every hero that the player owns.
function PlayerData.raiseFighter(player: Player, key: string): boolean
	local visit = visits[player]
	local data = visit and visit.Data
	local chosen = data and data.Fighters[key]
	local price = if chosen and Fighters[chosen.Id] then Economy.getLevelPrice(chosen) else nil
	if not visit or not data or not chosen or not price or data.Yen < price then
		return false
	end
	data.Yen -= price
	Levels.add(chosen, (Levels.getNeeded(Levels.get(chosen)) or 0) - (chosen.XP or 0))
	show(visit)
	announceChange(player)
	return true
end

-- Rerolls one stat of a hero for Yen. It can get better or worse. Works for every hero that the player owns.
function PlayerData.rollStat(player: Player, key: string, stat: Economy.Stat): boolean
	local visit = visits[player]
	local data = visit and visit.Data
	local chosen = data and data.Fighters[key]
	if not visit or not data or not chosen or not Fighters[chosen.Id] then
		return false
	end
	local price = Economy.getRollPrice(chosen.Id)
	if data.Yen < price then
		return false
	end
	data.Yen -= price
	local stats: Economy.Stats = chosen.Stats or { Yen = 1, Power = 1, Rolls = 0 };
	(stats :: any)[stat] = Economy.pickGrade(random:NextNumber())
	stats.Rolls += 1
	chosen.Stats = stats
	show(visit)
	announceChange(player)
	return true
end

-- Merges copies into a hero, and says whether it worked. Only plain ones that nobody uses are taken. The hero gets
-- their XP, and their relics go back to the player. All of it happens together, or nothing does.
function PlayerData.evolveFighter(player: Player, key: string): boolean
	local data = getData(player)
	local chosen = data and data.Fighters[key]
	if not data or not chosen or chosen.Evolved or not Fighters[chosen.Id] or not Squad.isOn() then
		return false
	end
	local needed = Squad.getCopies(chosen.Id) - 1
	local copies: { string } = {}
	for other, fighter in data.Fighters do
		if #copies < needed and other ~= key and fighter.Id == chosen.Id and Squad.isSpare(fighter) and not isAway(data, other) then
			table.insert(copies, other)
		end
	end
	if #copies < needed then
		return false
	end
	for _, other in copies do
		Levels.add(chosen, Levels.getTotal(data.Fighters[other]))
		returnRelics(data, data.Fighters[other])
		data.Fighters[other] = nil
	end
	chosen.Evolved = true
	announceChange(player)
	return true
end

-- Every fighter the player has ever owned, by id. This is a copy.
function PlayerData.getIndex(player: Player): { [string]: boolean }
	local data = getData(player)
	return if data then table.clone(data.Index) else {}
end

-- Spare relics by id, with how many. This is a copy.
function PlayerData.getRelics(player: Player): { [string]: number }
	local data = getData(player)
	return if data then table.clone(data.Relics) else {}
end

-- Buys and opens a chest, and returns the relic's id, or nil if it wasn't bought.
-- The price is taken and the relic given together.
function PlayerData.openCrate(player: Player, crateName: string): string?
	local visit = visits[player]
	local data = visit and visit.Data
	local crate = Economy.getCrate(crateName)
	if not visit or not data or not crate or data.Yen < crate.Price then
		return nil
	end
	local relic = Economy.pickRelic(crate, random:NextNumber(), random:NextNumber(), random:NextNumber())
	data.Yen -= crate.Price
	data.Relics[relic] = (data.Relics[relic] or 0) + 1
	show(visit)
	announceChange(player)
	return relic
end

-- Puts a spare relic on a fighter. Works for placed fighters and ones in the inventory.
function PlayerData.equipRelic(player: Player, key: string, relicId: string): boolean
	local data = getData(player)
	local chosen = data and data.Fighters[key]
	if not data or not chosen or not Economy.getRelic(relicId) then
		return false
	end
	local spare = data.Relics[relicId] or 0
	local worn = chosen.Relics or {}
	if spare < 1 or #worn >= Config.RelicsPerFighter then
		return false
	end
	table.insert(worn, relicId)
	chosen.Relics = worn
	data.Relics[relicId] = if spare > 1 then spare - 1 else nil
	announceChange(player)
	return true
end

-- Takes one relic off a fighter and makes it spare again.
function PlayerData.removeRelic(player: Player, key: string, relicId: string): boolean
	local data = getData(player)
	local chosen = data and data.Fighters[key]
	local worn = chosen and chosen.Relics
	local index = worn and table.find(worn, relicId)
	if not data or not chosen or not worn or not index then
		return false
	end
	table.remove(worn, index)
	if #worn == 0 then
		chosen.Relics = nil
	end
	data.Relics[relicId] = (data.Relics[relicId] or 0) + 1
	announceChange(player)
	return true
end

-- Sells fighters from the inventory together, and returns the Yen paid and how many were sold. Skips
-- any that can't be sold. Placed fighters must be taken out first, so nobody sells one by accident.
function PlayerData.sellFighters(player: Player, keys: { unknown }): (number, number)
	local visit = visits[player]
	local data = visit and visit.Data
	if not visit or not data then
		return 0, 0
	end
	local paid, count = 0, 0
	for index = 1, math.min(#keys, MOST_SOLD) do
		local key = keys[index]
		local chosen = if type(key) == "string" then data.Fighters[key] else nil
		if chosen and not chosen.Spot and Fighters[chosen.Id] and not isAway(data, key :: string) then
			paid += Economy.getSellPrice(chosen)
			count += 1
			returnRelics(data, chosen)
			data.Fighters[key :: string] = nil -- so the same key can't pay twice
		end
	end
	if count > 0 then
		data.Yen += paid
		show(visit)
		announceChange(player)
	end
	return paid, count
end

-- Buys the next level of something in Economy.Shop. The price is taken and the level given
-- together. The item's attribute changes, and onChanged listeners run, when this works.
function PlayerData.buy(player: Player, itemId: string): boolean
	local visit = visits[player]
	local data = visit and visit.Data
	local item = Economy.getShopItem(itemId)
	if not visit or not data or not item then
		return false
	end
	local owned = getOwnedLevel(data, itemId)
	local nextLevel = item.Levels[owned + 1]
	if not nextLevel or data.Yen < nextLevel.Price then
		return false
	end

	data.Yen -= nextLevel.Price
	if itemId == "Level" then
		data.HighestLevel, data.HighestStage = nextLevel.Level, nextLevel.Stage
	else
		data.Upgrades[itemId] = owned + 1
	end
	show(visit)
	announceChange(player)
	return true
end

-- Starts the worlds and the Yen again, for more Yen for good. Only with every stage unlocked, and never during a
-- run or while a squad is out, because its stage would be locked. Heroes, relics, the house, upgrades and boxes
-- stay. Returns how many Legacies the player has now, or nothing if it wasn't possible.
function PlayerData.startLegacy(player: Player): number?
	local visit = visits[player]
	local data = visit and visit.Data
	local numbers = Config.Legacy
	if not visit or not data or not numbers.On or data.Legacy >= numbers.Most or player:GetAttribute("Carrying") then
		return nil
	end
	local squad = PlayerData.getSquad(player)
	if squad and Squad.isOn() and (squad.Trip or squad.Fallen) then
		return nil
	end
	if getOwnedLevel(data, "Level") < #Economy.Stages then
		return nil
	end
	data.Legacy += 1
	data.Yen = 0
	data.HighestLevel, data.HighestStage = 1, 1
	show(visit)
	announceChange(player)
	return data.Legacy
end

-- Remembers the player's music settings. Requests checks that the song exists.
function PlayerData.setMusic(player: Player, value: unknown): boolean
	local visit = visits[player]
	local data = visit and visit.Data
	local music = readMusic(value)
	if not visit or not data or not music then
		return false
	end
	data.Music = music
	show(visit)
	return true
end

-- Runs when a save loads, or when a player's fighters or purchases change.
function PlayerData.onChanged(listener: (Player) -> ())
	table.insert(listeners, listener)
end

-- A copy, so changing it can't change the save. Starting values until the save loads.
function PlayerData.getUpgrades(player: Player): Upgrades
	local data = getData(player)
	if not data then
		return { Speed = 0, Jump = 0, DeliveryBonus = 0, House = 1, HighestLevel = 1, HighestStage = 1, Progress = 1 }
	end
	return {
		Speed = data.Upgrades.Speed,
		Jump = data.Upgrades.Jump,
		DeliveryBonus = data.Upgrades.DeliveryBonus,
		House = data.Upgrades.House,
		HighestLevel = data.HighestLevel,
		HighestStage = data.HighestStage,
		Progress = getOwnedLevel(data, "Level"),
	}
end

function PlayerData.start()
	Players.PlayerAdded:Connect(onPlayerAdded)
	Players.PlayerRemoving:Connect(close)
	for _, player in Players:GetPlayers() do
		onPlayerAdded(player)
	end

	task.spawn(function()
		while true do
			task.wait(AUTOSAVE_TIME)
			for _, visit in visits do
				task.spawn(autosave, visit)
			end
		end
	end)

	-- Keep the server open until everyone's progress is saved.
	game:BindToClose(function()
		for _, player in Players:GetPlayers() do
			close(player)
		end
		local deadline = os.clock() + SHUTDOWN_TIME
		while unfinished > 0 and os.clock() < deadline do
			task.wait(0.1)
		end
	end)
end

return PlayerData
