--!strict
-- Builds one island per player when the server starts: a house, a fighter stand, and a
-- parkour course that can be swapped for another without touching anyone else's.

local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Config = require(ReplicatedStorage.Shared.Config)
local Economy = require(ReplicatedStorage.Shared.Economy)
local Fighters = require(ReplicatedStorage.Shared.Fighters)
local Surfaces = require(ReplicatedStorage.Shared.Surfaces)
local UiStyle = require(ReplicatedStorage.Shared.UiStyle)
local Decorations = require(script.Parent.Decorations)
local CourseLayouts = require(script.Parent.CourseLayouts)
local CourseWorlds = require(script.Parent.CourseWorlds)
local FighterModels = require(script.Parent.FighterModels)
local HouseLooks = require(script.Parent.HouseLooks)
local Land = require(script.Parent.Land)
local ShardParkour = require(script.Parent.ShardParkour)
local ShibuyaCourse = require(script.Parent.ShibuyaCourse)
local DuneCourse = require(script.Parent.DuneCourse)
local VillageCourse = require(script.Parent.VillageCourse)
local VillageRoofs = require(script.Parent.VillageRoofs)
local Brush = require(script.Parent.Decorations.Brush)
local Build = require(script.Parent.Decorations.Build)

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

	-- Replaced whenever the stage changes, so always read them from the plot.
	Level: number, -- the number of the world
	Stage: number,
	Course: Folder,
	SafeZone: BasePart,

	Folder: Folder,
	X: number, -- sideways position of the island
}

export type Map = {
	Plots: { Plot },
}

type Step = CourseLayouts.Step

local GROUND = 60 -- height of the island's surface. Keep it a multiple of 4, for the terrain's cells.
local SEA_REACH = 1024 -- how far the sea goes on each side
local ISLAND_WIDTH = 60
local ISLAND_SPACING = 160 -- from the middle of one island to the next. The Ninja Village is 146 wide: see Shared/VillageSize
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
	{ Width = 24, Depth = 20, Rows = 1, Walls = Color3.fromRGB(208, 194, 168), Gate = Color3.fromRGB(178, 58, 44) },
	{ Width = 37, Depth = 20, Rows = 1, Walls = Color3.fromRGB(192, 196, 170), Gate = Color3.fromRGB(74, 118, 84) },
	{ Width = 38, Depth = 27, Rows = 2, Walls = Color3.fromRGB(188, 196, 204), Gate = Color3.fromRGB(62, 94, 144) },
	{ Width = 42, Depth = 28, Rows = 2, Walls = Color3.fromRGB(200, 188, 206), Gate = Color3.fromRGB(108, 72, 142) },
	{ Width = 50, Depth = 30, Rows = 2, Walls = Color3.fromRGB(214, 200, 166), Gate = Color3.fromRGB(196, 148, 60) },
}

local STONE = Color3.fromRGB(136, 134, 142)
local DEEP_SEA = Color3.fromRGB(34, 84, 112)
local WOOD = Color3.fromRGB(150, 106, 72)
local DARK_WOOD = Color3.fromRGB(88, 64, 52)
local TILE = Color3.fromRGB(72, 92, 122)
local GREEN = Color3.fromRGB(80, 230, 130)

local MapBuilder = {}

MapBuilder.LevelCount = CourseLayouts.WorldCount

local function setup(part: BasePart, parent: Instance, name: string, size: Vector3, position: Vector3, color: Color3, material: Enum.Material?)
	part.Name = name
	part.Anchored = true
	part.Size = size
	part.Position = position
	part.Color = color
	Surfaces.apply(part, material)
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

