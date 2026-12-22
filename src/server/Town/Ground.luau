--!strict
-- The shape of the town's island, seen from above: what each spot is made of and how high it
-- is. Spots are 4 studs wide, and neighbours of the same kind are joined into big blocks, so
-- the whole island takes few parts.
--
-- Everywhere in the town, places are given as x (to the right) and forward, for someone who
-- has just arrived. The middle of the plaza is 0, 0.

local Props = require(script.Parent.Parent.Decorations.Props)

type Line = { Points: { Vector2 }, Width: number }
type Oval = { X: number, Forward: number, Wide: number, Long: number }
type Kind = { Top: number, Color: Color3 }

local RGB = Color3.fromRGB
local at = Vector2.new

local CELL = 4
local REACH = 168 -- the grid covers this far from the middle
local BOTTOM = -7
local BED = -3.2 -- the bottom of the river
local WATER_TOP = -0.9

local KINDS: { [string]: Kind } = {
	Grass = { Top = 0, Color = RGB(92, 170, 78) },
	Meadow = { Top = 0, Color = RGB(108, 184, 84) },
	Plaza = { Top = 0.4, Color = RGB(176, 164, 154) },
	Path = { Top = 0.2, Color = RGB(196, 170, 136) },
	Gravel = { Top = 0.2, Color = RGB(178, 180, 188) },
	Hill1 = { Top = 4, Color = RGB(98, 176, 82) },
	Hill2 = { Top = 8, Color = RGB(104, 182, 86) },
	Hill3 = { Top = 12, Color = RGB(110, 188, 90) },
	Water = { Top = BED, Color = RGB(120, 150, 175) },
}
local WATER = RGB(74, 172, 240)
local ROCK = RGB(140, 118, 112)
local ROCKS = {
	{ Share = 0.92, Top = -7, Height = 8 },
	{ Share = 0.72, Top = -15, Height = 10 },
	{ Share = 0.45, Top = -25, Height = 12 },
}
local TILE = RGB(190, 84, 104)
local TILE_LIGHT = RGB(226, 150, 172)

local Ground = {}

-- The plaza, and round places where the ground is different.
Ground.PlazaRadius = 42
local HILL: { Oval } = {
	{ X = 0, Forward = 112, Wide = 52, Long = 40 },
	{ X = 0, Forward = 112, Wide = 42, Long = 32 },
	{ X = 0, Forward = 112, Wide = 32, Long = 24 },
}
local PAGODA_HILL: Oval = { X = -72, Forward = 92, Wide = 22, Long = 20 }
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

local function inside(oval: Oval, x: number, forward: number): boolean
	return ((x - oval.X) / oval.Wide) ^ 2 + ((forward - oval.Forward) / oval.Long) ^ 2 < 1
end

local function isOn(line: Line, x: number, forward: number): boolean
	local spot = at(x, forward)
	for index = 1, #line.Points - 1 do
		local from, to = line.Points[index], line.Points[index + 1]
		local along = math.clamp((spot - from):Dot(to - from) / (to - from):Dot(to - from), 0, 1)
		if (spot - from:Lerp(to, along)).Magnitude < line.Width / 2 then
			return true
		end
	end
	return false
end

local function isIsland(x: number, forward: number): boolean
	local angle = math.atan2(x, forward - 14)
	local wobble = 1 + 0.045 * math.sin(3 * angle + 0.6) + 0.03 * math.sin(5 * angle + 2.1)
	return (x / 132) ^ 2 + ((forward - 14) / 141) ^ 2 < wobble * wobble
end

local function isAny(places: { any }, test: (any, number, number) -> boolean, x: number, forward: number): boolean
	for _, place in places do
		if test(place, x, forward) then
			return true
		end
	end
	return false
end

-- What the ground is made of, or nil past the edge.
function Ground.getKind(x: number, forward: number): string?
	if not isIsland(x, forward) then
		return nil
	end
	if isAny(POOLS, inside, x, forward) or isAny(RIVERS, isOn, x, forward) then
		return "Water"
	end
	if at(x, forward).Magnitude < Ground.PlazaRadius then
		return "Plaza"
	end
	for level = #HILL, 1, -1 do
		if inside(HILL[level], x, forward) then
			return `Hill{level}`
		end
	end
	if inside(PAGODA_HILL, x, forward) then
		return "Hill1"
	end
	if isAny(PATHS, isOn, x, forward) then
		return "Path"
	end
	if isAny(GRAVEL, inside, x, forward) then
		return "Gravel"
	end
	-- Lighter patches, so the grass isn't one flat colour.
	local patch = math.sin(x * 0.055 + 1.3) + math.sin(forward * 0.06 - 0.7) + math.sin((x + forward) * 0.035)
	return if patch > 0.75 then "Meadow" else "Grass"
