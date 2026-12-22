--!strict
-- Builds one island per player when the server starts: a house, a fighter stand, and a
-- parkour course that can be swapped for another without touching anyone else's.

local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Config = require(ReplicatedStorage.Shared.Config)
local Fighters = require(ReplicatedStorage.Shared.Fighters)
local Studs = require(ReplicatedStorage.Shared.Studs)
local UiStyle = require(ReplicatedStorage.Shared.UiStyle)
local Decorations = require(script.Parent.Decorations)
local CourseLayouts = require(script.Parent.CourseLayouts)
local CourseWorlds = require(script.Parent.CourseWorlds)
local FighterModels = require(script.Parent.FighterModels)

export type Plot = {
	-- In order. A fighter stands on top of each one, facing its front. A bigger house moves
	-- these and adds more, and anything standing on them moves too.
	Spots: { BasePart },
	Sign: TextLabel, -- on the gate, for the owner's name
	Spawn: SpawnLocation,
	Prompt: ProximityPrompt,

	Fighter: Fighters.Fighter, -- the one waiting on the stand
	Display: Model,
	Stand: BasePart,
	StandLabel: TextLabel,
	Odds: TextLabel,

	HouseSize: number,
	House: Folder, -- walls and gate, replaced with the house

	-- Replaced whenever the level changes, so always read them from the plot.
	Level: number,
	Layout: number, -- which of the level's parkours
	Mirrored: boolean,
	Course: Folder,
	SafeZone: BasePart,

	Folder: Folder,
	X: number, -- sideways position of the island
}

export type Map = {
	Plots: { Plot },
}

type Step = CourseLayouts.Step
type Course = CourseLayouts.Course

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

local STONE = Color3.fromRGB(110, 115, 135)
local SEA = Color3.fromRGB(70, 160, 230)
local WOOD = Color3.fromRGB(190, 130, 80)
local GREEN = Color3.fromRGB(80, 230, 130)

local MapBuilder = {}

MapBuilder.LevelCount = CourseLayouts.LevelCount

local function setup(part: BasePart, parent: Instance, name: string, size: Vector3, position: Vector3, color: Color3)
	part.Name = name
	part.Anchored = true
	part.Size = size
	part.Position = position
	part.Color = color
	Studs.apply(part)
	part.Parent = parent
end

-- maxDistance keeps other islands' labels off the screen.
local function addLabel(parent: BasePart, text: string, height: number, color: Color3, maxDistance: number): TextLabel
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
	return label
end

-- Marks a part for Simulation/CourseMotion to move.
local function addMotion(part: BasePart, motion: string, step: Step)
	part:SetAttribute("Motion", motion)
	part:SetAttribute("Home", part.CFrame)
	part:SetAttribute("Color", part.Color)
	part:SetAttribute("Period", step.Period or 4)
	part:SetAttribute("Phase", step.Phase or 0)
	part:SetAttribute("Distance", step.Slide or 0)
	CollectionService:AddTag(part, "MovingPart")
end

local PAD_LENGTH = 6
local ENTRY_GAP = 3.5 -- the jump sideways from the first step

-- finish is the Z of the end platform's front edge, and finalTop is its height.
local function buildShortcut(folder: Folder, x: number, course: Course, color: Color3, finish: number, finalTop: number)
	local shortcut, first = course.Shortcut, course.Steps[1]
	local count = 0
	local function addPad(padX: number, z: number, top: number, width: number, length: number)
		count += 1
		local pad = Instance.new("Part")
		setup(pad, folder, `Shortcut{count}`, Vector3.new(width, 1.2, length), Vector3.new(padX, top - 0.6, z), UiStyle.Colors.Dark)
		-- For show: a glowing rim below, and two arrows that point the way.
		local function show(size: Vector3, place: CFrame, material: Enum.Material)
			local part = Instance.new("Part")
			part.Name = "ShortcutLook"
			part.Anchored = true
			part.CanCollide, part.CanTouch, part.CanQuery = false, false, false
			part.CastShadow = false
			part.Material = material
			part.Color = color
			part.Size = size
			part.CFrame = place
			part.Parent = folder
		end
		local middle = CFrame.new(padX, top, z)
		show(Vector3.new(width + 0.5, 0.35, length + 0.5), middle * CFrame.new(0, -1, 0), Enum.Material.Neon)
		show(Vector3.new(width * 0.5, 1.6, length * 0.5), middle * CFrame.new(0, -2, 0), Enum.Material.Plastic)
		for _, along in { -0.9, 0.9 } do
			for _, side in { -1, 1 } do
				show(Vector3.new(0.5, 0.16, 2), middle * CFrame.new(side * 0.6, 0.02, along) * CFrame.Angles(0, side * math.pi / 4, 0), Enum.Material.Neon)
			end
		end
	end

	-- The first pad is beside the first step, and reaches out to the others.
	local firstTop = GROUND + first.Rise
	local firstZ = START_EDGE - first.Gap - first.Length / 2
	local inner = first.X - first.Width / 2 - ENTRY_GAP
	local outer = shortcut.X - shortcut.Width / 2
	local length = math.min(first.Length, 8)
	addPad(x + (inner + outer) / 2, firstZ, firstTop, inner - outer, length)

	local start = firstZ - length / 2
	local distance = start - finish
	local pads = math.max(math.round((distance - shortcut.Gap) / (PAD_LENGTH + shortcut.Gap)), 1)
	local gap = (distance - pads * PAD_LENGTH) / (pads + 1)
	for index = 1, pads do
		local z = start - index * gap - (index - 0.5) * PAD_LENGTH
		addPad(x + shortcut.X, z, firstTop + (finalTop - firstTop) * index / (pads + 1), shortcut.Width, PAD_LENGTH)
	end
