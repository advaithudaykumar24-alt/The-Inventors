--!strict
-- Decorates the islands. Every island on a server gets a different theme, with its own trees
-- and landmarks, and everything is placed at random. The designs are in Props.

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

local HALF_WIDTH, HALF_LENGTH = 29, 24
local CLOUD = Color3.fromRGB(250, 252, 255)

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
	for _ = 1, 80 do
		local x = random:NextNumber(PATH, HALF_WIDTH) * (if side ~= 0 then side elseif random:NextInteger(0, 1) == 0 then -1 else 1)
		local z = random:NextNumber(-HALF_LENGTH, HALF_LENGTH)
		if isFree(placed, x, z, radius) then
			table.insert(placed, { X = x, Z = z, Radius = radius })
			return Vector3.new(x, 0, z)
		end
	end
	return nil
end

local function addFence(parent: Instance, base: CFrame, theme: Theme, random: Random)
	local function section(at: CFrame, length: number)
		if random:NextNumber() < 0.2 then
			return -- a few gaps look less stiff
		end
		local tool = Props.tool(parent, base * at, 1, random, true)
		tool.Put(Vector3.new(0.9, 3, 0.9), Vector3.new(0, 1.5, 0), theme.Fence, "Solid")
		tool.Put(Vector3.new(1.2, 0.4, 1.2), Vector3.new(0, 3.1, 0), theme.Fence:Lerp(Color3.new(1, 1, 1), 0.3), "Flat")
		for _, height in { 1.1, 2.2 } do
			tool.Put(Vector3.new(0.4, 0.5, length), Vector3.new(0, height, length / 2), theme.Fence)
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

-- Stepping stones from the spawn to the stand and on to the course.
local function addPath(parent: Instance, base: CFrame, theme: Theme, random: Random)
	local tool = Props.tool(parent, base, 1, random, false)
	for _, z in { 21.5, 6.5, 3.5, 0.5, -11.5, -14.5, -17.5, -20.5, -23 } do
		for _, side in { -1.7, 1.7 } do
			local size = Vector3.new(random:NextNumber(2.4, 3.2), 0.2, random:NextNumber(2, 2.8))
			local at = CFrame.new(side + random:NextNumber(-0.3, 0.3), 0.06, z) * CFrame.Angles(0, random:NextNumber(-0.2, 0.2), 0)
			tool.Put(size, at, theme.Path:Lerp(Color3.new(1, 1, 1), random:NextNumber(0, 0.2)), "Flat")
		end
	end
end

-- Uneven edges on top and hanging rocks below, so the island isn't a plain box.
local function addEdges(parent: Instance, base: CFrame, theme: Theme, random: Random)
	local tool = Props.tool(parent, base, 1, random, false)
	local shade = theme.Ground:Lerp(Color3.new(0, 0, 0), 0.08)
	for _, side in { -1, 1 } do
		for z = -22, 22, 5.5 do
			local drop = random:NextNumber(3, 7)
			tool.Put(Vector3.new(1, drop, random:NextNumber(3, 5)), Vector3.new(side * 30.1, -drop / 2 - 0.1, z), shade, "Flat")
		end
		for x = 3, 27, 6 do
			local drop = random:NextNumber(3, 7)
			tool.Put(Vector3.new(random:NextNumber(3, 5.5), drop, 1), Vector3.new(side * x, -drop / 2 - 0.1, -25.1), shade, "Flat")
		end
	end
	for _ = 1, 12 do
		local width, drop = random:NextNumber(5, 11), random:NextNumber(5, 14)
		local at = CFrame.new(random:NextNumber(-20, 20), -9 - drop / 2, random:NextNumber(-14, 28))
		tool.Put(Vector3.new(width, drop, width), at, theme.Rock:Lerp(Color3.new(0, 0, 0), random:NextNumber(0, 0.2)), "Flat")
	end
end

-- Out of reach and walk-through, so they can't be used to skip the parkour.
local function addSky(parent: Instance, base: CFrame, theme: Theme, random: Random)
	for index = 1, ISLETS do
		local side = if index % 2 == 0 then 1 else -1
		local at = base
			* CFrame.new(side * random:NextNumber(47, 55), random:NextNumber(-10, 8), 15 - index * 32 + random:NextNumber(-8, 8))
			* CFrame.Angles(0, random:NextNumber(0, 2 * math.pi), 0)
		local tool = Props.tool(parent, at, random:NextNumber(0.75, 1), random, false)
		tool.Put(Vector3.new(11, 2, 11), Vector3.new(0, -1, 0), theme.Ground)
		tool.Put(Vector3.new(8.5, 3, 8.5), CFrame.new(0, -3.4, 0) * CFrame.Angles(0, 0.4, 0), theme.Rock)
		tool.Put(Vector3.new(5, 3.5, 5), CFrame.new(0.4, -6.4, 0) * CFrame.Angles(0, 0.9, 0), theme.Rock)
		tool.Put(Vector3.new(2.2, 3, 2.2), Vector3.new(0, -9.2, 0.3), theme.Rock)
		theme.Tree(tool)
		theme.Small[random:NextInteger(1, #theme.Small)](Props.tool(parent, at * CFrame.new(3.4, 0, 3), 0.8, random, false))
	end
	for index = 1, CLOUDS do
		-- To the sides, so they never cover the landmark at the end of the course.
		local side = if random:NextInteger(0, 1) == 0 then -1 else 1
		local at = base * CFrame.new(side * random:NextNumber(44, 64), random:NextNumber(38, 60), 30 - index * 60 + random:NextNumber(-15, 15))
		local tool = Props.tool(parent, at, random:NextNumber(0.9, 1.6), random, false)
		tool.Put(Vector3.new(16, 3.5, 9), Vector3.zero, CLOUD, "Flat")
		tool.Put(Vector3.new(9, 4, 7), Vector3.new(-2, 2.6, 0.5), CLOUD, "Flat")
		tool.Put(Vector3.new(7, 3, 6), Vector3.new(-9, -0.4, 1), CLOUD, "Flat")
		tool.Put(Vector3.new(8, 3, 6), Vector3.new(8.5, 0.6, -1), CLOUD, "Flat")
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
			landmark(Props.tool(folder, base * CFrame.new(place) * facing, random:NextNumber(0.9, 1.05), random, true))
		end
	end
	for _ = 1, TREES do
		local place = findPlace(placed, 3.6, 0, random)
		if place then
			local at = base * CFrame.new(place) * CFrame.Angles(0, random:NextNumber(0, 2 * math.pi), 0)
			theme.Tree(Props.tool(folder, at, random:NextNumber(0.8, 1.15), random, true))
		end
	end
	for index = 1, SMALL_THINGS do
		local place = findPlace(placed, 1.9, 0, random)
		if place then
			local at = base * CFrame.new(place) * CFrame.Angles(0, random:NextNumber(0, 2 * math.pi), 0)
			theme.Small[(index - 1) % #theme.Small + 1](Props.tool(folder, at, random:NextNumber(0.8, 1.2), random, true))
		end
	end

	addFence(folder, base, theme, random)
	addPath(folder, base, theme, random)
	addEdges(folder, base, theme, random)
	addSky(folder, base, theme, random)
	folder.Parent = parent
end

return Decorations