-- What the end platform stands on, and its worn edge. at is the middle of its front edge.
local function dressEnd(folder: Folder, at: CFrame)
	local t = Brush.tool(folder, at, 1, Random.new(3), false)
	local rock = Color3.fromRGB(122, 116, 120)
	for index = 0, 8 do -- rocks that hold it up
		local spot = CFrame.new((index % 3 - 1) * 14, -8, -7 - math.floor(index / 3) * 13)
		local tall = if index == 4 then 34 else t.Random:NextNumber(14, 22)
		t.Model(if index % 2 == 0 then "Rock2" else "Rock1", Vector3.new(17, tall, 17), spot * CFrame.new(0, 5 - tall / 2, 0) * CFrame.Angles(math.pi, index * 1.3, 0), rock)
	end
	for index = 0, 8 do -- a border of kerb stones round the zone, not all of them straight
		local along = -5.4 - index * 2.9
		for _, side in { -1, 1 } do
			t.Put(Vector3.new(1.1, 0.5, 2.7), CFrame.new(side * 18.8, 0.05, along) * CFrame.Angles(0, t.Random:NextNumber(-0.08, 0.08), 0), Brush.vary(t, STONE), "Flat", Enum.Material.Slate)
		end
	end
	for _, side in { -1, 1 } do
		for index = 0, 5 do
			Brush.moss(t, CFrame.new(side * 22, 0, -4 - index * 6.4) * CFrame.Angles(0, side * -math.pi / 2, 0), 3)
		end
		Brush.moss(t, CFrame.new(side * 14, 0, 0), 7)
		for _, along in { -3, -37 } do
			local spot = CFrame.new(side * 20.4, 0, along)
			t.Round(Vector3.new(1.6, 0.6, 1.6), spot * CFrame.new(0, 0.3, 0), STONE, nil, Enum.Material.Slate)
			t.Round(Vector3.new(0.9, 6, 0.9), spot * CFrame.new(0, 3, 0), Build.Red, nil, Enum.Material.Wood)
			t.Round(Vector3.new(1.2, 0.3, 1.2), spot * CFrame.new(0, 6, 0), DARK_WOOD, nil, Enum.Material.Wood)
			local lamp = t.Oval(Vector3.new(1.3, 1.5, 1.3), spot * CFrame.new(0, 6.9, 0), Build.Paper, "Glow")
			Brush.light(lamp, 14)
		end
	end
end

-- Draws a turning bar as a painted beam with bands of brass, exactly as big as the bar itself.
local function dressBar(folder: Folder, bar: BasePart)
	local look = Instance.new("Folder")
	look.Name = "SpinnerLook"
	local t = Brush.tool(look, bar.CFrame, 1, Random.new(4), false)
	local M = Enum.Material
	local length, along = bar.Size.X, CFrame.Angles(0, 0, math.pi / 2)
	local pieces = math.max(6, math.round(length / 1.6))
	for index = 1, pieces do -- red and white, so everyone sees it turn
		local color = if index % 2 == 0 then Color3.fromRGB(230, 222, 206) else UiStyle.Colors.Red
		t.Round(Vector3.new(2.5, length / pieces, 1), CFrame.new((index - 0.5) / pieces * length - length / 2, 0, 0) * along, color, nil, M.Wood)
	end
	for _, x in { -length / 2 + 0.2, -0.8, 0.8, length / 2 - 0.2 } do
		t.Round(Vector3.new(2.54, 0.36, 1.06), CFrame.new(x, 0, 0) * along, Build.Brass, nil, M.Metal)
	end
	t.Round(Vector3.new(1.3, 2.7, 1.3), CFrame.identity, Color3.fromRGB(92, 84, 88), nil, M.CorrodedMetal) -- the axle
	for _, piece in look:GetChildren() do
		if piece:IsA("BasePart") then
			local weld = Instance.new("WeldConstraint")
			weld.Part0, weld.Part1 = bar, piece
			weld.Parent = piece
			piece.Massless = true
			piece.Anchored = false
		end
	end
	bar.Transparency = 1
	look.Parent = folder
end

-- In Worlds 1 and 2 the island is the roof of a house, so the floating land and everything that grew
-- on it is put away. It comes back, exactly as it was, in the other worlds.
type Floating = {
	Ground: BasePart, -- what players walk on
	Items: { Instance },
	Land: TerrainRegion,
	Corner: Vector3int16, -- in the terrain's cells
	Area: Region3,
	House: Folder?,
	Course: any, -- the course that the house belongs to
}
local floating: { [Instance]: Floating } = {}

