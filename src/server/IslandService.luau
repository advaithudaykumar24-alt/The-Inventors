--!strict
-- Looks after each player's own island: their house, which level and parkour their course is,
-- and which fighter is waiting on their stand. Players join in town, and come back to their
-- island whenever they fall or die.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Economy = require(ReplicatedStorage.Shared.Economy)
local Parkour = require(ReplicatedStorage.Shared.Simulation.Parkour)
local Characters = require(script.Parent.Characters)
local HeroRolls = require(script.Parent.HeroRolls)
local HouseService = require(script.Parent.HouseService)
local MapBuilder = require(script.Parent.MapBuilder)
local PlayerData = require(script.Parent.PlayerData)

local chooseEvent = ReplicatedStorage.Shared:WaitForChild("ChooseLevel") :: RemoteEvent
local notify = ReplicatedStorage.Shared:WaitForChild("Notify") :: RemoteEvent

local CHOOSE_COOLDOWN = 1.5 -- seconds. Building a course is a lot of work.

-- The stage each player picked, until they unlock a new one. Without one, they play their highest.
-- PlayerData saves the stage they are on, so they come back to it after rejoining.
local chosen: { [Player]: number } = {}
local highestSeen: { [Player]: number } = {}
local lastChoice: { [Player]: number } = {}

local SETTLE_SECONDS = 1
local NEAR_HOME = 1000 -- studs. Town is much farther away.

local IslandService = {}

function IslandService.sendHome(player: Player)
	local plot = HouseService.getPlot(player)
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if plot and character and root and root:IsA("BasePart") then
		character:PivotTo(plot.Spawn.CFrame + Vector3.new(0, 4, 0))
		root.AssemblyLinearVelocity = Vector3.zero
		local humanoid = character:FindFirstChildOfClass("Humanoid")
		if humanoid then
			Parkour.reset(humanoid) -- or a bar that they hold pulls them back
		end
	end
end

-- Rolls a new fighter for the stand, using the odds of the island's stage.
function IslandService.nextFighter(plot: MapBuilder.Plot)
	MapBuilder.setFighter(plot, HeroRolls.fighter(plot.Level, plot.Stage))
end

