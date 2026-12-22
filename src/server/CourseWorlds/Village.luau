--!strict
-- Iwagao Village: a crowded builders' village on the rocks of a flooded valley, under three
-- giant heads carved from stone that look ready to topple. The course is a rooftop chase through
-- it. Everything is old: patched roofs, faded paint, cracked plaster, and moss on the stone.
-- Client/WorldSky makes the blue sky. An original design. The heads, their smiles and the village are our own.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Brush = require(script.Parent.Parent.Decorations.Brush)
local Build = require(script.Parent.Parent.Decorations.Build)
local Kit = require(script.Parent.Kit)
local Land = require(script.Parent.Parent.Land)
local Surfaces = require(ReplicatedStorage.Shared.Surfaces)
local Trees = require(script.Parent.Parent.Decorations.Trees)
local UiStyle = require(ReplicatedStorage.Shared.UiStyle)
local WorldVfx = require(script.Parent.Parent.WorldVfx)

type Tool = Kit.Tool

local V, C, A, rgb = Vector3.new, CFrame.new, CFrame.Angles, Color3.fromRGB
local PI = math.pi
local BLACK, WHITE = Color3.new(0, 0, 0), Color3.new(1, 1, 1)
local M = Enum.Material
local topOf, eachCorner = Kit.topOf, Kit.eachCorner
local vary, bar = Brush.vary, Brush.bar

local WALLS = { rgb(124, 158, 150), rgb(150, 112, 134), rgb(204, 160, 92), rgb(212, 196, 164) } -- faded teal, plum, ochre, cream
local ROOFS = { rgb(168, 84, 62), rgb(72, 100, 136), rgb(122, 78, 64) }
local CLOTH = { rgb(196, 78, 66), rgb(214, 160, 70), rgb(66, 138, 148), rgb(202, 112, 62) }
local WOOD, PLANK, ROPE = rgb(122, 84, 58), rgb(176, 132, 88), rgb(196, 168, 120)
local GRASS, LEAF = rgb(104, 142, 66), rgb(86, 128, 60)
local FOAM = rgb(226, 240, 246)
local PANE = rgb(238, 212, 156)
local CREAM = rgb(230, 218, 192)
local GOLD = rgb(222, 170, 78)
local CLIFF = rgb(138, 130, 124)

-- Cartoon writing on the front of a part.
local function write(part: Part, text: string)
	Surfaces.apply(part)
	local gui = Instance.new("SurfaceGui")
	gui.Name = "Sign"
	gui.Face = Enum.NormalId.Front
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = 40
	gui.MaxDistance = 90
	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundTransparency = 1
	label.TextScaled = true
	UiStyle.text(label, 4)
	label.Text = text
	label.Parent = gui
	gui.Parent = part
end

local function smoke(t: Tool, at: CFrame)
	local top = t.Round(V(1.9, 0.5, 1.9), at, rgb(95, 85, 88), "Flat", M.Slate)
	WorldVfx.emit(top, { Texture = WorldVfx.Smoke, Color = WHITE, Size = 1.2, Grow = 3, Rate = 1.6, Life = 5, Speed = 2.6, Spread = 8, Pull = V(0.5, 0, 0), Fade = 0.5 })
end

-- Flags on a sagging rope. Some have been torn off by the wind.
local function bunting(t: Tool, from: Vector3, to: Vector3, count: number, sag: number)
	local function along(share: number): Vector3
		return from:Lerp(to, share) - V(0, (1 - (share * 2 - 1) ^ 2) * sag, 0)
	end
	local facing = CFrame.lookAt(Vector3.zero, (to - from) * V(1, 0, 1)).Rotation * A(0, PI / 2, 0)
	for piece = 1, 4 do
		bar(t, along((piece - 1) / 4), along(piece / 4), 0.16, ROPE, "Flat", M.Fabric)
	end
	for index = 1, count do
		if index % 5 ~= 4 then
			local long = t.Random:NextNumber(1.2, 1.8)
			local at = C(along((index - 0.5) / count) - V(0, long / 2, 0)) * facing
			t.Put(V(1.1, long, 0.12), at * A(t.Random:NextNumber(-0.2, 0.2), 0, t.Random:NextNumber(-0.1, 0.1)), vary(t, CLOTH[index % 4 + 1]), "Flat", M.Fabric)
		end
	end
end

-- Rocks that reach down into the sea, with grass on top. top is the height of the grass.
local function rockBase(t: Tool, top: number, wide: number, deep: number, tall: number)
	t.Model("Rock1", V(wide, tall, deep), C(0, top - tall / 2 - 1, 0) * A(0, t.Random:NextNumber(0, 6), 0), vary(t, CLIFF))
	t.Model("Rock2", V(wide * 0.66, tall * 0.8, deep * 0.8), C(wide * 0.36, top - tall * 0.4 - 4, -deep * 0.2) * A(0, t.Random:NextNumber(0, 6), 0), vary(t, CLIFF))
	t.Oval(V(wide * 1.08, 6, deep * 1.08), V(0, top - 1.6, 0), GRASS, nil, M.Grass)
	for _ = 1, 4 do
		local size = t.Random:NextNumber(3, 5.5)
		t.Leaf(V(size, size * 0.7, size), Brush.spin(t) * C(0, top - 0.4, wide * 0.48), vary(t, LEAF))
	end
end

-- Houses beside the course ----------------------------------------------------------------

local FLOORS = { { 14, 10 }, { 12.4, 8.5 }, { 13.4, 8 } } -- width and height, from the ground up
local DEPTH = 10