local function rememberLand(folder: Instance, ground: BasePart, items: { Instance }, x: number)
	-- Above the sea, and as wide and long as Land.island can make it.
	local low = Vector3.new(Land.snap(x - ISLAND_WIDTH / 2 - 16), 8, -44)
	local high = Vector3.new(Land.snap(x + ISLAND_WIDTH / 2 + 16), GROUND + 4, 72)
	local first, last = low / 4, high / 4
	local corner = Vector3int16.new(first.X, first.Y, first.Z)
	floating[folder] = {
		Ground = ground,
		Items = items,
		Land = Workspace.Terrain:CopyRegion(Region3int16.new(corner, Vector3int16.new(last.X - 1, last.Y - 1, last.Z - 1))),
		Corner = corner,
		Area = Region3.new(low, high),
	}
end

-- special is VillageCourse, DuneCourse or ShibuyaCourse, or nil for a world with floating islands.
local function setFloating(folder: Instance, x: number, special: any)
	local island = floating[folder]
	local isFloating = special == nil
	if island.Course == special then
		return
	end
	local hadHouse = island.House ~= nil
	island.Course = special
	if island.House then
		island.House:Destroy()
		island.House = nil
	end
	if isFloating then
		Workspace.Terrain:PasteRegion(island.Land, island.Corner, true)
	else
		local house = special.buildHome(Vector3.new(x, GROUND, START_EDGE))
		house.Parent = folder
		island.House = house
		if hadHouse then
			return -- the land is away already
		end
		Workspace.Terrain:FillRegion(island.Area, 4, Enum.Material.Air)
	end
	island.Ground.CanCollide, island.Ground.CanQuery = isFloating, isFloating
	for _, item in island.Items do
		item.Parent = if isFloating then folder else nil
	end
end

-- The worlds with a course of their own, made of models: World 1 has rooftops, and World 2 has bones.
-- Without its models a world has the old parkour.
local function getSpecial(level: number): any
	for _, special in { VillageCourse, DuneCourse, ShibuyaCourse } :: { any } do
		if special.World == level and special.isReady() then
			return special
		end
	end
	return nil
end

