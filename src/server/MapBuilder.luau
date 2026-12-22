--!strict
-- Builds one island per player when the server starts: a house, a fighter stand, and a
-- parkour course that can be swapped for another level without touching anyone else's.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Config = require(ReplicatedStorage.Shared.Config)
local Fighters = require(ReplicatedStorage.Shared.Fighters)
local UiStyle = require(ReplicatedStorage.Shared.UiStyle)
local FighterModels = require(script.Parent.FighterModels)

export type Plot = {
	-- In order. A fighter stands on top of each one, facing its front. A bigger house moves
	-- these and adds more, and anything standing on them moves too.
	Spots: { BasePart },
	Sign: TextLabel, -- on the gate, for the owner's name
	Spawn: SpawnLocation,
	Prompt: ProximityPrompt,

	HouseSize: number,
	House: Folder, -- walls and gate, replaced with the house

	-- Replaced whenever the level changes, so always read them from the plot.
	Level: number,
	Course: Folder,
	SafeZone: BasePart,

	Folder: Folder,
	X: number, -- sideways position of the island
}

export type Map = {
	Plots: { Plot },
}

type Step = {
	Gap: number, -- studs to jump from the platform before
	Length: number,
	Width: number,
	X: number, -- sideways position on the island
	Rise: number, -- height gained from the platform before
}

type Course = {
	Color: Color3,
	Steps: { Step },
	LastGap: number, -- from the last step to the end platform
}

local GROUND = 60 -- height of the island's surface
local ISLAND_WIDTH = 60
local ISLAND_SPACING = 140 -- from the middle of one island to the next
local START_EDGE = -25 -- where the island ends and the parkour begins
local HOUSE_FRONT = 25 -- where the island ends and the house begins

type HouseLook = {
	Width: number,
	Depth: number,
	Rows: number, -- rows of spots, the ones behind standing higher
	Walls: Color3,
	Gate: Color3,
}

-- One look per entry in Config.Houses. Keep every width under ISLAND_WIDTH.
local HOUSES: { HouseLook } = {
	{ Width = 24, Depth = 20, Rows = 1, Walls = Color3.fromRGB(240, 230, 210), Gate = Color3.fromRGB(190, 60, 50) },
	{ Width = 37, Depth = 20, Rows = 1, Walls = Color3.fromRGB(225, 240, 215), Gate = Color3.fromRGB(70, 150, 90) },
	{ Width = 38, Depth = 27, Rows = 2, Walls = Color3.fromRGB(215, 230, 250), Gate = Color3.fromRGB(60, 110, 200) },
	{ Width = 42, Depth = 28, Rows = 2, Walls = Color3.fromRGB(235, 220, 250), Gate = Color3.fromRGB(130, 75, 200) },
	{ Width = 50, Depth = 30, Rows = 2, Walls = Color3.fromRGB(255, 245, 220), Gate = Color3.fromRGB(245, 185, 50) },
}