local function crane(t: Tool, at: CFrame, turn: number)
	t.Round(V(1, 9, 1), at * C(0, 4.5, 0), WOOD, nil, M.Wood)
	local top = at * C(0, 9, 0) * A(0, turn, 0)
	bar(t, (top * C(-3.6, 0.4, 0)).Position, (top * C(9.6, 0.7, 0)).Position, 0.8, vary(t, PLANK), nil, M.Wood)
	bar(t, (at * C(0, 5, 0)).Position, (top * C(4.6, 0.4, 0)).Position, 0.5, WOOD, nil, M.Wood)
	t.Oval(V(2.4, 2.2, 2), top * C(-3.2, -0.8, 0), rgb(128, 128, 138), nil, M.Slate)
	local cord = t.Round(V(0.16, 5, 0.16), top * C(8.6, -2.3, 0), ROPE, "Flat", M.Fabric)
	local barrel = t.Round(V(1.9, 2.3, 1.9), top * C(8.6, -5.8, 0), PLANK, nil, M.WoodPlanks)
	local hoop = t.Round(V(2, 0.2, 2), top * C(8.6, -5.4, 0), rgb(120, 92, 78), "Flat", M.CorrodedMetal)
	WorldVfx.swing({ cord, barrel, hoop }, topOf(cord), 0.12, turn)
end

local function waterWheel(t: Tool, at: CFrame)
	local parts: { BasePart } = { t.Round(V(1.6, 2.8, 1.6), at * A(PI / 2, 0, 0), WOOD, nil, M.Wood) }
	for index = 0, 3 do
		table.insert(parts, t.Put(V(0.55, 10, 0.55), at * A(0, 0, index * PI / 4), vary(t, WOOD), nil, M.Wood))
	end
	for index = 0, 11 do
		local turn = at * A(0, 0, index * PI / 6)
		table.insert(parts, t.Put(V(2.75, 0.5, 0.45), turn * C(0, 5, 0.95), vary(t, WOOD), nil, M.Wood))
		if index ~= 7 then -- one paddle has broken off
			table.insert(parts, t.Put(V(0.3, 1.5, 2.2), turn * A(0, 0, PI / 12) * C(0, 5, 0), vary(t, PLANK), nil, M.Wood))
		end
	end
	WorldVfx.spin(parts, parts[1].Position, at.LookVector, 0.5)
end

local SHOPS = { "KITES", "SNACKS", "TOOLS" }

local function stall(t: Tool, index: number)
	-- On a deck well below the course, so it can't be mistaken for a place to land.
	for board = -2, 2 do
		t.Put(V(2.5, 0.6, 4.4 + t.Random:NextNumber(-0.4, 0.3)), V(board * 2.6, -7.5, -6), vary(t, PLANK), nil, M.Wood)
	end
	t.Put(V(9, 2.2, 1.4), V(0, -6.1, -6.6), WOOD, nil, M.WoodPlanks)
	for side = -1, 1, 2 do
		t.Round(V(0.5, 6.4, 0.5), C(side * 5, -4.2, -7.4) * A(0, 0, side * 0.03), WOOD, nil, M.Wood)
	end
	for stripe = 0, 4 do
		local color = vary(t, if stripe % 2 == 0 then CLOTH[index % 4 + 1] else CREAM)
		t.Put(V(2.3, 0.16, 4.2), C(-4.6 + stripe * 2.3, -1, -6.4) * A(0.3, 0, 0), color, nil, M.Fabric)
		t.Oval(V(2.3, 1.5, 0.16), C(-4.6 + stripe * 2.3, -1.7, -8.4), color, "Flat", M.Fabric)
	end
	for good = -1, 1 do
		t.Oval(V(1.4, 1.1, 1.2), V(good * 2.6, -4.6, -6.6), vary(t, CLOTH[(good + index) % 4 + 1]), nil, M.Leather)
	end
	write(t.Put(V(7, 1.8, 0.3), V(0, -6, -7.5), rgb(96, 62, 44), "Flat", M.Wood), SHOPS[index % 3 + 1])
end

local function house(t: Tool, index: number)
	local random = t.Random
	rockBase(t, -20, 27, 23, 68)
	t.Put(V(15.4, 8, 11.6), V(0, -17, 0), rgb(150, 144, 138), nil, M.Cobblestone)
	-- Each floor stands a little crooked on the one below.
	local at = C(0, -14, 0)
	local roof = ROOFS[index % 3 + 1]
	for floor, shape in FLOORS do
		local width, height = shape[1], shape[2]
		local lean = (if (floor + index) % 2 == 0 then 1 else -1) * random:NextNumber(0.012, 0.03)
		at = at * C(random:NextNumber(-0.5, 0.5), 0, 0) * A(0, random:NextNumber(-0.04, 0.04), lean)
		Build.storey(t, at, width, height, DEPTH, vary(t, WALLS[(floor + index) % 4 + 1]), WOOD)
		for side = -1, 1, 2 do
			Build.window(t, at * C(side * width * 0.24, height * 0.54, -DEPTH / 2 - 0.05), 2.4, 3, PANE)
			-- The ends, which players see as they run.
			t.Put(V(0.4, 3, 2.6), at * C(side * width / 2, height * 0.54, -1.6), WOOD, "Flat", M.Wood)
			t.Put(V(0.5, 2.4, 2), at * C(side * width / 2, height * 0.54, -1.6), PANE, "Flat", M.SmoothPlastic)
		end
		if floor == 2 then
			Brush.bricks(t, at * C(0, height * 0.32, -DEPTH / 2), 2)
			Brush.crack(t, at * C(width * 0.42, height * 0.7, -DEPTH / 2 - 0.03), 2.6)
		elseif floor == 3 then -- a balcony, high above the course and short enough to stay out of the way
			local deck = at * C(0, 1, -DEPTH / 2 - 0.9)
			t.Put(V(width * 0.8, 0.4, 1.9), deck, vary(t, PLANK), nil, M.WoodPlanks)
			bar(t, (deck * C(-width * 0.4, 2, -0.8)).Position, (deck * C(width * 0.4, 2, -0.8)).Position, 0.32, WOOD, nil, M.Wood)
			for post = -2, 2 do
				t.Round(V(0.28, 1.9, 0.28), deck * C(post * width * 0.19, 1, -0.8), WOOD, nil, M.Wood)
			end
		end
		at *= C(0, height, 0)
		if floor < 3 then
			Build.skirt(Brush.inside(t, at, 1), -0.3, width + 3.4, DEPTH + 3.4, 2, 1.3, vary(t, roof))
		end
	end
	local top = Brush.inside(t, at, 1)
	Build.hipRoof(top, 0.2, 17.4, 14, 4.6, vary(t, roof))
	t.Put(V(3, 0.14, 1.6), at * C(3, 2.2, -4.7) * A(-0.62, 0, 0.05), vary(t, PLANK), "Flat", M.Wood) -- a patch
	Brush.moss(top, C(-3, 1, -6.4), 4, LEAF)
	Brush.ivy(t, C(-FLOORS[1][1] * 0.36, -5, -DEPTH / 2 - 0.3), 3, 7)
	if index % 2 == 0 then
		local chimney = at * C(4.4, 3.8, 2) * A(0, 0, -0.08)
		t.Round(V(1.5, 6, 1.5), chimney, rgb(158, 100, 82), nil, M.Brick)
		smoke(t, chimney * C(0, 3.1, 0))
	else
		crane(t, at * C(0, 3.4, 0), random:NextNumber(-0.5, 0.5))
	end
	if index % 3 == 0 then
		waterWheel(t, C(0, -19, -7.4))
	elseif index % 3 == 1 then
		stall(t, index)
	else
		bunting(t, V(-9, 9, -6.6), V(9, 7, -6.6), 7, 2)
		t.Put(V(2.6, 7.4, 0.16), V(-0.2, 2, -5.9), CLOTH[index % 4 + 1], "Flat", M.Fabric)
		t.Oval(V(1.5, 1.5, 0.2), V(-0.2, 3.4, -6), CREAM, "Flat", M.Fabric)
	end