-- Matches the player's course to the stage they picked, or to their highest unlocked one.
local function updateStage(player: Player)
	local plot = HouseService.getPlot(player)
	-- Never swap the course in the middle of a run. This runs again when the run ends.
	if not plot or player:GetAttribute("Carrying") then
		return
	end
	local isLoaded = PlayerData.isLoaded(player) -- until then, everything looks like a new player
	local highest = math.min(PlayerData.getUpgrades(player).Progress, #Economy.Stages)
	if isLoaded and highest ~= highestSeen[player] then
		-- The first time it is the stage they left on. After that, a newly unlocked stage starts straight away.
		chosen[player] = if highestSeen[player] then nil else PlayerData.getLastStage(player)
		highestSeen[player] = highest
	end
	local before = Economy.getProgress(plot.Level, plot.Stage)
	local progress = math.min(chosen[player] or highest, highest)
	local stage = Economy.Stages[progress]
	MapBuilder.setCourse(plot, stage.Level, stage.Stage)
	if isLoaded then
		PlayerData.setLastStage(player, progress)
	end
	-- For the Worlds menu. PlayLevel is the number of the world.
	player:SetAttribute("PlayStage", stage.Stage)
	player:SetAttribute("PlayLevel", stage.Level)
	if progress ~= before then
		IslandService.nextFighter(plot)
		-- They may have been standing on the old course. In town they can stay where they are.
		local character = player.Character
		if character and (character:GetPivot().Position - plot.Spawn.Position).Magnitude < NEAR_HOME then
			IslandService.sendHome(player)
		end
	end
end

-- For SquadService: changes the player's course to a stage that they have unlocked, like the Worlds menu does, and
-- says whether it is there now. Never during a run.
function IslandService.play(player: Player, level: number, stage: number): boolean
	local plot = HouseService.getPlot(player)
	local progress = Economy.getProgress(level, stage)
	if not plot or player:GetAttribute("Carrying") or progress > PlayerData.getUpgrades(player).Progress then
		return false
	end
	chosen[player] = progress
	updateStage(player)
	return plot.Level == level and plot.Stage == stage
end

-- The player asks for a stage, by its place in Economy.Stages. It has to be one they have
-- unlocked, and not during a run.
local function choose(player: Player, progress: unknown)
	local now = os.clock()
	if now - (lastChoice[player] or 0) < CHOOSE_COOLDOWN then
		return
	end
	lastChoice[player] = now

	local plot = HouseService.getPlot(player)
	if type(progress) ~= "number" or progress % 1 ~= 0 or progress < 1 or not plot then
		return
	end
	if progress > PlayerData.getUpgrades(player).Progress or progress > #Economy.Stages then
		notify:FireClient(player, "Fail", "You haven't unlocked that stage yet.")
		return
	end
	if player:GetAttribute("Carrying") then
		notify:FireClient(player, "Fail", "Finish your run before changing stage.")
		return
	end
	if Economy.getProgress(plot.Level, plot.Stage) == progress then
		return
	end
	chosen[player] = progress
	updateStage(player)
	local stage = Economy.Stages[progress]
	notify:FireClient(player, "Success", `{stage.World}, Stage {stage.Stage}!`)
end

-- Matches the island to the player's save. HouseService also does this before placing fighters.
local function update(player: Player)
	local plot = HouseService.getPlot(player)
	if plot then
		MapBuilder.setHouse(plot, PlayerData.getUpgrades(player).House)
	end
	updateStage(player)
end

local function onPlayerAdded(player: Player, townSpawn: SpawnLocation)
	-- The first time in town, and after that on their own island.
	player.RespawnLocation = townSpawn
	local hasJoined = false
	local handled: Model? = nil
	local function onCharacterAdded(character: Model)
		handled = character
		character:WaitForChild("HumanoidRootPart", 10)
		if player.Character ~= character then
			return
		end
		if hasJoined then
			IslandService.sendHome(player)
			return
		end
		if (character:GetPivot().Position - townSpawn.Position).Magnitude > NEAR_HOME then
			character:PivotTo(townSpawn.CFrame + Vector3.new(0, 4, 0))
		end
		-- Roblox can place or replace a new character a moment after adding it.
		task.wait(SETTLE_SECONDS)
		local plot = HouseService.getPlot(player)
		if player.Character == character and plot then
			hasJoined = true
			player.RespawnLocation = plot.Spawn
		end
	end
	player.CharacterAdded:Connect(onCharacterAdded)
	player:GetAttributeChangedSignal("Carrying"):Connect(function()
		updateStage(player)
	end)

	-- HouseService gives out the island at about the same moment.
	while player.Parent and not HouseService.getPlot(player) do
		task.wait()
	end
	local plot = HouseService.getPlot(player)
	if not plot then
		return -- they left
	end
	player:SetAttribute("Island", plot.Folder.Name) -- Client/LowGraphics keeps its decorations
	IslandService.nextFighter(plot)
	update(player) -- also clears the last owner's house and level
	if player.Character and handled ~= player.Character then
		onCharacterAdded(player.Character)
	end
end

-- townSpawn is where players join.
function IslandService.start(townSpawn: SpawnLocation)
	-- Runs when a save loads, and when a house or stage is bought.
	PlayerData.onChanged(update)

	chooseEvent.OnServerEvent:Connect(choose)
	Players.PlayerRemoving:Connect(function(player)
		chosen[player] = nil
		highestSeen[player] = nil
		lastChoice[player] = nil
	end)

	Players.PlayerAdded:Connect(function(player)
		onPlayerAdded(player, townSpawn)
	end)
	for _, player in Players:GetPlayers() do
		task.spawn(onPlayerAdded, player, townSpawn)
	end
	Characters.start()
end

return IslandService
