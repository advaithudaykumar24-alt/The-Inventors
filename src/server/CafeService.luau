--!strict
-- Sells the food in Shared/Food, and says how much it helps a player right now. The table here is
-- the truth, and the player's attributes are copies for the screen. Food isn't saved.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Config = require(ReplicatedStorage.Shared.Config)
local Food = require(ReplicatedStorage.Shared.Food)
local PlayerData = require(script.Parent.PlayerData)

local REACH = 26 -- studs from the counter. The menu closes at 24.

local CafeService = {}

local eaten: { [Player]: { [string]: number } } = {} -- when each food wears off, in server time
local listeners: { (Player) -> () } = {}
local counter: BasePart? = nil

local function announce(player: Player)
	for _, listener in listeners do
		task.spawn(listener, player)
	end
end

-- How much better something is for this player, such as 0.1 for 10%, or 0 without that food.
function CafeService.getBonus(player: Player, id: string): number
	local ends = eaten[player] and eaten[player][id]
	local item = Food.get(id)
	return if item and ends and ends > Workspace:GetServerTimeNow() then item.Bonus else 0
end

local function getScale(player: Player): number
	local level = Config.Levels[PlayerData.getUpgrades(player).HighestLevel]
	return if level then level.Income else 1
end

-- Returns what to tell the player, and whether they got it. The price is taken and the food given
-- together, without waiting in between.
function CafeService.buy(player: Player, id: string): (string?, boolean)
	local item = Food.get(id)
	if not item or not PlayerData.isLoaded(player) or player:GetAttribute("Carrying") then
		return nil, false
	end
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	if not counter or not root or not root:IsA("BasePart") or (root.Position - counter.Position).Magnitude > REACH then
		return nil, false
	end
	local now = Workspace:GetServerTimeNow()
	local mine = eaten[player] or {}
	local from = math.max(mine[id] or 0, now)
	if from + Food.Seconds > now + Food.Seconds * Food.MostHelpings then
		return "You're too full for more of that!", false
	end
	if not PlayerData.spendYen(player, item.Price * getScale(player)) then
		return nil, false
	end
	local ends = from + Food.Seconds
	mine[id] = ends
	eaten[player] = mine
	player:SetAttribute(`Food{id}`, ends)
	announce(player)
	task.delay(ends - now + 0.05, function()
		if eaten[player] == mine and mine[id] == ends then -- not if they had more since
			mine[id] = nil
			player:SetAttribute(`Food{id}`, nil)
			announce(player)
		end
	end)
	return `{item.Name} bought! {item.About}.`, true
end

-- Runs when a player eats something, and when it wears off.
function CafeService.onChanged(listener: (Player) -> ())
	table.insert(listeners, listener)
end

function CafeService.start(newCounter: BasePart)
	counter = newCounter
	-- For the prices on the player's screen.
	local function showScale(player: Player)
		player:SetAttribute("FoodPriceScale", getScale(player))
	end
	PlayerData.onChanged(showScale)
	for _, player in Players:GetPlayers() do
		showScale(player)
	end
	Players.PlayerRemoving:Connect(function(player)
		eaten[player] = nil
	end)
end

return CafeService
