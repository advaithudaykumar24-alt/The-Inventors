--!strict
-- Iwagao Village, the second design: a sunny builders' and potters' town in a warm stone valley.
-- The course runs over its rooftops. Far below are a dusty main street and a canal, and on both
-- sides stand round houses with rings of tiled roof, painted townhouses, domes and inns. Behind
-- the safe zone smokes the Great Kiln, and in the cliff above it are three carved faces: one is
-- nervous, one laughs, and out of the third one's mouth comes a waterfall. The villagers are still
-- working on a fourth. Everything is worn: faded paint, patched roofs, cracks, moss and rust.
--
-- SenzTenBoi asked for the feeling of an anime ninja village. The buildings, the kiln, its sign and
-- the faces are our own. Don't add real symbols, characters or signs from a show.
-- The first design is kept in Village.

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

local CREAM = rgb(230, 216, 186)
local WALLS = { rgb(226, 208, 170), rgb(128, 166, 110), rgb(214, 134, 108), rgb(222, 172, 92), rgb(126, 168, 172) } -- cream, green, salmon, ochre, teal
local ROOFS = { rgb(206, 110, 62), rgb(214, 152, 68), rgb(176, 66, 54), rgb(62, 122, 126) } -- terracotta, amber, brick red, teal
local CLOTH = { rgb(196, 78, 66), rgb(224, 164, 66), rgb(62, 128, 160), rgb(88, 142, 88) }
local WOOD, PLANK, ROPE = rgb(112, 78, 54), rgb(184, 138, 90), rgb(196, 168, 120)
local GRASS, LEAF = rgb(104, 142, 66), rgb(86, 128, 60)
local FOAM = rgb(226, 240, 246)
local PANE, GLASS = rgb(250, 214, 146), rgb(74, 92, 104)
local METAL, RUST = rgb(168, 176, 178), rgb(150, 98, 70)
local GOLD = rgb(222, 170, 78)
local STONE = rgb(162, 150, 136)
local LAMP, LAMP2 = rgb(226, 92, 66), rgb(250, 190, 104) -- paper lanterns
local GLAZE = rgb(60, 128, 116) -- the kiln's roofs

local STREET = -37 -- how high the street is. It has to be below -31, so that a fall counts.
local FOOT = -46 -- where walls begin, well below the street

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

-- Pieces of houses -------------------------------------------------------------------------

-- A window on a round wall. turn is where, with 0 at the front (-Z).
local function porthole(t: Tool, at: CFrame, wide: number, turn: number, size: number, color: Color3)
	local place = at * A(0, turn, 0) * C(0, 0, -wide / 2) * A(PI / 2, 0, 0)
	t.Round(V(size * 1.35, 0.7, size * 1.35), place, color, nil, M.Metal)
	t.Round(V(size, 0.86, size), place, GLASS, "Flat", M.SmoothPlastic)
	t.Put(V(size, 0.94, 0.16), place, color, "Flat", M.Metal)
end

local function squareWindow(t: Tool, at: CFrame, wide: number, turn: number, isLit: boolean)
	Build.window(t, at * A(0, turn, 0) * C(0, 0, -wide / 2), 1.9, 2.7, if isLit then PANE else GLASS)
end

-- One floor of a round house, from the middle of its foot.
local function drum(t: Tool, at: CFrame, wide: number, high: number, color: Color3)
	t.Round(V(wide, high, wide), at * C(0, high / 2, 0), color, nil, M.Plaster)
	t.Round(V(wide + 0.7, 0.7, wide + 0.7), at * C(0, 0.35, 0), WOOD, nil, M.Wood)
	-- In the shade of the roof above.
	t.Round(V(wide + 0.12, 1, wide + 0.12), at * C(0, high - 0.9, 0), color:Lerp(BLACK, 0.36), "Flat", M.Plaster)
end

local function tank(t: Tool, at: CFrame, wide: number, high: number)
	for leg = 0, 3 do
		t.Round(V(0.35, 2, 0.35), at * A(0, leg * PI / 2 + 0.7, 0) * C(0, 1, wide * 0.36), RUST, nil, M.CorrodedMetal)
	end
	t.Round(V(wide, high, wide), at * C(0, 2 + high / 2, 0), vary(t, METAL), nil, M.Metal)
	for _, share in { 0.15, 0.85 } do
		t.Round(V(wide + 0.25, 0.3, wide + 0.25), at * C(0, 2 + high * share, 0), RUST, "Flat", M.CorrodedMetal)
	end
	t.Model("Cone", V(wide + 0.7, wide * 0.32, wide + 0.7), at * C(0, 2 + high + wide * 0.16, 0), METAL:Lerp(BLACK, 0.2), nil, M.Metal)
end

-- A tall board with letters below each other, sticking out of a wall. at is its middle.
local function longSign(t: Tool, at: CFrame, text: string, color: Color3)
	local letters = string.split(text, "")
	bar(t, (at * C(0, 3.8, 0.4)).Position, (at * C(0, 3.8, 2.4)).Position, 0.25, RUST, nil, M.CorrodedMetal)
	t.Put(V(2.2, 7.6, 0.5), at, WOOD, nil, M.Wood)
	write(t.Put(V(1.8, 7.1, 0.64), at, color, "Flat", M.Wood), table.concat(letters, "\n"))
end

local SIGNS = { "NOODLES", "KITES", "TEA", "CLAY POTS", "BATHS", "TOOLS", "SNACKS" }
local LONG = { "RAMEN", "KILN", "TEA", "INN", "POTS" }

