--!strict
-- The land around the town: its island, with a river, hills and cliffs, and the mountains far
-- behind it. All of it is terrain. The plaza, the paving stones and the river's banks lie on top.
--
-- Everywhere in the town, places are given as x (to the right) and forward, for someone who
-- has just arrived. The middle of the plaza is 0, 0, and heights are from the grass around it.

local Brush = require(script.Parent.Parent.Decorations.Brush)
local Land = require(script.Parent.Parent.Land)
local Mountains = require(script.Parent.Mountains)

type Line = { Points: { Vector2 }, Width: number }
type Oval = { X: number, Forward: number, Wide: number, Long: number }
type Hill = { Place: Oval, Height: number, Flat: number } -- Flat is the share of it that is level

local V, C, A, RGB = Vector3.new, CFrame.new, CFrame.Angles, Color3.fromRGB
local PI = math.pi
local M = Enum.Material
local at = Vector2.new
local ease = Land.ease

local BED = -2.6 -- the bottom of the river. Any deeper, and players would swim.
local WATER_TOP = -0.9
local SEA = -60 -- the same height as the sea at home
local FLOOR = -72 -- the bottom of the sea
local REACH, HIGHEST = 696, 236 -- of the box that the land is written in. Multiples of 4.
local PLAZA_TOP = 0.4
local BACKUP = 8 -- studs, the size of the blocks under the land

local Ground = {}

-- The plaza, and round places where the ground is different.
Ground.PlazaRadius = 42
Ground.RacePortal = at(-34, -46) -- beside the great portal, on the right for players who join
local HILLS: { Hill } = {
	{ Place = { X = 0, Forward = 112, Wide = 54, Long = 41 }, Height = 12, Flat = 0.6 }, -- the shrine
	{ Place = { X = -72, Forward = 92, Wide = 26, Long = 24 }, Height = 4, Flat = 0.7 }, -- the pagoda
	{ Place = { X = 54, Forward = 85, Wide = 24, Long = 15 }, Height = 22, Flat = 0.68 }, -- the waterfall
}
local GRAVEL: { Oval } = {
	{ X = 68, Forward = -66, Wide = 25, Long = 22 }, -- the hot spring
	{ X = -64, Forward = -66, Wide = 20, Long = 18 }, -- the campfire
}

local POOLS: { Oval } = {
	{ X = 52, Forward = 60, Wide = 14, Long = 13 }, -- under the waterfall
	{ X = 84, Forward = 10, Wide = 23, Long = 21 }, -- the koi pond
}
local RIVERS: { Line } = {
	{ Width = 12, Points = { at(52, 58), at(20, 54), at(-20, 54), at(-46, 47), at(-64, 28), at(-69, 0), at(-78, -24), at(-104, -40), at(-160, -52) } },
	{ Width = 10, Points = { at(54, 56), at(72, 40), at(84, 14), at(98, -12), at(120, -24), at(165, -34) } },
}
local PATHS: { Line } = {
	{ Width = 16, Points = { at(0, 38), at(0, 74) } }, -- to the shrine
	{ Width = 9, Points = { at(-38, -4), at(-80, -4), at(-98, 6), at(-101, 34), at(-92, 50) } }, -- the market
	{ Width = 9, Points = { at(38, 4), at(66, 8) } }, -- the pond
	{ Width = 9, Points = { at(100, 11), at(114, 12), at(116, 40) } }, -- the bamboo garden
	{ Width = 9, Points = { at(-24, -34), at(-24, -56), at(0, -74), at(24, -56), at(24, -34) } }, -- round the portal
	{ Width = 9, Points = { at(-24, -56), at(-52, -62) } },
	{ Width = 9, Points = { at(24, -56), at(50, -62) } },
	{ Width = 10, Points = { at(0, -74), at(0, -112) } }, -- the lookout
	{ Width = 8, Points = { at(-8, 68), at(-44, 74), at(-60, 78) } }, -- the pagoda
}

-- How far a spot is outside an oval, in studs. Below 0 is inside. Not exact, but close.
local function pastOval(oval: Oval, x: number, forward: number): number
	local share = math.sqrt(((x - oval.X) / oval.Wide) ^ 2 + ((forward - oval.Forward) / oval.Long) ^ 2)
	return (share - 1) * math.min(oval.Wide, oval.Long)
end

