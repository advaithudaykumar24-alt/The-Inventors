--!strict
-- Keeps each player on their own island: where they spawn, their house, which level their
-- course is, and which fighter is waiting on their stand.

local Players = game:GetService("Players")

local Characters = require(script.Parent.Characters)
local HeroRolls = require(script.Parent.HeroRolls)
local HouseService = require(script.Parent.HouseService)
local MapBuilder = require(script.Parent.MapBuilder)
local PlayerData = require(script.Parent.PlayerData)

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

-- Matches the player's course to their highest unlocked level.
local function updateLevel(player: Player)
	local plot = HouseService.getPlot(player)
	-- Never swap the course in the middle of a run. This runs again when the run ends.
	if not plot or player:GetAttribute("Carrying") then
		return
	end
	local before = plot.Level
	MapBuilder.setLevel(plot, PlayerData.getUpgrades(player).HighestLevel)
	if plot.Level ~= before then
		IslandService.nextFighter(plot)
		IslandService.sendHome(player) -- they may have been standing on the old course
	end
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
	IslandService.nextFighter(plot)
	update(player) -- also clears the last owner's house and level
	if player.Character then
		onCharacterAdded(player.Character)
	end
end

function IslandService.start()
	-- Runs when a save loads, and when a house or level is bought.
	PlayerData.onChanged(update)

	Players.PlayerAdded:Connect(onPlayerAdded)
	for _, player in Players:GetPlayers() do
		task.spawn(onPlayerAdded, player)
	end
	Characters.start()
end

return IslandService