-- One course per level. A default jump clears about 7 studs with one fighter and 4 with five.
-- Every level must be possible with one fighter and no boosts, within Config.RunTime.
local COURSES: { Course } = {
	{ -- Level 1: wide and gentle, short enough for a stack of five
		Color = Color3.fromRGB(190, 130, 80),
		Steps = {
			{ Gap = 3, Length = 10, Width = 16, X = 0, Rise = 0 },
			{ Gap = 3, Length = 8, Width = 12, X = 0, Rise = 0 },
			{ Gap = 4, Length = 8, Width = 12, X = 6, Rise = 1.5 },
			{ Gap = 4, Length = 8, Width = 12, X = 0, Rise = 0 },
			{ Gap = 4, Length = 8, Width = 10, X = -6, Rise = 1.5 },
			{ Gap = 4, Length = 8, Width = 10, X = 0, Rise = 0 },
			{ Gap = 4, Length = 8, Width = 10, X = 0, Rise = 0 },
			{ Gap = 4.5, Length = 7.5, Width = 9, X = 6, Rise = 1.5 },
			{ Gap = 4.5, Length = 7.5, Width = 9, X = 0, Rise = 0 },
		},
		LastGap = 4,
	},
	{ -- Level 2: narrow beams, longer gaps, steps up and down
		Color = Color3.fromRGB(150, 110, 230),
		Steps = {
			{ Gap = 4, Length = 8, Width = 10, X = 0, Rise = 0 },
			{ Gap = 5, Length = 14, Width = 4, X = 0, Rise = 0 },
			{ Gap = 5, Length = 6, Width = 7, X = 4, Rise = 1.5 },
			{ Gap = 5, Length = 6, Width = 7, X = 0, Rise = -1.5 },
			{ Gap = 5, Length = 14, Width = 4, X = -3, Rise = 0 },
			{ Gap = 5, Length = 6, Width = 6, X = 0, Rise = 1.5 },
			{ Gap = 5.5, Length = 6, Width = 6, X = 4, Rise = 0 },
			{ Gap = 5, Length = 14, Width = 4, X = 4, Rise = 0 },
			{ Gap = 5, Length = 6, Width = 6, X = 0, Rise = 1.5 },
			{ Gap = 5.5, Length = 6, Width = 6, X = 0, Rise = -1.5 },
		},
		LastGap = 5,
	},
}

local STONE = Color3.fromRGB(110, 115, 135)
local ROCK = Color3.fromRGB(130, 105, 95)
local GRASS = Color3.fromRGB(110, 200, 95)
local WOOD = Color3.fromRGB(190, 130, 80)
local GREEN = Color3.fromRGB(80, 230, 130)

local MapBuilder = {}

MapBuilder.LevelCount = #COURSES

local function setup(part: BasePart, parent: Instance, name: string, size: Vector3, position: Vector3, color: Color3)
	part.Name = name
	part.Anchored = true
	part.Size = size
	part.Position = position
	part.Color = color
	part.Material = Enum.Material.SmoothPlastic
	part.TopSurface = Enum.SurfaceType.Smooth
	part.BottomSurface = Enum.SurfaceType.Smooth
	part.Parent = parent
end

-- maxDistance keeps other islands' labels off the screen.
local function addLabel(parent: BasePart, text: string, height: number, color: Color3, maxDistance: number)
	local gui = Instance.new("BillboardGui")
	gui.Name = "Label"
	gui.Size = UDim2.fromOffset(240, 70)
	gui.StudsOffsetWorldSpace = Vector3.new(0, height, 0)
	gui.AlwaysOnTop = true
	gui.MaxDistance = maxDistance

	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundTransparency = 1
	label.TextSize = 26
	UiStyle.text(label, 3)
	label.TextColor3 = color
	label.Text = text
	label.Parent = gui

	gui.Parent = parent
end

-- The course runs in the -Z direction, which is the way players face on spawning.
local function buildCourse(parent: Instance, x: number, level: number): (Folder, BasePart)
	local course = COURSES[level]
	local folder = Instance.new("Folder")
	folder.Name = "Course"

	local edge = START_EDGE
	local top = GROUND
	for index, step in course.Steps do
		edge -= step.Gap
		top += step.Rise
		local part = Instance.new("Part")
		setup(
			part,
			folder,
			`Step{index}`,
			Vector3.new(step.Width, 2, step.Length),
			Vector3.new(x + step.X, top - 1, edge - step.Length / 2),
			course.Color
		)
		if index == 1 then
			addLabel(part, `LEVEL {level}`, 9, UiStyle.Colors.Yellow, 100)
		end
		edge -= step.Length
	end
	edge -= course.LastGap

	setup(Instance.new("Part"), folder, "EndPlatform", Vector3.new(44, 4, 40), Vector3.new(x, top - 2, edge - 20), STONE)

	local safeZone = Instance.new("Part")
	setup(safeZone, folder, "SafeZone", Vector3.new(36, 0.2, 26), Vector3.new(x, top + 0.1, edge - 17), GREEN)
	safeZone.Material = Enum.Material.Neon
	safeZone.CanCollide = false
	addLabel(safeZone, "SAFE ZONE", 10, GREEN, 220)

	folder.Parent = parent
	return folder, safeZone
