--!strict
-- Iwagao Village: a bright, crowded builders' village in a green valley, under three giant
-- stone heads that look ready to topple. The course is a rooftop chase through it.
-- Client/WorldSky makes the blue sky. An original design. The heads, their smiles and the village are our own.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Kit = require(script.Parent.Kit)
local Studs = require(ReplicatedStorage.Shared.Studs)
local UiStyle = require(ReplicatedStorage.Shared.UiStyle)
local WorldVfx = require(script.Parent.Parent.WorldVfx)

type Tool = Kit.Tool

local V, C, A, rgb = Vector3.new, CFrame.new, CFrame.Angles, Color3.fromRGB
local PI = math.pi
local BLACK, WHITE = Color3.new(0, 0, 0), Color3.new(1, 1, 1)
local drum, wedge, topOf, eachCorner = Kit.drum, Kit.wedge, Kit.topOf, Kit.eachCorner

local WALLS = { rgb(60, 175, 170), rgb(140, 80, 145), rgb(255, 205, 85), rgb(252, 238, 208) } -- teal, plum, yellow, cream
local ROOFS = { rgb(225, 95, 70), rgb(60, 110, 165), rgb(150, 75, 60) }
local CLOTH = { rgb(245, 90, 85), rgb(255, 200, 70), rgb(60, 185, 200), rgb(240, 130, 60) }
local WOOD, PLANK, ROPE = rgb(150, 98, 60), rgb(208, 158, 100), rgb(225, 195, 140)
local GRASS, LEAF = rgb(105, 190, 80), rgb(80, 165, 70)
local WATER, FOAM = rgb(60, 165, 235), rgb(235, 250, 255)
local PANE = rgb(255, 235, 170)
local GOLD = rgb(255, 205, 85)

-- A straight pole or rope between two places.
local function bar(t: Tool, from: Vector3, to: Vector3, thick: number, color: Color3, kind: string?): Part
	return t.Put(V(thick, thick, (to - from).Magnitude), CFrame.lookAt((from + to) / 2, to), color, kind)
end

-- Cartoon writing on the front of a part.
local function write(part: Part, text: string)
	Studs.apply(part, Enum.NormalId.Front)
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
	local top = t.Put(V(1.7, 0.5, 1.7), at, rgb(95, 85, 95), "Flat")
	WorldVfx.emit(top, { Texture = WorldVfx.Smoke, Color = WHITE, Size = 1.2, Grow = 3, Rate = 1.6, Life = 5, Speed = 2.6, Spread = 8, Pull = V(0.5, 0, 0), Fade = 0.5 })
end

-- Flags on a sagging rope.
local function bunting(t: Tool, from: Vector3, to: Vector3, count: number, sag: number)
	local function along(share: number): Vector3
		return from:Lerp(to, share) - V(0, math.sin(share * PI) * sag, 0)
	end
	local flat = (to - from) * V(1, 0, 1)
	local facing = CFrame.lookAt(Vector3.zero, flat).Rotation * A(0, PI / 2, 0)
	bar(t, from, along(0.5), 0.18, ROPE, "Flat")
	bar(t, along(0.5), to, 0.18, ROPE, "Flat")
	for index = 1, count do
		local at = along((index - 0.5) / count)
		t.Put(V(1.1, 1.5, 0.15), C(at - V(0, 0.8, 0)) * facing, CLOTH[index % 4 + 1], "Flat")
	end
end

-- Houses beside the course ----------------------------------------------------------------

local FLOORS = { { 14, 10 }, { 12.5, 8.5 }, { 14.5, 8 }, { 10.5, 7 } } -- width and height, from the ground up
local DEPTH = 10

local function crane(t: Tool, at: CFrame, turn: number)
	t.Put(V(1, 9, 1), at * C(0, 4.5, 0), WOOD)
	local top = at * C(0, 9, 0) * A(0, turn, 0)
	t.Put(V(13, 0.9, 0.9), top * C(3, 0.4, 0), PLANK)
	t.Put(V(2.2, 2, 1.8), top * C(-3.2, -0.6, 0), rgb(130, 135, 150))
	local cord = t.Put(V(0.2, 5, 0.2), top * C(8.6, -2.5, 0), ROPE, "Flat")
	local crate = t.Put(V(2, 2, 2), top * C(8.6, -6, 0), PLANK)
	WorldVfx.swing({ cord, crate }, topOf(cord), 0.12, turn)