end

-- Over the course: scaffolding with a rope bridge -----------------------------------------

local POLE_X = 19 -- clear of the shortcut, which reaches 16.5

local function ropeBridge(t: Tool, index: number)
	local top = Kit.ARCH_TOP + 5
	for side = -1, 1, 2 do
		for deep = -1, 1, 2 do
			t.Round(V(0.95, 84, 0.95), C(side * POLE_X, -15, deep * 1.6) * A(0, 0, t.Random:NextNumber(-0.008, 0.008)), vary(t, WOOD), nil, M.Wood)
		end
		for level = 0, 2 do
			t.Put(V(1.6, 0.4, 4.8), C(side * POLE_X, -8 + level * 12, 0) * A(0, 0, t.Random:NextNumber(-0.05, 0.05)), vary(t, PLANK), nil, M.Wood)
			bar(t, V(side * POLE_X, -8 + level * 12, -1.6), V(side * POLE_X, 4 + level * 12, 1.6), 0.45, WOOD, nil, M.Wood)
			-- Rope tied round the joints.
			t.Round(V(1.25, 0.8, 1.25), V(side * POLE_X, -7.4 + level * 12, -1.6), ROPE, "Flat", M.Fabric)
		end
		-- A pennant on top.
		t.Round(V(0.26, 6, 0.26), V(side * POLE_X, 29, 0), WOOD, "Flat", M.Wood)
		t.Wedge(V(0.14, 1.8, 3.4), C(side * (POLE_X - 1.8), 30.8, 0) * A(0, side * PI / 2, 0), CLOTH[(index + side) % 4 + 1], "Flat", M.Fabric)
	end
	-- The bridge sags in the middle, and has lost a board.
	local function sag(x: number): number
		return top - 3.4 * (1 - (x / POLE_X) ^ 2)
	end
	local boards = 19
	for board = 1, boards do
		if board ~= 6 + index % 4 * 2 then
			local x = ((board - 0.5) / boards * 2 - 1) * POLE_X
			local slope = math.atan(3.4 * 2 * x / POLE_X ^ 2)
			t.Put(V(1.75, 0.3, 3.2 + t.Random:NextNumber(-0.3, 0.3)), C(x, sag(x), 0) * A(0, t.Random:NextNumber(-0.06, 0.06), slope + t.Random:NextNumber(-0.04, 0.04)), vary(t, PLANK), nil, M.Wood)
		end
	end
	for piece = -2, 2 do
		local from, to = (piece - 0.5) * POLE_X * 0.4, (piece + 0.5) * POLE_X * 0.4
		for side = -1, 1, 2 do
			bar(t, V(from, sag(from) + 2.2, side * 1.5), V(to, sag(to) + 2.2, side * 1.5), 0.2, ROPE, "Flat", M.Fabric)
			bar(t, V(from, sag(from) + 2.2, side * 1.5), V(from, sag(from), side * 1.5), 0.14, ROPE, "Flat", M.Fabric)
		end
	end
	if index % 2 == 0 then
		bunting(t, V(-POLE_X, top + 1, 1.8), V(POLE_X, top + 1, 1.8), 13, 3.8)
	end
end

-- The platforms ---------------------------------------------------------------------------
-- Nothing here is wider than the platform at the top, and what lies on top is paper thin. The
-- edges to land on stay straight and clean.

local function planks(t: Tool, size: Vector3, color: Color3)
	for board = 0, 4 do
		local shade = if board == 3 then color:Lerp(WHITE, 0.2) else vary(t, color)
		t.Put(V(size.X * 0.192, 0.06, size.Z * 0.97), V((board - 2) * size.X * 0.198, 0.02, 0), shade, "Flat", M.Wood)
	end
end