local function pastLine(line: Line, x: number, forward: number): number
	local spot = at(x, forward)
	local nearest = math.huge
	for index = 1, #line.Points - 1 do
		local from, to = line.Points[index], line.Points[index + 1]
		local along = math.clamp((spot - from):Dot(to - from) / (to - from):Dot(to - from), 0, 1)
		nearest = math.min(nearest, (spot - from:Lerp(to, along)).Magnitude)
	end
	return nearest - line.Width / 2
end

local function pastAll(ovals: { Oval }, lines: { Line }, x: number, forward: number): number
	local nearest = math.huge
	for _, oval in ovals do
		nearest = math.min(nearest, pastOval(oval, x, forward))
	end
	for _, line in lines do
		nearest = math.min(nearest, pastLine(line, x, forward))
	end
	return nearest
end

-- How far past the edge of the island. Below 0 is on it.
local function pastEdge(x: number, forward: number): number
	local angle = math.atan2(x, forward - 14)
	local wobble = 1 + 0.045 * math.sin(3 * angle + 0.6) + 0.03 * math.sin(5 * angle + 2.1)
	return (math.sqrt((x / 132) ^ 2 + ((forward - 14) / 141) ^ 2) / wobble - 1) * 136
end

-- What the ground is made of, or nil past the edge.
function Ground.getKind(x: number, forward: number): string?
	if pastEdge(x, forward) > 0 then
		return nil
	elseif at(x, forward).Magnitude < Ground.PlazaRadius then
		return "Plaza"
	elseif pastAll(POOLS, RIVERS, x, forward) < 0 then
		return "Water"
	end
	for _, hill in HILLS do
		if pastOval(hill.Place, x, forward) < 0 then
			return "Hill"
		end
	end
	if pastAll({}, PATHS, x, forward) < 0 then
		return "Path"
	end
	return if pastAll(GRAVEL, {}, x, forward) < 0 then "Gravel" else "Grass"
end

-- The top of what players walk on.
function Ground.getHeight(x: number, forward: number): number
	if at(x, forward).Magnitude < Ground.PlazaRadius then
		return PLAZA_TOP
	end
	local height = 0
	for _, hill in HILLS do
		local share = math.sqrt(((x - hill.Place.X) / hill.Place.Wide) ^ 2 + ((forward - hill.Place.Forward) / hill.Place.Long) ^ 2)
		height = math.max(height, hill.Height * (1 - ease(hill.Flat, 1, share)))
	end
	local bank = pastAll(POOLS, RIVERS, x, forward)
	if bank < 2.5 then
		height = BED + (height - BED) * ease(-2.5, 2.5, bank)
	end
	return height
end

-- The same for the terrain, which also goes down to the sea and up into the mountains.
local function landAt(x: number, forward: number): number
	local past = pastEdge(x, forward)
	if past > 40 then
		return Mountains.getHeight(x, forward) or FLOOR
	end
	local height = if at(x, forward).Magnitude < Ground.PlazaRadius - 1 then -0.8 else Ground.getHeight(x, forward)
	if past < -3 then
		return height
	end
	-- Cliffs all the way round, with ledges and gullies.
	local rough = math.noise(x * 0.045, forward * 0.045, 3.7) * 9 + math.noise(x * 0.13, forward * 0.13, 8.1) * 4
	local down = ease(-1, 17, past + rough * math.clamp((past + 3) / 8, 0, 1))
	local ledge = math.noise(x * 0.09, forward * 0.09, 1.3) * 16 * math.sin(down * PI)
	return height + (FLOOR - height) * down + ledge
end

-- True if everything within the radius is plain ground at one height.
function Ground.isOpen(x: number, forward: number, radius: number): boolean
	if Ground.getKind(x, forward) ~= "Grass" then
		return false
	end
	for step = 0, 7 do
		local turn = step * PI / 4
		local sideX, sideForward = x + math.cos(turn) * radius, forward + math.sin(turn) * radius
		if Ground.getKind(sideX, sideForward) ~= "Grass" or pastEdge(sideX, sideForward) > -2 then
			return false
		end
	end
	return true
end

