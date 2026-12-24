--!strict
-- Who has which gamepass. Only Roblox's own answer counts, never a player's screen. Nothing is saved:
-- a pass can also be a free trial, which ends with the visit.

local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Passes = require(ReplicatedStorage.Shared.Passes)

local notify = ReplicatedStorage.Shared:WaitForChild("Notify") :: RemoteEvent

local CHECK_AGAIN = 60 -- seconds. Finds passes bought outside the game, and tries again after an error.

local PassService = {}

local owned: { [Player]: { [string]: boolean } } = {}

-- How many heroes the player can carry at once.
function PassService.getMaxStack(player: Player): number
	local most = Config.MaxStack
	local has = owned[player]
	for _, pass in Passes.List do
		if has and has[pass.Key] and pass.Ready then
			most += pass.Stack or 0
		end
	end
	return most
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
	has[pass.Key] = answer
	-- Display copies for the player's screen.
	player:SetAttribute(Passes.getAttribute(pass), answer)
	player:SetAttribute("MaxStack", PassService.getMaxStack(player))
end

local function onPlayerAdded(player: Player)
	if owned[player] then
		return
	end
	owned[player] = {}
	player:SetAttribute("MaxStack", PassService.getMaxStack(player))
	while owned[player] do
		for _, pass in Passes.List do
			task.spawn(check, player, pass)
		end
		task.wait(CHECK_AGAIN)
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
		if not wasPurchased then
			return
		end
		for _, pass in Passes.List do
			if pass.Id == id then
				check(player, pass) -- asks Roblox, so a false message gives nothing
				local has = owned[player]
				if has and has[pass.Key] then
					notify:FireClient(player, "Success", `{pass.Name} is yours! Thank you!`)
				end
			end
		end
	end)
end

return PassService