local function houseBelow(t: Tool, size: Vector3, top: number, index: number)
	local at = C(0, top, 0)
	for floor = 0, 1 do
		at *= A(0, 0, if (index + floor) % 2 == 0 then 0.03 else -0.03)
		local share = 0.86 - floor * 0.08
		local wide, deep = size.X * share, size.Z * share
		Build.storey(t, at * C(0, -8, 0), wide, 8, deep, vary(t, WALLS[(index + floor) % 4 + 1]), WOOD)
		for side = -1, 1, 2 do
			Build.window(t, at * C(side * size.X * 0.2, -3.8, deep / 2) * A(0, PI, 0), size.X * 0.17, 2.8, PANE)
		end
		if floor == 0 then
			Brush.crack(t, at * C(0, -3, deep / 2 + 0.03) * A(0, PI, 0), 2)
		end
		at *= C(0, -8, 0)
	end
	t.Model("Rock1", V(size.X * 0.95, 52, size.Z * 0.95), C(0, top - 41, 0), vary(t, CLIFF))
	Brush.moss(t, C(0, top - 16, size.Z * 0.42) * A(0, PI, 0), size.X * 0.8, LEAF)
end

local PLATFORMS: { (t: Tool, size: Vector3, index: number) -> () } = {
	-- A tiled rooftop.
	function(t, size, index)
		local roof = ROOFS[index % 3 + 1]
		for row = 0, 4 do
			t.Put(V(size.X * 0.98, 0.06, size.Z * 0.19), V(0, 0.02, (row - 2) * size.Z * 0.196), vary(t, roof), "Flat", M.ClayRoofTiles)
		end
		t.Put(V(size.X * 0.99, 0.7, size.Z * 0.99), V(0, -2.3, 0), roof:Lerp(BLACK, 0.35), nil, M.WoodPlanks)
		houseBelow(t, size, -2.6, index)
	end,
	-- A striped shop awning over a stall.
	function(t, size, index)
		local cloth = CLOTH[index % 4 + 1]
		for stripe = 0, 5 do
			local x = (stripe - 2.5) * size.X / 6
			local color = vary(t, if stripe % 2 == 0 then cloth else CREAM)
			t.Put(V(size.X / 6, 0.06, size.Z * 0.99), V(x, 0.02, 0), color, "Flat", M.Fabric)
			t.Oval(V(size.X / 6, 2.6, 0.18), V(x, -2, size.Z / 2 - 0.1), color, "Flat", M.Fabric) -- the frill
		end
		eachCorner(size, 0.8, function(x, z, corner)
			t.Round(V(0.75, 58, 0.75), C(x, -31, z) * A(0, 0, (corner % 2 - 0.5) * 0.012), vary(t, WOOD), nil, M.Wood)
		end)
		t.Put(V(size.X * 0.84, 0.5, size.Z * 0.66), V(0, -8, 0), PLANK, nil, M.WoodPlanks)
		Build.barrel(t, C(-size.X * 0.25, -7.8, 0), 0.9, PLANK)
		Build.crate(t, C(size.X * 0.2, -7.8, 0.2) * A(0, 0.3, 0), 0.9, PLANK)
		Build.crate(t, C(size.X * 0.18, -6, 0.1) * A(0, -0.2, 0), 0.65, WOOD)
	end,
	-- A stack of crates.
	function(t, size, index)
		planks(t, size, PLANK)
		local y, share = -2, 0.96
		for crate = 0, 2 do
			local at = C(0, y - 4, 0) * A(0, if crate == 0 then 0 else (index + crate) % 3 * 0.12 - 0.12, 0)
			local x, z = size.X * share, size.Z * share
			t.Put(V(x - 0.5, 7.8, z - 0.5), at, vary(t, PLANK:Lerp(WOOD, crate * 0.3)), nil, M.WoodPlanks)
			for side = -1, 1, 2 do
				t.Put(V(x, 0.8, z), at * C(0, side * 3.5, 0), vary(t, WOOD), nil, M.Wood)
				t.Put(V(0.7, 7, 0.3), at * C(side * (x / 2 - 0.5), 0, z / 2 - 0.12), vary(t, WOOD), "Flat", M.Wood)
			end
			t.Put(V(math.sqrt(x * x + 36), 0.7, 0.3), at * C(0, 0, z / 2 - 0.15) * A(0, 0, math.atan2(6, x)), WOOD, "Flat", M.Wood)
			y -= 8
			share -= 0.12
		end
		t.Model("Rock2", V(size.X * 0.9, 44, size.Z * 0.9), V(0, -47, 0), vary(t, CLIFF))
		Brush.moss(t, C(size.X * 0.2, -9.6, size.Z * 0.46) * A(0, PI, 0), 2.6, LEAF)
	end,
	-- Builders' scaffolding.
	function(t, size, _)
		planks(t, size, rgb(196, 152, 98))
		eachCorner(size, 0.6, function(x, z, corner)
			t.Round(V(0.75, 58, 0.75), C(x, -31, z) * A((corner % 2 - 0.5) * 0.012, 0, 0), vary(t, WOOD), nil, M.Wood)
			t.Round(V(1.05, 0.7, 1.05), V(x, -3, z), ROPE, "Flat", M.Fabric)
		end)
		local x, z = size.X / 2 - 0.6, size.Z / 2 - 0.6
		for level = 0, 1 do
			local y = -3 - level * 9
			t.Put(V(size.X * 0.9, 0.4, size.Z * 0.9), C(0, y - 8, 0) * A(0, 0, 0.02 - level * 0.05), vary(t, PLANK), nil, M.WoodPlanks)
			bar(t, V(-x, y, z), V(x, y - 8, z), 0.5, vary(t, WOOD), nil, M.Wood)
			bar(t, V(x, y, z), V(-x, y - 8, z), 0.5, vary(t, WOOD), nil, M.Wood)
		end
		local cord = t.Round(V(0.16, 3, 0.16), V(0, -3.6, z), ROPE, "Flat", M.Fabric)
		local bucket = t.Round(V(1.5, 1.6, 1.5), V(0, -5.8, z), rgb(120, 116, 118), nil, M.CorrodedMetal)
		WorldVfx.swing({ cord, bucket }, topOf(cord), 0.2, size.X)
	end,
	-- A balcony with flower boxes, on top of a tower.
	function(t, size, index)
		planks(t, size, rgb(204, 176, 136))
		for side = -1, 1, 2 do
			t.Put(V(0.9, 1.1, size.Z * 0.8), V(side * (size.X / 2 - 0.2), -1.5, 0), WOOD, nil, M.WoodPlanks)
			for flower = -2, 2 do
				t.Leaf(V(1.2, 0.8, 1.6), V(side * (size.X / 2 - 0.1), -1, flower * size.Z * 0.15), vary(t, if flower % 2 == 0 then LEAF else CLOTH[(index + side) % 4 + 1]))
			end
			bar(t, V(side * size.X * 0.3, -6, size.Z * 0.36), V(side * size.X * 0.42, -2.2, size.Z * 0.47), 0.6, WOOD, nil, M.Wood)
		end
		houseBelow(t, V(size.X * 0.9, 0, size.Z * 0.75), -2, index + 1)
	end,
}

