--!strict
-- Keeps each player on their own island: where they spawn, their house, which level their
-- course is, and which fighter is waiting on their stand.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Characters = require(script.Parent.Characters)
local HeroRolls = require(script.Parent.HeroRolls)
local HouseService = require(script.Parent.HouseService)
local MapBuilder = require(script.Parent.MapBuilder)
local PlayerData = require(script.Parent.PlayerData)

local chooseEvent = ReplicatedStorage.Shared:WaitForChild("ChooseLevel") :: RemoteEvent
local notify = ReplicatedStorage.Shared:WaitForChild("Notify") :: RemoteEvent

local CHOOSE_COOLDOWN = 1.5 -- seconds. Building a course is a lot of work.

-- The level each player picked, until they leave or unlock a new one. Without one, they play
-- their highest.
local chosen: { [Player]: number } = {}
local highestSeen: { [Player]: number } = {}
local lastChoice: { [Player]: number } = {}

local IslandService = {}

function IslandService.sendHome(player: Player)
	local plot = HouseService.getPlot(player)
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if plot and character and root and root:IsA("BasePart") then
		character:PivotTo(plot.Spawn.CFrame + Vector3.new(0, 4, 0))
		root.AssemblyLinearVelocity = Vector3.zero
	end
end

-- Rolls a new fighter for the stand, using the odds of the island's level.
function IslandService.nextFighter(plot: MapBuilder.Plot)
	MapBuilder.setFighter(plot, HeroRolls.fighter(plot.Level))
end

-- Matches the player's course to the level they picked, or to their highest unlocked level.
local function updateLevel(player: Player)
	local plot = HouseService.getPlot(player)
	-- Never swap the course in the middle of a run. This runs again when the run ends.
	if not plot or player:GetAttribute("Carrying") then
		return
	end
	local highest = PlayerData.getUpgrades(player).HighestLevel
	if highest ~= highestSeen[player] then
		highestSeen[player] = highest
		chosen[player] = nil -- a newly unlocked level starts straight away
	end
	local before = plot.Level
	MapBuilder.setLevel(plot, math.min(chosen[player] or highest, highest))
	player:SetAttribute("PlayLevel", plot.Level) -- for the Levels menu
	if plot.Level ~= before then
		IslandService.nextFighter(plot)
		IslandService.sendHome(player) -- they may have been standing on the old course
	end
end

-- The player asks for a level. It has to be one they have unlocked, and not during a run.
local function choose(player: Player, level: unknown)
	local now = os.clock()
	if now - (lastChoice[player] or 0) < CHOOSE_COOLDOWN then
		return
	end
	lastChoice[player] = now

	if type(level) ~= "number" or level % 1 ~= 0 or level < 1 or not HouseService.getPlot(player) then
		return
	end
	if level > PlayerData.getUpgrades(player).HighestLevel then
		notify:FireClient(player, "Fail", "You haven't unlocked that level yet.")
		return
	end
	if player:GetAttribute("Carrying") then
		notify:FireClient(player, "Fail", "Finish your run before changing level.")
		return
	end
	if player:GetAttribute("PlayLevel") == level then
		return
	end
	chosen[player] = level
	updateLevel(player)
	notify:FireClient(player, "Success", `Level {level}: {Config.Levels[level].World}!`)
end

-- Matches the island to the player's save. HouseService also does this before placing fighters.
local function update(player: Player)
	local plot = HouseService.getPlot(player)
	if plot then
		MapBuilder.setHouse(plot, PlayerData.getUpgrades(player).House)
	end
	updateLevel(player)
end

local function onPlayerAdded(player: Player)
	local function onCharacterAdded(character: Model)
		character:WaitForChild("HumanoidRootPart", 10)
		if player.Character == character then
			IslandService.sendHome(player)
		end
	end
	player.CharacterAdded:Connect(onCharacterAdded)
	player:GetAttributeChangedSignal("Carrying"):Connect(function()
		updateLevel(player)
	end)

	-- HouseService gives out the island at about the same moment.
	while player.Parent and not HouseService.getPlot(player) do
		task.wait()
	end
	local plot = HouseService.getPlot(player)
	if not plot then
		return -- they left
	end
	player.RespawnLocation = plot.Spawn
	player:SetAttribute("Island", plot.Folder.Name) -- Client/LowGraphics keeps its decorations
	IslandService.nextFighter(plot)
	update(player) -- also clears the last owner's house and level
	if player.Character then
		onCharacterAdded(player.Character)
	end
end

function IslandService.start()
	-- Runs when a save loads, and when a house or level is bought.
	PlayerData.onChanged(update)

	chooseEvent.OnServerEvent:Connect(choose)
	Players.PlayerRemoving:Connect(function(player)
		chosen[player] = nil
		highestSeen[player] = nil
		lastChoice[player] = nil
	end)

	Players.PlayerAdded:Connect(onPlayerAdded)
	for _, player in Players:GetPlayers() do
		task.spawn(onPlayerAdded, player)
	end
	Characters.start()
end

return IslandService