end

function Ground.getHeight(x: number, forward: number): number
	local kind = Ground.getKind(x, forward)
	return if kind then KINDS[kind].Top else 0
end

-- True if everything within the radius is plain ground at one height.
function Ground.isOpen(x: number, forward: number, radius: number): boolean
	local first = Ground.getKind(x, forward)
	if first ~= "Grass" and first ~= "Meadow" then
		return false
	end
	for step = 0, 7 do
		local turn = step * math.pi / 4
		local kind = Ground.getKind(x + math.cos(turn) * radius, forward + math.sin(turn) * radius)
		if kind ~= "Grass" and kind ~= "Meadow" then
			return false
		end
	end
	return true
end

-- Joins neighbouring spots of the same kind into rectangles, and draws each one.
local function eachBlock(
	cell: number,
	reach: number,
	getKind: (x: number, forward: number) -> string?,
	draw: (kind: string, x: number, forward: number, width: number, length: number) -> ()
)
	local count = math.floor(reach * 2 / cell)
	local rows: { { string } } = {}
	for row = 1, count do
		rows[row] = {}
		for column = 1, count do
			rows[row][column] = getKind((column - 0.5) * cell - reach, (row - 0.5) * cell - reach) or ""
		end
	end
	for row = 1, count do
		for column = 1, count do
			local kind = rows[row][column]
			if kind == "" then
				continue
			end
			local width = 1
			while rows[row][column + width] == kind do
				width += 1
			end
			local length = 1
			while row + length <= count do
				local next = rows[row + length]
				local matches = true
				for step = 0, width - 1 do
					matches = matches and next[column + step] == kind
				end
				if not matches then
					break
				end
				length += 1
			end
			for down = 0, length - 1 do
				for step = 0, width - 1 do
					rows[row + down][column + step] = ""
				end
			end
			draw(kind, (column - 1 + width / 2) * cell - reach, (row - 1 + length / 2) * cell - reach, width * cell, length * cell)
		end
	end
end

-- A cherry blossom in the plaza's floor, and a ring around the edge.
local function getMosaic(x: number, forward: number): string?
	local far = at(x, forward).Magnitude
	if far > 37 and far < 40 then
		return "Tile"
	end
	for petal = 1, 5 do
		local turn = petal * 2 * math.pi / 5
		local along = x * math.sin(turn) + forward * math.cos(turn)
		local across = x * math.cos(turn) - forward * math.sin(turn)
		local size = ((along - 21) / 11.5) ^ 2 + (across / 8.5) ^ 2
		local notch = along > 27 and math.abs(across) < (along - 27) * 0.7
		if size < 1 and not notch then
			return if size > 0.55 then "Tile" else "TileLight"
		end
	end
	return nil
end

-- center faces the way players look when they arrive.
function Ground.build(parent: Instance, center: CFrame, random: Random)
	local t = Props.tool(parent, center, 1, random, true)

	eachBlock(CELL, REACH, Ground.getKind, function(kind, x, forward, width, length)
		local look = KINDS[kind]
		local height = look.Top - BOTTOM
		t.Put(Vector3.new(width, height, length), Vector3.new(x, BOTTOM + height / 2, -forward), look.Color, "Solid")
		if kind == "Water" then
			-- Walk-through, so players wade across the bed below.
			t.Put(Vector3.new(width, 0.6, length), Vector3.new(x, WATER_TOP - 0.3, -forward), WATER, "Flat")
		end
	end)
	eachBlock(2, 44, getMosaic, function(kind, x, forward, width, length)
		local color = if kind == "Tile" then TILE else TILE_LIGHT
		t.Put(Vector3.new(width, 0.3, length), Vector3.new(x, KINDS.Plaza.Top + 0.05, -forward), color, "Flat")
	end)

	-- Rock that hangs underneath, narrower lower down.
	for index, layer in ROCKS do
		eachBlock(12, REACH, function(x, forward)
			return if isIsland(x / layer.Share, 14 + (forward - 14) / layer.Share) then "Rock" else nil
		end, function(_, x, forward, width, length)
			t.Put(Vector3.new(width, layer.Height, length), Vector3.new(x, layer.Top - layer.Height / 2, -forward), ROCK:Lerp(Color3.new(), index * 0.06), "Solid")
		end)
	end
end

return Ground