end

local function waterWheel(t: Tool, at: CFrame)
	local parts: { BasePart } = { t.Put(V(1.2, 1.2, 2.6), at, WOOD) }
	for index = 0, 3 do
		table.insert(parts, t.Put(V(0.6, 10, 0.6), at * A(0, 0, index * PI / 4), WOOD, "Flat"))
	end
	for index = 0, 7 do
		table.insert(parts, t.Put(V(3, 0.5, 2.2), at * A(0, 0, index * PI / 4) * C(0, 4.9, 0), PLANK))
	end
	WorldVfx.spin(parts, parts[1].Position, parts[1].CFrame.LookVector, 0.5)
end

local SHOPS = { "KITES", "SNACKS", "TOOLS" }

local function stall(t: Tool, index: number)
	-- On a deck well below the course, so it can't be mistaken for a place to land.
	t.Put(V(13, 1, 4), V(0, -7.5, -6), PLANK)
	t.Put(V(9, 2.2, 1.4), V(0, -5.9, -6.6), WOOD)
	for side = -1, 1, 2 do
		t.Put(V(0.5, 6, 0.5), V(side * 5, -4, -7.2), WOOD, "Flat")
	end
	for stripe = 0, 4 do
		t.Put(V(2.3, 0.4, 4), C(-4.6 + stripe * 2.3, -1, -6.4) * A(0.3, 0, 0), if stripe % 2 == 0 then CLOTH[index % 4 + 1] else WHITE)
	end
	for good = -1, 1 do
		t.Put(V(1.3, 1.1, 1), V(good * 2.6, -4.3, -6.6), CLOTH[(good + index) % 4 + 1])
	end
	write(t.Put(V(7, 1.8, 0.3), V(0, -5.9, -7.5), rgb(120, 70, 45), "Flat"), SHOPS[index % 3 + 1])
end

local function house(t: Tool, index: number)
	local random = t.Random
	t.Put(V(22, 7, 18), V(0, -29, 1), GRASS:Lerp(BLACK, 0.08))
	t.Put(V(15.5, 12, 11.5), V(0, -20, 0), rgb(165, 160, 155))
	-- Each floor stands a little crooked on the one below.
	local at = C(0, -14, 0)
	for floor, shape in FLOORS do
		local width, height = shape[1], shape[2]
		local lean = (if (floor + index) % 2 == 0 then 1 else -1) * random:NextNumber(0.02, 0.05)
		at = at * C(random:NextNumber(-0.8, 0.8), 0, 0) * A(0, random:NextNumber(-0.05, 0.05), lean)
		local wall = WALLS[(floor + index) % 4 + 1]
		t.Put(V(width, height, DEPTH), at * C(0, height / 2, 0), wall)
		t.Put(V(width + 1, 0.8, DEPTH + 1), at * C(0, 0.1, 0), WOOD)
		for side = -1, 1, 2 do
			local frame = at * C(side * width * 0.24, height * 0.55, -DEPTH / 2)
			t.Put(V(3, 3.6, 0.5), frame, WOOD, "Flat")
			t.Put(V(2.2, 2.8, 0.7), frame, PANE, "Flat")
		end
		for side = -1, 1, 2 do -- the ends, which players see as they run
			t.Put(V(0.4, 2.8, 2.4), at * C(side * width / 2, height * 0.55, -1.6), PANE, "Flat")
		end
		if floor == 3 then -- a balcony, high above the course and short enough to stay out of the way
			local deck = at * C(0, 1, -DEPTH / 2 - 0.8)
			t.Put(V(width * 0.8, 0.5, 1.8), deck, PLANK)
			t.Put(V(width * 0.8, 0.3, 0.3), deck * C(0, 1.9, -0.8), WOOD, "Flat")
			for post = -1, 1 do
				t.Put(V(0.3, 1.8, 0.3), deck * C(post * width * 0.38, 1, -0.8), WOOD, "Flat")
			end
		end
		at *= C(0, height, 0)
	end
	local roof = ROOFS[index % 3 + 1]
	t.Put(V(13.5, 1.4, 12.5), at * C(0, 0.6, 0), roof)
	t.Put(V(9.5, 1.4, 9), at * C(0, 1.9, 0), roof:Lerp(WHITE, 0.08))
	t.Put(V(5, 1.4, 5), at * C(0, 3.2, 0), roof:Lerp(WHITE, 0.16))
	if index % 2 == 0 then
		local chimney = at * C(3.6, 3, 1.5) * A(0, 0, -0.1)
		t.Put(V(1.4, 4.5, 1.4), chimney, rgb(195, 120, 100))
		smoke(t, chimney * C(0, 2.4, 0))
	else
		crane(t, at * C(0, 3, 0), random:NextNumber(-0.5, 0.5))
	end
	if index % 3 == 0 then
		waterWheel(t, C(0, -19, -7.2))
	elseif index % 3 == 1 then
		stall(t, index)
	else
		bunting(t, V(-9, 9, -6.2), V(9, 7, -6.2), 7, 2)
		t.Put(V(2.6, 7, 0.2), V(-3.6, 1, -5.6), CLOTH[index % 4 + 1], "Flat")
		t.Put(V(1.4, 1.4, 0.3), C(-3.6, 2, -5.7) * A(0, 0, PI / 4), WHITE, "Flat")
	end
