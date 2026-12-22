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

local GROUND = 60 -- height of the start platform's surface
local START_EDGE = -25 -- where the start platform ends and the parkour begins

type Step = {
	Gap: number, -- studs to jump from the platform before
	Length: number,
	Width: number,
	X: number, -- sideways position
	Rise: number, -- height gained from the platform before
	Rest: boolean?, -- a wide, brighter platform for steadying the tower
}

-- Level 1. A default jump clears about 7 studs with one fighter and 4 with five.
local LEVEL_1: { Step } = {
	{ Gap = 3, Length = 14, Width = 16, X = 0, Rise = 0 },
	{ Gap = 3, Length = 10, Width = 12, X = 0, Rise = 0 },
	{ Gap = 4, Length = 10, Width = 12, X = 6, Rise = 1.5 },
	{ Gap = 4, Length = 14, Width = 20, X = 0, Rise = 0, Rest = true },
	{ Gap = 4, Length = 8, Width = 10, X = -6, Rise = 1.5 },
	{ Gap = 4, Length = 8, Width = 10, X = 0, Rise = 0 },
	{ Gap = 4, Length = 14, Width = 20, X = 0, Rise = 0, Rest = true },
	{ Gap = 4.5, Length = 7.5, Width = 9, X = 6, Rise = 1.5 },
	{ Gap = 4.5, Length = 7.5, Width = 9, X = 0, Rise = 0 },
}
local LAST_GAP = 4 -- from the last step to the end platform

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
	local teal = Color3.fromRGB(90, 190, 200)
	local green = Color3.fromRGB(80, 230, 130)

	-- The course runs in the -Z direction, which is the way players face on spawning.
	setup(Instance.new("Part"), "StartPlatform", Vector3.new(60, 4, 50), Vector3.new(0, GROUND - 2, 0), stone)

	local edge = START_EDGE
	local top = GROUND
	for index, step in LEVEL_1 do
		edge -= step.Gap
		top += step.Rise
		setup(
			Instance.new("Part"),
			if step.Rest then `RestStep{index}` else `Step{index}`,
			Vector3.new(step.Width, 2, step.Length),
			Vector3.new(step.X, top - 1, edge - step.Length / 2),
			if step.Rest then teal else wood
		)
		edge -= step.Length
	end
	edge -= LAST_GAP

	setup(Instance.new("Part"), "EndPlatform", Vector3.new(60, 4, 40), Vector3.new(0, top - 2, edge - 20), stone)

	local safeZone = Instance.new("Part")
	setup(safeZone, "SafeZone", Vector3.new(36, 0.2, 26), Vector3.new(0, top + 0.1, edge - 21), green)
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
