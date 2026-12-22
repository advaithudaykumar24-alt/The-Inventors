--!strict
-- Owns each player's Yen. The server's private table is the truth; the leaderboard
-- and the "Yen" attribute are only copies for display.
-- Not saved yet: Yen resets when a player leaves.

local Players = game:GetService("Players")

type Data = { Yen: number }

local PlayerData = {}

local dataByPlayer: { [Player]: Data } = {}

local function show(player: Player, data: Data)
	player:SetAttribute("Yen", data.Yen)
	local leaderstats = player:FindFirstChild("leaderstats")
	local yen = leaderstats and leaderstats:FindFirstChild("Yen")
	if yen and yen:IsA("IntValue") then
		yen.Value = data.Yen
	end
end

local function onPlayerAdded(player: Player)
	if dataByPlayer[player] then
		return
	end
	local data: Data = { Yen = 0 }
	dataByPlayer[player] = data

	local leaderstats = Instance.new("Folder")
	leaderstats.Name = "leaderstats"
	local yen = Instance.new("IntValue")
	yen.Name = "Yen"
	yen.Parent = leaderstats
	leaderstats.Parent = player

	show(player, data)
end

function PlayerData.addYen(player: Player, amount: number): boolean
	local data = dataByPlayer[player]
	if not data then
		return false
	end
	data.Yen += amount
	show(player, data)
	return true
end

function PlayerData.start()
	Players.PlayerAdded:Connect(onPlayerAdded)
	Players.PlayerRemoving:Connect(function(player)
		dataByPlayer[player] = nil
	end)
	for _, player in Players:GetPlayers() do
		onPlayerAdded(player)
	end
end

return PlayerData