end

-- Over the course: scaffolding with a rope bridge -----------------------------------------

local POLE_X = 19 -- clear of the shortcut, which reaches 16.5

local function ropeBridge(t: Tool, index: number)
	local top = Kit.ARCH_TOP + 5
	for side = -1, 1, 2 do
		for deep = -1, 1, 2 do
			t.Put(V(0.9, 56, 0.9), V(side * POLE_X, -1, deep * 1.6), WOOD)
		end
		for level = 0, 2 do
			t.Put(V(1.3, 0.6, 4.6), V(side * POLE_X, -8 + level * 12, 0), PLANK)
			bar(t, V(side * POLE_X, -8 + level * 12, -1.6), V(side * POLE_X, 4 + level * 12, 1.6), 0.45, WOOD, "Flat")
		end
		-- A pennant on top.
		t.Put(V(0.3, 5, 0.3), V(side * POLE_X, 29, 0), WOOD, "Flat")
		t.Put(V(3, 1.8, 0.2), V(side * (POLE_X - 1.6), 30.4, 0), CLOTH[(index + side) % 4 + 1], "Flat")
	end
	-- The bridge sags in the middle.
	local function sag(x: number): number
		return top - 3 * (1 - (x / POLE_X) ^ 2)
	end
	for piece = -2, 2 do
		local from, to = (piece - 0.5) * POLE_X * 0.4, (piece + 0.5) * POLE_X * 0.4
		local a, b = V(from, sag(from), 0), V(to, sag(to), 0)
		t.Put(V((b - a).Magnitude, 0.4, 3), C((a + b) / 2) * A(0, 0, math.atan2(b.Y - a.Y, b.X - a.X)), PLANK)
		bar(t, a + V(0, 2, 1.4), b + V(0, 2, 1.4), 0.2, ROPE, "Flat")
	end
	if index % 2 == 0 then
		bunting(t, V(-POLE_X, top + 1, 1.8), V(POLE_X, top + 1, 1.8), 11, 3.4)
	end
end

-- The platforms ---------------------------------------------------------------------------
-- Nothing here is wider than the platform at the top, and what lies on top is paper thin.

local function planks(t: Tool, size: Vector3, color: Color3)
	for board = 0, 3 do
		t.Put(V(size.X * 0.235, 0.06, size.Z * 0.97), V((board - 1.5) * size.X * 0.248, 0.02, 0), color:Lerp(if board % 2 == 0 then WHITE else BLACK, 0.08), "Flat")
	end
end

local function houseBelow(t: Tool, size: Vector3, top: number, index: number)
	local at = C(0, top, 0)
	for floor = 0, 1 do
		at *= A(0, 0, if (index + floor) % 2 == 0 then 0.05 else -0.05)
		local share = 0.86 - floor * 0.1
		t.Put(V(size.X * share, 8, size.Z * share), at * C(0, -4, 0), WALLS[(index + floor) % 4 + 1])
		t.Put(V(size.X * share + 0.4, 0.7, size.Z * share + 0.4), at * C(0, -8, 0), WOOD)
		for side = -1, 1, 2 do
			t.Put(V(size.X * 0.2, 3, 0.4), at * C(side * size.X * 0.2, -3.8, size.Z * share / 2), PANE, "Flat")
		end
		at *= C(0, -8, 0)
	end
end