end

-- The course runs in the -Z direction, which is the way players face on spawning.
local function buildCourse(parent: Instance, x: number, level: number, layout: number, mirrored: boolean): (Folder, BasePart)
	local course = CourseLayouts.get(level, layout, mirrored)
	local world = CourseWorlds.List[level]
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
			world.Step
		)
		local kind = if step.Slide then "Slide" elseif step.Vanish then "Vanish" elseif step.Spinner then "Spinner" else nil
		CourseWorlds.dress(folder, level, part, index, kind)
		if step.Slide then
			addMotion(part, "Slide", step)
		elseif step.Vanish then
			addMotion(part, "Vanish", step)
		elseif step.Spinner then
			local bar = Instance.new("Part")
			local length = math.min(step.Width, step.Length) - 1
			setup(bar, folder, "Spinner", Vector3.new(length, 2.5, 1), part.Position + Vector3.new(0, 2.25, 0), UiStyle.Colors.Red)
			addMotion(bar, "Spin", step)
		end
		edge -= step.Length
	end
	edge -= course.LastGap
	buildShortcut(folder, x, course, world.Glow, edge, top)

	setup(Instance.new("Part"), folder, "EndPlatform", Vector3.new(44, 4, 40), Vector3.new(x, top - 2, edge - 20), STONE)

	local safeZone = Instance.new("Part")
	setup(safeZone, folder, "SafeZone", Vector3.new(36, 0.2, 26), Vector3.new(x, top + 0.1, edge - 17), GREEN)
	safeZone.Material = Enum.Material.Neon
	safeZone.CanCollide = false
	addLabel(safeZone, "SAFE ZONE", 10, GREEN, 220)

	CourseWorlds.build(folder, level, Vector3.new(x, GROUND, START_EDGE), edge - 40, top - GROUND)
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
	Studs.apply(beam, Enum.NormalId.Front) -- flat behind the owner's name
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

-- Puts a different fighter on one island's stand. It is a secret until it is delivered, so only
-- plot.Fighter, on the server, says who it is.
function MapBuilder.setFighter(plot: Plot, fighter: Fighters.Fighter)
	plot.Display:Destroy()
	local display = FighterModels.createMystery(true)
	display:PivotTo(CFrame.new(plot.X, GROUND + 4, -6) * CFrame.Angles(0, math.pi, 0))
	display.Parent = plot.Folder

	plot.Display = display
	plot.Fighter = fighter
	plot.Stand.Color = UiStyle.Colors.Purple
	plot.Prompt.ObjectText = "Mystery Hero"
	plot.StandLabel.Text = "???\n<font size=\"16\">Deliver it to find out who it is</font>"
	plot.StandLabel.TextColor3 = UiStyle.Colors.Yellow
end

-- A board beside the stand with the chance of each rarity, facing the spawn.
local function addOddsBoard(parent: Instance, x: number): TextLabel
	local board = Instance.new("Part")
	setup(board, parent, "OddsBoard", Vector3.new(11, 9, 0.6), Vector3.new(x + 15, GROUND + 6, -14), UiStyle.Colors.Purple)
	Studs.apply(board, Enum.NormalId.Back) -- flat behind the writing
	for _, side in { -4, 4 } do
		setup(Instance.new("Part"), parent, "OddsPost", Vector3.new(0.8, 2, 0.6), Vector3.new(x + 15 + side, GROUND + 1, -14), WOOD)
	end

	local gui = Instance.new("SurfaceGui")
	gui.Name = "OddsGui"
	gui.Face = Enum.NormalId.Back
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = 40

	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundTransparency = 1
	label.TextSize = 46
	label.RichText = true
	UiStyle.text(label, 4)
	label.Parent = gui
	gui.Parent = board
	return label
end

