--!strict
-- The board of the week in the Squad menu: how many boxes the squads of a player's friends, and of everyone on
-- this server, brought home. Every week has its own OrderedDataStore, with the player's UserId as the key. The save
-- of the player is the truth, and this is only a copy for their friends.

local DataStoreService = game:GetService("DataStoreService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Weekly = require(ReplicatedStorage.Shared.Weekly)
local PlayerData = require(script.Parent.PlayerData)

local NAME = if RunService:IsStudio() then "SquadWeek_Studio_" else "SquadWeek_" -- and the number of the week
local WRITE_EVERY = 60 -- seconds
local FRESH = 60 -- seconds that a loaded board stays good
local FRIENDS_FRESH = 600
local MOST_FRIENDS, BATCH = 200, 100 -- Roblox reads 100 keys at once
local SHOWN = 20

type Board = { Places: { Weekly.Place }?, LoadedAt: number, IsLoading: boolean, Friends: { number }, FriendsAt: number }

local SquadBoard = {}

local boards: { [Player]: Board } = {}
local written: { [Player]: { Week: number, Score: number, At: number } } = {}

local function getStore(week: number): OrderedDataStore
	return DataStoreService:GetOrderedDataStore(NAME .. week)
end

-- Saves the player's score for their friends, if it has changed.
local function write(player: Player)
	local progress = PlayerData.getWeek(player)
	local last = written[player]
	if not progress or progress.Score < 1 or (last and last.Week == progress.Week and last.Score == progress.Score) then
		return
	end
	local week, score = progress.Week, progress.Score
	written[player] = { Week = week, Score = score, At = os.clock() }
	local success, problem = pcall(function()
		getStore(week):SetAsync(tostring(player.UserId), score)
	end)
	if not success then
		warn(`Could not save the score of the week for {player.UserId}: {problem}`)
		if written[player] then
			written[player].Score = -1 -- again later
		end
	end
end

local function loadFriends(player: Player, board: Board)
	if board.FriendsAt > 0 and os.clock() - board.FriendsAt < FRIENDS_FRESH then
		return
	end
	local success, friends = pcall(function()
		return player:GetFriendsWhoPlayedAsync()
	end)
	board.FriendsAt = os.clock()
	if success and type(friends) == "table" then
		board.Friends = table.move(friends, 1, math.min(#friends, MOST_FRIENDS), 1, {})
	end
end

local function load(player: Player, board: Board)
	loadFriends(player, board)
	local week = Weekly.getWeek(os.time())
	local scores: { [number]: number } = {}
	for first = 1, #board.Friends, BATCH do
		local keys: { string } = {}
		for index = first, math.min(first + BATCH - 1, #board.Friends) do
			table.insert(keys, tostring(board.Friends[index]))
		end
		local success, found = pcall(function()
			return (getStore(week) :: any):BatchGetAsync(keys)
		end)
		if success and type(found) == "table" then
			for key, entry in found do
				local id = tonumber(key)
				if id and type(entry) == "table" and type(entry.value) == "number" then
					scores[id] = entry.value
				end
			end
		end
	end
	-- Everyone here, with what their save says right now.
	for _, other in Players:GetPlayers() do
		local progress = PlayerData.getWeek(other)
		if progress and (progress.Score > 0 or other == player) then
			scores[other.UserId] = progress.Score
		end
	end
	local places: { Weekly.Place } = {}
	for id, score in scores do
		table.insert(places, { UserId = id, Score = score })
	end
	table.sort(places, function(a: Weekly.Place, b: Weekly.Place): boolean
		return if a.Score ~= b.Score then a.Score > b.Score else a.UserId < b.UserId
	end)
	-- The player always sees themselves, also far down.
	for index = SHOWN + 1, #places do
		if places[index].UserId == player.UserId then
			places[SHOWN] = places[index]
		end
	end
	board.Places = table.move(places, 1, math.min(#places, SHOWN), 1, {})
	board.LoadedAt = os.clock()
end

-- What has been loaded so far.
function SquadBoard.get(player: Player): { Weekly.Place }?
	local board = boards[player]
	return if board then board.Places else nil
end

-- Loads the board again if it is old, and then calls onLoaded. Doesn't wait.
function SquadBoard.refresh(player: Player, onLoaded: () -> ())
	local board: Board = boards[player] or { Places = nil, LoadedAt = -math.huge, IsLoading = false, Friends = {}, FriendsAt = 0 }
	boards[player] = board
	if board.IsLoading or os.clock() - board.LoadedAt < FRESH or not PlayerData.getWeek(player) then
		return
	end
	board.IsLoading = true
	task.spawn(function()
		local success, problem = pcall(load, player, board)
		board.IsLoading = false
		if not success then
			warn(`Could not load the board of the week: {problem}`)
		elseif boards[player] == board then
			onLoaded()
		end
	end)
end

function SquadBoard.start()
	Players.PlayerRemoving:Connect(function(player)
		boards[player] = nil
		task.spawn(function()
			write(player)
			written[player] = nil
		end)
	end)
	task.spawn(function()
		while true do
			task.wait(WRITE_EVERY)
			for _, player in Players:GetPlayers() do
				task.spawn(write, player)
			end
		end
	end)
end

return SquadBoard
