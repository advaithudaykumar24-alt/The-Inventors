--!strict
-- Builds the placeholder map when the server starts.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Config = require(ReplicatedStorage.Shared.Config)
local Fighters = require(ReplicatedStorage.Shared.Fighters)
local FighterModels = require(script.Parent.FighterModels)

-- Spots are in order. A fighter stands on top of each one, facing its front.
export type Plot = {
	Spots: { BasePart },
	Sign: TextLabel, -- on the gate, for the owner's name
}

export type Map = {
	Spawn: SpawnLocation,
	SafeZone: Part,
	Prompt: ProximityPrompt,
	Plots: { Plot },
}

local GROUND = 60 -- height of the start platform's surface
local START_EDGE = -25 -- where the start platform ends and the parkour begins

type Step = {
	Gap: number, -- studs to jump from the platform before
	Length: number,
	Width: number,
	X: number, -- sideways position
	Rise: number, -- height gained from the platform before
}

-- Level 1. A default jump clears about 7 studs with one fighter and 4 with five.
-- Kept short enough that a stack of five can beat Config.RunTime.
local LEVEL_1: { Step } = {
	{ Gap = 3, Length = 10, Width = 16, X = 0, Rise = 0 },
	{ Gap = 3, Length = 8, Width = 12, X = 0, Rise = 0 },
	{ Gap = 4, Length = 8, Width = 12, X = 6, Rise = 1.5 },
	{ Gap = 4, Length = 8, Width = 12, X = 0, Rise = 0 },
	{ Gap = 4, Length = 8, Width = 10, X = -6, Rise = 1.5 },
	{ Gap = 4, Length = 8, Width = 10, X = 0, Rise = 0 },
	{ Gap = 4, Length = 8, Width = 10, X = 0, Rise = 0 },
	{ Gap = 4.5, Length = 7.5, Width = 9, X = 6, Rise = 1.5 },
	{ Gap = 4.5, Length = 7.5, Width = 9, X = 0, Rise = 0 },
}
local LAST_GAP = 4 -- from the last step to the end platform

-- Houses line a street behind the spawn, two to a row.
local STREET_START = 25 -- the back edge of the start platform
local STREET_WIDTH = 20
local HOUSE_SIZE = 24 -- along the street
local HOUSE_DEPTH = 20
local HOUSE_SPACING = 26 -- from one house to the next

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

	local edge = START_EDGE
	local top = GROUND
	for index, step in LEVEL_1 do
		edge -= step.Gap
		top += step.Rise
		setup(
			Instance.new("Part"),
			`Step{index}`,
			Vector3.new(step.Width, 2, step.Length),
			Vector3.new(step.X, top - 1, edge - step.Length / 2),
			wood
		)
		edge -= step.Length
	end
	edge -= LAST_GAP

	setup(Instance.new("Part"), "EndPlatform", Vector3.new(60, 4, 40), Vector3.new(0, top - 2, edge - 20), stone)

	local safeZone = Instance.new("Part")
	setup(safeZone, "SafeZone", Vector3.new(36, 0.2, 26), Vector3.new(0, top + 0.1, edge - 17), green)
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

	local cream = Color3.fromRGB(240, 230, 210)
	local red = Color3.fromRGB(190, 60, 50)

	-- side is -1 for the left of the street and 1 for the right.
	local function buildHouse(index: number, side: number, z: number): Plot
		local function add(name: string, size: Vector3, position: Vector3, color: Color3): Part
			local part = Instance.new("Part")
			setup(part, `House{index}{name}`, size, position, color)
			return part
		end

		local front = side * STREET_WIDTH / 2
		local back = front + side * HOUSE_DEPTH
		local middle = (front + back) / 2
		local wallZ = HOUSE_SIZE / 2 - 0.5

		add("Floor", Vector3.new(HOUSE_DEPTH, 2, HOUSE_SIZE), Vector3.new(middle, GROUND - 1, z), wood)
		add("BackWall", Vector3.new(1, 10, HOUSE_SIZE), Vector3.new(back - side * 0.5, GROUND + 5, z), cream)
		for _, edgeZ in { -wallZ, wallZ } do
			add("SideWall", Vector3.new(HOUSE_DEPTH - 2, 10, 1), Vector3.new(middle, GROUND + 5, z + edgeZ), cream)
			add("GatePost", Vector3.new(1, 12, 1), Vector3.new(front + side * 0.5, GROUND + 6, z + edgeZ), red)
		end
		local beam = add("GateBeam", Vector3.new(1.5, 2.5, HOUSE_SIZE + 1), Vector3.new(front + side * 0.5, GROUND + 13, z), red)

		local gui = Instance.new("SurfaceGui")
		gui.Name = "Sign"
		gui.Face = if side > 0 then Enum.NormalId.Left else Enum.NormalId.Right
		gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
		gui.PixelsPerStud = 30

		local sign = Instance.new("TextLabel")
		sign.Size = UDim2.fromScale(1, 1)
		sign.BackgroundTransparency = 1
		sign.Font = Enum.Font.GothamBold
		sign.TextSize = 50
		sign.TextColor3 = Color3.new(1, 1, 1)
		sign.Text = "Empty house"
		sign.Parent = gui
		gui.Parent = beam

		local spots: { BasePart } = {}
		local spacing = (HOUSE_SIZE - 3) / Config.HouseSpots
		for spot = 1, Config.HouseSpots do
			local spotZ = z + (spot - (Config.HouseSpots + 1) / 2) * spacing
			local position = Vector3.new(back - side * 5, GROUND + 0.5, spotZ)
			local stand = add(`Spot{spot}`, Vector3.new(3.5, 1, 3.5), position, stone)
			stand.CFrame = CFrame.lookAt(position, position - Vector3.new(side, 0, 0)) -- faces the street
			table.insert(spots, stand)
		end
		return { Spots = spots, Sign = sign }
	end

	-- One house for every player the server can hold, nearest first.
	local streetLength = math.ceil(Players.MaxPlayers / 2) * HOUSE_SPACING
	setup(
		Instance.new("Part"),
		"HouseStreet",
		Vector3.new(STREET_WIDTH, 4, streetLength),
		Vector3.new(0, GROUND - 2, STREET_START + streetLength / 2),
		stone
	)
	local plots: { Plot } = {}
	for index = 1, Players.MaxPlayers do
		local row = math.ceil(index / 2)
		local side = if index % 2 == 1 then -1 else 1
		table.insert(plots, buildHouse(index, side, STREET_START + (row - 0.5) * HOUSE_SPACING))
	end

	map.Parent = Workspace

	return { Spawn = spawnPad, SafeZone = safeZone, Prompt = prompt, Plots = plots }
end

return MapBuilder
