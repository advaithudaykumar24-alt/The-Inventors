--!strict
-- Builds the placeholder map when the server starts.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Config = require(ReplicatedStorage.Shared.Config)
local Fighters = require(ReplicatedStorage.Shared.Fighters)
local FighterModels = require(script.Parent.FighterModels)

export type Map = {
	Spawn: SpawnLocation,
	SafeZone: Part,
	Prompt: ProximityPrompt,
}

local GROUND = 60 -- height of the walking surface

local MapBuilder = {}

local function addLabel(parent: BasePart, text: string, height: number, color: Color3)
	local gui = Instance.new("BillboardGui")
	gui.Name = "Label"
	gui.Size = UDim2.fromOffset(200, 50)
	gui.StudsOffsetWorldSpace = Vector3.new(0, height, 0)
	gui.AlwaysOnTop = true
	gui.MaxDistance = 300

	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundTransparency = 1
	label.Font = Enum.Font.GothamBold
	label.TextSize = 18
	label.TextColor3 = color
	label.TextStrokeTransparency = 0.3
	label.Text = text
	label.Parent = gui

	gui.Parent = parent
end

function MapBuilder.build(fighter: Fighters.Fighter): Map
	-- Turn off template spawns so everyone starts beside the fighter.
	for _, item in Workspace:GetDescendants() do
		if item:IsA("SpawnLocation") then
			item.Enabled = false
		end
	end

	local map = Instance.new("Folder")
	map.Name = "Map"

	local function setup(part: BasePart, name: string, size: Vector3, position: Vector3, color: Color3)
		part.Name = name
		part.Anchored = true
		part.Size = size
		part.Position = position
		part.Color = color
		part.Material = Enum.Material.SmoothPlastic
		part.TopSurface = Enum.SurfaceType.Smooth
		part.BottomSurface = Enum.SurfaceType.Smooth
		part.Parent = map
	end

	local stone = Color3.fromRGB(110, 115, 135)
	local wood = Color3.fromRGB(190, 130, 80)
	local green = Color3.fromRGB(80, 230, 130)

	-- The course runs in the -Z direction, which is the way players face on spawning.
	setup(Instance.new("Part"), "StartPlatform", Vector3.new(60, 4, 50), Vector3.new(0, GROUND - 2, 0), stone)
	setup(Instance.new("Part"), "Bridge", Vector3.new(14, 2, 100), Vector3.new(0, GROUND - 1, -75), wood)
	setup(Instance.new("Part"), "EndPlatform", Vector3.new(60, 4, 40), Vector3.new(0, GROUND - 2, -145), stone)

	local safeZone = Instance.new("Part")
	setup(safeZone, "SafeZone", Vector3.new(36, 0.2, 26), Vector3.new(0, GROUND + 0.1, -146), green)
	safeZone.Material = Enum.Material.Neon
	safeZone.CanCollide = false
	addLabel(safeZone, "SAFE ZONE", 10, green)

	local spawnPad = Instance.new("SpawnLocation")
	setup(spawnPad, "StartSpawn", Vector3.new(10, 0.4, 10), Vector3.new(0, GROUND + 0.2, 14), Color3.fromRGB(240, 240, 250))
	spawnPad.Neutral = true
	spawnPad.Duration = 0 -- no spawn shield

	local stand = Instance.new("Part")
	setup(stand, "FighterStand", Vector3.new(6, 1, 6), Vector3.new(0, GROUND + 0.5, -6), fighter.AccentColor)

	local display = FighterModels.create(fighter, true)
	display:PivotTo(CFrame.new(0, GROUND + 4, -6) * CFrame.Angles(0, math.pi, 0))
	display.Parent = map
	addLabel(stand, `{fighter.Name}\n¥{fighter.Reward}`, 8, Color3.new(1, 1, 1))

	local promptPoint = Instance.new("Attachment")
	promptPoint.Name = "PromptPoint"
	promptPoint.Position = Vector3.new(0, 3, 0)
	promptPoint.Parent = stand

	local prompt = Instance.new("ProximityPrompt")
	prompt.Name = "PickupPrompt"
	prompt.ActionText = "Pick up"
	prompt.ObjectText = fighter.Name
	prompt.HoldDuration = 0
	prompt.MaxActivationDistance = Config.PickupDistance
	prompt.RequiresLineOfSight = false
	prompt.Parent = promptPoint

	map.Parent = Workspace

	return { Spawn = spawnPad, SafeZone = safeZone, Prompt = prompt }
end

return MapBuilder
