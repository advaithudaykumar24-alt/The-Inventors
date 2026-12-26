--!strict
-- The only way a player's screen can ask the server to change something. Players send
-- what they want, never prices or results, and PlayerData decides if it's allowed.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Economy = require(ReplicatedStorage.Shared.Economy)
local Sounds = require(ReplicatedStorage.Shared.Sounds)
local PlayerData = require(script.Parent.PlayerData)
local SquadService = require(script.Parent.SquadService)
local TutorialService = require(script.Parent.TutorialService)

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
		else
			local squad = PlayerData.getSquad(player)
			if squad and squad.Trip then
				notify:FireClient(player, "Fail", "Heroes on a trip can't be sold.")
			end
		end
	end,
	-- New heroes of this rarity are sold when they arrive, or not any more.
	AutoSell = function(player, rarity, on)
		if type(rarity) == "string" and type(on) == "boolean" then
			PlayerData.setAutoSell(player, rarity, on)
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
	-- stat is Yen or Power. Client/HeroStats sees the answer on the fighter.
	RollStat = function(player, key, stat)
		if type(key) == "string" and (stat == "Yen" or stat == "Power") then
			PlayerData.rollStat(player, key, stat)
		end
	end,
	Tutorial = function(player, wish)
		if wish == "Skip" then
			TutorialService.skip(player)
		elseif wish == "Replay" then
			TutorialService.replay(player)
		end
	end,
	-- The hero squad. SquadService checks everything.
	SendSquad = function(player, keys, stage)
		SquadService.send(player, keys, stage)
	end,
	PushSquad = function(player, wantsPush)
		SquadService.choose(player, wantsPush)
	end,
	OpenBoxes = function(player)
		SquadService.open(player)
	end,
	SaveBoxes = function(player, wants)
		SquadService.rescue(player, wants)
	end,
	WeekBoard = function(player)
		SquadService.refreshBoard(player)
	end,
	OpenGolden = function(player)
		SquadService.openGolden(player)
	end,
	ClaimMission = function(player, id)
		SquadService.claim(player, id)
	end,
	TrainHero = function(player, key)
		SquadService.train(player, key)
	end,
	EvolveHero = function(player, key)
		SquadService.evolve(player, key)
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
	Legacy = function(player)
		local count = PlayerData.startLegacy(player)
		if count then
			notify:FireClient(player, "Success", `Legacy {count}! +{math.round(Config.Legacy.Yen * count * 100)}% Yen for good.`)
		else
			notify:FireClient(player, "Fail", "Finish your run and bring your squad home first.")
		end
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

function Requests.start()
	requestEvent.OnServerEvent:Connect(function(player: Player, action: unknown, first: unknown, second: unknown)
		local now = os.clock()
		if now - (lastRequest[player] or 0) < COOLDOWN then
			return
		end
		lastRequest[player] = now

		local handler = if type(action) == "string" then handlers[action] else nil
		if handler then
			handler(player, first, second)
		end
	end)

	Players.PlayerRemoving:Connect(function(player)
		lastRequest[player] = nil
	end)
end

return Requests
