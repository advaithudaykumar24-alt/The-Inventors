--!strict
-- Decorates the islands. Every island on a server gets a different theme, with its own trees
-- and landmarks, and everything is placed at random. The designs are in Props and Trees.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Models = require(ReplicatedStorage.Shared.Models)
local Brush = require(script.Brush)
local Props = require(script.Props)

export type Theme = Props.Theme
type Placed = { X: number, Z: number, Radius: number }

local TREES = 5
local SMALL_THINGS = 11
local ISLETS = 4 -- small floating islands around each big one
local CLOUDS = 3

-- Kept clear, measured from the middle of the island.
local PATH = 8 -- half the width of the way from the house to the course
local BOARD_RIGHT = 22 -- the odds board, and the view of it from the spawn
local BOARD_BACK = 2
local PORTAL_Z = 10 -- the portal to town, on the left, and the way to it
local PORTAL_HALF = 10 -- as wide as the pieces that Client/PortalWorlds adds

local HOUSE_Z = 19 -- from here on, in front of the house, are the pots and statues of HouseLooks

local HALF_WIDTH, HALF_LENGTH = 29, 24
local CLOUD = Color3.fromRGB(246, 249, 255)
local M = Enum.Material

local Decorations = {}

-- A different theme for each island, in a new order on every server.
function Decorations.pickThemes(count: number, random: Random): { Theme }
	local themes = table.clone(Props.Themes)
	random:Shuffle(themes)
	local picked = {}
	for index = 1, count do
		table.insert(picked, themes[(index - 1) % #themes + 1])
	end
	return picked
end

local function isFree(placed: { Placed }, x: number, z: number, radius: number): boolean
	if math.abs(x) + radius > HALF_WIDTH or math.abs(z) + radius > HALF_LENGTH or math.abs(x) - radius < PATH then
		return false
	end
	if z + radius > HOUSE_Z then
		return false
	end
	if x > 0 and x - radius < BOARD_RIGHT and z - radius < BOARD_BACK then
		return false
	end
	if x < 0 and math.abs(z - PORTAL_Z) - radius < PORTAL_HALF then
		return false
	end
	for _, other in placed do
		if (Vector2.new(x, z) - Vector2.new(other.X, other.Z)).Magnitude < radius + other.Radius then
			return false
		end
	end
	return true
end

-- side is -1 for the left, 1 for the right, or 0 for either.
local function findPlace(placed: { Placed }, radius: number, side: number, random: Random): Vector3?
	for _ = 1, 160 do
		local x = random:NextNumber(PATH, HALF_WIDTH) * (if side ~= 0 then side elseif random:NextInteger(0, 1) == 0 then -1 else 1)
		local z = random:NextNumber(-HALF_LENGTH, HALF_LENGTH)
		if isFree(placed, x, z, radius) then
			table.insert(placed, { X = x, Z = z, Radius = radius })
			return Vector3.new(x, 0, z)
		end
	end
	return nil
end

-- A fence of round posts and rails. Some posts lean, some rails have slipped, and pieces are
-- missing.
local function addFence(parent: Instance, base: CFrame, theme: Theme, random: Random)
	local tool = Props.tool(parent, base, 1, random, true, theme.Moss)
	local function section(at: CFrame, length: number)
		local chance = random:NextNumber()
		if chance < 0.18 then
			Brush.weeds(Props.tool(parent, base * at * CFrame.new(0, 0, length / 2), 1, random, false, theme.Moss), 0.5, 3)
			return -- a few gaps look less stiff
		end
		local lean = CFrame.Angles(random:NextNumber(-0.05, 0.05), 0, random:NextNumber(-0.06, 0.06))
		tool.Put(Vector3.new(0.72, 3.2, 0.72), at * lean * CFrame.new(0, 1.55, 0), Brush.vary(tool, theme.Fence), "Solid", M.Wood)
		tool.Oval(Vector3.new(0.9, 0.6, 0.9), at * lean * CFrame.new(0, 3.2, 0), theme.Fence:Lerp(Color3.new(), 0.25), "Flat", M.Wood)
		for _, height in { 1.1, 2.3 } do
			local slip = if chance > 0.86 and height > 2 then -1.5 else random:NextNumber(-0.12, 0.12)
			Brush.bar(tool, (at * CFrame.new(0, height, -0.2)).Position, (at * CFrame.new(0, height + slip, length + 0.2)).Position, 0.36, Brush.vary(tool, theme.Fence), "Solid", M.Wood)
		end
		if chance > 0.55 then
			local size = random:NextNumber(1, 1.7)
			tool.Leaf(Vector3.new(size, size * 0.8, size), at * CFrame.new(0, size * 0.25, random:NextNumber(0.3, length)), Brush.vary(tool, Brush.Moss))
		end
	end
	for _, side in { -1, 1 } do
		for z = -23.5, 18, 6 do
			section(CFrame.new(side * 29.3, 0, z), 6)
		end
		for step = 0, 2 do
			section(CFrame.new(side * (11.3 + step * 6), 0, -24.3) * CFrame.Angles(0, side * math.pi / 2, 0), 6)
		end
	end
end

-- Stepping stones from the spawn to the stand and on to the course, worn and uneven.
local function addPath(parent: Instance, base: CFrame, theme: Theme, random: Random)
	local tool = Props.tool(parent, base, 1, random, true, theme.Moss)
	for _, z in { 21.5, 6.5, 3.6, 0.4, -11.5, -14.5, -17.5, -20.5, -23 } do
		for _, side in { -1.7, 1.7 } do
			local size = Vector3.new(random:NextNumber(2.5, 3.5), 0.8, random:NextNumber(2.1, 2.9))
			local at = CFrame.new(side + random:NextNumber(-0.35, 0.35), 0.05, z + random:NextNumber(-0.3, 0.3)) * CFrame.Angles(0, random:NextNumber(0, 3), 0)
			tool.Model(if random:NextInteger(0, 1) == 0 then "Rock4" else "Rock5", size, at, Brush.vary(tool, theme.Path), "Solid")
		end
	end
	for _ = 1, 9 do -- small ones beside it, and tufts between them
		local side = if random:NextInteger(0, 1) == 0 then -1 else 1
		local at = CFrame.new(side * random:NextNumber(3.6, 5), 0.02, random:NextNumber(-22, 5))
		local size = random:NextNumber(0.7, 1.3)
		tool.Model("Rock4", Vector3.new(size, 0.5, size * 0.8), at * Brush.spin(tool), Brush.vary(tool, theme.Path), "Flat")
	end
end

-- Rocks that stick out around the edge, half grown over, so the island isn't a plain shape.
local function addEdges(parent: Instance, base: CFrame, theme: Theme, random: Random)
	local tool = Props.tool(parent, base, 1, random, false, theme.Moss)
	local function rock(at: CFrame)
		if random:NextNumber() < 0.4 then -- a tuft that hangs over the edge
			local wide = random:NextNumber(2, 3.4)
			tool.Leaf(Vector3.new(wide, wide * 0.7, wide * 1.3), at * CFrame.new(0, -0.7, 0) * Brush.spin(tool), Brush.vary(tool, theme.Moss or Brush.Moss))
			return
		end
		local size = random:NextNumber(2.4, 6)
		local name = Models.Rocks[random:NextInteger(1, #Models.Rocks)]
		tool.Model(name, Vector3.new(size, size * random:NextNumber(0.9, 1.5), size), at * CFrame.new(0, -size * 0.55 - 0.8, 0) * Brush.spin(tool), Brush.vary(tool, theme.Rock))
	end
	for _, side in { -1, 1 } do
		for z = -22, 24, 5.5 do
			rock(CFrame.new(side * random:NextNumber(30.6, 32), 0, z + random:NextNumber(-1.5, 1.5)))
		end
		for x = 6, 27, 7 do
			rock(CFrame.new(side * x, 0, -26))
		end
	end
end

-- Out of reach and walk-through, so they can't be used to skip the parkour.
local function addSky(parent: Instance, base: CFrame, theme: Theme, random: Random)
	for index = 1, ISLETS do
		local side = if index % 2 == 0 then 1 else -1
		local at = base
			* CFrame.new(side * random:NextNumber(47, 55), random:NextNumber(-10, 8), 15 - index * 32 + random:NextNumber(-8, 8))
			* CFrame.Angles(0, random:NextNumber(0, 2 * math.pi), 0)
		local tool = Props.tool(parent, at, random:NextNumber(0.85, 1.15), random, false, theme.Moss)
		-- Rocks hanging upside down, with a cap of ground that spills over the edge.
		Brush.hanging(tool, CFrame.new(0, -0.6, 0), 6.5, 13, theme.Rock)
		tool.Oval(Vector3.new(13, 2.2, 13), Vector3.new(0, -0.6, 0), theme.Ground, nil, theme.Land)
		for step = 1, 7 do
			local size = random:NextNumber(2.6, 4)
			local spot = CFrame.Angles(0, step * 0.9, 0) * CFrame.new(0, -0.9, 5.8)
			if theme.Land == M.Grass or theme.Land == M.LeafyGrass then
				tool.Leaf(Vector3.new(size, 1.7, size * 0.8), spot, Brush.vary(tool, theme.Ground))
			else
				tool.Oval(Vector3.new(size, 1.5, size * 0.8), spot, theme.Ground, nil, theme.Land)
			end
		end
		theme.Tree(tool)
		theme.Small[random:NextInteger(1, #theme.Small)](Props.tool(parent, at * CFrame.new(3.6, 0.3, 3), 0.8, random, false, theme.Moss))
	end
	for index = 1, CLOUDS do
		-- To the sides, so they never cover the landmark at the end of the course.
		local side = if random:NextInteger(0, 1) == 0 then -1 else 1
		local at = base * CFrame.new(side * random:NextNumber(62, 78), random:NextNumber(66, 104), -20 - index * 75 + random:NextNumber(-20, 20))
		Decorations.cloud(Props.tool(parent, at, random:NextNumber(0.9, 1.6), random, false, theme.Moss), 30, 10)
	end
end

-- A soft cloud with a flat bottom, wide along X: big puffs in the middle, smaller ones on top
-- and at the ends.
function Decorations.cloud(t: Props.Tool, wide: number, tall: number)
	local function puff(x: number, y: number, z: number, size: number)
		t.Oval(Vector3.new(size * t.Random:NextNumber(1.15, 1.45), size, size * 1.15), Vector3.new(x, y, z), CLOUD, "Flat", M.SmoothPlastic)
	end
	-- What the puffs sit on: flatter ones in the shade.
	for index = -2, 2 do
		local size = wide * (0.4 - math.abs(index) * 0.07)
		t.Oval(Vector3.new(size, tall * (0.44 - math.abs(index) * 0.07), size * 0.62), Vector3.new(index * wide * 0.19, tall * 0.06, t.Random:NextNumber(-0.03, 0.03) * wide), CLOUD:Lerp(Color3.fromRGB(150, 170, 210), 0.22), "Flat", M.SmoothPlastic)
	end
	local puffs = 9
	for index = 1, puffs do
		local along = (index - 0.5) / puffs * 2 - 1
		local share = (1 - along * along) ^ 0.7
		local size = tall * (0.32 + share * t.Random:NextNumber(0.45, 0.75))
		puff(along * wide * 0.44, size * 0.3, t.Random:NextNumber(-0.1, 0.1) * wide, size)
		if index % 2 == 0 then
			puff(along * wide * 0.36 + t.Random:NextNumber(-1, 1), size * 0.85, t.Random:NextNumber(-0.05, 0.05) * wide, size * 0.62)
		end
	end
end

-- top is the middle of the island's surface.
function Decorations.build(parent: Instance, top: Vector3, theme: Theme, random: Random)
	local folder = Instance.new("Folder")
	folder.Name = "Decorations"
	folder:SetAttribute("Theme", theme.Name)
	local base = CFrame.new(top)
	local placed: { Placed } = {}

	-- The biggest go first, while there is room. Landmarks turn to face the path.
	local firstSide = if random:NextInteger(0, 1) == 0 then -1 else 1
	for index, landmark in theme.Landmarks do
		local side = if index % 2 == 1 then firstSide else -firstSide
		local place = findPlace(placed, 6, side, random) or findPlace(placed, 6, 0, random)
		if place then
			local facing = CFrame.Angles(0, (if place.X < 0 then -1 else 1) * math.pi / 2 + random:NextNumber(-0.25, 0.25), 0)
			landmark(Props.tool(folder, base * CFrame.new(place) * facing, random:NextNumber(0.9, 1.05), random, true, theme.Moss))
		end
	end
	for _ = 1, TREES do
		local place = findPlace(placed, 3.6, 0, random)
		if place then
			local at = base * CFrame.new(place) * CFrame.Angles(0, random:NextNumber(0, 2 * math.pi), 0)
			theme.Tree(Props.tool(folder, at, random:NextNumber(0.8, 1.15), random, true, theme.Moss))
		end
	end
	for index = 1, SMALL_THINGS do
		local place = findPlace(placed, 1.9, 0, random)
		if place then
			local at = base * CFrame.new(place) * CFrame.Angles(0, random:NextNumber(0, 2 * math.pi), 0)
			theme.Small[(index - 1) % #theme.Small + 1](Props.tool(folder, at, random:NextNumber(0.8, 1.2), random, true, theme.Moss))
		end
	end

	addFence(folder, base, theme, random)
	addPath(folder, base, theme, random)
	addEdges(folder, base, theme, random)
	addSky(folder, base, theme, random)
	folder.Parent = parent
end

return Decorations