-- Where a river leaves the island, from the middle of its last points: a place on the edge and
-- the way it flows.
function Ground.getMouths(): { { Edge: Vector2, Flow: Vector2, Width: number } }
	local mouths = {}
	for _, river in RIVERS do
		local points = river.Points
		local from, to = points[#points - 1], points[#points]
		local flow = (to - from).Unit
		local spot = from
		while pastEdge(spot.X, spot.Y) < 0 do
			spot += flow * 0.5
		end
		table.insert(mouths, { Edge = spot, Flow = flow, Width = river.Width })
	end
	return mouths
end

Ground.landAt = landAt

-- Gives the height of the ground at any place in the world, or nil in water and past the edge.
function Ground.getTop(center: CFrame): (x: number, z: number) -> number?
	return function(worldX, worldZ)
		local spot = center:PointToObjectSpace(V(worldX, center.Y, worldZ))
		local x, forward = spot.X, -spot.Z
		if pastEdge(x, forward) > -2 then
			return nil
		end
		local height = Ground.getHeight(x, forward)
		return if height > WATER_TOP then center.Y + height else nil
	end
end

-- What the ground looks like close up ------------------------------------------------------

local STONE, STONE_DARK = RGB(168, 160, 150), RGB(126, 120, 118)
local TILE, TILE_DARK, TILE_LIGHT = RGB(214, 138, 158), RGB(146, 82, 98), RGB(236, 186, 198)

-- A round floor of old paving with a cherry blossom in the middle.
local function plaza(t: Brush.Tool, parent: Instance, center: CFrame)
	local radius = Ground.PlazaRadius
	t.Round(V(radius * 2, 1.4, radius * 2), V(0, PLAZA_TOP - 0.7, 0), STONE, "Solid", M.Cobblestone)
	local function ring(wide: number, step: number, color: Color3, material: Enum.Material)
		t.Round(V(wide, 0.1, wide), V(0, PLAZA_TOP + step * 0.03 - 0.02, 0), color, "Flat", material)
	end
	ring(79, 1, STONE_DARK, M.Slate)
	ring(76.5, 2, STONE:Lerp(TILE_LIGHT, 0.15), M.Cobblestone)
	ring(64, 3, STONE_DARK, M.Slate)
	ring(62.8, 4, RGB(188, 178, 166), M.Cobblestone)
	-- The blossom stands out of the floor, one low step for each layer.
	for petal = 1, 5 do
		local turn = A(0, petal * 2 * PI / 5, 0)
		local lift = petal * 0.006 -- so that neighbours don't flicker where they meet
		Brush.spot(parent, center * turn * C(0, PLAZA_TOP + 0.15, 17.5), 25, 29, 0.5)
		t.Round(V(18.4, 0.5, 22), turn * C(0, PLAZA_TOP + lift, 17.5), TILE_DARK, "Solid", M.Slate)
		t.Round(V(16.4, 0.5, 19.8), turn * C(0, PLAZA_TOP + 0.2 + lift, 17.5), TILE, "Solid", M.Marble)
		t.Round(V(9, 0.5, 13), turn * C(0, PLAZA_TOP + 0.32 + lift, 15.5), TILE:Lerp(TILE_LIGHT, 0.4), "Solid", M.Marble)
	end
	t.Round(V(25, 0.8, 25), V(0, PLAZA_TOP + 0.25, 0), TILE_DARK, "Solid", M.Slate)
	t.Round(V(23.6, 0.8, 23.6), V(0, PLAZA_TOP + 0.42, 0), RGB(188, 178, 166), "Solid", M.Cobblestone)
	t.Round(V(15.4, 0.8, 15.4), V(0, PLAZA_TOP + 0.55, 0), STONE_DARK, "Solid", M.Slate)
	t.Round(V(14.2, 0.8, 14.2), V(0, PLAZA_TOP + 0.68, 0), STONE:Lerp(TILE_LIGHT, 0.2), "Solid", M.Cobblestone)
	for index = 1, 20 do -- the threads in the middle of a blossom
		local long = if index % 2 == 0 then 3.6 else 2.4
		local turn = A(0, index / 20 * 2 * PI, 0)
		t.Put(V(0.3, 0.16, long), turn * C(0, PLAZA_TOP + 0.84, 7.8 + long / 2), TILE_DARK, "Flat", M.Slate)
		t.Oval(V(0.9, 0.3, 0.9), turn * C(0, PLAZA_TOP + 0.84, 7.8 + long), TILE, "Flat", M.Marble)
	end
	-- Kerb stones around the edge. A few have sunk, or are gone.
	local count = 52
	for index = 1, count do
		if t.Random:NextNumber() > 0.08 then
			local place = A(0, index / count * 2 * PI, 0) * C(0, PLAZA_TOP - 0.12 + t.Random:NextNumber(-0.14, 0.05), radius + 0.1) * A(t.Random:NextNumber(-0.05, 0.05), t.Random:NextNumber(-0.04, 0.04), 0)
			t.Put(V(4.7, 1.1, 1.7), place * C(0, 0.18, 0), Brush.vary(t, STONE), nil, M.Slate)
		end
	end
	-- Cracks, and grass that has come up between the stones.
	for index = 1, 16 do
		local spot = A(0, index * 2.4, 0) * C(0, PLAZA_TOP + 0.13, t.Random:NextNumber(28, 40))
		Brush.crack(t, spot * Brush.spin(t) * A(PI / 2, 0, 0), t.Random:NextNumber(3, 6.5), RGB(84, 78, 74))
	end
	for index = 1, 34 do
		local size = t.Random:NextNumber(0.7, 1.5)
		local far = if index % 3 == 0 then t.Random:NextNumber(31, 39) else radius + t.Random:NextNumber(-0.6, 1)
		t.Leaf(V(size * 1.5, size * 0.6, size * 1.2), Brush.spin(t) * C(0, PLAZA_TOP + size * 0.12, far), Brush.vary(t, Brush.Moss))
	end
end

-- Worn paving stones along the paths. Many have gone.
local function paving(t: Brush.Tool)
	for _, path in PATHS do
		for index = 1, #path.Points - 1 do
			local from, to = path.Points[index], path.Points[index + 1]
			local length = (to - from).Magnitude
			local count = math.floor(length / 2.7)
			for row = 1, count do
				local spot = from:Lerp(to, (row - 0.5) / count)
				for side = -1, 1 do
					local place = spot + at(-(to - from).Unit.Y, (to - from).Unit.X) * (side * path.Width * 0.27 + t.Random:NextNumber(-0.5, 0.5))
					local kind = Ground.getKind(place.X, place.Y)
					if (kind == "Path" or kind == "Gravel") and t.Random:NextNumber() < 0.62 then
						local size = t.Random:NextNumber(1.9, 3)
						local turn = C(place.X, Ground.getHeight(place.X, place.Y) + 0.02, -place.Y) * Brush.spin(t) * A(t.Random:NextNumber(-0.03, 0.03), 0, t.Random:NextNumber(-0.03, 0.03))
						t.Round(V(size, 0.7, size * t.Random:NextNumber(0.7, 0.95)), turn, Brush.vary(t, STONE), "Solid", M.Slate)
					end
				end
			end
		end
	end
end

-- Stones, reeds and flowers along the water.
local function banks(t: Brush.Tool)
	local function decorate(x: number, forward: number)
		local kind = Ground.getKind(x, forward)
		if kind ~= "Grass" or pastAll({}, PATHS, x, forward) < 2.5 or pastEdge(x, forward) > -3 then
			return
		end
		local spot = C(x, Ground.getHeight(x, forward) - 0.2, -forward)
		local chance = t.Random:NextNumber()
		if chance < 0.62 then
			local size = t.Random:NextNumber(1.2, 3.4)
			Brush.rock(t, spot, V(size * 1.3, size * 0.8, size * 1.1), Brush.vary(t, RGB(140, 138, 140)))
			if chance < 0.25 then
				t.Leaf(V(size, size * 0.35, size * 0.9), spot * C(0, size * 0.62, 0), Brush.vary(t, Brush.Moss))
			end
		elseif chance < 0.84 then
			for _ = 1, 5 do
				local tall = t.Random:NextNumber(2.4, 4.4)
				local reed = spot * C(t.Random:NextNumber(-0.9, 0.9), 0, t.Random:NextNumber(-0.9, 0.9)) * A(t.Random:NextNumber(-0.14, 0.14), 0, t.Random:NextNumber(-0.14, 0.14))
				t.Round(V(0.16, tall, 0.16), reed * C(0, tall / 2, 0), Brush.vary(t, RGB(122, 146, 74)), "Flat", M.SmoothPlastic)
				if tall > 3.3 then
					t.Round(V(0.4, 0.95, 0.4), reed * C(0, tall, 0), RGB(112, 74, 48), "Flat", M.Fabric)
				end
			end
		else
			t.Leaf(V(2.6, 1.6, 2.2), spot * C(0, 0.7, 0) * Brush.spin(t), Brush.vary(t, RGB(82, 124, 58)))
		end
	end
	for _, river in RIVERS do
		for index = 1, #river.Points - 1 do
			local from, to = river.Points[index], river.Points[index + 1]
			local flow = (to - from).Unit
			for along = 0, (to - from).Magnitude, 3.6 do
				for _, side in { -1, 1 } do
					local spot = from + flow * along + at(-flow.Y, flow.X) * side * (river.Width / 2 + t.Random:NextNumber(0.3, 1.8))
					decorate(spot.X, spot.Y)
				end
			end
		end
	end
	for _, pool in POOLS do
		for index = 1, 26 do
			local turn = index / 26 * 2 * PI
			local far = t.Random:NextNumber(1.04, 1.12)
			decorate(pool.X + math.cos(turn) * pool.Wide * far, pool.Forward + math.sin(turn) * pool.Long * far)
		end
	end
end

-- center faces the way players look when they arrive.
function Ground.build(parent: Instance, center: CFrame, random: Random)
	local middle = center.Position
	local function toTown(x: number, z: number): (number, number)
		local spot = center:PointToObjectSpace(V(x, middle.Y, z))
		return spot.X, -spot.Z
	end
	Land.sea(V(middle.X, 0, middle.Z), 1024, middle.Y + SEA)
	Land.heights(
		V(Land.snap(middle.X - REACH), middle.Y + FLOOR, Land.snap(middle.Z - REACH)),
		V(Land.snap(middle.X + REACH), middle.Y + HIGHEST, Land.snap(middle.Z + REACH)),
		middle.Y + SEA,
		function(x, z)
			return middle.Y + landAt(toTown(x, z))
		end,
		function(worldX, worldZ, worldHeight, slope)
			local x, forward = toTown(worldX, worldZ)
			local height = worldHeight - middle.Y
			if pastEdge(x, forward) > 40 then
				return Mountains.getCover(x, forward, height, slope)
			end
			local kind = Ground.getKind(x, forward)
			if not kind or height < BED - 1 or slope > 1.3 then
				return M.Rock, M.Rock
			elseif kind == "Water" then
				return M.Sand, M.Ground
			elseif kind == "Path" or kind == "Plaza" then
				return M.Ground, M.Ground
			elseif kind == "Gravel" then
				return M.Pavement, M.Ground
			end
			return M.Grass, M.Ground
		end,
		function(worldX, worldZ)
			local x, forward = toTown(worldX, worldZ)
			if pastEdge(x, forward) < -1 and pastAll(POOLS, RIVERS, x, forward) < 4 then
				return middle.Y + WATER_TOP
			end
			return nil
		end,
		true
	)

	local model = Instance.new("Model")
	model.Name = "Ground"
	local t = Brush.tool(model, center, 1, random, true)
	plaza(t, model, center)
	paving(t)
	banks(t)
	model.Parent = parent
end

-- Plain blocks under the town's own land, for the moment before Roblox draws the terrain. Each one
-- is lower than all the ground above it. Call this after Brush.settle, which shades what it finds.
function Ground.backup(parent: Instance, center: CFrame)
	local folder = Instance.new("Folder")
	folder.Name = "GroundBackups"
	local half = BACKUP / 2
	-- The height and material for one square, or nil past the edge.
	local function look(x: number, forward: number): (number?, Enum.Material)
		local lowest = math.huge
		for sideX = -half, half, 2 do
			for sideForward = -half, half, 2 do
				if pastEdge(x + sideX, forward + sideForward) > -3 then
					return nil, M.Ground
				end
				lowest = math.min(lowest, landAt(x + sideX, forward + sideForward))
			end
		end
		local kind = Ground.getKind(x, forward)
		local material = if kind == "Grass" or kind == "Hill" then M.Grass elseif kind == "Gravel" then M.Pavement else M.Ground
		return math.floor(lowest * 2) / 2, material
	end
	for forward = -136, 168, BACKUP do
		-- Squares beside each other that look the same become one long block.
		local from, height: number?, material = 0, nil :: number?, M.Ground
		for x = -152, 160, BACKUP do
			local newHeight, newMaterial = look(x, forward)
			if newHeight ~= height or newMaterial ~= material then
				if height then
					local wide = x - from
					Land.backup(folder, center * C(from + (wide - BACKUP) / 2, height - 1.4, -forward), wide, BACKUP, material)
				end
				from, height, material = x, newHeight, newMaterial
			end
		end
	end
	folder.Parent = parent
end

return Ground
