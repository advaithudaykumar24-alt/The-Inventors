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
local Economy = require(ReplicatedStorage.Shared.Economy)
local Fighters = require(ReplicatedStorage.Shared.Fighters)
local RaceConfig = require(ReplicatedStorage.Shared.Race.RaceConfig)
local RaceMath = require(ReplicatedStorage.Shared.Race.RaceMath)
local PassService = require(script.Parent.PassService)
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

-- What someone won in a race. Chests is there for the winner, who picks one of them.
export type RacePrize = { Yen: number, Trophies: number, Total: number, Chests: { string }? }

type Visit = {
	Id: string,
	Player: Player,
	Data: SaveStore.Data?, -- nil until loaded
	Pending: number,
	CanSave: boolean,
	Closed: boolean, -- the player has left
}

local AUTOSAVE_TIME = 60
local LOCKED_RETRY_TIME = 6
local MAX_LOAD_ERRORS = 5
local FINAL_SAVE_TRIES = 4
local MAX_NAME = 50 -- characters. Roblox allows no more in an attribute while Server Authority is on.
local MIN_AWAY_MESSAGE = 60 -- a quick rejoin is paid, but not announced
local PASS_WAIT = 4 -- the most seconds that a save waits for the gamepasses
local SHUTDOWN_TIME = 25 -- Roblox allows 30 seconds

local ABILITY_SLOTS: { number } = {}
for slot = 1, Config.MaxAbilitySlots do -- HouseService skips the ones that need a gamepass
	table.insert(ABILITY_SLOTS, slot)
end

local MOST_SOLD = 500 -- fighters in one request. More than an inventory holds.

local PlayerData = {}

local random = Random.new() -- for the chests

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

local function show(visit: Visit)
	local data = visit.Data
	if not data then
		return
	end
	local player = visit.Player
	-- Before Yen, because the player's screen takes Yen as the sign that the save has loaded.
	local music = readMusic(data.Music)
	if music then
		player:SetAttribute("MusicChoice", music.Choice)
		player:SetAttribute("MusicVolume", music.Volume)
		player:SetAttribute("MusicLobby", music.Lobby)
		player:SetAttribute("MusicRun", music.Run)
	end
	player:SetAttribute("Yen", data.Yen)
	for _, item in Economy.Shop do
		player:SetAttribute(item.Attribute, getOwnedLevel(data, item.Id))
	end
	player:SetAttribute("Trophies", data.Trophies)
	for choice = 1, RaceConfig.Chests.Choices do -- one attribute each, because they can only be short
		player:SetAttribute(`RacePrize{choice}`, if data.RacePrize then data.RacePrize[choice] else nil)
	end
	local leaderstats = player:FindFirstChild("leaderstats")
	local trophies = leaderstats and leaderstats:FindFirstChild("Trophies")
	if trophies and trophies:IsA("IntValue") then
		trophies.Value = data.Trophies
	end
	local yen = leaderstats and leaderstats:FindFirstChild("Yen")
	if yen and yen:IsA("IntValue") then
		yen.Value = data.Yen
	end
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
		-- One hero for each hotbar slot, and never the same hero twice.
		local slot, design = fighter.Ability, Fighters[fighter.Id]
		if slot ~= nil then
			if design and table.find(ABILITY_SLOTS, slot) and not usedSlots[slot] and not usedSlots[design.Id] then
				usedSlots[slot], usedSlots[design.Id] = true, true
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

	-- Races
	data.Trophies = wholeNumber(data.Trophies, 0)
	data.RaceWins = wholeNumber(data.RaceWins, 0)
	-- The chests that a winner still has to pick one from: names in Config.Crates.
	local prize = {}
	for _, name in if type(data.RacePrize) == "table" then data.RacePrize else {} do
		if type(name) == "string" and Economy.getCrate(name) and #prize < RaceConfig.Chests.Choices then
			table.insert(prize, name)
		end
	end
	data.RacePrize = if #prize > 0 then prize else nil
end

-- Pays for the time since the last save, and returns the Yen and the seconds away.
-- Only the server's clock is used, so changing a phone's clock does nothing.
local function payOffline(data: SaveStore.Data, yen: number): (number, number)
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
	local away = math.clamp(os.time() - lastSeen, 0, Config.OfflineHours * 3600)
	local earned = math.floor(income * away * Config.OfflineShare * yen)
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
		PassService.waitFor(visit.Player, PASS_WAIT) -- a gamepass changes what they earned
		local earned, away = payOffline(data, PassService.getYen(visit.Player))
		data.Yen += visit.Pending
		visit.Pending = 0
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
	}
	visits[player] = visit

	local leaderstats = Instance.new("Folder")
	leaderstats.Name = "leaderstats"
	local yen = Instance.new("IntValue")
	yen.Name = "Yen"
	yen.Parent = leaderstats
	local trophies = Instance.new("IntValue")
	trophies.Name = "Trophies"
	trophies.Parent = leaderstats
	leaderstats.Parent = player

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

-- Takes Yen for something that isn't saved, such as food. Returns false, and takes nothing, if the
-- player can't afford it.
function PlayerData.spendYen(player: Player, amount: number): boolean
	local visit = visits[player]
	local data = visit and visit.Data
	if not visit or not data or amount ~= amount or amount < 0 or data.Yen < amount then
		return false
	end
	data.Yen -= amount
	show(visit)
	return true
end