end

-- Builds the walls and gate, and returns the gate's beam and where each spot goes.
-- The house sits at the back of the island, with its gate facing the course.
local function buildHouse(parent: Instance, x: number, size: number): (Folder, BasePart, { CFrame })
	local look = HOUSES[size]
	local folder = Instance.new("Folder")
	folder.Name = "House"

	local function add(name: string, partSize: Vector3, position: Vector3, color: Color3): Part
		local part = Instance.new("Part")
		setup(part, folder, name, partSize, position, color)
		return part
	end

	local back = HOUSE_FRONT + look.Depth
	local middle = HOUSE_FRONT + look.Depth / 2
	local wallX = look.Width / 2 - 0.5
	local height = 9 + size

	add("Floor", Vector3.new(look.Width, 2, look.Depth), Vector3.new(x, GROUND - 1, middle), WOOD)
	add("BackWall", Vector3.new(look.Width, height, 1), Vector3.new(x, GROUND + height / 2, back - 0.5), look.Walls)
	for _, side in { -wallX, wallX } do
		local wallSize = Vector3.new(1, height, look.Depth - 2)
		add("SideWall", wallSize, Vector3.new(x + side, GROUND + height / 2, middle), look.Walls)
		add("GatePost", Vector3.new(1, 12, 1), Vector3.new(x + side, GROUND + 6, HOUSE_FRONT + 0.5), look.Gate)
	end
	local beamSize = Vector3.new(look.Width + 1, 2.5, 1.5)
	local beam = add("GateBeam", beamSize, Vector3.new(x, GROUND + 13, HOUSE_FRONT + 0.5), look.Gate)
	if size >= 3 then -- a second beam for the grander houses
		add("TopBeam", Vector3.new(look.Width + 5, 1, 2), Vector3.new(x, GROUND + 15.5, HOUSE_FRONT + 0.5), look.Gate)
	end

	local places: { CFrame } = {}
	local perRow = Config.Houses[size].Spots / look.Rows
	local spacing = (look.Width - 3) / perRow
	for row = 1, look.Rows do
		local z = back - 5 - (look.Rows - row) * 7
		local lift = (row - 1) * 2
		if lift > 0 then
			add("Step", Vector3.new(look.Width - 2, lift, 6), Vector3.new(x, GROUND + lift / 2, z + 1), WOOD)
		end
		for column = 1, perRow do
			local spotX = x + (column - (perRow + 1) / 2) * spacing
			-- Unrotated parts already face -Z, towards the gate.
			table.insert(places, CFrame.new(spotX, GROUND + lift + 0.5, z))
		end
	end

	folder.Parent = parent
	return folder, beam, places
end

local function addSign(beam: BasePart): TextLabel
	local gui = Instance.new("SurfaceGui")
	gui.Name = "Sign"
	gui.Face = Enum.NormalId.Front
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = 30

	local sign = Instance.new("TextLabel")
	sign.Size = UDim2.fromScale(1, 1)
	sign.BackgroundTransparency = 1
	sign.TextSize = 60
	UiStyle.text(sign, 5)
	sign.Text = "Empty house"
	sign.Parent = gui
	gui.Parent = beam
	return sign
end

-- Moves the existing spots into place, with whatever stands on them, and adds or removes the rest.
local function placeSpots(parent: Instance, spots: { BasePart }, places: { CFrame })
	for index, place in places do
		local spot = spots[index]
		if spot then
			local move = place * spot.CFrame:Inverse()
			for _, child in spot:GetChildren() do
				if child:IsA("Model") then
					child:PivotTo(move * child:GetPivot())
				end
			end
			spot.CFrame = place
		else
			spot = Instance.new("Part")
			setup(spot, parent, `Spot{index}`, Vector3.new(3.5, 1, 3.5), place.Position, STONE)
			spots[index] = spot
		end
	end
	for index = #spots, #places + 1, -1 do
		spots[index]:Destroy()
		spots[index] = nil
	end