local PLATFORMS: { (t: Tool, size: Vector3, index: number) -> () } = {
	-- A tiled rooftop.
	function(t, size, index)
		local roof = ROOFS[index % 3 + 1]
		for row = 0, 4 do
			t.Put(V(size.X * 0.98, 0.06, size.Z * 0.17), V(0, 0.02, (row - 2) * size.Z * 0.196), roof:Lerp(WHITE, row % 2 * 0.16), "Flat")
		end
		t.Put(V(size.X * 0.96, 0.8, size.Z * 0.96), V(0, -2.4, 0), roof)
		houseBelow(t, size, -2.8, index)
	end,
	-- A striped shop awning over a stall.
	function(t, size, index)
		local cloth = CLOTH[index % 4 + 1]
		for stripe = 0, 5 do
			local x = (stripe - 2.5) * size.X / 6
			local color = if stripe % 2 == 0 then cloth else WHITE
			t.Put(V(size.X / 6, 0.06, size.Z * 0.99), V(x, 0.02, 0), color, "Flat")
			t.Put(V(size.X / 6 - 0.3, 1.8, 0.2), V(x, -2.7, size.Z / 2 - 0.2), color, "Flat") -- the frill
		end
		eachCorner(size, 0.8, function(x, z)
			t.Put(V(0.7, 26, 0.7), V(x, -15, z), WOOD)
		end)
		t.Put(V(size.X * 0.8, 0.8, size.Z * 0.6), V(0, -8, 0), PLANK)
		for good = -1, 1 do
			t.Put(V(1.6, 1.5, 1.6), V(good * size.X * 0.25, -6.9, 0), CLOTH[(good + index) % 4 + 1])
		end
	end,
	-- A stack of crates.
	function(t, size, index)
		planks(t, size, PLANK)
		local y, share = -2, 0.96
		for crate = 0, 2 do
			local at = C(0, y - 4, 0) * A(0, if crate == 0 then 0 else (index + crate) % 3 * 0.12 - 0.12, 0)
			local x, z = size.X * share, size.Z * share
			t.Put(V(x - 0.5, 7.8, z - 0.5), at, PLANK:Lerp(WOOD, crate * 0.3))
			for side = -1, 1, 2 do
				t.Put(V(x, 0.8, z), at * C(0, side * 3.5, 0), WOOD)
			end
			t.Put(V(math.sqrt(x * x + 36), 0.7, 0.4), at * C(0, 0, z / 2 - 0.2) * A(0, 0, math.atan2(6, x)), WOOD, "Flat")
			y -= 8
			share -= 0.12
		end
	end,
	-- Builders' scaffolding.
	function(t, size, _)
		planks(t, size, rgb(232, 188, 120))
		eachCorner(size, 0.6, function(x, z)
			t.Put(V(0.7, 27, 0.7), V(x, -15.4, z), WOOD)
		end)
		local x, z = size.X / 2 - 0.6, size.Z / 2 - 0.6
		for level = 0, 1 do
			local y = -3 - level * 9
			t.Put(V(size.X * 0.9, 0.5, size.Z * 0.9), V(0, y - 8, 0), PLANK)
			bar(t, V(-x, y, z), V(x, y - 8, z), 0.5, WOOD, "Flat")
			bar(t, V(x, y, z), V(-x, y - 8, z), 0.5, WOOD, "Flat")
		end
		local cord = t.Put(V(0.2, 3, 0.2), V(0, -3.6, z), ROPE, "Flat")
		local bucket = drum(t, 1.5, 1.6, C(0, -5.8, z), CLOTH[3])
		WorldVfx.swing({ cord, bucket }, topOf(cord), 0.2, size.X)
	end,
	-- A balcony with flower boxes, on top of a tower.
	function(t, size, index)
		planks(t, size, rgb(245, 225, 190))
		for side = -1, 1, 2 do
			t.Put(V(0.9, 1.1, size.Z * 0.8), V(side * (size.X / 2 - 0.2), -1.5, 0), WOOD)
			t.Put(V(0.9, 0.5, size.Z * 0.76), V(side * (size.X / 2 - 0.2), -0.8, 0), CLOTH[(index + side) % 4 + 1], "Flat")
			wedge(t, V(1, 4, size.Z * 0.2), C(side * size.X * 0.3, -4, size.Z * 0.36) * A(PI, 0, 0), WOOD)
		end
		houseBelow(t, V(size.X * 0.9, 0, size.Z * 0.75), -2, index + 1)
	end,
}