-- True once the save is ready. Block pickups and purchases until then.
function PlayerData.isLoaded(player: Player): boolean
	return getData(player) ~= nil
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
function PlayerData.addFighters(player: Player, fighters: { NewFighter }): boolean
	local data = getData(player)
	if not data or #fighters == 0 or not PlayerData.canHold(player, #fighters) then
		return false
	end
	for _, fighter in fighters do
		if not Fighters[fighter.Id] or (fighter.Modifier ~= nil and type(fighter.Modifier) ~= "string") then
			warn(`Rejected a delivery with an unknown fighter: {fighter.Id}`)
			return false
		end
	end

	for _, fighter in fighters do
		data.Fighters[tostring(data.NextFighter)] = { Id = fighter.Id, Modifier = fighter.Modifier }
		data.NextFighter += 1
		data.Index[fighter.Id] = true
	end
	announceChange(player)
	return true
end

-- Everything the player owns, oldest first. These are copies.
function PlayerData.getFighters(player: Player): { OwnedFighter }
	local data = getData(player)
	local owned: { OwnedFighter } = {}
	if data then
		for key, fighter in data.Fighters do
			table.insert(owned, { Key = key, Id = fighter.Id, Modifier = Economy.getModifier(fighter.Modifier), Spot = fighter.Spot, Relics = if fighter.Relics then table.clone(fighter.Relics) else nil, Pet = fighter.Pet, Ability = fighter.Ability })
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
-- heroes too. Whoever was in that slot leaves it, and so does another copy of the same hero.
function PlayerData.setAbility(player: Player, key: string, slot: number?): boolean
	local data = getData(player)
	local chosen = data and data.Fighters[key]
	local design = chosen and Fighters[chosen.Id]
	if not data or not chosen or not design or chosen.Ability == slot then
		return false
	end
	if slot ~= nil then
		if not table.find(ABILITY_SLOTS, slot) or slot > PassService.getAbilitySlots(player) then
			return false
		end
		for _, fighter in data.Fighters do
			if fighter.Ability == slot or (fighter.Ability and fighter.Id == chosen.Id) then
				fighter.Ability = nil
			end
		end
	end
	chosen.Ability = slot
	announceChange(player)
	return true
end

-- Moves a fighter's relics back to the player's spare ones.
local function returnRelics(data: SaveStore.Data, fighter: { [string]: any })
	for _, name in fighter.Relics or {} do
		data.Relics[name] = (data.Relics[name] or 0) + 1
	end
	fighter.Relics = nil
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

-- Buys one upgrade for a relic. The next one costs more, and there is no last one. key is the fighter who
-- wears it, or nil for a spare one. Returns the id of the relic as it is now.
function PlayerData.upgradeRelic(player: Player, relicId: string, key: string?): string?
	local visit = visits[player]
	local data = visit and visit.Data
	local relic = Economy.getRelic(relicId)
	if not visit or not data or not relic then
		return nil
	end
	local price, better = Economy.getUpgrade(relic, data.HighestLevel)
	if data.Yen < price or not Economy.getRelic(better) then
		return nil
	end
	if key then
		local wearer = data.Fighters[key]
		local worn = wearer and wearer.Relics
		local place = worn and table.find(worn, relicId)
		if not worn or not place then
			return nil
		end
		worn[place] = better
	else
		local spare = data.Relics[relicId] or 0
		if spare < 1 then
			return nil
		end
		data.Relics[relicId] = if spare > 1 then spare - 1 else nil
		data.Relics[better] = (data.Relics[better] or 0) + 1
	end
	data.Yen -= price
	show(visit)
	announceChange(player)
	return better
end

-- Pays for a race. standing is the place among all six prizes, and may lie between two of them, because a
-- race with fewer racers spreads them out. share makes the Yen less, for someone who didn't finish.
-- isWinner adds three chests of the race's world, of which they may pick one.
function PlayerData.finishRace(player: Player, standing: number, share: number, isWinner: boolean, world: number): RacePrize?
	local visit = visits[player]
	local data = visit and visit.Data
	if not visit or not data then
		return nil
	end
	local place = math.clamp(math.round(standing), 1, #RaceConfig.Yen)
	local yen = math.floor(RaceConfig.Yen[place] * Config.Levels[math.clamp(data.HighestLevel, 1, #Config.Levels)].Income * share)
	local before = data.Trophies
	data.Yen += yen
	data.Trophies = math.max(before + RaceConfig.Trophies[place], 0)
	local chests: { string }? = nil
	if isWinner then
		data.RaceWins += 1
		local picked = {}
		for _ = 1, RaceConfig.Chests.Choices do
			local name = Economy.findCrate(world, RaceMath.pickChest(random:NextNumber()))
			if name then
				table.insert(picked, name)
			end
		end
		chests = if #picked > 0 then picked else nil
		data.RacePrize = chests or data.RacePrize -- an older one that was never picked is gone
	end
	show(visit)
	return { Yen = yen, Trophies = data.Trophies - before, Total = data.Trophies, Chests = chests }
end

-- The winner's choice. Returns the name of the chest and the relic that was in it.
function PlayerData.pickRacePrize(player: Player, choice: number): (string?, string?)
	local visit = visits[player]
	local data = visit and visit.Data
	local name = data and data.RacePrize and data.RacePrize[choice]
	local crate = if name then Economy.getCrate(name) else nil
	if not visit or not data or not crate then
		return nil, nil
	end
	local relic = Economy.pickRelic(crate, random:NextNumber(), random:NextNumber(), random:NextNumber())
	data.RacePrize = nil -- first, so it can never pay twice
	data.Relics[relic] = (data.Relics[relic] or 0) + 1
	show(visit)
	announceChange(player)
	return name, relic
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
		if chosen and not chosen.Spot and Fighters[chosen.Id] then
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