-- The course runs in the -Z direction, which is the way players face on spawning.
local function buildCourse(parent: Instance, x: number, level: number, stage: number): (Folder, BasePart)
	local course = CourseLayouts.get(level, stage)
	local world = CourseWorlds.List[level]
	local folder = Instance.new("Folder")
	folder.Name = "Course"

	local edge = START_EDGE
	local top = GROUND
	-- Client/NinjaVillage and Client/BoneDunes draw what is around these. World 1 has the routes of
	-- Shared/VillageRoutes, as long as they are on.
	local special = getSpecial(level)
	if special then
		local build = if special == VillageCourse and VillageRoofs.isOn() then VillageRoofs.build :: any else special.build
		local along, up = build(folder, Vector3.new(x, GROUND, START_EDGE), stage)
		edge -= along
		top += up
	end
	-- World 3 has a parkour course too, but keeps its island and its own scenery.
	local isShards = level == ShardParkour.World and ShardParkour.isReady()
	if isShards then
		local along, up = ShardParkour.build(folder, Vector3.new(x, GROUND, START_EDGE), stage)
		edge -= along
		top += up
	end
	parent:SetAttribute("Shards", isShards)
	parent:SetAttribute("Village", special == VillageCourse)
	parent:SetAttribute("Dunes", special == DuneCourse)
	parent:SetAttribute("Shibuya", special == ShibuyaCourse)
	setFloating(parent, x, special)
	for index, step in if special or isShards then {} else course.Steps do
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
			dressBar(folder, bar)
			addMotion(bar, "Spin", step)
		end
		edge -= step.Length
	end
	if not special and not isShards then
		edge -= course.LastGap
	end

	local endPlatform = Instance.new("Part")
	setup(endPlatform, folder, "EndPlatform", Vector3.new(44, 4, 40), Vector3.new(x, top - 2, edge - 20), STONE, Enum.Material.Cobblestone)
	endPlatform.Transparency = if special then 1 else 0 -- these have their own court there

	local safeZone = Instance.new("Part")
	setup(safeZone, folder, "SafeZone", Vector3.new(36, 0.2, 26), Vector3.new(x, top + 0.1, edge - 17), GREEN)
	safeZone.Material = Enum.Material.Neon
	safeZone.Transparency = 0.35
	safeZone.CanCollide = false
	if not special then
		dressEnd(folder, CFrame.new(x, top, edge))
		CourseWorlds.build(folder, level, Vector3.new(x, GROUND, START_EDGE), edge - 40, top - GROUND, isShards)
	end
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

	add("Floor", Vector3.new(look.Width, 2, look.Depth), Vector3.new(x, GROUND - 1, middle), WOOD).Material = Enum.Material.WoodPlanks
	add("BackWall", Vector3.new(look.Width, height, 1), Vector3.new(x, GROUND + height / 2, back - 0.5), look.Walls).Material = Enum.Material.Plaster
	for _, side in { -wallX, wallX } do
		local wallSize = Vector3.new(1, height, look.Depth - 2)
		add("SideWall", wallSize, Vector3.new(x + side, GROUND + height / 2, middle), look.Walls).Material = Enum.Material.Plaster
		local post = add("GatePost", Vector3.new(1, 12, 1), Vector3.new(x + side, GROUND + 6, HOUSE_FRONT + 0.5), look.Gate)
		post.Material = Enum.Material.Wood
		Surfaces.round(post)
	end
	local beamSize = Vector3.new(look.Width + 1, 2.5, 1.5)
	local beam = add("GateBeam", beamSize, Vector3.new(x, GROUND + 13, HOUSE_FRONT + 0.5), look.Gate)
	beam.Material = Enum.Material.Wood
	if size >= 3 then -- a second beam for the grander houses
		add("TopBeam", Vector3.new(look.Width + 5, 1, 2), Vector3.new(x, GROUND + 15.5, HOUSE_FRONT + 0.5), look.Gate).Material = Enum.Material.Wood
	end
	for _, wall in folder:GetChildren() do
		if wall.Name == "BackWall" or wall.Name == "SideWall" then
			Brush.gloom(wall :: BasePart)
		end
	end

	local places: { CFrame } = {}
	local perRow = Config.Houses[size].Spots / look.Rows
	local spacing = (look.Width - 3) / perRow
	for row = 1, look.Rows do
		local z = back - 5 - (look.Rows - row) * 7
		local lift = (row - 1) * 2
		if lift > 0 then
			add("Step", Vector3.new(look.Width - 2, lift, 6), Vector3.new(x, GROUND + lift / 2, z + 1), WOOD).Material = Enum.Material.WoodPlanks
		end
		for column = 1, perRow do
			local spotX = x + (column - (perRow + 1) / 2) * spacing
			-- Unrotated parts already face -Z, towards the gate.
			table.insert(places, CFrame.new(spotX, GROUND + lift + 0.5, z))
		end
	end

	local moss = (parent:GetAttribute("Moss") or Brush.Moss) :: Color3
	HouseLooks.dress(folder, CFrame.new(x, GROUND, HOUSE_FRONT), look.Width, look.Depth, height, size, look.Rows, moss, places)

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
			setup(spot, parent, `Spot{index}`, Vector3.new(3.5, 1, 3.5), place.Position, STONE, Enum.Material.Slate)
			Surfaces.round(spot)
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
	setup(board, parent, "OddsBoard", Vector3.new(11, 9, 0.6), Vector3.new(x + 15, GROUND + 6, -14), Color3.fromRGB(84, 62, 108), Enum.Material.Wood)
	for _, side in { -4, 4 } do
		setup(Instance.new("Part"), parent, "OddsPost", Vector3.new(0.8, 2, 0.6), Vector3.new(x + 15 + side, GROUND + 1, -14), WOOD, Enum.Material.Wood)
	end
	-- A weathered frame with a little roof.
	local t = Brush.tool(parent, CFrame.new(x + 15, GROUND, -14), 1, Random.new(5), false, parent:GetAttribute("Moss") :: Color3?)
	for _, side in { -1, 1 } do
		t.Round(Vector3.new(0.75, 11.4, 0.75), CFrame.new(side * 5.7, 5.7, 0) * CFrame.Angles(0, 0, side * 0.012), DARK_WOOD, nil, Enum.Material.Wood)
		t.Round(Vector3.new(1.4, 0.5, 1.4), CFrame.new(side * 5.7, 0.25, 0), STONE, nil, Enum.Material.Slate)
	end
	t.Put(Vector3.new(11.4, 0.45, 0.85), Vector3.new(0, 1.5, 0), DARK_WOOD, nil, Enum.Material.Wood)
	Build.gable(t, 10.7, 13.4, 3.4, 1.3, TILE)
	Brush.ivy(t, CFrame.new(5.2, 10.6, 0.5) * CFrame.Angles(0, math.pi, 0), 1.8, 3)
	Brush.moss(t, CFrame.new(-3, 11.2, 0.9), 3)
	Brush.weeds(t, 1.1, 3)

	local gui = Instance.new("SurfaceGui")
	gui.Name = "OddsGui"
	gui.Face = Enum.NormalId.Back
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = 40

	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundTransparency = 1
	label.TextSize = 44
	label.RichText = true
	UiStyle.text(label, 4)
	label.Parent = gui
	gui.Parent = board
	return label