local function platform(t: Tool, size: Vector3, index: number)
	PLATFORMS[(index - 1) % #PLATFORMS + 1](t, size, index)
	-- A little flag on a back corner.
	local side = if index % 2 == 0 then 1 else -1
	local x, z = side * (size.X / 2 - 0.3), size.Z / 2 - 0.3
	t.Put(V(0.3, 4.4, 0.3), V(x, 2.2, z), WOOD, "Flat")
	t.Put(V(1.7, 1.1, 0.15), V(x - side * 0.9, 3.8, z), CLOTH[index % 4 + 1], "Flat")
end

-- The three stone heads -------------------------------------------------------------------

local ROCK, SHADE, LIGHT = rgb(172, 168, 160), rgb(92, 88, 92), rgb(198, 194, 184)

local function tree(t: Tool, at: CFrame, scale: number)
	t.Put(V(1.2, 5, 1.2) * scale, at * C(0, 2.5 * scale, 0), WOOD)
	t.Put(V(6, 3.4, 6) * scale, at * C(0, 6 * scale, 0), LEAF)
	t.Put(V(4, 2.6, 4) * scale, at * C(0, 8.6 * scale, 0) * A(0, 0.5, 0), GRASS)
end

local function tinyHouse(t: Tool, at: CFrame, index: number)
	t.Put(V(7, 6.5, 6), at * C(0, 3.2, 0), WALLS[index % 4 + 1])
	t.Put(V(8.6, 1.5, 7.6), at * C(0, 7, 0), ROOFS[index % 3 + 1])
	t.Put(V(5, 1.5, 4.6), at * C(0, 8.4, 0), ROOFS[index % 3 + 1]:Lerp(WHITE, 0.1))
	t.Put(V(1.8, 3.4, 0.4), at * C(-1.4, 1.8, 3), WOOD, "Flat")
	t.Put(V(1.8, 1.8, 0.4), at * C(1.6, 3.6, 3), PANE, "Flat")
end

-- A blocky head that looks along +Z. Places and sizes are shares of its own size.
local function head(t: Tool, at: CFrame, size: Vector3, mood: string)
	local function put(x: number, y: number, z: number, wide: number, tall: number, deep: number, color: Color3, turn: CFrame?): Part
		return t.Put(V(wide, tall, deep) * size, at * C(V(x, y, z) * size) * (turn or C()), color)
	end
	put(0, 0, 0, 0.92, 0.84, 0.88, ROCK)
	put(0, 0.44, -0.02, 0.74, 0.12, 0.74, ROCK:Lerp(WHITE, 0.06))
	put(0, -0.45, 0, 0.72, 0.12, 0.78, ROCK:Lerp(BLACK, 0.12))
	put(0, -0.02, 0.49, 0.17, 0.2, 0.16, LIGHT) -- the nose
	put(0, -0.1, 0.5, 0.27, 0.1, 0.18, LIGHT:Lerp(WHITE, 0.1))
	for side = -1, 1, 2 do
		put(side * 0.33, -0.1, 0.45, 0.2, 0.16, 0.08, rgb(214, 172, 158)) -- rosy cheeks
		put(side * 0.49, 0, -0.02, 0.1, 0.32, 0.24, LIGHT) -- ears
		put(side * 0.545, 0, -0.01, 0.02, 0.18, 0.12, SHADE)
		put(side * 0.4, 0.3, 0.38, 0.16, 0.18, 0.16, ROCK:Lerp(BLACK, 0.06), A(0, side * 0.2, 0))
	end

	-- A mouth of blocks that follows a curve.
	local function mouth(reach: number, curve: (share: number) -> number, tall: number)
		for piece = -3, 3 do
			local share = piece / 3
			put(share * reach, curve(share), 0.445, reach / 3 + 0.012, tall, 0.04, SHADE)
		end
	end
	if mood == "Happy" then
		-- Eyes squeezed shut, and a huge open smile.
		for side = -1, 1, 2 do
			put(side * 0.2, 0.25, 0.46, 0.26, 0.06, 0.1, LIGHT, A(0, 0, side * -0.1))
			for half = -1, 1, 2 do
				put(side * 0.2 + half * 0.05, 0.11, 0.445, 0.13, 0.045, 0.04, SHADE, A(0, 0, half * -0.6))
			end
		end
		mouth(0.27, function(share)
			return -0.3 + share * share * 0.09
		end, 0.13)
		put(0, -0.255, 0.455, 0.36, 0.045, 0.05, rgb(250, 246, 232))
		put(0, -0.345, 0.455, 0.18, 0.035, 0.04, rgb(235, 120, 115))
	elseif mood == "Cheeky" then
		-- One eye winking, a crooked grin and the tongue out.
		put(-0.2, 0.1, 0.445, 0.22, 0.2, 0.04, rgb(250, 246, 232))
		put(-0.17, 0.09, 0.46, 0.1, 0.13, 0.04, SHADE)
		put(-0.145, 0.125, 0.47, 0.035, 0.04, 0.04, WHITE)
		put(-0.2, 0.27, 0.46, 0.27, 0.06, 0.1, LIGHT, A(0, 0, -0.25))
		put(0.2, 0.08, 0.445, 0.22, 0.045, 0.04, SHADE, A(0, 0, 0.18))
		put(0.2, 0.19, 0.46, 0.27, 0.06, 0.1, LIGHT, A(0, 0, 0.12))
		mouth(0.24, function(share)
			return -0.29 + share * 0.05 + share * share * 0.06
		end, 0.06)
		put(0.12, -0.34, 0.47, 0.13, 0.13, 0.08, rgb(235, 120, 115))
		put(0.12, -0.32, 0.485, 0.02, 0.08, 0.08, rgb(200, 90, 90))
	else
		-- Wide eyes looking up at the others, a wobbly smile and a drop of sweat.
		for side = -1, 1, 2 do
			put(side * 0.2, 0.1, 0.445, 0.23, 0.23, 0.04, rgb(250, 246, 232))
			put(side * 0.2, 0.16, 0.46, 0.07, 0.08, 0.04, SHADE)
			put(side * 0.2, 0.3, 0.46, 0.25, 0.055, 0.1, LIGHT, A(0, 0, side * -0.28))
		end
		mouth(0.27, function(share)
			return -0.29 + math.abs(share) * 0.04 + (if math.round(share * 3) % 2 == 0 then 0.018 else -0.018)
		end, 0.085)
		for tooth = -2, 2 do
			put(tooth * 0.09, -0.275, 0.455, 0.07, 0.04, 0.04, rgb(250, 246, 232))
		end
		put(0.4, 0.2, 0.47, 0.05, 0.12, 0.06, rgb(120, 210, 255))
		put(0.4, 0.27, 0.47, 0.03, 0.05, 0.05, rgb(120, 210, 255))
	end
	-- Cracks, and moss that hangs over the edges.
	for crack = -1, 1 do
		put(crack * 0.27 + 0.06, 0.37 - math.abs(crack) * 0.05, 0.442, 0.012, 0.1, 0.02, SHADE, A(0, 0, crack * 0.5 + 0.3))
	end
	for tuft = 0, 6 do
		local x = -0.4 + tuft * 0.133
		local long = 0.07 + tuft * 5 % 4 * 0.03
		put(x, 0.44 - long / 2, 0.42, 0.13, long, 0.08, GRASS:Lerp(LEAF, tuft % 3 / 2))
	end
	put(0, 0.505, -0.02, 0.66, 0.03, 0.66, GRASS)
end

local BOTTOM, MIDDLE, TOP = V(92, 78, 70), V(78, 68, 62), V(64, 60, 54)

local LIFT = 21 -- so that the lowest smile shows above the safe zone

local function stoneHeads(ground: Tool)
	local t: Tool = {
		Put = function(size, at, color, kind)
			return ground.Put(size, C(0, LIFT, 0) * (if typeof(at) == "CFrame" then at else C(at)), color, kind)
		end,
		Random = ground.Random,
	}
	-- The rock that they stand on.
	t.Put(V(84, 34, 62), C(0, -42, -78) * A(0, 0.06, 0), ROCK:Lerp(BLACK, 0.2))
	t.Put(V(96, 14, 72), C(0, -52, -78) * A(0, -0.08, 0), GRASS:Lerp(LEAF, 0.5))
	-- Each one tilts another way. They never move.
	local low = C(0, 12, -78) * A(0, 0.06, 0.07)
	local mid = C(6, 82, -78) * A(0.03, -0.2, -0.13)
	local high = C(-3, 143, -78) * A(0.05, 0.22, 0.17)
	head(t, low, BOTTOM, "Nervous")
	head(t, mid, MIDDLE, "Cheeky")
	head(t, high, TOP, "Happy")
	local function on(base: CFrame, size: Vector3, x: number, z: number): CFrame
		return C((base * C(x * size.X, size.Y * 0.5, z * size.Z)).Position)
	end

	-- Boulders and logs wedged in between.
	for side = -1, 1, 2 do
		t.Put(V(17, 9, 14), on(low, BOTTOM, side * 0.24, 0.26) * A(0, side * 0.4, side * 0.2), ROCK:Lerp(BLACK, 0.12))
		t.Put(V(13, 8, 12), on(mid, MIDDLE, side * 0.22, 0.24) * A(0, side * 0.5, side * -0.2), ROCK:Lerp(BLACK, 0.1))
		bar(t, V(side * 54, -52, -30), V(side * 40, 36, -44), 3, WOOD)
	end

	-- Trees and tiny houses on the ledges.
	tree(t, on(high, TOP, -0.14, 0.1), 2.6)
	tree(t, on(high, TOP, 0.16, -0.1), 2)
	tree(t, on(high, TOP, -0.3, -0.2), 1.6)
	tree(t, on(mid, MIDDLE, 0.4, 0.1), 1.5)
	tree(t, on(low, BOTTOM, -0.42, 0.05), 1.7)
	tinyHouse(t, on(high, TOP, 0.04, 0.24), 1)
	tinyHouse(t, on(mid, MIDDLE, -0.4, 0.3), 2)
	tinyHouse(t, on(low, BOTTOM, -0.42, 0.36), 3)
	tinyHouse(t, on(low, BOTTOM, 0.4, 0.38), 4)

	-- Scaffolding up the left side, with houses on its decks.
	for _, x in { -62, -48 } do
		for _, z in { -58, -46 } do
			t.Put(V(1.6, 160, 1.6), V(x, 28, z), WOOD)
		end
	end
	for level = 0, 4 do
		local y = -6 + level * 26
		t.Put(V(18, 1.2, 15), V(-55, y, -52), PLANK)
		local flip = if level % 2 == 0 then 1 else -1
		bar(t, V(-55 - flip * 7, y, -45.5), V(-55 + flip * 7, y + 26, -45.5), 1, WOOD)
		if level > 0 then
			tinyHouse(t, C(-55, y + 0.6, -52), level)
		end
	end
	bunting(t, V(-48, 106, -45), V(-20, 118, -42), 6, 5)

	-- Ladders, and ropes that hold the heads together.
	for _, ladder in { { V(33, -50, -39), V(33, 50, -42) }, { V(-29, 53, -44), V(-31, 113, -44) } } do
		local from, to = ladder[1], ladder[2]
		for side = -1, 1, 2 do
			bar(t, from + V(side * 2, 0, 0), to + V(side * 2, 0, 0), 0.7, WOOD)
		end
		for rung = 1, 11 do
			local at = from:Lerp(to, rung / 12)
			bar(t, at - V(2, 0, 0), at + V(2, 0, 0), 0.6, PLANK, "Flat")
		end
	end
	bar(t, V(-24, 168, -52), V(-48, 98, -52), 0.8, ROPE, "Flat")
	bar(t, V(26, 172, -52), V(45, 114, -50), 0.8, ROPE, "Flat")
	bar(t, V(46, 110, -50), V(60, -54, -34), 0.8, ROPE, "Flat")

	-- A waterfall off the top head, onto the middle one, and down into the river.
	local function fall(x: number, from: number, to: number, z: number, wide: number)
		local sheet = t.Put(V(wide, from - to, 4), V(x, (from + to) / 2, z), WATER, "Flat")
		sheet.Transparency = 0.1
		for streak = -1, 1 do
			t.Put(V(wide * 0.14, from - to, 4.4), V(x + streak * wide * 0.3, (from + to) / 2, z), WATER:Lerp(FOAM, 0.6), "Flat")
		end
		local lip = t.Put(V(wide + 1, 2, 10), V(x, from, z - 3), FOAM, "Flat")
		local look = { Texture = WorldVfx.Smoke, Color = FOAM, Size = 5, Grow = 1.6, Rate = 5, Life = 3, Speed = 3, Spread = 50, Fade = 0.5 }
		WorldVfx.emit(lip, { Texture = WorldVfx.Square, Color = FOAM, Color2 = WATER, Size = 1.4, Rate = 14, Life = (from - to) / 45, Speed = 30, Pull = V(0, -14, 0), Fade = 0.1, Direction = Enum.NormalId.Bottom })
		WorldVfx.emit(t.Put(V(wide + 5, 3, 9), V(x, to, z), FOAM, "Flat"), look)
	end
	fall(35, 163, 112, -50, 9)
	fall(51, 112, -54, -46, 11)
end

-- The valley ------------------------------------------------------------------------------

local function kite(t: Tool, at: CFrame, index: number)
	local parts: { BasePart } = {
		t.Put(V(4, 4, 0.3), at * A(0, 0, PI / 4), CLOTH[index % 4 + 1], "Flat"),
		t.Put(V(1.6, 1.6, 0.5), at * A(0, 0, PI / 4), WHITE, "Flat"),
	}
	for piece = 1, 3 do
		table.insert(parts, t.Put(V(0.9, 0.9, 0.3), at * C(math.sin(piece * 2) * 0.6, -3 - piece * 1.6, 0) * A(0, 0, piece), CLOTH[(index + piece) % 4 + 1], "Flat"))
	end
	WorldVfx.float(parts, 2, index * 1.7)
end

-- Its front looks along +Z, at the players. The safe zone's platform ends at 9.
local function valley(t: Tool)
	local random = t.Random
	-- A river under the course. It is far below, where falling already counts as a fall.
	t.Put(V(38, 2, 216), V(0, -36, 56), WATER)
	for wave = 0, 4 do
		t.Put(V(1.2, 0.3, 14), V(-14 + wave * 7 % 29, -34.9, -20 + wave * 38), FOAM, "Flat")
	end
	for side = -1, 1, 2 do
		for hill = 0, 3 do
			local tall = 14 + (hill * 5 + side) % 4 * 5
			t.Put(V(34, tall, 56), V(side * 53, -38 + tall / 2, -18 + hill * 50), GRASS:Lerp(LEAF, hill % 2 * 0.6))
		end
		-- Simple houses in the distance.
		for index = 0, 9 do
			local tall = random:NextNumber(16, 28)
			local at = C(side * random:NextNumber(48, 62), -22, -12 + index * 17) * A(0, random:NextNumber(-0.2, 0.2), random:NextNumber(-0.04, 0.04))
			local wide = random:NextNumber(9, 12)
			t.Put(V(wide, tall, 10), at * C(0, tall / 2, 0), WALLS[(index + side) % 4 + 1])
			t.Put(V(wide - 1, 7, 9), at * C(1, tall + 3.5, 0) * A(0, 0.1, 0.05), WALLS[(index + side + 2) % 4 + 1])
			t.Put(V(wide + 2, 2, 12), at * C(1, tall + 7.6, 0) * A(0, 0.1, 0.05), ROOFS[index % 3 + 1])
		end
		for index = 0, 2 do
			tree(t, C(side * (40 + index * 9), -24, 8 + index * 52), 1.7)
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
		local parts: { BasePart } = {}
		for side = -1, 1, 2 do
			table.insert(parts, t.Put(V(2.6, 0.25, 1), at * A(0, 0, side * 0.45) * C(side * 1.3, 0, 0), WHITE, "Flat"))
		end
		WorldVfx.spin(parts, (parts[1].CFrame.Position + parts[2].CFrame.Position) / 2 - (at.Position - middle), Vector3.yAxis, -0.35)
	end
	stoneHeads(t)
end

local world: Kit.World = {
	Name = "IWAGAO VILLAGE",
	Step = rgb(222, 172, 112),
	Platform = platform,
	Arch = ropeBridge,
	Side = house,
	Finale = valley,
	OwnOnly = true,
	Glow = GOLD,
	Air = {
		{ Texture = WorldVfx.Square, Color = CLOTH[1], Color2 = CLOTH[2], Size = 0.4, Rate = 4, Life = 8, Speed = 2, Spread = 60, Pull = V(0.6, -0.5, 0), Turn = 140 },
		{ Texture = WorldVfx.Star, Color = rgb(255, 245, 190), Size = 0.6, Rate = 5, Life = 5, Speed = 1.2, Spread = 180, Light = 1 },
	},
}

return world