local function showOdds(label: TextLabel, level: number)
	local lines = { `LEVEL {level} HEROES` }
	for index, rarity in Config.Rarities do
		-- The rarest stays a secret until someone finds one.
		local name = if index == #Config.Rarities then "???" else rarity.Name
		table.insert(lines, `<font color="#{rarity.Color:ToHex()}">{name}  {Config.Levels[level].Odds[index]}%</font>`)
	end
	label.Text = table.concat(lines, "\n")
end

local function buildIsland(
	parent: Instance,
	index: number,
	x: number,
	fighter: Fighters.Fighter,
	theme: Decorations.Theme,
	random: Random
): Plot
	local folder = Instance.new("Folder")
	folder.Name = `Island{index}`
	folder:SetAttribute("Level", 1) -- Client/PortalWorlds matches the portal to it

	-- The ground on top, with rock tapering away underneath.
	setup(Instance.new("Part"), folder, "Ground", Vector3.new(ISLAND_WIDTH, 4, 50), Vector3.new(x, GROUND - 2, 0), theme.Ground)
	setup(Instance.new("Part"), folder, "Rock", Vector3.new(50, 6, 56), Vector3.new(x, GROUND - 7, 8), theme.Rock)
	setup(Instance.new("Part"), folder, "Rock", Vector3.new(32, 6, 36), Vector3.new(x, GROUND - 13, 8), theme.Rock)
	Decorations.build(folder, Vector3.new(x, GROUND, 0), theme, random)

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
	local standLabel = addLabel(stand, "", 9.5, Color3.new(1, 1, 1), 100)
	standLabel.RichText = true -- for the smaller title
	local odds = addOddsBoard(folder, x)
	showOdds(odds, 1)

	local promptPoint = Instance.new("Attachment")
	promptPoint.Name = "PromptPoint"
	promptPoint.Position = Vector3.new(0, 3, 0)
	promptPoint.Parent = stand

	local prompt = Instance.new("ProximityPrompt")
	prompt.Name = "PickupPrompt"
	prompt.ActionText = "Pick up"
	prompt.HoldDuration = 0
	prompt.MaxActivationDistance = Config.PickupDistance
	prompt.RequiresLineOfSight = false
	prompt.Parent = promptPoint

	local house, beam, places = buildHouse(folder, x, 1)
	local sign = addSign(beam)
	local spots: { BasePart } = {}
	placeSpots(folder, spots, places)
	local course, safeZone = buildCourse(folder, x, 1, 1, false)
	folder.Parent = parent

	local plot: Plot = {
		Spots = spots,
		Sign = sign,
		Spawn = spawnPad,
		Prompt = prompt,
		Fighter = fighter,
		Display = Instance.new("Model"),
		Stand = stand,
		StandLabel = standLabel,
		Odds = odds,
		HouseSize = 1,
		House = house,
		Level = 1,
		Layout = 1,
		Mirrored = false,
		Course = course,
		SafeZone = safeZone,
		Folder = folder,
		X = x,
	}
	MapBuilder.setFighter(plot, fighter)
	return plot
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

-- Swaps one island's course for another level's, or for another parkour of the same level.
-- Every other island stays as it is.
function MapBuilder.setCourse(plot: Plot, level: number, layout: number, mirrored: boolean)
	level = math.clamp(level, 1, MapBuilder.LevelCount)
	layout = math.clamp(layout, 1, CourseLayouts.getCount(level))
	if plot.Level == level and plot.Layout == layout and plot.Mirrored == mirrored then
		return
	end
	plot.Course:Destroy()
	plot.Level, plot.Layout, plot.Mirrored = level, layout, mirrored
	plot.Folder:SetAttribute("Level", level)
	plot.Course, plot.SafeZone = buildCourse(plot.Folder, plot.X, level, layout, mirrored)
	showOdds(plot.Odds, level)
end

function MapBuilder.build(fighter: Fighters.Fighter): Map
	-- Turn off template spawns so everyone starts on an island.
	for _, item in Workspace:GetDescendants() do
		if item:IsA("SpawnLocation") then
			item.Enabled = false
		end
	end

	-- The template's floor becomes the sea far below.
	local floor = Workspace:FindFirstChild("Baseplate")
	if floor and floor:IsA("BasePart") then
		floor:ClearAllChildren()
		floor.Color = SEA
		floor.Transparency = 0
		Studs.apply(floor)
	end

	local random = Random.new()
	local themes = Decorations.pickThemes(Config.ServerSize, random)
	local map = Instance.new("Folder")
	map.Name = "Map"

	local plots: { Plot } = {}
	for index = 1, Config.ServerSize do
		local x = (index - (Config.ServerSize + 1) / 2) * ISLAND_SPACING
		table.insert(plots, buildIsland(map, index, x, fighter, themes[index], random))
	end

	map.Parent = Workspace
	return { Plots = plots }
end

return MapBuilder