-- The open front of a shop at street level.
local function shopFront(t: Tool, at: CFrame, wide: number, index: number)
	t.Put(V(wide, 6.4, 0.5), at * C(0, 3.2, 0), rgb(70, 50, 42), "Flat", M.WoodPlanks)
	t.Put(V(wide, 2, 1.8), at * C(0, 1, -0.9), vary(t, PLANK), nil, M.WoodPlanks)
	for good = -2, 2 do
		t.Oval(V(1.3, 1.2, 1.2), at * C(good * wide * 0.17, 2.4, -1), vary(t, CLOTH[(good + index) % 4 + 1]), nil, M.Fabric)
	end
	local strips = 6
	for strip = 1, strips do
		local color = vary(t, if strip % 2 == 0 then CLOTH[index % 4 + 1] else CREAM)
		local x = ((strip - 0.5) / strips - 0.5) * (wide + 1.6)
		t.Put(V((wide + 1.6) / strips, 0.2, 4.4), at * C(x, 6.4, -2) * A(-0.36, 0, 0), color, nil, M.Fabric)
	end
	write(t.Put(V(wide * 0.8, 2, 0.5), at * C(0, 8.6, -0.5), rgb(96, 62, 44), nil, M.Wood), SIGNS[index % #SIGNS + 1])
end

-- The houses beside the course --------------------------------------------------------------
-- Real studs, with the street's height as their floor, and the front along -Z. Their fronts stay
-- behind z = -3.5, clear of the shortcut.

type House = (t: Tool, index: number) -> ()
local FRONTS = { 0, 0.62, -0.62, 1.25, -1.25 } -- where round houses have windows

-- A tower of drums with a ring of roof at every floor.
local function ringTower(t: Tool, index: number)
	local roof, wall = ROOFS[index % 4 + 1], WALLS[index % 5 + 1]
	local at = C(0, FOOT, 5)
	local floors = { { 15, 20 }, { 13.6, 10 }, { 12, 9 } }
	for floor, shape in floors do
		local wide, high = shape[1], shape[2]
		drum(t, at, wide, high, vary(t, if floor == 2 then wall else CREAM))
		for place, turn in FRONTS do
			if floor == 3 or place <= 3 then
				squareWindow(t, at * C(0, high - 4.4, 0), wide, turn, (place + floor + index) % 3 == 0)
			end
		end
		at *= C(0, high, 0)
		if floor < 3 then
			Build.ringRoof(t, at * C(0, -0.5, 0), wide + 5, floors[floor + 1][1], 2.6, vary(t, roof))
		end
	end
	Build.cone(t, at, 17.6, 6.4, vary(t, roof))
	t.Oval(V(1.5, 1.9, 1.5), at * C(0, 6.6, 0), GOLD, nil, M.Metal)
	Brush.moss(t, at * C(2, 1, -7.4), 4, LEAF)
	Brush.crack(t, C(2.4, -31, 5 - 7.55), 4)
	Brush.ivy(t, C(-3, -14, 5 - 7), 3, 10)
	shopFront(t, C(0, STREET - 0.6, -2.6), 9, index)
end

-- A wide drum with portholes, and water tanks on its flat roof.
local function tankHouse(t: Tool, index: number)
	local wall, roof = WALLS[index % 4 + 2], ROOFS[(index + 1) % 4 + 1]
	local at = C(0, FOOT, 5.4)
	drum(t, at, 16, 21, CREAM)
	Build.ringRoof(t, at * C(0, 20.6, 0), 20.6, 15, 3, vary(t, roof))
	at *= C(0, 21, 0)
	drum(t, at, 15, 10, vary(t, wall))
	for _, turn in FRONTS do
		porthole(t, at * C(0, 5.6, 0), 15, turn, 2.6, CREAM)
	end
	at *= C(0, 10, 0)
	Build.ringRoof(t, at * C(0, -0.4, 0), 19, 14, 2.2, vary(t, roof))
	at *= C(0, 2, 0)
	t.Round(V(14.2, 1.6, 14.2), at * C(0, 0.6, 0), CREAM, nil, M.Concrete)
	for post = 0, 9 do
		t.Round(V(0.28, 2.4, 0.28), at * A(0, post * PI / 5, 0) * C(0, 2.4, 6.6), RUST, nil, M.CorrodedMetal)
	end
	for post = 0, 9 do
		if post ~= index % 10 then -- one rail is missing
			local from, to = at * A(0, post * PI / 5, 0) * C(0, 3.5, 6.6), at * A(0, (post + 1) * PI / 5, 0) * C(0, 3.5, 6.6)
			bar(t, from.Position, to.Position, 0.24, RUST, nil, M.CorrodedMetal)
		end
	end
	tank(t, at * C(-2.6, 1.3, 0.8), 5.6, 5.4)
	tank(t, at * C(3.4, 1.3, -1.4), 3.8, 3.6)
	Brush.bricks(t, C(-3.4, -29, 5.4 - 7.3) * A(0, 0.44, 0), 2.4)
	Brush.ivy(t, C(4, -12, 5.4 - 6.3) * A(0, -0.5, 0), 2.6, 9)
	shopFront(t, C(0, STREET - 0.6, -2.7), 10, index)
	longSign(t, C(7.4, -19, -3.2), LONG[index % #LONG + 1], CLOTH[(index + 2) % 4 + 1])
end

-- A pale dome with a lantern of windows on top.
local function domeHouse(t: Tool, index: number)
	local at = C(0, FOOT, 5.4)
	local pale = rgb(222, 224, 214)
	drum(t, at, 16, 24, vary(t, pale))
	for place, turn in FRONTS do
		squareWindow(t, at * C(0, 18, 0), 16, turn, place == 2)
	end
	at *= C(0, 24, 0)
	t.Round(V(17.6, 1.2, 17.6), at * C(0, 0.3, 0), vary(t, ROOFS[4]), nil, M.Concrete)
	t.Oval(V(16, 16, 16), at * C(0, 0.8, 0), vary(t, pale), nil, M.Concrete)
	for rib = 0, 3 do -- seams of the dome
		t.Oval(V(0.7, 16.5, 16.5), at * C(0, 0.8, 0) * A(0, rib * PI / 4, 0), vary(t, METAL), "Flat", M.Metal)
	end
	t.Round(V(5.4, 3.6, 5.4), at * C(0, 9.6, 0), CREAM, nil, M.Plaster)
	for _, turn in { 0, 1.2, -1.2 } do
		porthole(t, at * C(0, 9.9, 0), 5.4, turn, 1.5, WOOD)
	end
	Build.cone(t, at * C(0, 11.4, 0), 7.4, 3.4, vary(t, ROOFS[index % 4 + 1]))
	t.Round(V(0.3, 6, 0.3), at * C(0, 17, 0), RUST, nil, M.CorrodedMetal)
	Brush.crack(t, C(-2, -27, 5.4 - 8.05), 4)
	Brush.moss(t, at * C(0, 0.8, -8.6), 5, LEAF)
	shopFront(t, C(0, STREET - 0.6, -2.9), 10, index)
end

-- A tall, narrow house with bright paint that has faded, shutters, and washing on its roof.
local function townhouse(t: Tool, index: number)
	local wall = WALLS[index % 4 + 2]
	local wide, deep = 15.4, 11
	local tall = 41 + index % 3 * 2.4
	local at = C(0, FOOT, 3.6) * A(0, 0, (index % 2 - 0.5) * 0.016)
	t.Put(V(wide, tall, deep), at * C(0, tall / 2, 0), vary(t, wall), nil, M.Plaster)
	for _, x in { -1, 1 } do -- stone corners
		t.Put(V(1.1, tall, 1.1), at * C(x * (wide / 2 - 0.3), tall / 2, -deep / 2 + 0.3), CREAM, nil, M.Concrete)
	end
	for floor = 0, 2 do
		local y = tall - 6 - floor * 8.4
		t.Put(V(wide + 0.9, 0.7, deep + 0.9), at * C(0, y + 4.4, 0), vary(t, WOOD), nil, M.Wood)
		for column = -1, 1 do
			local place = at * C(column * 4.7, y, -deep / 2)
			Build.window(t, place, 2, 3.4, if (column + floor + index) % 4 == 0 then PANE else GLASS)
			if (column + floor) % 2 == 0 then
				for _, side in { -1, 1 } do -- shutters, some of them hanging loose
					t.Put(V(1, 3.4, 0.22), place * C(side * 1.9, 0, -0.35) * A(0, 0, if t.Random:NextNumber() < 0.2 then 0.12 else 0), vary(t, CLOTH[(index + 2) % 4 + 1]), "Flat", M.WoodPlanks)
				end
			end
		end
		-- The ends, which players see as they run.
		for _, side in if floor < 2 then { -1, 1 } else {} do
			Build.window(t, at * C(side * wide / 2, y, -1.6) * A(0, side * -PI / 2, 0), 1.9, 3, if (floor + index) % 3 == 0 then PANE else GLASS)
		end
	end
	local top = Brush.inside(t, at * C(0, tall, 0), 1)
	if index % 2 == 0 then
		Build.hipRoof(top, 0.2, wide + 3.4, deep + 3.4, 4.4, vary(t, ROOFS[index % 4 + 1]))
	else
		top.Put(V(wide + 1.6, 1.3, deep + 1.6), V(0, 0.4, 0), CREAM, nil, M.Concrete)
		for _, x in { -6, 6 } do
			top.Round(V(0.35, 5.4, 0.35), V(x, 3.4, -3), WOOD, nil, M.Wood)
		end
		bunting(top, V(-6, 6, -3), V(6, 6, -3), 7, 0.8)
		tank(top, C(3.4, 1, 2), 4, 3.6)
	end
	bar(t, (at * C(-wide / 2 - 0.4, tall - 1, 1.4)).Position, (at * C(-wide / 2 - 0.4, 6, 1.4)).Position, 0.6, RUST, nil, M.CorrodedMetal) -- a drainpipe
	Brush.bricks(t, at * C(4, 15, -deep / 2 - 0.02), 2.8)
	Brush.crack(t, at * C(-4.6, 17, -deep / 2 - 0.04), 4)
	Brush.ivy(t, at * C(-wide * 0.36, tall - 2, -deep / 2 - 0.3), 3, 13)
	longSign(t, at * C(wide / 2 - 1.2, tall - 20, -deep / 2 - 1.2), LONG[index % #LONG + 1], CLOTH[index % 4 + 1])
	shopFront(t, C(0, STREET - 0.6, 3.6 - deep / 2 - 0.4), 11, index)
end

-- A timber inn with a dark roof, a balcony and rows of lanterns.
local function inn(t: Tool, index: number)
	local roof = rgb(74, 88, 106)
	local wide, deep = 16, 11
	local at = C(0, FOOT, 4.2)
	t.Put(V(wide - 0.6, 11, deep), at * C(0, 5.5, 0), STONE, nil, M.Cobblestone)
	at *= C(0, 10, 0)
	for floor = 1, 3 do
		local across = wide - floor * 0.9
		Build.storey(t, at, across, 9.4, deep, vary(t, if floor == 2 then WALLS[index % 5 + 1] else CREAM), WOOD)
		for column = -1, 1 do
			Build.window(t, at * C(column * 4.4, 5, -deep / 2 - 0.05), 2.7, 3.4, PANE, floor == 3 and column == 0)
		end
		for _, side in if floor > 1 then { -1, 1 } else {} do
			Build.window(t, at * C(side * across / 2, 5, -1.4) * A(0, side * -PI / 2, 0), 2.4, 3, PANE)
		end
		at *= C(0, 9.4, 0)
		if floor < 3 then
			Build.skirt(Brush.inside(t, at, 1), -0.4, across + 4.4, deep + 4.4, 2.6, 1.6, vary(t, roof))
			for lamp = -1, 1 do
				Build.paperLantern(t, at * C(lamp * 4.6, -0.7, -deep / 2 - 1.7), 0.75, Build.Paper)
			end
		end
	end
	local top = Brush.inside(t, at, 1)
	Build.templeRoof(top, 0, wide + 3.6, deep + 4.6, vary(t, roof), index % 2 == 0)
	Brush.moss(top, C(-3, 1.2, -6.6), 4, LEAF)
	shopFront(t, C(0, STREET - 0.6, 4.2 - deep / 2 - 0.4), 11, index)
end

local HOUSES: { House } = { ringTower, townhouse, tankHouse, inn, domeHouse, townhouse }

-- CourseWorlds draws the sides at 0.8 of their size.
local function side(t: Tool, index: number)
	HOUSES[(index - 1) % #HOUSES + 1](Brush.inside(t, C(), 1.25), index)
end

-- Over the course ---------------------------------------------------------------------------

local POLE_X = 19 -- clear of the shortcut, which reaches 16.5

-- The way into the village: stone feet, round red-brown pillars, open doors and a wide roof.
local function villageGate(t: Tool)
	local top = Kit.ARCH_TOP + 4
	local door = rgb(46, 96, 112)
	for side = -1, 1, 2 do
		local x = side * (POLE_X + 1.4)
		t.Round(V(6.4, 62, 6.4), V(x, -29, 0), STONE, nil, M.Cobblestone)
		t.Round(V(7.6, 1.4, 7.6), V(x, 2, 0), CREAM, nil, M.Concrete)
		t.Round(V(3.6, top - 1, 3.6), V(x, top / 2 + 1, 0), rgb(150, 74, 54), nil, M.Wood)
		for _, y in { 4, top - 3 } do
			t.Round(V(4.1, 1.1, 4.1), V(x, y, 0), GOLD, nil, M.Metal)
		end
		-- The door stands open, away from the course.
		local leaf = C(x + side * 2, 11, -1) * A(0, side * 1.15, 0) * C(side * 3.8, 0, 0)
		t.Put(V(7.6, 17, 0.8), leaf, door, nil, M.WoodPlanks)
		for _, y in { -6, 0, 6 } do
			t.Put(V(7.7, 0.9, 1.1), leaf * C(0, y, 0), RUST, nil, M.CorrodedMetal)
		end
		for stud = -1, 1 do
			t.Oval(V(0.8, 0.8, 1.4), leaf * C(stud * 2.4, 3, 0), GOLD, "Flat", M.Metal)
		end
		-- The village wall goes on to both sides, on its own rocks.
		for piece = 1, 3 do
			local wall = V(side * (POLE_X + 3 + piece * 7.4), 0, piece * piece * 0.9)
			local turn = A(0, side * piece * -0.16, 0)
			t.Put(V(7.8, 48, 2.4), C(wall + V(0, -24.6, 0)) * turn, vary(t, WALLS[1]), nil, M.Plaster)
			t.Put(V(8, 40, 3.2), C(wall + V(0, -28, 0)) * turn, vary(t, STONE), nil, M.Cobblestone)
			Build.gable(Brush.inside(t, C(wall + V(0, -0.8, 0)) * turn, 1), 0, 8.4, 4.4, 1.6, vary(t, ROOFS[1]))
		end
		Brush.ivy(t, C(side * (POLE_X + 9), -1, -1) * A(0, PI, 0) * C(0, 0, -2.6), 4, 8)
		for lamp = 0, 1 do
			local paper = Build.paperLantern(t, C(side * (8 + lamp * 6), top - 0.4, 1.6), 1.2, Build.Paper)
			if lamp == 0 then
				Brush.light(paper[2], 14)
			end
		end
	end
	bar(t, V(-POLE_X - 4, top + 0.6, 0), V(POLE_X + 4, top + 0.6, 0), 2, rgb(150, 74, 54), nil, M.Wood)
	Build.gable(t, top + 3, POLE_X * 2 + 13, 9, 4.6, ROOFS[1])
	t.Put(V(17, 3.6, 0.8), V(0, top + 2.2, 4.2), WOOD, nil, M.Wood)
	write(t.Put(V(16, 3, 0.9), C(0, top + 2.2, 4.3) * A(0, PI, 0), rgb(150, 74, 54), "Flat", M.Wood), "IWAGAO")
	Brush.moss(t, C(8, top + 3.6, 4.4) * A(0, PI, 0), 6, LEAF)
end

-- Two power poles with cables and paper lanterns between them.
local function lanternLine(t: Tool, index: number)
	local top = Kit.ARCH_TOP + 7
	for side = -1, 1, 2 do
		local pole = C(side * POLE_X, 0, 0) * A(0, 0, side * -0.012)
		t.Round(V(1.2, 76, 1.2), pole * C(0, top - 36, 0), vary(t, WOOD), nil, M.Wood)
		for _, y in { 1, -2 } do
			t.Put(V(0.5, 0.5, 5.4), pole * C(0, top + y, 0), WOOD, nil, M.Wood)
			for _, z in { -2.2, 2.2 } do
				t.Round(V(0.5, 0.9, 0.5), pole * C(0, top + y + 0.6, z), CREAM, "Flat", M.SmoothPlastic)
			end
		end
		t.Round(V(2, 3, 2), pole * C(side * 1.5, top - 5.5, 0), METAL, nil, M.CorrodedMetal)
	end
	for _, z in { -2.2, 2.2 } do
		local points = Build.hang(V(-POLE_X, top + 1.9, z), V(POLE_X, top + 1.9, z), 2.4, 6)
		for piece = 1, 6 do
			bar(t, points[piece], points[piece + 1], 0.16, rgb(52, 48, 50), "Flat", M.Fabric)
		end
	end
	local line = Build.hang(V(-POLE_X, top - 1.4, 0), V(POLE_X, top - 1.4, 0), 2.2, 8)
	for piece = 1, 8 do
		bar(t, line[piece], line[piece + 1], 0.16, ROPE, "Flat", M.Fabric)
		if piece > 1 then
			WorldVfx.swing(Build.paperLantern(t, C(line[piece]), 0.95, if piece % 2 == index % 2 then rgb(238, 190, 110) else Build.Paper), line[piece], 0.08, piece)
		end
	end
end

-- Two poles carved with small copies of the faces, and a thick rope with paper between them.
local function ropeGate(t: Tool)
	local top = Kit.ARCH_TOP + 9
	for side = -1, 1, 2 do
		t.Round(V(2.4, 74, 2.4), V(side * POLE_X, top - 37, 0), vary(t, rgb(150, 104, 70)), nil, M.Wood)
		for face = 0, 2 do -- round-cheeked faces, one above the other
			local at = C(side * POLE_X, 6 + face * 6.4, 0.5)
			t.Oval(V(4, 4.6, 3.8), at, vary(t, rgb(206, 170, 130)), nil, M.Sandstone)
			t.Round(V(3.2, 0.7, 3.2), at * C(0, -2.7, -0.5), ROPE, nil, M.Fabric)
			for eye = -1, 1, 2 do
				t.Oval(V(0.8, if face == 1 then 0.3 else 1, 0.5), at * C(eye * 0.9, 0.7, 1.75), rgb(58, 50, 50), "Flat", M.Slate)
				t.Oval(V(1, 0.7, 0.5), at * C(eye * 1.4, -0.4, 1.6), rgb(196, 122, 100), "Flat", M.Slate)
			end
			t.Oval(V(1.7, if face == 2 then 0.4 else 0.9, 0.5), at * C(0, -1, 1.75), rgb(58, 50, 50), "Flat", M.Slate)
		end
		t.Model("Cone", V(5.4, 3, 5.4), V(side * POLE_X, top + 1.4, 0), ROOFS[3], nil, M.ClayRoofTiles)
	end
	local rope = Build.hang(V(-POLE_X, top - 1.6, 0), V(POLE_X, top - 1.6, 0), 2.6, 8)
	for piece = 1, 8 do
		bar(t, rope[piece], rope[piece + 1], 1.3 - math.abs(piece - 4.5) * 0.12, vary(t, ROPE), nil, M.Fabric)
		if piece % 2 == 0 then
			for fold = 0, 2 do
				t.Put(V(0.9, 1.1, 0.12), C(rope[piece] - V((fold % 2 - 0.5) * 0.7, 1.1 + fold, 0)), WHITE, "Flat", M.Fabric)
			end
		end
	end
end

local function arch(t: Tool, index: number)
	if index == 0 then
		villageGate(t)
	elseif index == 3 then
		ropeGate(t)
	else
		lanternLine(t, index)
		if index == 2 then
			bunting(t, V(-POLE_X, Kit.ARCH_TOP + 4, 2), V(POLE_X, Kit.ARCH_TOP + 4, 2), 13, 2)
		end
	end
end

-- The platforms ---------------------------------------------------------------------------
-- Nothing here is wider than the platform at the top, and what lies on top is paper thin. The
-- edges to land on stay straight and clean. Players see the side along +Z as they come closer.

local BACK = A(0, PI, 0)

local function planks(t: Tool, size: Vector3, color: Color3)
	for board = 0, 4 do
		local shade = if board == 3 then color:Lerp(WHITE, 0.2) else vary(t, color)
		t.Put(V(size.X * 0.192, 0.06, size.Z * 0.97), V((board - 2) * size.X * 0.198, 0.02, 0), shade, "Flat", M.Wood)
	end
	t.Put(V(size.X * 0.98, 0.7, size.Z * 0.98), V(0, -2.2, 0), WOOD, nil, M.Wood)
end

-- A house from the street up to the platform.
local function houseBelow(t: Tool, size: Vector3, index: number)
	local wide, deep = size.X * 0.84, size.Z * 0.8
	local wall = vary(t, WALLS[index % 5 + 1])
	t.Put(V(wide, -FOOT - 2.4, deep), V(0, FOOT / 2 - 1.2, 0), wall, nil, M.Plaster)
	eachCorner(V(wide, 0, deep), 0, function(x, z)
		t.Round(V(0.95, -FOOT - 2.4, 0.95), V(x, FOOT / 2 - 1.2, z), WOOD, nil, M.Wood)
	end)
	for floor = 0, 1 do
		local y = -7 - floor * 10
		for side = -1, 1, 2 do
			Build.window(t, C(side * wide * 0.24, y, deep / 2) * BACK, math.min(wide * 0.2, 2.6), 3, if (floor + side + index) % 3 == 0 then PANE else GLASS)
		end
		Build.skirt(Brush.inside(t, C(0, y - 6, 0), 1), 0, size.X * 0.99, size.Z * 0.99, size.X * 0.08, 1.5, vary(t, ROOFS[(index + 1) % 4 + 1]))
	end
	Brush.crack(t, C(0, -10, deep / 2 + 0.03) * BACK, 2.6)
	-- Further down, a wide window with a cloth over it. Platforms are at different heights, so a
	-- door would float above the street.
	local cloth = CLOTH[index % 4 + 1]
	Build.window(t, C(0, -28, deep / 2) * BACK, math.min(wide * 0.5, 5), 3.6, PANE)
	for strip = -2, 2 do
		t.Put(V(1.3, 0.16, 2.6), C(strip * 1.3, -25, deep / 2 + 1.1) * A(0.4, 0, 0), vary(t, if strip % 2 == 0 then cloth else CREAM), nil, M.Fabric)
	end
	Brush.ivy(t, C(wide * 0.36, -24, deep / 2 + 0.2) * BACK, 2, 9)
end

local PLATFORMS: { (t: Tool, size: Vector3, index: number) -> () } = {
	-- A tiled rooftop.
	function(t, size, index)
		local roof = ROOFS[index % 3 + 1]
		for row = 0, 4 do
			t.Put(V(size.X * 0.98, 0.06, size.Z * 0.19), V(0, 0.02, (row - 2) * size.Z * 0.196), vary(t, roof), "Flat", M.ClayRoofTiles)
		end
		t.Put(V(size.X * 0.99, 0.7, size.Z * 0.99), V(0, -2.3, 0), roof:Lerp(BLACK, 0.35), nil, M.WoodPlanks)
		houseBelow(t, size, index)
	end,
	-- A terrace on round towers.
	function(t, size, index)
		planks(t, size, rgb(214, 178, 128))
		local wide = math.min(size.X, size.Z) * 0.8
		local count = if size.X > size.Z * 1.45 then 2 else 1
		for tower = 1, count do
			local x = if count == 1 then 0 else (tower - 1.5) * size.X * 0.48
			local across = if count == 1 then wide else math.min(wide, size.X * 0.42)
			t.Model("Taper", V(across * 1.18, 3, across * 1.18), C(x, -4, 0) * A(PI, 0, 0), WOOD, nil, M.WoodPlanks)
			t.Round(V(across, -FOOT - 4, across), V(x, FOOT / 2 - 2, 0), vary(t, WALLS[(index + tower) % 5 + 1]), nil, M.Plaster)
			for _, turn in { 0, 0.9, -0.9 } do
				porthole(t, C(x, -8.4, 0) * BACK, across, turn, math.min(across * 0.28, 2.2), CREAM)
			end
			for ring = 0, 1 do
				Build.ringRoof(t, C(x, -14 - ring * 10, 0), across + 2.6, across * 0.96, 1.8, vary(t, ROOFS[(index + ring) % 4 + 1]))
			end
		end
	end,
	-- A striped awning over a stall.
	function(t, size, index)
		local cloth = CLOTH[index % 4 + 1]
		for stripe = 0, 5 do
			local x = (stripe - 2.5) * size.X / 6
			local color = vary(t, if stripe % 2 == 0 then cloth else CREAM)
			t.Put(V(size.X / 6, 0.06, size.Z * 0.99), V(x, 0.02, 0), color, "Flat", M.Fabric)
			t.Oval(V(size.X / 6, 2.6, 0.18), V(x, -2, size.Z / 2 - 0.1), color, "Flat", M.Fabric) -- the frill
		end
		eachCorner(size, 0.8, function(x, z, corner)
			t.Round(V(0.75, 46, 0.75), C(x, -25, z) * A(0, 0, (corner % 2 - 0.5) * 0.012), vary(t, WOOD), nil, M.Wood)
		end)
		t.Put(V(size.X * 0.84, 0.5, size.Z * 0.66), V(0, -8, 0), PLANK, nil, M.WoodPlanks)
		Build.barrel(t, C(-size.X * 0.25, -7.8, 0), 0.9, PLANK)
		Build.crate(t, C(size.X * 0.2, -7.8, 0.2) * A(0, 0.3, 0), 0.9, PLANK)
		for pot = -1, 1 do -- jars from the kiln
			t.Oval(V(1.5, 2, 1.5), V(pot * 1.4, -6.8, size.Z * 0.2), vary(t, if pot == 0 then GLAZE else ROOFS[1]), nil, M.SmoothPlastic)
		end
		write(t.Put(V(size.X * 0.7, 2, 0.4), C(0, -9.4, size.Z * 0.34) * BACK, rgb(96, 62, 44), nil, M.Wood), SIGNS[index % #SIGNS + 1])
	end,
	-- The village's water tank.
	function(t, size, _)
		planks(t, size, rgb(196, 152, 98))
		local wide = math.min(size.X, size.Z) * 0.9
		t.Round(V(wide, 10, wide), V(0, -7.6, 0), vary(t, rgb(156, 106, 70)), nil, M.WoodPlanks)
		for _, y in { -4, -7.6, -11.2 } do
			t.Round(V(wide + 0.3, 0.6, wide + 0.3), V(0, y, 0), RUST, nil, M.CorrodedMetal)
		end
		eachCorner(size, 1, function(x, z)
			t.Round(V(0.85, 46, 0.85), V(x, -25, z), vary(t, WOOD), nil, M.Wood)
		end)
		local x, z = size.X / 2 - 1, size.Z / 2 - 1
		t.Put(V(size.X * 0.92, 0.6, size.Z * 0.92), V(0, -13, 0), WOOD, nil, M.WoodPlanks)
		bar(t, V(-x, -14, z), V(x, -26, z), 0.5, WOOD, nil, M.Wood)
		bar(t, V(x, -14, z), V(-x, -26, z), 0.5, WOOD, nil, M.Wood)
		local pipe = t.Round(V(1, 26, 1), V(wide * 0.3, -26, z * 0.6), METAL, nil, M.CorrodedMetal)
		WorldVfx.emit(pipe, { Texture = WorldVfx.Smoke, Color = FOAM, Size = 0.5, Grow = 1.5, Rate = 3, Life = 1.2, Speed = 3, Pull = V(0, -12, 0), Fade = 0.4, Direction = Enum.NormalId.Bottom })
		Brush.moss(t, C(-1, -3, wide / 2) * BACK, 3, LEAF)
	end,
	-- Builders' scaffolding.
	function(t, size, _)
		planks(t, size, rgb(206, 164, 110))
		eachCorner(size, 0.6, function(x, z, corner)
			t.Round(V(0.75, 46, 0.75), C(x, -25, z) * A((corner % 2 - 0.5) * 0.012, 0, 0), vary(t, WOOD), nil, M.Wood)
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
}

local function platform(t: Tool, size: Vector3, index: number)
	PLATFORMS[(index - 1) % #PLATFORMS + 1](t, size, index)
	-- A little flag on a back corner.
	local side = if index % 2 == 0 then 1 else -1
	local x, z = side * (size.X / 2 - 0.3), size.Z / 2 - 0.3
	t.Round(V(0.24, 4.4, 0.24), V(x, 2.2, z), WOOD, "Flat", M.Wood)
	t.Wedge(V(0.1, 1.2, 1.9), C(x - side * 1, 3.7, z) * A(0, side * PI / 2, 0), CLOTH[index % 4 + 1], "Flat", M.Fabric)
end

-- The faces in the cliff ------------------------------------------------------------------

local ROCK, SHADE, LIGHT = rgb(226, 178, 130), rgb(96, 66, 54), rgb(240, 200, 154)
local EYE, BLUSH = rgb(236, 216, 180), rgb(206, 128, 96)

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


-- Bright water in three sheets that overlap, with foam on them and at every bend.
local function waterfall(t: Tool, points: { Vector3 }, wide: number)
	for index = 1, #points - 1 do
		local from, to = points[index], points[index + 1]
		for strand = -1, 1 do
			local out = V(strand * wide * 0.24, 0, if strand == 0 then 0.6 else 0)
			local sheet = bar(t, from + out, to + out, wide * 0.56, rgb(150, 206, 232):Lerp(FOAM, if strand == 0 then 0.7 else 0.3), "Flat", M.SmoothPlastic)
			sheet.Transparency = 0.25 + math.abs(strand) * 0.12
		end
		local foam = t.Oval(V(wide * 1.15, 3, wide * 0.7), from, FOAM, "Flat", M.SmoothPlastic)
		foam.Transparency = 0.2
		WorldVfx.emit(foam, { Texture = WorldVfx.Smoke, Color = FOAM, Color2 = rgb(170, 214, 230), Size = 2.4, Grow = 1.4, Rate = 8, Life = (from - to).Magnitude / 40, Speed = 28, Pull = V(0, -14, 0), Fade = 0.4, Direction = Enum.NormalId.Bottom })
	end
end

-- The cliff: tall ribs of rock that overlap, with darker layers through all of them, and grass
-- on top. It bends round the end of the valley, and is highest behind the middle face.
local function cliff(t: Tool)
	local random = t.Random
	for index = -9, 9 do
		local x = index * 14
		local far = math.abs(x) / 126
		local top = 80 + 42 * math.exp(-(x / 36) ^ 2) - Land.ease(0.66, 1, far) * 38 + (index * 5 % 3 - 1) * 6
		local z = -152 + far * far * 58
		local wide = 34 + index * 7 % 3 * 5
		local color = vary(t, ROCK)
		local tall = top + 44
		t.Round(V(wide, tall, wide), C(x, top - tall / 2, z) * A(random:NextNumber(-0.02, 0.02), random:NextNumber(0, 6), random:NextNumber(-0.02, 0.02)), color, nil, M.Sandstone)
		-- Wider at the foot, in steps.
		for step, share in { 0.62, 0.36, 0.16 } do
			local high = tall * share + random:NextNumber(-4, 4)
			t.Round(V(wide + step * 5, high, wide + step * 5), V(x + random:NextNumber(-2, 2), -44 + high / 2, z + 1), vary(t, color), nil, M.Sandstone)
		end
		for layer = 0, 3 do -- layers of darker rock, at the same height everywhere
			local y = 4 + layer * 27 + math.sin(x * 0.03 + layer) * 3
			if y < top - 6 then
				t.Round(V(wide + 1.6, 3 + layer % 2 * 2, wide + 1.6), V(x, y, z), rgb(186, 122, 86), nil, M.Sandstone)
			end
		end
		t.Round(V(wide + 1.5, 3, wide + 1.5), V(x, top, z), GRASS, nil, M.Grass)
		for tuft = -1, 1 do
			local big = random:NextNumber(10, 16)
			t.Leaf(V(big * 1.3, big * 0.8, big), C(x + tuft * wide * 0.3, top + 0.5, z + wide * 0.36) * Brush.spin(t), vary(t, LEAF))
		end
		if index % 3 == 1 then
			Trees.leafy(Trees.Green)(Brush.inside(t, C(x, top, z) * Brush.spin(t), 1.9))
		end
	end
end

local function faces(t: Tool)
	cliff(t)
	-- Fallen rocks and trees at its foot.
	for index = -4, 4 do
		local size = t.Random:NextNumber(18, 30)
		t.Model("Boulder", V(size * 1.3, size, size), C(index * 26 + 8, -14, -94 + math.abs(index) * 6) * Brush.spin(t), vary(t, ROCK), nil, M.Sandstone)
		if index % 2 ~= 0 then
			Trees.leafy(Trees.Green)(Brush.inside(t, C(index * 23, -17, -78 + math.abs(index) * 5) * Brush.spin(t), 2.2))
		end
	end

	-- Nervous, in a pointed straw hat.
	local nervous, small = C(-70, 56, -102) * A(0.04, 0.3, 0.03), V(48, 54, 44)
	head(t, nervous, small, "Nervous")
	t.Model("Cone", V(66, 22, 62), nervous * C(0, 31, -2) * A(0.06, 0, 0.04), vary(t, LIGHT:Lerp(BLACK, 0.1)), nil, M.Sandstone)
	t.Round(V(66, 2.4, 62), nervous * C(0, 20, -2) * A(0.06, 0, 0.04), ROCK, nil, M.Sandstone)
	-- Laughing, with a crown of rays.
	local happy, big = C(2, 104, -120) * A(0.1, 0, 0), V(62, 68, 54)
	head(t, happy, big, "Happy")
	for ray = -4, 4 do
		local turn = happy * A(0, 0, -ray * 0.36)
		t.Model("Cone", V(12, 20 - math.abs(ray), 8), turn * C(0, 40 - math.abs(ray) * 0.7, -6), vary(t, LIGHT), nil, M.Sandstone)
	end
	-- Cheeky, with its hair in two buns.
	local cheeky = C(72, 54, -102) * A(0.02, -0.3, -0.05)
	head(t, cheeky, V(50, 54, 44), "Cheeky")
	for side = -1, 1, 2 do
		t.Oval(V(20, 19, 18), cheeky * C(side * 23, 25, -3), vary(t, ROCK), nil, M.Sandstone)
		t.Round(V(13, 3, 13), cheeky * C(side * 17, 19, -2) * A(0, 0, side * 0.8), vary(t, LIGHT), nil, M.Sandstone)
	end

	-- The waterfall out of its mouth, and a thin one from the top of the cliff.
	local lip = (cheeky * C(3, -16, 24)).Position
	local foot = V(lip.X - 2, -16, lip.Z + 9)
	waterfall(t, { lip, V(lip.X - 0.6, lip.Y - 8, lip.Z + 5), V(lip.X - 1.4, lip.Y - 26, lip.Z + 8), foot }, 11)
	waterfall(t, { V(-36, 88, -112), V(-36.4, 60, -109), V(-37, 20, -106), V(-37, -14, -103) }, 7)
	for _, spot in { foot, V(-37, -14, -101) } do
		local pool = t.Oval(V(26, 3, 18), spot, FOAM, "Flat", M.SmoothPlastic)
		pool.Transparency = 0.35
		WorldVfx.emit(pool, { Texture = WorldVfx.Smoke, Color = FOAM, Size = 5, Grow = 1.6, Rate = 5, Life = 3, Speed = 3, Spread = 50, Fade = 0.5 })
	end

	-- The fourth face, which isn't finished: one eye, a nose and chalk lines on a rough rock.
	local rough = C(121, 34, -78) * A(0, -0.7, 0)
	t.Model("Boulder", V(46, 52, 40), rough, vary(t, ROCK), nil, M.Sandstone)
	t.Oval(V(38, 42, 30), rough * C(0, 0, 6), LIGHT, nil, M.Sandstone)
	t.Oval(V(8, 8, 3), rough * C(-8, 6, 20), EYE, nil, M.Slate)
	t.Oval(V(3.6, 4, 2), rough * C(-7, 6, 21.4), SHADE, "Flat", M.Slate)
	t.Oval(V(6, 11, 6), rough * C(0, -1, 20), ROCK, nil, M.Sandstone)
	for _, x in { -14, 14 } do
		t.Round(V(1.4, 92, 1.4), rough * C(x * 1.6, -8, 24), vary(t, WOOD), nil, M.Wood)
	end
	for deck = 0, 3 do
		t.Put(V(48, 0.8, 5), rough * C(0, -26 + deck * 16, 25) * A(0, 0, t.Random:NextNumber(-0.02, 0.02)), vary(t, PLANK), nil, M.WoodPlanks)
		if deck < 3 then
			bar(t, (rough * C(-20, -26 + deck * 16, 27)).Position, (rough * C(20, -10 + deck * 16, 27)).Position, 0.8, WOOD, nil, M.Wood)
		end
	end
end

-- The Great Kiln: the village's hall, round like a stack of pots, with green glazed roofs.
local function greatKiln(t: Tool)
	local brick, plaster = rgb(196, 112, 76), rgb(232, 204, 156)
	local at = C(0, -26, -46)
	local floors = { { 58, 34, brick, M.Brick }, { 45, 13, plaster, M.Plaster }, { 33, 11, brick, M.Brick } }
	for floor, shape in floors do
		local wide, high = shape[1] :: number, shape[2] :: number
		t.Round(V(wide, high, wide), at * C(0, high / 2, 0), shape[3] :: Color3, nil, shape[4] :: Enum.Material)
		t.Round(V(wide + 1, 1.4, wide + 1), at * C(0, high - 2.6, 0), CREAM, nil, M.Concrete)
		t.Round(V(wide + 0.2, 1.8, wide + 0.2), at * C(0, high - 1, 0), (shape[3] :: Color3):Lerp(BLACK, 0.4), "Flat", M.Plaster)
		local windows = if floor == 1 then 0 else 4
		for index = -windows, windows do
			local place = at * A(0, PI + index * 0.34, 0) * C(0, high * 0.46, -wide / 2)
			t.Put(V(3.4, 5.4, 0.9), place, WOOD, nil, M.Wood)
			t.Put(V(2.4, 4.4, 1.2), place, if (index + floor) % 3 == 0 then PANE else GLASS, if (index + floor) % 3 == 0 then "Glow" else "Flat", M.SmoothPlastic)
			t.Round(V(3.4, 1.1, 3.4), place * C(0, 2.7, 0) * A(PI / 2, 0, 0), WOOD, nil, M.Wood)
		end
		at *= C(0, high, 0)
		local above = floors[floor + 1]
		if above then
			Build.ringRoof(t, at * C(0, -0.6, 0), wide + 11, above[1] :: number, 5.4, GLAZE)
			for rib = 0, 17 do -- rounded tiles down the roof
				local turn = at * A(0, rib * PI / 9, 0)
				bar(t, (turn * C(0, -0.3, wide / 2 + 5.4)).Position, (turn * C(0, 4.9, (above[1] :: number) / 2 + 0.2)).Position, 0.7, GLAZE:Lerp(BLACK, 0.25), nil, M.Slate)
			end
		end
	end
	-- The top: a wide glazed roof, and the chimney like the neck of a jar.
	Build.cone(t, at, 43, 14, GLAZE)
	for rib = 0, 17 do
		local turn = at * A(0, rib * PI / 9, 0)
		bar(t, (turn * C(0, 0.2, 21.3)).Position, (turn * C(0, 9.4, 7)).Position, 0.7, GLAZE:Lerp(BLACK, 0.25), nil, M.Slate)
	end
	local neck = at * C(0, 8, 0)
	Kit.lathe(t, neck * C(0, 9, 0), { { 13, 0 }, { 9.6, -2 }, { 11, -5 }, { 17, -9 } }, 3, function(ring)
		return if ring == 2 or ring == 6 then GOLD else brick, if ring == 2 or ring == 6 then M.Metal else M.Brick
	end)
	local mouth = t.Round(V(10, 0.6, 10), neck * C(0, 9, 0), rgb(255, 140, 60), "Glow")
	WorldVfx.emit(mouth, { Texture = WorldVfx.Smoke, Color = rgb(244, 236, 226), Size = 3.4, Grow = 3, Rate = 2, Life = 7, Speed = 5, Spread = 8, Pull = V(3.2, 0, 1), Fade = 0.6 })
	-- Its sign: three stacked stones.
	local sign = at * C(0, 3, 19.4) * A(-0.3, 0, 0)
	t.Round(V(11.4, 1.4, 11.4), sign * A(PI / 2, 0, 0), GOLD, nil, M.Metal)
	t.Round(V(9.8, 1.8, 9.8), sign * A(PI / 2, 0, 0), CREAM, "Flat", M.Plaster)
	for stone, shape in { V(6, 2.6, 1), V(4.4, 2.2, 1), V(2.8, 1.8, 1) } do
		t.Oval(shape, sign * C((stone - 2) * 0.4, -4.6 + stone * 2.2, 1), rgb(150, 66, 48), "Flat", M.Slate)
	end
	-- Two smaller kilns beside it.
	for side = -1, 1, 2 do
		local small = C(side * 38, -34, -34)
		t.Round(V(20, 36, 20), small * C(0, 18, 0), vary(t, plaster), nil, M.Plaster)
		for _, turn in { 0, 0.7, -0.7 } do
			porthole(t, small * C(0, 30, 0) * BACK, 20, turn, 3.2, WOOD)
		end
		Build.ringRoof(t, small * C(0, 24, 0), 26, 20, 3, GLAZE)
		t.Round(V(21.4, 1.4, 21.4), small * C(0, 36, 0), brick, nil, M.Brick)
		t.Oval(V(20, 17, 20), small * C(0, 36.4, 0), brick, nil, M.Brick)
		t.Round(V(4, 5, 4), small * C(0, 45.6, 0), brick:Lerp(BLACK, 0.15), nil, M.Brick)
		smoke(t, small * C(0, 48.4, 0))
	end
	-- The stairs, and a round door.
	for step = 0, 7 do
		t.Put(V(20 - step * 0.5, 1.6, 3), V(0, -15 + step * 1.6, -7 - step * 1.5), vary(t, STONE), nil, M.Slate)
	end
	local door = C(0, 1, -16.6)
	t.Round(V(13.6, 1.6, 13.6), door * A(PI / 2, 0, 0), CREAM, nil, M.Concrete)
	t.Round(V(11, 2, 11), door * A(PI / 2, 0, 0), rgb(46, 96, 112), nil, M.WoodPlanks)
	t.Put(V(0.5, 11, 2.3), door, GOLD, "Flat", M.Metal)
	for side = -1, 1, 2 do
		t.Oval(V(1.2, 1.2, 2.8), door * C(side * 1.6, 0, 0), GOLD, "Flat", M.Metal)
		Build.paperLantern(t, C(side * 9.6, 5.6, -14.6), 1.8, Build.Paper)
		Trees.leafy(Trees.Green)(Brush.inside(t, C(side * 24, -16, -8), 1.5))
	end
	Brush.ivy(t, C(-16, 0.4, -21.4) * A(0, PI + 0.6, 0), 6, 12)
	Brush.moss(t, C(11, 2, -15) * BACK, 7, LEAF)
	Brush.bricks(t, C(16, -6, -21.6) * A(0, PI - 0.6, 0), 4)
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

local function canalAt(along: number): number
	return 13 + math.sin(along * 0.04) * 1.5
end

-- A flat street with a canal beside it, between green hills, and a terrace for the kiln.
local function ground(x: number, along: number, past: number): number
	local height = STREET + Land.ease(35, 54, math.abs(x)) * (22 + math.noise(x * 0.045, along * 0.03, 2) * 20)
	if along < 400 and past < 6 then
		height -= (1 - Land.ease(3, 5.5, math.abs(x - canalAt(along)))) * 7
	end
	local hill = Land.ease(8, 34, past) * (1 - Land.ease(100, 145, past)) * (1 - Land.ease(48, 68, math.abs(x)))
	return height + (-17 - height) * hill
end

local function hut(t: Tool, at: CFrame, index: number)
	local wide, tall = t.Random:NextNumber(9, 13), t.Random:NextNumber(12, 20)
	t.Round(V(wide, tall + 14, wide), at * C(0, tall / 2 - 7, 0), vary(t, WALLS[index % 5 + 1]), nil, M.Plaster)
	t.Round(V(wide + 0.2, 2.4, wide + 0.2), at * C(0, tall * 0.62, 0), GLASS, "Flat", M.SmoothPlastic)
	if index % 2 == 0 then
		Build.ringRoof(t, at * C(0, tall * 0.4, 0), wide + 4, wide, 2, ROOFS[(index + 1) % 4 + 1])
	end
	Build.cone(t, at * C(0, tall, 0), wide + 4.4, 5, vary(t, ROOFS[index % 4 + 1]))
end

-- What stands in the street and on the hills.
local function plants(t: Tool, heightAt: (x: number, along: number) -> number, length: number)
	local random = t.Random
	local designs = { Trees.leafy(Trees.Green), Trees.leafy(Trees.Green), Trees.leafy(Trees.Pink) }
	for index = 1, 14 do
		local flip = if index % 2 == 0 then 1 else -1
		local x, along = flip * random:NextNumber(41, 56), 34 + index / 14 * (length + 6)
		local at = C(x, heightAt(x, along) - 0.6, -along)
		if index % 7 < 3 then
			hut(t, at * A(0, random:NextNumber(0, 6), 0), index)
		else
			designs[index % 3 + 1](Brush.inside(t, at * Brush.spin(t), random:NextNumber(1.2, 1.8)))
		end
	end
	for index = 1, 26 do
		local flip = if index % 2 == 0 then 1 else -1
		local x, along = flip * random:NextNumber(34, 56), random:NextNumber(34, length + 30)
		local size = random:NextNumber(3, 6)
		local at = C(x, heightAt(x, along), -along)
		if index % 4 == 0 then
			Brush.rock(t, at, V(size * 1.5, size * 1.1, size * 1.3), STONE)
		else
			t.Leaf(V(size * 1.3, size, size * 1.2), at * C(0, size * 0.2, 0) * Brush.spin(t), vary(t, LEAF))
		end
	end

	-- The street: worn paving, stone edges along the canal, bridges, carts and trees.
	local finish = length - 6
	for along = 40, finish, 5 do
		local x = -4 + random:NextNumber(-6, 6)
		local size = random:NextNumber(2.4, 4.4)
		t.Round(V(size * 1.3, 0.5, size), C(x, STREET + 0.05, -along) * A(0, random:NextNumber(0, 6), 0), vary(t, STONE), "Flat", M.Slate)
	end
	local from = 38
	while from < finish do
		local to = math.min(from + 9, finish)
		for flip = -1, 1, 2 do
			local a = V(canalAt(from) + flip * 5.2, STREET + 0.1, -from)
			local b = V(canalAt(to) + flip * 5.2, STREET + 0.1, -to)
			t.Put(V(1.5, 1.8, (b - a).Magnitude + 0.2), CFrame.lookAt((a + b) / 2, b), vary(t, STONE), nil, M.Slate)
		end
		from = to
	end
	for bridge = 1, 3 do
		local along = 40 + bridge * (length - 40) / 4
		Build.bridge(Brush.inside(t, C(canalAt(along), STREET + 0.6, -along) * A(0, PI / 2, 0), 1), 13, 4.4, 1.6)
	end
	for index = 1, 5 do
		local along = 40 + index * (length - 46) / 5.4
		Trees.leafy(if index % 2 == 0 then Trees.Pink else Trees.Green)(Brush.inside(t, C(5.4, STREET, -along) * Brush.spin(t), 0.9))
		local cart = C(-12, STREET, -along - 8) * A(0, random:NextNumber(-0.4, 0.4), 0)
		if index % 2 == 0 then
			t.Put(V(6, 0.6, 3.4), cart * C(0, 2.2, 0), vary(t, PLANK), nil, M.WoodPlanks)
			for flip = -1, 1, 2 do
				t.Round(V(3.4, 0.5, 3.4), cart * C(0.6, 1.7, flip * 2) * A(PI / 2, 0, 0), WOOD, nil, M.Wood)
				t.Oval(V(2, 2.4, 2), cart * C(flip * 1.5, 3.6, 0), vary(t, if flip > 0 then GLAZE else ROOFS[1]), nil, M.SmoothPlastic)
			end
		else
			Build.barrel(t, cart, 1.5, PLANK)
			Build.crate(t, cart * C(3.4, 0, 0.4), 1.3, PLANK)
		end
		-- Lanterns across the street, below the course.
		local line = Build.hang(V(-17, STREET + 19, -along - 3), V(18, STREET + 19, -along - 3), 1.6, 6)
		for piece = 1, 6 do
			bar(t, line[piece], line[piece + 1], 0.2, ROPE, "Flat", M.Fabric)
			if piece > 1 then
				local lamp = line[piece] - V(0, 1.3, 0)
				t.Oval(V(1.9, 2.1, 1.9), lamp, if piece % 2 == 0 then LAMP else LAMP2, nil, M.Fabric)
				t.Round(V(0.9, 2.4, 0.9), lamp, WOOD, "Flat", M.Wood)
			end
		end
	end
	waterWheel(t, C(19.4, STREET + 2.4, -length * 0.62) * A(0, PI / 2, 0))
end

-- Its front looks along +Z, at the players. The safe zone's platform ends at 9.
local function valley(t: Tool)
	local random = t.Random
	for index = 0, 4 do
		local flip = if index % 2 == 0 then 1 else -1
		kite(t, C(flip * random:NextNumber(24, 36), 40 + index * 5, 10 + index * 30) * A(0, flip * 0.3, flip * 0.2), index)
	end
	-- Birds circling over the village.
	for bird = 0, 4 do
		local middle = V(0, 58 + bird * 3, 40)
		local at = C(middle) * A(0, bird * 1.26, 0) * C(34 + bird * 3, 0, 0)
		local parts: { BasePart } = { t.Oval(V(0.7, 0.6, 2.2), at, CREAM, "Flat", M.SmoothPlastic) }
		for flip = -1, 1, 2 do
			table.insert(parts, t.Oval(V(3, 0.2, 1), at * A(0, flip * 0.25, flip * 0.45) * C(flip * 1.4, 0, 0), CREAM, "Flat", M.SmoothPlastic))
		end
		WorldVfx.spin(parts, parts[1].CFrame.Position - (at.Position - middle), Vector3.yAxis, -0.35)
	end
	greatKiln(t)
	faces(t)
end

local world: Kit.World = {
	Name = "IWAGAO VILLAGE",
	Step = rgb(196, 152, 104),
	Platform = platform,
	Arch = arch,
	Side = side,
	Finale = valley,
	Ground = ground,
	Cover = function(x, along, height, slope)
		if height < STREET - 3 then
			return M.Ground, M.Rock -- the bed of the canal, and the banks of the sea
		elseif math.abs(x) < 20 and height < STREET + 1 then
			return if x > canalAt(along) - 8.5 then M.Grass else M.Limestone, M.Ground
		end
		return if slope > 1.35 then M.Rock else M.Grass, M.Rock
	end,
	Water = function(x, along, past)
		return if along > 30 and past < 6 and math.abs(x - canalAt(along)) < 5 then STREET - 1.6 else nil
	end,
	Plants = plants,
	OwnOnly = true,
	Glow = GOLD,
	Air = {
		{ Texture = WorldVfx.Square, Flutter = true, Color = LEAF, Color2 = CLOTH[2], Size = 0.4, Rate = 4, Life = 8, Speed = 2, Spread = 60, Pull = V(0.6, -0.5, 0), Turn = 140 },
		{ Texture = WorldVfx.Star, Color = rgb(255, 245, 190), Size = 0.6, Rate = 5, Life = 5, Speed = 1.2, Spread = 180, Light = 1 },
	},
}

return world
