--!strict
-- Spawns everyone as a classic R6 character with their own avatar, whatever rig they use.
-- Roblox's own spawning is turned off, because it would follow the place's Avatar Settings.

local Players = game:GetService("Players")

local AVATAR_RULES = {
	AvatarRules = {
		AvatarBodyRules = { AvatarType = Enum.GameAvatarType.R6 },
	},
}
local RETRY_DELAY = 2

-- Set as soon as this loads, before anyone can spawn the usual way.
Players.CharacterAutoLoads = false

local Characters = {}

local running: { [Player]: boolean } = {}

local function isAlive(player: Player): boolean
	local character = player.Character
	local humanoid = character and character.Parent and character:FindFirstChildOfClass("Humanoid")
	return humanoid ~= nil and (humanoid :: Humanoid).Health > 0
end

local function isR6(player: Player): boolean
	local humanoid = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
	return humanoid ~= nil and (humanoid :: Humanoid).RigType == Enum.HumanoidRigType.R6
end

-- Keeps one player spawned until they leave.
local function run(player: Player)
	if running[player] then
		return
	end
	running[player] = true
	while player.Parent do
		if not isAlive(player) or not isR6(player) then
			local ok, problem = pcall(function()
				player:LoadCharacterWithAvatarRulesAsync(AVATAR_RULES)
			end)
			if not ok then
				if player.Parent then
					warn(`Could not spawn {player.UserId}: {problem}`)
				end
				task.wait(RETRY_DELAY)
				continue
			end
		end
		while player.Parent and isAlive(player) do
			task.wait(0.2)
		end
		task.wait(Players.RespawnTime)
	end
	running[player] = nil
end

function Characters.start()
	Players.PlayerAdded:Connect(run)
	for _, player in Players:GetPlayers() do
		task.spawn(run, player)
	end
end

return Characters