end

local function buildIsland(parent: Instance, index: number, x: number, fighter: Fighters.Fighter): Plot
	local folder = Instance.new("Folder")
	folder.Name = `Island{index}`

	-- Grass on top, with rock tapering away underneath.
	setup(Instance.new("Part"), folder, "Ground", Vector3.new(ISLAND_WIDTH, 4, 50), Vector3.new(x, GROUND - 2, 0), GRASS)
	setup(Instance.new("Part"), folder, "Rock", Vector3.new(50, 6, 56), Vector3.new(x, GROUND - 7, 8), ROCK)
	setup(Instance.new("Part"), folder, "Rock", Vector3.new(32, 6, 36), Vector3.new(x, GROUND - 13, 8), ROCK)

	local spawnPad = Instance.new("SpawnLocation")
	setup(
		spawnPad,
		folder,
		"IslandSpawn",
		Vector3.new(10, 0.4, 10),
		Vector3.new(x, GROUND + 0.2, 14),
		Color3.fromRGB(240, 240, 250)
	)
	spawnPad.Neutral = true
	spawnPad.Duration = 0 -- no spawn shield

	local stand = Instance.new("Part")
	setup(stand, folder, "FighterStand", Vector3.new(6, 1, 6), Vector3.new(x, GROUND + 0.5, -6), fighter.AccentColor)
	addLabel(stand, `{fighter.Name}\n¥{fighter.Reward}`, 8, Color3.new(1, 1, 1), 100)

	local display = FighterModels.create(fighter, true)
	display:PivotTo(CFrame.new(x, GROUND + 4, -6) * CFrame.Angles(0, math.pi, 0))
	display.Parent = folder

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

	local house, beam, places = buildHouse(folder, x, 1)
	local sign = addSign(beam)
	local spots: { BasePart } = {}
	placeSpots(folder, spots, places)
	local course, safeZone = buildCourse(folder, x, 1)
	folder.Parent = parent

	return {
		Spots = spots,
		Sign = sign,
		Spawn = spawnPad,
		Prompt = prompt,
		HouseSize = 1,
		House = house,
		Level = 1,
		Course = course,
		SafeZone = safeZone,
		Folder = folder,
		X = x,
	}
end

-- Swaps one island's house for another size. Placed fighters keep their spots.
function MapBuilder.setHouse(plot: Plot, size: number)
	size = math.clamp(size, 1, #HOUSES)
	if plot.HouseSize == size then
		return
	end
	local house, beam, places = buildHouse(plot.Folder, plot.X, size)
	local gui = plot.Sign.Parent :: SurfaceGui
	gui.Parent = beam -- keeps the owner's name
	placeSpots(plot.Folder, plot.Spots, places)
	plot.House:Destroy()
	plot.House = house
	plot.HouseSize = size
end

-- Swaps one island's course for another level's. Every other island stays as it is.
function MapBuilder.setLevel(plot: Plot, level: number)
	level = math.clamp(level, 1, MapBuilder.LevelCount)
	if plot.Level == level then
		return
	end
	plot.Course:Destroy()
	plot.Level = level
	plot.Course, plot.SafeZone = buildCourse(plot.Folder, plot.X, level)
end

function MapBuilder.build(fighter: Fighters.Fighter): Map
	-- Turn off template spawns so everyone starts on an island.
	for _, item in Workspace:GetDescendants() do
		if item:IsA("SpawnLocation") then
			item.Enabled = false
		end
	end

	local map = Instance.new("Folder")
	map.Name = "Map"

	local plots: { Plot } = {}
	for index = 1, Config.ServerSize do
		local x = (index - (Config.ServerSize + 1) / 2) * ISLAND_SPACING
		table.insert(plots, buildIsland(map, index, x, fighter))
	end

	map.Parent = Workspace
	return { Plots = plots }
end

return MapBuilder
