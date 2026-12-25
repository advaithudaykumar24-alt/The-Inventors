--!strict
-- The only way a player's screen can ask the server to change something. Players send
-- what they want, never prices or results, and PlayerData decides if it's allowed.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Economy = require(ReplicatedStorage.Shared.Economy)
local Sounds = require(ReplicatedStorage.Shared.Sounds)
local BuffService = require(script.Parent.BuffService)
local CafeService = require(script.Parent.CafeService)
local PlayerData = require(script.Parent.PlayerData)
local Race = require(script.Parent.Race)

local requestEvent = ReplicatedStorage.Shared:WaitForChild("Request") :: RemoteEvent
local notify = ReplicatedStorage.Shared:WaitForChild("Notify") :: RemoteEvent

local COOLDOWN = 0.1 -- seconds between requests from one player

local Requests = {}

local lastRequest: { [Player]: number } = {}

local handlers: { [string]: (Player, unknown, unknown) -> () } = {
	Place = function(player, key)
		if type(key) == "string" then
			PlayerData.placeFighter(player, key)
		end
	end,
	Remove = function(player, key)
		if type(key) ~= "string" then
			return
		end
		-- Leaves room for the fighters being carried, so a delivery always fits.
		local carrying = player:GetAttribute("StackCount")
		if PlayerData.canHold(player, (if type(carrying) == "number" then carrying else 0) + 1) then
			PlayerData.removeFighter(player, key)
		else
			notify:FireClient(player, "Fail", "Your inventory is full. Sell a fighter first.")
		end
	end,
	-- keys is a list, so several fighters are sold together.
	Sell = function(player, keys)
		if type(keys) ~= "table" then
			return
		end
		local price, count = PlayerData.sellFighters(player, keys :: any)
		if count > 0 then
			-- Client/SoundEffects knows a sale by "Sold for".
			notify:FireClient(player, "Success", if count == 1 then `Sold for ¥{price}!` else `Sold for ¥{price}! ({count} heroes)`)
		end
	end,
	OpenCrate = function(player, crateName)
		local relicId = if type(crateName) == "string" then PlayerData.openCrate(player, crateName) else nil
		if relicId then
			notify:FireClient(player, "Crate", crateName, relicId) -- CrateOpening shows it
		end
	end,
	EquipRelic = function(player, key, relicId)
		if type(key) == "string" and type(relicId) == "string" then
			PlayerData.equipRelic(player, key, relicId)
		end
	end,
	RemoveRelic = function(player, key, relicId)
		if type(key) == "string" and type(relicId) == "string" then
			PlayerData.removeRelic(player, key, relicId)
		end
	end,
	Follow = function(player, key, follow)
		if type(key) == "string" and type(follow) == "boolean" and not PlayerData.setPet(player, key, follow) and follow then
			notify:FireClient(player, "Fail", `Only {Config.MaxPets} heroes can follow you at once.`)
		end
	end,
	-- slot is the number of a hotbar slot, or false to take the ability out.
	EquipAbility = function(player, key, slot)
		if type(key) == "string" and (type(slot) == "number" or slot == false) then
			PlayerData.setAbility(player, key, if type(slot) == "number" then slot else nil)
		end
	end,
	-- key is the hero who wears it, or false for a spare one.
	UpgradeRelic = function(player, relicId, key)
		if type(relicId) == "string" and (type(key) == "string" or key == false) then
			local better = PlayerData.upgradeRelic(player, relicId, if type(key) == "string" then key else nil)
			local relic = if better then Economy.getRelic(better) else nil
			if relic then
				notify:FireClient(player, "Success", `{relic.Title}!`)
			end
		end
	end,
	-- The winner of a race picks one of three chests.
	RaceChest = function(player, choice)
		if type(choice) == "number" and choice % 1 == 0 then
			local crate, relicId = PlayerData.pickRacePrize(player, choice)
			if crate and relicId then
				notify:FireClient(player, "Crate", crate, relicId)
			end
		end
	end,
	RaceReady = function(player)
		Race.setReady(player)
	end,
	RaceLeave = function(player)
		Race.leave(player)
	end,
	-- { Choice, Volume, Lobby, Run }, from Client/MusicSave.
	Music = function(player, settings)
		if type(settings) == "table" then
			local choice = (settings :: any).Choice
			if choice == "Shuffle" or table.find(Sounds.Lobby, choice) then
				PlayerData.setMusic(player, settings)
			end
		end
	end,
	BuyFood = function(player, foodId)
		if type(foodId) == "string" then
			local text, worked = CafeService.buy(player, foodId)
			if text then
				notify:FireClient(player, if worked then "Success" else "Fail", text)
			end
		end
	end,
	-- For Robux. Roblox asks the player first.
	BuyLuck = function(player)
		BuffService.promptLuck(player)
	end,
	Buy = function(player, itemId)
		local item = if type(itemId) == "string" then Economy.getShopItem(itemId) else nil
		if not item or not PlayerData.buy(player, item.Id) then
			return
		end
		local text = `{item.Name} bought!`
		if item.Id == "Level" then
			text = `{item.Describe(item.Levels[PlayerData.getUpgrades(player).Progress], 0)} unlocked!`
			-- The course never changes in the middle of a run.
			if player:GetAttribute("Carrying") then
				text ..= " It starts after this run."
			end
		end
		notify:FireClient(player, "Success", text)
	end,
}

-- What stays the same until a race is over, so nobody changes their heroes on the way.
local NOT_IN_RACE = { EquipAbility = true, EquipRelic = true, RemoveRelic = true, UpgradeRelic = true, Sell = true }

function Requests.start()
	requestEvent.OnServerEvent:Connect(function(player: Player, action: unknown, first: unknown, second: unknown)
		local now = os.clock()
		if now - (lastRequest[player] or 0) < COOLDOWN then
			return
		end
		lastRequest[player] = now

		local handler = if type(action) == "string" then handlers[action] else nil
		if handler and player:GetAttribute("Racing") and NOT_IN_RACE[action :: string] then
			notify:FireClient(player, "Fail", "You can't change that during a race.")
		elseif handler then
			handler(player, first, second)
		end
	end)

	Players.PlayerRemoving:Connect(function(player)
		lastRequest[player] = nil
	end)
end

return Requests