end

local function showOdds(label: TextLabel, level: number, stage: number)
	local info = Economy.getStage(level, stage)
	local lines = { info.World, `<font color="#{UiStyle.Colors.Yellow:ToHex()}">STAGE {stage}</font>` }
	for index, rarity in Config.Rarities do
		table.insert(lines, `<font color="#{rarity.Color:ToHex()}">{rarity.Name}  {info.Odds[index]}%</font>`)
	end
	label.Text = table.concat(lines, "\n")
end

-- Where players walk most: the path, and round the stand and the odds board.
local function isWorn(x: number, z: number): boolean
	return math.abs(x) < 5 or Vector2.new(x, z + 6).Magnitude < 5.5 or (math.abs(x - 15) < 5 and math.abs(z + 11.5) < 3)
end

-- Shades and worn earth around everything that stands on an island. See Brush.settle.
function MapBuilder.settle(root: Instance, islandX: number)
	Brush.settle(root, function(x, z)
		return if math.abs(x - islandX) < ISLAND_WIDTH / 2 - 0.5 and math.abs(z) < 24.5 then GROUND else nil
	end, 60)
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
	folder:SetAttribute("Middle", x) -- for Client/NinjaVillage

	-- What players walk on is a plain block that can't be seen, exactly under the terrain's
	-- surface. The terrain gives it its look, with rock narrowing away underneath.
	local ground = Instance.new("Part")
	setup(ground, folder, "Ground", Vector3.new(ISLAND_WIDTH, 4, 50), Vector3.new(x, GROUND - 2, 0), theme.Ground)
	ground.Transparency = 1
	ground.CastShadow = false
	folder:SetAttribute("Moss", theme.Moss or Brush.Moss) -- for houses that are built later
	local hasGrass = theme.Land == Enum.Material.Grass
	Land.island(Vector3.new(x, GROUND, 0), Vector2.new(ISLAND_WIDTH / 2, 25), 28, theme.Land, index, if hasGrass then isWorn else nil)
	local before = #folder:GetChildren()
	local below = Brush.tool(folder, CFrame.new(x, GROUND, 4), 1, random, false, theme.Moss)
	for side = 0, 6 do
		local turn = CFrame.Angles(0, side * math.pi / 3.5 + random:NextNumber(-0.3, 0.3), 0)
		local wide = random:NextNumber(8, 14)
		below.Model(if side % 2 == 0 then "Rock2" else "Rock1", Vector3.new(wide, random:NextNumber(15, 24), wide), turn * CFrame.new(0, -18, random:NextNumber(14, 21)) * CFrame.Angles(math.pi + random:NextNumber(-0.12, 0.12), side, 0), theme.Rock)
	end
	Decorations.build(folder, Vector3.new(x, GROUND, 0), theme, random)
	local items = { table.unpack(folder:GetChildren(), before + 1) }

	local spawnPad = Instance.new("SpawnLocation")
	setup(
		spawnPad,
		folder,
		"IslandSpawn",
		Vector3.new(10, 0.4, 10),
		Vector3.new(x, GROUND + 0.2, 14),
		Color3.fromRGB(188, 184, 186),
		Enum.Material.Slate
	)
	Surfaces.round(spawnPad)
	spawnPad.Neutral = true
	spawnPad.Duration = 0 -- no spawn shield

	local stand = Instance.new("Part")
	setup(stand, folder, "FighterStand", Vector3.new(6, 1, 6), Vector3.new(x, GROUND + 0.5, -6), fighter.AccentColor, Enum.Material.Slate)
	Surfaces.round(stand)
	local around = Brush.tool(folder, CFrame.new(x, GROUND, -6), 1, random, false, theme.Moss)
	around.Round(Vector3.new(7.2, 0.45, 7.2), Vector3.new(0, 0.22, 0), STONE, nil, Enum.Material.Cobblestone)
	around.Round(Vector3.new(6.3, 0.16, 6.3), Vector3.new(0, 0.86, 0), Build.Brass, "Flat", Enum.Material.Metal)
	Brush.weeds(around, 3.7, 7, STONE)
	local standLabel = addLabel(stand, "", 9.5, Color3.new(1, 1, 1), 100)
	standLabel.RichText = true -- for the smaller title
	local odds = addOddsBoard(folder, x)
	showOdds(odds, 1, 1)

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

	before = #folder:GetChildren()
	MapBuilder.settle(folder, x)
	Land.backupIsland(folder, Vector3.new(x, GROUND, 0), Vector2.new(ISLAND_WIDTH / 2, 25), 28, theme.Land)
	table.move(folder:GetChildren(), before + 1, #folder:GetChildren(), #items + 1, items) -- the shades on the ground
	rememberLand(folder, ground, items, x)

	local house, beam, places = buildHouse(folder, x, 1)
	local sign = addSign(beam)
	local spots: { BasePart } = {}
	placeSpots(folder, spots, places)
	local course, safeZone = buildCourse(folder, x, 1, 1)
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
		Stage = 1,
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

-- Swaps one island's course for another stage's. Every other island stays as it is.
function MapBuilder.setCourse(plot: Plot, level: number, stage: number)
	level = math.clamp(level, 1, MapBuilder.LevelCount)
	stage = math.clamp(stage, 1, Economy.StagesPerWorld)
	if plot.Level == level and plot.Stage == stage then
		return
	end
	plot.Course:Destroy()
	if plot.Level ~= level and getSpecial(level) then
		-- The other world's land would stick out of the streets or the sand. This is all of it that is
		-- above the sea, in the box that CourseWorlds writes.
		local low = Vector3.new(Land.snap(plot.X - 68), 8, Land.snap(START_EDGE - 480))
		local high = Vector3.new(Land.snap(plot.X + 68), GROUND + 24, Land.snap(START_EDGE - 16))
		Workspace.Terrain:FillRegion(Region3.new(low, high), 4, Enum.Material.Air)
	end
	plot.Level, plot.Stage = level, stage
	plot.Folder:SetAttribute("Level", level)
	plot.Course, plot.SafeZone = buildCourse(plot.Folder, plot.X, level, stage)
	showOdds(plot.Odds, level, stage)
end

function MapBuilder.build(fighter: Fighters.Fighter): Map
	-- Turn off template spawns so everyone starts on an island.
	for _, item in Workspace:GetDescendants() do
		if item:IsA("SpawnLocation") then
			item.Enabled = false
		end
	end

	-- The sea far below, with the template's floor as its dark bottom.
	Land.setup()
	Land.sea(Vector3.zero, SEA_REACH, 0)
	local floor = Workspace:FindFirstChild("Baseplate")
	if floor and floor:IsA("BasePart") then
		floor:ClearAllChildren()
		floor.Color = DEEP_SEA
		floor.Transparency = 0
		floor.Position = Vector3.new(0, -20, 0)
		Surfaces.apply(floor, Enum.Material.Sand)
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

local landOnly = RaycastParams.new()
landOnly.FilterType = Enum.RaycastFilterType.Include
landOnly.FilterDescendantsInstances = { Workspace.Terrain }
landOnly.IgnoreWater = true

-- Whether someone stands on the scenery beside a course. That counts as a fall, or players could
-- walk around the parkour. position is the middle of the body.
function MapBuilder.isBesideCourse(position: Vector3): boolean
	if position.Z > START_EDGE - 3 or math.abs(position.Z) > SEA_REACH then
		return false -- on an island, or in town
	end
	return Workspace:Raycast(position, Vector3.new(0, -4.5, 0), landOnly) ~= nil
end

return MapBuilder
