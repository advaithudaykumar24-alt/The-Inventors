--!strict
-- Looks after each player's own island: their house, which level and parkour their course is,
-- and which fighter is waiting on their stand. Players join in town, and come back to their
-- island whenever they fall or die.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Characters = require(script.Parent.Characters)
local CourseLayouts = require(script.Parent.CourseLayouts)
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

local RECENT = 3 -- the last parkours a player had, which don't come back yet
local SETTLE_SECONDS = 1
local NEAR_HOME = 1000 -- studs. Town is much farther away.

type Parkour = { Layout: number, Mirrored: boolean, Recent: { number } }
local parkours: { [Player]: Parkour } = {}
local random = Random.new()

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

-- Another parkour of the level, but none of the last few.
local function pickParkour(player: Player, level: number)
	local before = parkours[player]
	local recent = if before then before.Recent else {}
	local options: { number } = {}
	for layout = 1, CourseLayouts.getCount(level) do
		if not table.find(recent, layout) then
			table.insert(options, layout)
		end
	end
	local layout = options[random:NextInteger(1, #options)]
	table.insert(recent, layout)
	if #recent > RECENT then
		table.remove(recent, 1)
	end
	parkours[player] = { Layout = layout, Mirrored = random:NextInteger(0, 1) == 1, Recent = recent }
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
	local level = math.min(chosen[player] or highest, highest)
	if level ~= before then
		parkours[player] = nil -- the recent ones were of another level
	end
	if not parkours[player] then
		pickParkour(player, level)
	end
	local parkour = parkours[player]
	MapBuilder.setCourse(plot, level, parkour.Layout, parkour.Mirrored)
	player:SetAttribute("PlayLevel", plot.Level) -- for the Levels menu
	if plot.Level ~= before then
		IslandService.nextFighter(plot)
		-- They may have been standing on the old course. In town they can stay where they are.
		local character = player.Character
		if character and (character:GetPivot().Position - plot.Spawn.Position).Magnitude < NEAR_HOME then
			IslandService.sendHome(player)
		end
	end
end

-- After a delivery: the same level, but another parkour.
function IslandService.nextParkour(player: Player)
	local plot = HouseService.getPlot(player)
	if plot then
		pickParkour(player, plot.Level)
		updateLevel(player)
		player:SetAttribute("Parkours", (player:GetAttribute("Parkours") or 0) :: number + 1) -- for Client/EventEffects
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
	player:SetAttribute("Island", plot.Folder.Name) -- Client/LowGraphics keeps its decorations
	IslandService.nextFighter(plot)
	update(player) -- also clears the last owner's house and level
	if player.Character and handled ~= player.Character then
		onCharacterAdded(player.Character)
	end
end

-- townSpawn is where players join.
function IslandService.start(townSpawn: SpawnLocation)
	-- Runs when a save loads, and when a house or level is bought.
	PlayerData.onChanged(update)

	chooseEvent.OnServerEvent:Connect(choose)
	Players.PlayerRemoving:Connect(function(player)
		chosen[player] = nil
		highestSeen[player] = nil
		lastChoice[player] = nil
		parkours[player] = nil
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