local function platform(t: Tool, size: Vector3, index: number)
	PLATFORMS[(index - 1) % #PLATFORMS + 1](t, size, index)
	-- A little flag on a back corner.
	local side = if index % 2 == 0 then 1 else -1
	local x, z = side * (size.X / 2 - 0.3), size.Z / 2 - 0.3
	t.Round(V(0.24, 4.4, 0.24), V(x, 2.2, z), WOOD, "Flat", M.Wood)
	t.Wedge(V(0.1, 1.2, 1.9), C(x - side * 1, 3.7, z) * A(0, side * PI / 2, 0), CLOTH[index % 4 + 1], "Flat", M.Fabric)
end

-- The three stone heads -------------------------------------------------------------------

local ROCK, SHADE, LIGHT = rgb(150, 144, 136), rgb(74, 68, 70), rgb(176, 168, 156)
local EYE, BLUSH = rgb(206, 200, 184), rgb(172, 134, 120)

local function tinyHouse(t: Tool, at: CFrame, index: number)
	Build.storey(t, at, 7, 6.6, 6, WALLS[index % 4 + 1], WOOD)
	Build.hipRoof(Brush.inside(t, at, 1), 6.8, 9.8, 8.4, 3.2, ROOFS[index % 3 + 1])
	t.Put(V(1.9, 3.6, 0.4), at * C(-1.6, 2, 3), WOOD, "Flat", M.WoodPlanks)
	t.Put(V(1.8, 1.8, 0.4), at * C(1.6, 3.6, 3), PANE, "Flat", M.SmoothPlastic)
end

-- A carved head that looks along +Z, worn round by the weather. Places and sizes are shares of
-- its own size. Pieces of the face sit on the curve of the head, so they never float.
local function head(t: Tool, at: CFrame, size: Vector3, mood: string)
	-- How far the face reaches out here: the skull, the brow or the chin, whichever is in front.
	local function onFace(x: number, y: number): number
		local function reach(high: number, out: number, half: Vector3): number
			return out + half.Z * math.sqrt(math.max(0, 1 - (x / half.X) ^ 2 - ((y - high) / half.Y) ^ 2))
		end
		local out = math.max(reach(0, 0, V(0.52, 0.56, 0.5)), 0.1)
		if math.abs(y + 0.24) < 0.3 then
			out = math.max(out, reach(-0.24, 0.02, V(0.47, 0.31, 0.45)))
		end
		if math.abs(y - 0.24) < 0.12 then
			out = math.max(out, reach(0.24, 0.24, V(0.43, 0.13, 0.25)))
		end
		return out
	end
	-- out is how far it sticks out of the face.
	local function put(x: number, y: number, out: number, wide: number, tall: number, deep: number, color: Color3, turn: CFrame?, material: Enum.Material?): Part
		local around = A(0, math.asin(math.clamp(x / 0.62, -0.9, 0.9)), 0) * A(-math.asin(math.clamp(y / 0.8, -0.9, 0.9)), 0, 0)
		return t.Oval(V(wide, tall, deep) * size, at * C(V(x, y, onFace(x, y) + out) * size) * around * (turn or C()), color, nil, material or M.Slate)
	end
	-- The skull, a heavy brow, round cheeks and a broad chin.
	t.Oval(V(1.04, 1.12, 1) * size, at, ROCK, nil, M.Slate)
	t.Oval(V(0.94, 0.62, 0.9) * size, at * C(V(0, -0.24, 0.02) * size), vary(t, ROCK), nil, M.Slate)
	t.Oval(V(0.86, 0.26, 0.5) * size, at * C(V(0, 0.24, 0.24) * size), vary(t, ROCK), nil, M.Slate)
	put(0, 0.04, 0.02, 0.13, 0.24, 0.14, LIGHT)
	put(0, -0.06, 0.05, 0.24, 0.12, 0.17, LIGHT)
	for side = -1, 1, 2 do
		put(side * 0.07, -0.085, 0.07, 0.07, 0.07, 0.1, LIGHT:Lerp(BLACK, 0.08))
		put(side * 0.3, -0.12, -0.02, 0.24, 0.2, 0.12, BLUSH)
		t.Oval(V(0.12, 0.34, 0.24) * size, at * C(V(side * 0.52, 0, -0.02) * size) * A(0, side * -0.3, 0), LIGHT, nil, M.Slate)
		t.Oval(V(0.05, 0.2, 0.13) * size, at * C(V(side * 0.57, 0, 0.02) * size) * A(0, side * -0.3, 0), SHADE, "Flat", M.Slate)
	end

	-- A mouth that follows a curve, with a lip below.
	local function mouth(reach: number, curve: (share: number) -> number, tall: number)
		for piece = -5, 5 do
			local share = piece / 5
			local narrow = 1 - math.abs(share) ^ 3 * 0.55
			put(share * reach, curve(share), -0.012, reach * 0.3, tall * narrow, 0.05, SHADE)
		end
	end
	if mood == "Happy" then
		-- Eyes squeezed shut, and a huge open smile.
		for side = -1, 1, 2 do
			put(side * 0.2, 0.27, 0.03, 0.26, 0.07, 0.1, LIGHT, A(0, 0, side * -0.12))
			for piece = -2, 2 do
				put(side * 0.2 + piece * 0.042, 0.135 - math.abs(piece) ^ 1.6 * 0.017, 0, 0.06, 0.042, 0.04, SHADE, A(0, 0, piece * -0.32))
			end
		end
		mouth(0.26, function(share)
			return -0.3 + share * share * 0.1
		end, 0.17)
		for tooth = -2, 2 do
			put(tooth * 0.072, -0.25 + tooth * tooth * 0.007, 0.012, 0.08, 0.06, 0.05, EYE)
		end
		put(0, -0.35, 0.008, 0.2, 0.06, 0.05, rgb(176, 96, 88))
	elseif mood == "Cheeky" then
		-- One eye winking, a crooked grin and the tongue out.
		put(-0.2, 0.12, -0.01, 0.23, 0.2, 0.07, EYE)
		put(-0.17, 0.115, 0.014, 0.1, 0.13, 0.06, SHADE)
		put(-0.15, 0.15, 0.04, 0.035, 0.04, 0.03, EYE)
		put(-0.2, 0.28, 0.03, 0.28, 0.07, 0.1, LIGHT, A(0, 0, -0.25))
		for piece = -2, 2 do
			put(0.2 + piece * 0.045, 0.11 + math.abs(piece) ^ 1.6 * 0.012, 0, 0.06, 0.04, 0.04, SHADE, A(0, 0, piece * 0.3))
		end
		put(0.2, 0.22, 0.03, 0.28, 0.07, 0.1, LIGHT, A(0, 0, 0.12))
		mouth(0.24, function(share)
			return -0.3 + share * 0.05 + share * share * 0.07
		end, 0.075)
		put(0.11, -0.35, 0.03, 0.13, 0.17, 0.08, rgb(176, 96, 88))
		put(0.11, -0.34, 0.066, 0.016, 0.11, 0.03, rgb(136, 70, 66))
	else
		-- Wide eyes looking up at the others, a wobbly smile and a drop of sweat.
		for side = -1, 1, 2 do
			put(side * 0.2, 0.12, -0.01, 0.24, 0.24, 0.07, EYE)
			put(side * 0.2, 0.17, 0.018, 0.08, 0.09, 0.05, SHADE)
			put(side * 0.2, 0.31, 0.03, 0.26, 0.065, 0.1, LIGHT, A(0, 0, side * -0.28))
		end
		mouth(0.26, function(share)
			return -0.3 + math.abs(share) * 0.05 + math.sin(share * 11) * 0.014
		end, 0.1)
		for tooth = -2, 2 do
			put(tooth * 0.085, -0.285 + tooth % 2 * 0.012, 0.012, 0.075, 0.055, 0.05, EYE)
		end
		put(0.38, 0.22, 0.03, 0.05, 0.1, 0.05, rgb(140, 196, 216), nil, M.Glass)
	end
	-- Cracks, pieces that have broken off, and moss and vines for hair.
	for crack = -1, 1 do
		local x, y = crack * 0.3 + 0.05, 0.36 - math.abs(crack) * 0.16
		Brush.crack(t, at * C(V(x, y, onFace(x, y) + 0.02) * size) * A(0, PI + math.asin(x / 0.62), 0) * A(math.asin(y / 0.8), 0, 0), size.Y * 0.15, SHADE)
	end
	for tuft = 0, 13 do
		local turn = tuft / 14 * 2 * PI
		local big = size.X * t.Random:NextNumber(0.24, 0.34)
		t.Leaf(V(big, big * 0.55, big), at * C(V(math.sin(turn) * 0.3, 0.49, math.cos(turn) * 0.28) * size), vary(t, if tuft % 3 == 0 then LEAF else GRASS))
	end
	for vine = -3, 3 do
		if math.abs(vine) > 1 then
			local long = 2 + (vine * 5) % 3
			for piece = 0, long do
				local x, y = vine * 0.125 + math.sin(piece + vine) * 0.012, 0.42 - math.abs(vine) * 0.03 - piece * 0.055
				local big = size.X * 0.085 * (1 - piece / long * 0.4)
				t.Leaf(V(big, big, big * 0.6), at * C(V(x, y, onFace(x, y) + 0.01) * size), vary(t, LEAF))
			end
		end
	end
end

local BOTTOM, MIDDLE, TOP = V(92, 78, 70), V(78, 68, 62), V(64, 60, 54)

local LIFT = 21 -- so that the lowest smile shows above the safe zone

local function stoneHeads(ground: Tool)
	local t = Brush.inside(ground, C(0, LIFT, 0), 1)
	-- The rock that they stand on.
	t.Model("Cliff", V(150, 74, 96), C(0, -58, -82) * A(0, 0.1, 0), CLIFF:Lerp(BLACK, 0.1))
	-- Each one tilts another way. They never move.
	local low = C(0, 12, -78) * A(0, 0.06, 0.07)
	local mid = C(6, 82, -78) * A(0.03, -0.2, -0.13)
	local high = C(-3, 143, -78) * A(0.05, 0.22, 0.17)
	head(t, low, BOTTOM, "Nervous")
	head(t, mid, MIDDLE, "Cheeky")
	head(t, high, TOP, "Happy")
	local function on(base: CFrame, size: Vector3, x: number, z: number): CFrame
		local up = 0.56 * math.sqrt(math.max(0, 1 - (x / 0.52) ^ 2 - (z / 0.5) ^ 2))
		return C((base * C(x * size.X, up * size.Y - 1, z * size.Z)).Position)
	end

	-- Boulders and logs wedged in between.
	for side = -1, 1, 2 do
		t.Model("Boulder", V(24, 17, 20), C(side * 25, 45, -54) * A(0, side * 0.4, side * 0.2), CLIFF)
		t.Model("Boulder", V(20, 15, 18), C(6 + side * 21, 109, -58) * A(0, side * 0.5, side * -0.2), CLIFF)
		bar(t, V(side * 56, -52, -30), V(side * 40, 36, -44), 3, WOOD, nil, M.Wood)
	end

	-- Trees and tiny houses on the ledges.
	local green = Trees.leafy(Trees.Green)
	green(Brush.inside(t, on(high, TOP, -0.14, 0.1), 1.7))
	green(Brush.inside(t, on(high, TOP, 0.2, -0.1), 1.3))
	Trees.leafy(Trees.Pink)(Brush.inside(t, on(mid, MIDDLE, 0.38, 0.1), 1.2))
	green(Brush.inside(t, on(low, BOTTOM, -0.4, 0.05), 1.3))
	tinyHouse(t, on(high, TOP, 0.06, 0.22), 1)
	tinyHouse(t, on(mid, MIDDLE, -0.36, 0.22), 2)
	tinyHouse(t, on(low, BOTTOM, 0.38, 0.24), 4)

	-- Scaffolding up the left side, with houses on its decks.
	for _, x in { -62, -48 } do
		for _, z in { -58, -46 } do
			t.Round(V(1.6, 170, 1.6), C(x, 23, z) * A(0, 0, t.Random:NextNumber(-0.006, 0.006)), vary(t, WOOD), nil, M.Wood)
		end
	end
	for level = 0, 4 do
		local y = -6 + level * 26
		t.Put(V(18, 0.8, 15), C(-55, y, -52) * A(0, 0, t.Random:NextNumber(-0.02, 0.02)), vary(t, PLANK), nil, M.WoodPlanks)
		local flip = if level % 2 == 0 then 1 else -1
		if level < 4 then
			bar(t, V(-55 - flip * 7, y, -45.5), V(-55 + flip * 7, y + 26, -45.5), 1, WOOD, nil, M.Wood)
		end
		if level > 0 then
			tinyHouse(t, C(-55, y + 0.4, -52), level)
		end
	end
	bunting(t, V(-48, 106, -45), V(-24, 118, -46), 6, 5)

	-- Ladders, and ropes that hold the heads together.
	for _, ladder in { { V(34, -50, -36), V(34, 50, -40) }, { V(-31, 53, -44), V(-33, 113, -44) } } do
		local from, to = ladder[1], ladder[2]
		for side = -1, 1, 2 do
			bar(t, from + V(side * 2, 0, 0), to + V(side * 2, 0, 0), 0.7, WOOD, nil, M.Wood)
		end
		for rung = 1, 11 do
			if rung ~= 7 then
				local at = from:Lerp(to, rung / 12)
				bar(t, at - V(2, 0, 0), at + V(2, 0, 0), 0.55, PLANK, "Flat", M.Wood)
			end
		end
	end
	bar(t, V(-24, 168, -52), V(-48, 98, -52), 0.8, ROPE, nil, M.Fabric)
	bar(t, V(26, 172, -52), V(45, 114, -50), 0.8, ROPE, nil, M.Fabric)
	bar(t, V(46, 110, -50), V(60, -54, -34), 0.8, ROPE, nil, M.Fabric)

	-- A waterfall off the top head, onto the middle one, and down into the sea.
	local function fall(x: number, from: number, to: number, z: number, wide: number)
		for strand = -1, 1 do -- three sheets that overlap
			local sheet = t.Round(V(wide * 0.62, from - to, 1.4), C(x + strand * wide * 0.2, (from + to) / 2, z + strand % 2 * 0.6), rgb(176, 212, 228):Lerp(FOAM, if strand == 0 then 0.8 else 0.35), "Flat", M.SmoothPlastic)
			sheet.Transparency = 0.35 + math.abs(strand) * 0.12
		end
		local lip = t.Oval(V(wide + 3, 3, 10), V(x, from, z - 3), FOAM, "Flat", M.SmoothPlastic)
		lip.Transparency = 0.2
		local look = { Texture = WorldVfx.Smoke, Color = FOAM, Size = 5, Grow = 1.6, Rate = 5, Life = 3, Speed = 3, Spread = 50, Fade = 0.5 }
		WorldVfx.emit(lip, { Texture = WorldVfx.Smoke, Color = FOAM, Color2 = rgb(170, 214, 230), Size = 2.4, Grow = 1.4, Rate = 12, Life = (from - to) / 45, Speed = 30, Pull = V(0, -14, 0), Fade = 0.4, Direction = Enum.NormalId.Bottom })
		local splash = t.Oval(V(wide + 6, 4, 10), V(x, to, z), FOAM, "Flat", M.SmoothPlastic)
		splash.Transparency = 0.35
		WorldVfx.emit(splash, look)
	end
	fall(35, 163, 112, -50, 9)
	fall(51, 112, -76, -44, 11)
end

-- The valley ------------------------------------------------------------------------------

local function kite(t: Tool, at: CFrame, index: number)
	local parts: { BasePart } = {}
	for side = 0, 3 do -- four triangles make a diamond
		table.insert(parts, t.Wedge(V(0.14, 2.4, 1.8), at * A(0, 0, side * PI / 2) * C(-0.9, 1.2, 0) * A(0, PI / 2, 0), if side % 2 == 0 then CLOTH[index % 4 + 1] else CREAM, "Flat", M.Fabric))
	end
	for piece = 1, 4 do
		table.insert(parts, t.Oval(V(0.9, 0.5, 0.14), at * C(math.sin(piece * 2) * 0.5, -2.6 - piece * 1.3, 0) * A(0, 0, piece), CLOTH[(index + piece) % 4 + 1], "Flat", M.Fabric))
	end
	WorldVfx.float(parts, 2, index * 1.7)
end

-- A river that winds between green hills.
local function ground(x: number, along: number, past: number): number
	local river = math.abs(x - math.sin(along * 0.045) * 7)
	local side = Land.ease(33, 50, math.abs(x))
	local height = -68 + Land.ease(7, 28, river) * 33 + side * (20 + math.noise(x * 0.045, along * 0.03, 2) * 30)
	-- The hill that the stone heads stand on.
	local hill = Land.ease(8, 40, past) * (1 - Land.ease(100, 145, past)) * (1 - Land.ease(40, 66, math.abs(x)))
	return height + (-17 - height) * hill + math.noise(x * 0.12, along * 0.12, 7) * 1.6
end

-- Trees, bushes and rocks on the slopes.
local function plants(t: Tool, heightAt: (x: number, along: number) -> number, length: number)
	local designs = { Trees.leafy(Trees.Green), Trees.leafy(Trees.Green), Trees.leafy(Trees.Pink) }
	for index = 1, 12 do
		local side = if index % 2 == 0 then 1 else -1
		local x, along = side * t.Random:NextNumber(42, 55), 34 + index / 12 * (length + 10)
		designs[index % 3 + 1](Brush.inside(t, C(x, heightAt(x, along) - 0.6, -along) * Brush.spin(t), t.Random:NextNumber(1.1, 1.7)))
	end
	for index = 1, 30 do
		local side = if index % 2 == 0 then 1 else -1
		local x, along = side * t.Random:NextNumber(13, 55), t.Random:NextNumber(34, length + 30)
		local size = t.Random:NextNumber(3, 6)
		local at = C(x, heightAt(x, along), -along)
		if index % 3 == 0 then
			Brush.rock(t, at, V(size * 1.5, size * 1.1, size * 1.3), CLIFF)
		else
			t.Leaf(V(size * 1.3, size, size * 1.2), at * C(0, size * 0.2, 0) * Brush.spin(t), vary(t, LEAF))
		end
	end
end

-- Its front looks along +Z, at the players. The safe zone's platform ends at 9.
local function valley(t: Tool)
	local random = t.Random
	for side = -1, 1, 2 do
		-- Simple houses in the distance, on stone feet.
		for index = 0, 7 do
			local tall = random:NextNumber(15, 25)
			local at = C(side * random:NextNumber(47, 58), -26, -12 + index * 21) * A(0, random:NextNumber(-0.3, 0.3), random:NextNumber(-0.02, 0.02))
			local wide = random:NextNumber(9, 12)
			t.Round(V(wide + 3, 46, wide + 3), at * C(0, -23, 0), vary(t, CLIFF), nil, M.Cobblestone)
			t.Put(V(wide, tall, 10), at * C(0, tall / 2, 0), vary(t, WALLS[(index + side) % 4 + 1]), nil, M.Plaster)
			for _, y in { 0.3, tall * 0.5, tall - 0.4 } do
				t.Put(V(wide + 0.5, 0.7, 10.5), at * C(0, y, 0), WOOD, nil, M.Wood)
			end
			for row = 0, 1 do
				t.Put(V(wide * 0.55, 2.6, 10.3), at * C(0, tall * (0.27 + row * 0.47), 0), PANE, "Flat", M.SmoothPlastic)
			end
			Build.hipRoof(Brush.inside(t, at, 1), tall, wide + 4, 14, 4.4, ROOFS[index % 3 + 1])
		end
	end
	for index = 0, 4 do
		local side = if index % 2 == 0 then 1 else -1
		kite(t, C(side * random:NextNumber(22, 34), 44 + index * 5, 10 + index * 30) * A(0, side * 0.3, side * 0.2), index)
	end
	-- Birds circling over the village.
	for bird = 0, 4 do
		local middle = V(0, 52 + bird * 3, 60)
		local at = C(middle) * A(0, bird * 1.26, 0) * C(30 + bird * 3, 0, 0)
		local parts: { BasePart } = { t.Oval(V(0.7, 0.6, 2.2), at, CREAM, "Flat", M.SmoothPlastic) }
		for side = -1, 1, 2 do
			table.insert(parts, t.Oval(V(3, 0.2, 1), at * A(0, side * 0.25, side * 0.45) * C(side * 1.4, 0, 0), CREAM, "Flat", M.SmoothPlastic))
		end
		WorldVfx.spin(parts, parts[1].CFrame.Position - (at.Position - middle), Vector3.yAxis, -0.35)
	end
	stoneHeads(t)
end

local world: Kit.World = {
	Name = "IWAGAO VILLAGE",
	Step = rgb(186, 142, 94),
	Platform = platform,
	Arch = ropeBridge,
	Side = house,
	Finale = valley,
	Ground = ground,
	Cover = function(_, _, height, slope)
		if height < -57 then
			return M.Ground, M.Rock -- the muddy bank
		end
		return if slope > 1.35 then M.Rock else M.Grass, M.Rock
	end,
	Plants = plants,
	OwnOnly = true,
	Glow = GOLD,
	Air = {
		{ Texture = WorldVfx.Square, Flutter = true, Color = CLOTH[1], Color2 = CLOTH[2], Size = 0.4, Rate = 4, Life = 8, Speed = 2, Spread = 60, Pull = V(0.6, -0.5, 0), Turn = 140 },
		{ Texture = WorldVfx.Star, Color = rgb(255, 245, 190), Size = 0.6, Rate = 5, Life = 5, Speed = 1.2, Spread = 180, Light = 1 },
	},
}

return world
