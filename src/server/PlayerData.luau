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
local Fighters = require(ReplicatedStorage.Shared.Fighters)
local SaveStore = require(script.Parent.SaveStore)

export type NewFighter = {
	Id: string, -- a key in Shared/Fighters
	Modifier: string?,
}

export type Upgrades = {
	Speed: number,
	Jump: number,
	DeliveryBonus: number,
	HighestLevel: number,
}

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
local SHUTDOWN_TIME = 25 -- Roblox allows 30 seconds

local PlayerData = {}

local visits: { [Player]: Visit } = {}
local unfinished = 0 -- visits that are still loading or making their final save

local function show(visit: Visit)
	local data = visit.Data
	if not data then
		return
	end
	local player = visit.Player
	player:SetAttribute("Yen", data.Yen)
	local leaderstats = player:FindFirstChild("leaderstats")
	local yen = leaderstats and leaderstats:FindFirstChild("Yen")
	if yen and yen:IsA("IntValue") then
		yen.Value = data.Yen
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

	-- Owned fighters, stored by a number that is never reused: { ["1"] = { Id = "RookieNinja" } }
	data.Fighters = if type(data.Fighters) == "table" then data.Fighters else {}
	data.NextFighter = wholeNumber(data.NextFighter, 1)
	for key in data.Fighters do
		data.NextFighter = math.max(data.NextFighter, (tonumber(key) or 0) + 1)
	end

	local upgrades: { [string]: any } = if type(data.Upgrades) == "table" then data.Upgrades :: any else {}
	upgrades.Speed = wholeNumber(upgrades.Speed, 0)
	upgrades.Jump = wholeNumber(upgrades.Jump, 0)
	upgrades.DeliveryBonus = wholeNumber(upgrades.DeliveryBonus, 0)
	data.Upgrades = upgrades
	data.HighestLevel = wholeNumber(data.HighestLevel, 1)
end

local function finalSave(visit: Visit)
	local data = visit.Data
	if not data or not visit.CanSave then
		return
	end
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
		data.Yen += visit.Pending
		visit.Pending = 0
		visit.Data = data
		if visit.Closed then
			finalSave(visit) -- they left while it was loading
		else
			show(visit)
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

-- Whether the inventory has room for this many more fighters.
function PlayerData.canHold(player: Player, count: number): boolean
	local data = getData(player)
	if not data then
		return false
	end
	local owned = 0
	for _ in data.Fighters do
		owned += 1
	end
	return owned + count <= Config.InventoryLimit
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
	end
	return true
end

-- A copy, so changing it can't change the save. Starting values until the save loads.
function PlayerData.getUpgrades(player: Player): Upgrades
	local data = getData(player)
	if not data then
		return { Speed = 0, Jump = 0, DeliveryBonus = 0, HighestLevel = 1 }
	end
	return {
		Speed = data.Upgrades.Speed,
		Jump = data.Upgrades.Jump,
		DeliveryBonus = data.Upgrades.DeliveryBonus,
		HighestLevel = data.HighestLevel,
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
