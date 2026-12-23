--!strict
-- Builds one island per player when the server starts: a house, a fighter stand, and a
-- parkour course that can be swapped for another without touching anyone else's.

local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Config = require(ReplicatedStorage.Shared.Config)
local Fighters = require(ReplicatedStorage.Shared.Fighters)
local Models = require(ReplicatedStorage.Shared.Models)
local Surfaces = require(ReplicatedStorage.Shared.Surfaces)
local UiStyle = require(ReplicatedStorage.Shared.UiStyle)
local Decorations = require(script.Parent.Decorations)
local CourseLayouts = require(script.Parent.CourseLayouts)
local CourseWorlds = require(script.Parent.CourseWorlds)
local FighterModels = require(script.Parent.FighterModels)
local Land = require(script.Parent.Land)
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

local GROUND = 60 -- height of the island's surface. Keep it a multiple of 4, for the terrain's cells.
local SEA_REACH = 1024 -- how far the sea goes on each side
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

MapBuilder.LevelCount = CourseLayouts.LevelCount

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

local PAD_LENGTH = 6
local ENTRY_GAP = 3.5 -- the jump sideways from the first step

-- finish is the Z of the end platform's front edge, and finalTop is its height.
local function buildShortcut(folder: Folder, x: number, course: Course, color: Color3, finish: number, finalTop: number)
	local shortcut, first = course.Shortcut, course.Steps[1]
	local count = 0
	local function addPad(padX: number, z: number, top: number, width: number, length: number)
		count += 1
		local pad = Instance.new("Part")
		setup(pad, folder, `Shortcut{count}`, Vector3.new(width, 1.2, length), Vector3.new(padX, top - 0.6, z), Color3.fromRGB(70, 66, 80), Enum.Material.Slate)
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
		-- A stone that hangs below, so the pad looks broken off from something bigger.
		local rock = Instance.new("Part")
		rock.Name = "ShortcutLook"
		rock.Anchored = true
		rock.CanCollide, rock.CanTouch, rock.CanQuery = false, false, false
		rock.Size = Vector3.new(width * 0.8, 3.2, length * 0.75)
		rock.CFrame = middle * CFrame.new(0, -2.6, 0) * CFrame.Angles(math.pi, count, 0)
		Models.dress(rock, if count % 2 == 0 then "Rock4" else "Rock1", Color3.fromRGB(104, 98, 114))
		rock.Parent = folder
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
			dressBar(folder, bar)
			addMotion(bar, "Spin", step)
		end
		edge -= step.Length
	end
	edge -= course.LastGap
	buildShortcut(folder, x, course, world.Glow, edge, top)

	setup(Instance.new("Part"), folder, "EndPlatform", Vector3.new(44, 4, 40), Vector3.new(x, top - 2, edge - 20), STONE, Enum.Material.Cobblestone)

	local safeZone = Instance.new("Part")
	setup(safeZone, folder, "SafeZone", Vector3.new(36, 0.2, 26), Vector3.new(x, top + 0.1, edge - 17), GREEN)
	safeZone.Material = Enum.Material.Neon
	safeZone.Transparency = 0.35
	safeZone.CanCollide = false
	dressEnd(folder, CFrame.new(x, top, edge))
	addLabel(safeZone, "SAFE ZONE", 10, GREEN, 220)

	CourseWorlds.build(folder, level, Vector3.new(x, GROUND, START_EDGE), edge - 40, top - GROUND)
	folder.Parent = parent
	return folder, safeZone
end

