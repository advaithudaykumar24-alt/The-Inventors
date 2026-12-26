--!strict
-- The 2x Luck server buff. A player buys it with Robux, and everyone in the server gets it. Buying it
-- again while it is on adds more time. It ends with the server, so it isn't saved.
-- Luck for Robux counts as a paid random item. Roblox doesn't allow those for some players, for
-- example because of the law in their country, so they can't buy it.

local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local PolicyService = game:GetService("PolicyService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Passes = require(ReplicatedStorage.Shared.Passes)

local notify = ReplicatedStorage.Shared:WaitForChild("Notify") :: RemoteEvent

local TRIES, TRY_AGAIN = 5, 5 -- how often to ask what a player may buy, and the seconds between

local BuffService = {}

local handled: { [string]: boolean } = {} -- purchases, because Roblox can send one twice
local canBuy: { [Player]: boolean } = {} -- nil until Roblox has answered
local listeners: { (isOn: boolean) -> () } = {}
local endsAt = 0 -- in server time
local isOn = false

-- Runs when the luck starts, and when it ends.
function BuffService.onLuck(listener: (isOn: boolean) -> ())
	table.insert(listeners, listener)
end

local function setOn(on: boolean)
	isOn = on
	Workspace:SetAttribute("LuckEndsAt", if on then endsAt else nil) -- Shared/Luck reads it
	for _, listener in listeners do
		task.spawn(listener, on)
	end
end

local function addLuck(seconds: number)
	endsAt = math.max(endsAt, Workspace:GetServerTimeNow()) + seconds
	if isOn then
		Workspace:SetAttribute("LuckEndsAt", endsAt)
		return
	end
	setOn(true)
	task.spawn(function()
		while Workspace:GetServerTimeNow() < endsAt do
			task.wait(0.5)
		end
		setOn(false)
		notify:FireAllClients("Success", `{Passes.Luck.Name} is over.`)
	end)
end

local function onReceipt(receipt: { [string]: any }): Enum.ProductPurchaseDecision
	if receipt.ProductId ~= Passes.Luck.Id then
		return Enum.ProductPurchaseDecision.NotProcessedYet
	elseif handled[receipt.PurchaseId] then
		return Enum.ProductPurchaseDecision.PurchaseGranted
	end
	local player = Players:GetPlayerByUserId(receipt.PlayerId)
	if not player or canBuy[player] == false then
		return Enum.ProductPurchaseDecision.NotProcessedYet -- Roblox asks again, or pays them back
	end
	handled[receipt.PurchaseId] = true
	addLuck(Passes.Luck.Seconds)
	notify:FireAllClients("Success", `{player.DisplayName} gave everyone {Passes.Luck.Name} for {Passes.Luck.Seconds // 60} minutes!`)
	return Enum.ProductPurchaseDecision.PurchaseGranted
end

-- A player tapped the button in the shop.
function BuffService.promptLuck(player: Player)
	if canBuy[player] then
		MarketplaceService:PromptProductPurchase(player, Passes.Luck.Id)
	else
		notify:FireClient(player, "Fail", "This isn't available for you right now.")
	end
end

local function onPlayerAdded(player: Player)
	for try = 1, TRIES do
		local ok, policy = pcall(function()
			return PolicyService:GetPolicyInfoForPlayerAsync(player)
		end)
		if not player.Parent then
			return
		elseif ok then
			canBuy[player] = policy.ArePaidRandomItemsRestricted == false
			player:SetAttribute("CanBuyLuck", canBuy[player]) -- a display copy
			return
		elseif try == TRIES then
			warn(`Could not check what {player.UserId} may buy: {policy}`)
		end
		task.wait(TRY_AGAIN)
	end
end

function BuffService.start()
	MarketplaceService.ProcessReceipt = onReceipt
	Players.PlayerRemoving:Connect(function(player)
		canBuy[player] = nil
	end)
	Players.PlayerAdded:Connect(onPlayerAdded)
	for _, player in Players:GetPlayers() do
		task.spawn(onPlayerAdded, player)
	end
end

return BuffService
