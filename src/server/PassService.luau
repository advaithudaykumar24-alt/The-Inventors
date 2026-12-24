--!strict
-- Who has which gamepass, and what it gives them. Only Roblox's own answer counts, never a player's
-- screen. Nothing is saved: a pass can also be a free trial, which ends with the visit.

local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Passes = require(ReplicatedStorage.Shared.Passes)

local notify = ReplicatedStorage.Shared:WaitForChild("Notify") :: RemoteEvent

local CHECK_AGAIN = 60 -- seconds. Finds passes bought outside the game, and tries again after an error.
local BOUGHT_TRIES, BOUGHT_WAIT = 5, 3 -- Roblox can need a moment before it knows about a purchase

local PassService = {}

local owned: { [Player]: { [string]: boolean } } = {}
local listeners: { (Player) -> () } = {}

-- Runs when a player gets or loses a pass.
function PassService.onChanged(listener: (Player) -> ())
	table.insert(listeners, listener)
end

-- The passes that this player has, and that really give something.
local function getActive(player: Player): { Passes.Pass }
	local active: { Passes.Pass } = {}
	local has = owned[player]
	for _, pass in Passes.List do
		if has and has[pass.Key] and pass.Ready then
			table.insert(active, pass)
		end
	end
	return active
end

-- How many heroes the player can carry at once.
function PassService.getMaxStack(player: Player): number
	local most = Config.MaxStack
	for _, pass in getActive(player) do
		most += pass.Stack or 0
	end
	return most
end

-- How many ability slots the player has.
function PassService.getAbilitySlots(player: Player): number
	local slots = Config.AbilitySlots
	for _, pass in getActive(player) do
		slots += pass.Slots or 0
	end
	return math.min(slots, Config.MaxAbilitySlots)
end

-- What the player's income and deliveries are multiplied by.
function PassService.getYen(player: Player): number
	local total = 1
	for _, pass in getActive(player) do
		total *= pass.Yen or 1
	end
	return total
end

-- Waits until Roblox has answered about every pass, but never longer than this.
function PassService.waitFor(player: Player, seconds: number)
	local deadline = os.clock() + seconds
	while player.Parent and os.clock() < deadline do
		local has = owned[player]
		local isKnown = has ~= nil
		for _, pass in Passes.List do
			isKnown = isKnown and has[pass.Key] ~= nil
		end
		if isKnown then
			return
		end
		task.wait(0.1)
	end
end

-- Display copies for the player's screen.
local function show(player: Player)
	player:SetAttribute("MaxStack", PassService.getMaxStack(player))
	player:SetAttribute("AbilitySlots", PassService.getAbilitySlots(player))
end

local function check(player: Player, pass: Passes.Pass)
	local ok, answer = pcall(function()
		return MarketplaceService:UserOwnsGamePassAsync(player.UserId, pass.Id)
	end)
	local has = owned[player]
	if not has then
		return -- they left while Roblox was answering
	end
	if not ok then
		warn(`Could not check the pass {pass.Name} of {player.UserId}: {answer}`)
		return
	end
	local before = has[pass.Key] == true
	has[pass.Key] = answer
	player:SetAttribute(Passes.getAttribute(pass), answer)
	if answer ~= before then
		show(player)
		for _, listener in listeners do
			task.spawn(listener, player)
		end
	end
end

local function onPlayerAdded(player: Player)
	if owned[player] then
		return
	end
	owned[player] = {}
	show(player)
	while owned[player] do
		for _, pass in Passes.List do
			task.spawn(check, player, pass)
		end
		task.wait(CHECK_AGAIN)
	end
end

local function onBought(player: Player, pass: Passes.Pass)
	-- Asks Roblox, so a false message gives nothing.
	for _ = 1, BOUGHT_TRIES do
		check(player, pass)
		local has = owned[player]
		if not has then
			return
		elseif has[pass.Key] then
			notify:FireClient(player, "Success", `{pass.Name} is yours! Thank you!`)
			return
		end
		task.wait(BOUGHT_WAIT)
	end
end

function PassService.start()
	Players.PlayerRemoving:Connect(function(player)
		owned[player] = nil
	end)
	Players.PlayerAdded:Connect(onPlayerAdded)
	for _, player in Players:GetPlayers() do
		task.spawn(onPlayerAdded, player)
	end

	MarketplaceService.PromptGamePassPurchaseFinished:Connect(function(player, id, wasPurchased)
		for _, pass in Passes.List do
			if wasPurchased and pass.Id == id then
				onBought(player, pass)
			end
		end
	end)
end

return PassService