-- What makes the house look lived in: a timber frame, tiles on the walls, stones it stands on,
-- and cracks and ivy. All of it is for show, so the house is as big as it always was.
local function dressHouse(folder: Folder, x: number, look: HouseLook, height: number, size: number, moss: Color3)
	local V, C, A = Vector3.new, CFrame.new, CFrame.Angles
	local M = Enum.Material
	local t = Brush.tool(folder, C(x, GROUND, HOUSE_FRONT), 1, Random.new(size * 10 + 1), false, moss)
	local wide, deep = look.Width, look.Depth

	-- The stones and rock below the floor.
	t.Put(V(wide - 0.4, 2.4, deep - 0.4), V(0, -3.1, deep / 2), STONE, nil, M.Cobblestone)
	for index = 1, 5 do -- boards that were replaced or have worn pale
		local board = V(t.Random:NextNumber(-0.42, 0.42) * wide, 0.02, t.Random:NextNumber(0.15, 0.85) * deep)
		t.Put(V(t.Random:NextNumber(3, 6), 0.05, 0.95), board, Brush.vary(t, if index % 2 == 0 then DARK_WOOD:Lerp(WOOD, 0.5) else WOOD:Lerp(Color3.new(1, 1, 1), 0.18)), "Flat", M.Wood)
	end

	-- One wall, seen from inside and outside. at is the middle of its foot, facing inwards.
	local function wall(at: CFrame, length: number)
		local posts = math.max(2, math.round(length / 6.5))
		for index = 0, posts do
			local place = at * C((index / posts - 0.5) * (length - 0.7), height / 2, 0)
			t.Put(V(0.62, height, 1.5), place, Brush.vary(t, DARK_WOOD), nil, M.Wood)
		end
		for _, y in { 0.35, height * 0.62, height - 0.3 } do
			t.Put(V(length, 0.5, 1.36), at * C(0, y, 0), Brush.vary(t, DARK_WOOD), nil, M.Wood)
		end
		-- A small tiled roof on top.
		for _, side in { 0, math.pi } do
			t.Wedge(V(length + 0.8, 1, 1.5), at * C(0, height + 0.5, 0) * A(0, side, 0) * C(0, 0, -0.75), TILE, nil, M.ClayRoofTiles)
		end
		t.Round(V(0.6, length + 1, 0.6), at * C(0, height + 1.05, 0) * A(0, 0, math.pi / 2), TILE:Lerp(Color3.new(), 0.25), nil, M.Slate)
		-- Plaster that came off, with the bricks behind it, and cracks.
		for index = 1, math.max(1, math.round(length / 11)) do
			local spot = at * C(t.Random:NextNumber(-0.4, 0.4) * length, t.Random:NextNumber(1.6, height * 0.5), -0.51)
			Brush.bricks(t, spot, t.Random:NextNumber(1.5, 2.6))
			Brush.crack(t, spot * C(1.4, 1.3, -0.02), t.Random:NextNumber(1.4, 2.4))
		end
	end
	wall(C(0, 0, deep - 0.5), wide)
	for _, side in { -1, 1 } do
		wall(C(side * (wide / 2 - 0.5), 0, deep / 2) * A(0, side * math.pi / 2, 0), deep - 2)
		-- The gate: stone feet, brass caps and beams whose ends curve up.
		local post = C(side * (wide / 2 - 0.5), 0, 0.5)
		t.Round(V(1.9, 0.7, 1.9), post * C(0, 0.35, 0), STONE, nil, M.Slate)
		t.Round(V(1.12, 1.3, 1.12), post * C(0, 1.3, 0), DARK_WOOD, nil, M.Wood)
		t.Round(V(1.03, 0.9, 1.03), post * C(0, 2.5, 0), WOOD, "Flat", M.Wood) -- worn to bare wood
		t.Round(V(1.3, 0.35, 1.3), post * C(0, 11.4, 0), Build.Brass, nil, M.Metal)
		local top = if size >= 3 then 16 else 14.25
		local reach = if size >= 3 then wide / 2 + 2.5 else wide / 2 + 0.5
		for step = 0, 2 do
			t.Put(V(1.5, 0.5, 2.1), C(side * (reach + step * 1.2), top + 0.2 + step * step * 0.16, 0.5) * A(0, 0, side * (0.1 + step * 0.13)), TILE, nil, M.ClayRoofTiles)
		end
		local lamp = Build.paperLantern(t, C(side * (wide / 2 - 2.4), 11.6, 0.1), 0.95, Build.Paper)
		Brush.light(lamp[2], 13)
		-- Ivy in the corners at the back, and weeds along the outside.
		Brush.ivy(t, C(side * (wide / 2 - 2.2), height + 0.4, deep - 1.1), 2.6, height * 0.55)
		Brush.ivy(t, C(side * (wide / 2 + 0.1), height + 0.6, deep * 0.7) * A(0, side * -math.pi / 2, 0), 4, height * 0.8)
		Brush.moss(t, C(side * (wide / 2 + 0.1), 0.3, deep * 0.35) * A(0, side * -math.pi / 2, 0), deep * 0.4)
	end
	local top = if size >= 3 then 16.2 else 14.45
	local reach = if size >= 3 then wide + 5 else wide + 1
	t.Put(V(reach, 0.5, 2.3), C(0, top, 0.5), TILE, nil, M.ClayRoofTiles)
	t.Round(V(0.55, reach, 0.55), C(0, top + 0.4, 0.5) * A(0, 0, math.pi / 2), TILE:Lerp(Color3.new(), 0.25), nil, M.Slate)
	Brush.moss(t, C(wide * 0.2, top + 0.2, -0.5), 4)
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
	dressHouse(folder, x, look, height, size, (parent:GetAttribute("Moss") or Brush.Moss) :: Color3)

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

	-- What players walk on is a plain block that can't be seen, exactly under the terrain's
	-- surface. The terrain gives it its look, with rock narrowing away underneath.
	local ground = Instance.new("Part")
	setup(ground, folder, "Ground", Vector3.new(ISLAND_WIDTH, 4, 50), Vector3.new(x, GROUND - 2, 0), theme.Ground)
	ground.Transparency = 1
	ground.CastShadow = false
	folder:SetAttribute("Moss", theme.Moss or Brush.Moss) -- for houses that are built later
	local hasGrass = theme.Land == Enum.Material.Grass
	Land.island(Vector3.new(x, GROUND, 0), Vector2.new(ISLAND_WIDTH / 2, 25), 28, theme.Land, index, if hasGrass then isWorn else nil)
	local below = Brush.tool(folder, CFrame.new(x, GROUND, 4), 1, random, false, theme.Moss)
	for side = 0, 6 do
		local turn = CFrame.Angles(0, side * math.pi / 3.5 + random:NextNumber(-0.3, 0.3), 0)
		local wide = random:NextNumber(8, 14)
		below.Model(if side % 2 == 0 then "Rock2" else "Rock1", Vector3.new(wide, random:NextNumber(15, 24), wide), turn * CFrame.new(0, -18, random:NextNumber(14, 21)) * CFrame.Angles(math.pi + random:NextNumber(-0.12, 0.12), side, 0), theme.Rock)
	end
	Decorations.build(folder, Vector3.new(x, GROUND, 0), theme, random)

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

	MapBuilder.settle(folder, x)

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
