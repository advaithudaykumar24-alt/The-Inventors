--!strict
-- Oddwick: a little old town at midnight where nothing stands up straight. Timber houses lean on
-- each other, the lamps bend down to look, and the clock has thirteen hours. An original design.

local Brush = require(script.Parent.Parent.Decorations.Brush)
local Build = require(script.Parent.Parent.Decorations.Build)
local Kit = require(script.Parent.Kit)
local Land = require(script.Parent.Parent.Land)
local Trees = require(script.Parent.Parent.Decorations.Trees)
local WorldVfx = require(script.Parent.Parent.WorldVfx)

type Tool = Kit.Tool

local V, C, A, rgb = Vector3.new, CFrame.new, CFrame.Angles, Color3.fromRGB
local PI = math.pi
local BLACK, WHITE = Color3.new(0, 0, 0), Color3.new(1, 1, 1)
local M = Enum.Material
local vary, bar, topOf, ring = Brush.vary, Brush.bar, Kit.topOf, Kit.ring
local ARCH_SIDE, ARCH_TOP = Kit.ARCH_SIDE, Kit.ARCH_TOP

local ROOFS = { rgb(84, 72, 128), rgb(58, 96, 112), rgb(132, 66, 92) }
local WALLS = { rgb(196, 176, 198), rgb(214, 188, 146), rgb(154, 182, 184) }
local TIMBER, IRON = rgb(70, 54, 56), rgb(52, 50, 66)
local WINDOW, STONE = rgb(238, 172, 100), rgb(116, 112, 130)
local BRICK, PAPER = rgb(152, 86, 78), rgb(228, 214, 184)
local PINK, MINT = rgb(222, 84, 140), rgb(96, 196, 184)
local HEDGE = rgb(66, 104, 88)

-- A window with a sill and, sometimes, a shutter that hangs loose.
local function window(t: Tool, at: CFrame, width: number, height: number, shutter: boolean?)
	Build.window(t, at, width, height, WINDOW, true)
	t.Put(V(width + 1.1, 0.3, 0.8), at * C(0, -height / 2 - 0.4, -0.3), TIMBER, "Flat", M.Wood)
	if shutter then
		for side = -1, 1, 2 do
			t.Put(V(width * 0.42, height + 0.3, 0.2), at * C(side * (width * 0.78 + 0.3), if side > 0 then -0.2 else 0, -0.2) * A(0, 0, if side > 0 then 0.14 else 0), vary(t, MINT:Lerp(TIMBER, 0.35)), "Flat", M.WoodPlanks)
		end
	end
end

local function flowerBox(t: Tool, at: CFrame, width: number, index: number)
	t.Put(V(width, 0.7, 0.9), at, vary(t, TIMBER:Lerp(WHITE, 0.15)), "Flat", M.WoodPlanks)
	for flower = -1, 1 do
		t.Leaf(V(width * 0.42, 0.9, 1), at * C(flower * width * 0.3, 0.5, -0.1), vary(t, if (flower + index) % 2 == 0 then PINK else HEDGE))
	end
end

-- A steep pointed roof with two sides. at is the middle of its bottom, and its ridge is along X.
local function gable(t: Tool, at: CFrame, wide: number, deep: number, rise: number, color: Color3)
	local inner = Brush.inside(t, at, 1)
	Build.gable(inner, 0, wide, deep, rise, color, M.RoofShingles)
	for side = -1, 1, 2 do -- the wall under each end
		for half = 0, 1 do
			t.Wedge(V(0.6, rise * 0.8, deep * 0.4), at * C(side * (wide / 2 - 1.1), rise * 0.4, 0) * A(0, half * PI, 0) * C(0, 0, -deep * 0.2), WALLS[2], nil, M.Plaster)
		end
	end
end

-- Iron lamps that bend over. at is the foot, and it bends towards -Z.
local function lamp(t: Tool, at: CFrame, height: number, reach: number): Part
	t.Round(V(1.9, 0.8, 1.9), at * C(0, 0.3, 0), IRON, nil, M.Metal)
	t.Round(V(1.2, 1.6, 1.2), at * C(0, 1.2, 0), IRON, nil, M.Metal)
	local before = at.Position
	for step = 1, 7 do
		local share = step / 7
		local bend = math.sin(share ^ 2 * PI * 0.62)
		local point = (at * C(math.sin(share * 5) * 0.3, height * math.sin(share * PI * 0.56), -reach * (if share > 0.4 then bend else bend * 0.6))).Position
		bar(t, before, point, 0.75 - share * 0.25, IRON, nil, M.Metal)
		before = point
	end
	t.Round(V(2.5, 0.35, 2.5), C(before) * C(0, -0.3, 0), IRON, "Flat", M.Metal)
	t.Oval(V(2, 1.4, 2), C(before) * C(0, -0.2, 0), IRON, "Flat", M.Metal)
	local light = t.Oval(V(1.7, 2, 1.7), C(before) * C(0, -1.4, 0), WINDOW, "Glow")
	return light
end

-- Houses ----------------------------------------------------------------------------------

local function crookedHouse(t: Tool, index: number)
	local lean = if index % 2 == 0 then 0.075 else -0.075
	-- A tall cellar of stone, down to the street.
	t.Put(V(16, 40, 14), C(0, -23, 0) * A(0, 0, lean * -0.3), vary(t, STONE), nil, M.Cobblestone)
	t.Put(V(20, 1, 17), V(0, -3.5, 0), STONE:Lerp(WHITE, 0.1), nil, M.Slate)
	for side = -1, 1, 2 do
		bar(t, V(side * 7.6, -14, -6), V(side * 9.4, -4, -8), 0.9, TIMBER, nil, M.Wood) -- beams that hold it up
		window(t, C(side * 4, -20, -7.1), 2.2, 3)
	end
	Brush.ivy(t, C(-5.6, -6, -7.2), 4, 14, HEDGE)
	local at = C(0, -3, 0)
	local floors = 2 + index % 2
	for floor = 1, floors do
		local width, depth = 11 + floor * 1.6, 11 + floor -- each floor is wider than the one below
		at *= A(0, 0, if floor % 2 == 0 then -lean * 1.8 else lean)
		Build.storey(t, at, width, 9, depth, vary(t, WALLS[(index + floor) % 3 + 1]), TIMBER)
		for side = -1, 1, 2 do
			bar(t, (at * C(side * width * 0.46, 0.8, -depth / 2)).Position, (at * C(side * width * 0.3, 8.4, -depth / 2)).Position, 0.55, TIMBER, nil, M.Wood)
			if floor > 1 or side > 0 then
				local spot = at * C(side * 2.8, 5, -depth / 2 - 0.1) * A(0, 0, side * 0.07)
				window(t, spot, 2.4, 3.2, floor == 2 and side > 0)
				if (floor + side) % 2 == 0 then
					flowerBox(t, spot * C(0, -2.5, -0.6), 3.4, index)
				end
			end
			window(t, at * C(side * (width / 2 + 0.05), 5, 0) * A(0, side * -PI / 2, 0), 2.2, 3)
		end
		if floor == 1 then
			local door = at * C(-3, 2.8, -depth / 2 - 0.1)
			t.Put(V(3.6, 5.6, 0.4), door, TIMBER, "Flat", M.Wood)
			t.Put(V(2.8, 4.6, 0.6), door * C(0, -0.4, 0), vary(t, ROOFS[(index + 1) % 3 + 1]), "Flat", M.WoodPlanks)
			t.Oval(V(2.8, 2, 0.6), door * C(0, 1.9, 0), vary(t, ROOFS[(index + 1) % 3 + 1]), "Flat", M.WoodPlanks)
			t.Oval(V(0.4, 0.4, 0.4), door * C(0.9, -0.4, -0.4), Build.Brass, "Flat", M.Metal)
		else
			Brush.bricks(t, at * C(width * 0.12, 1.8, -depth / 2), 1.8)
			Brush.crack(t, at * C(-width * 0.05, 6.6, -depth / 2 - 0.03), 2.2)
		end
		at *= C(0, 9.2, 0)
	end
	local roof = ROOFS[index % 3 + 1]
	gable(t, at, 19, 18, 11, vary(t, roof))
	local dormer = at * C(-1, 3.4, -5.8)
	t.Put(V(4, 4.4, 5), dormer * C(0, 0, 1), vary(t, WALLS[index % 3 + 1]), nil, M.Plaster)
	gable(t, dormer * C(0, 2.2, 0.6) * A(0, PI / 2, 0), 6, 5.6, 3, roof:Lerp(WHITE, 0.08))
	window(t, dormer * C(0, 0, -1.6), 1.8, 2.2)
	local chimney = at * C(5.5, 6, 3) * A(0, 0, -lean * 2.4)
	t.Round(V(2.2, 10, 2.2), chimney, BRICK, nil, M.Brick)
	local pot = t.Round(V(2.9, 0.8, 2.9), chimney * C(0, 5, 0), STONE, nil, M.Slate)
	t.Round(V(1.3, 1.6, 1.3), chimney * C(0, 6, 0), rgb(176, 98, 74), nil, M.Slate)
	WorldVfx.emit(pot, { Texture = WorldVfx.Smoke, Color = rgb(190, 170, 220), Size = 1.6, Grow = 3, Rate = 2, Life = 5, Speed = 4, Spread = 8, Pull = V(0.8, 0, 0), Fade = 0.5, Turn = 30 })
	-- A street lamp on a stone post, bending over the course, with moths.
	t.Round(V(3, 34, 3), V(8.4, -20, -9), vary(t, STONE), nil, M.Cobblestone)
	local light = lamp(t, C(8.4, -3, -9), 14, 5)
	WorldVfx.light(light, WINDOW, 14, 0.4)
	WorldVfx.shaft(light, V(0, -0.5, 0), V(0, -9, 0), WINDOW, 1, 7)
	WorldVfx.emit(light, { Texture = WorldVfx.Star, Color = WINDOW, Size = 0.5, Rate = 3, Life = 2, Speed = 2, Spread = 180, Light = 1 })
end

-- A clock tower with thirteen hours and one hand too many.
local function wrongClock(t: Tool)
	local at = C(0, -44, -14) * A(0, 0, 0.02)
	t.Put(V(22, 34, 20), at * C(0, 14, 0), vary(t, STONE), nil, M.Cobblestone)
	t.Put(V(24, 1.4, 22), at * C(0, 31, 0), STONE:Lerp(WHITE, 0.12), nil, M.Slate)
	at *= C(0, 31.6, 0)
	for floor = 0, 2 do
		at *= A(0, 0, ({ 0.03, -0.06, 0.05 })[floor + 1])
		local wide = 17 + floor * 0.9
		Build.storey(t, at, wide, 13, 15, vary(t, WALLS[floor % 3 + 1]), TIMBER)
		for side = -1, 1, 2 do
			window(t, at * C(side * wide * 0.24, 7, 7.6) * A(0, PI, 0), 3, 4.4, floor == 1)
			bar(t, (at * C(side * wide * 0.47, 1, 7.6)).Position, (at * C(side * wide * 0.1, 12.4, 7.6)).Position, 0.7, TIMBER, nil, M.Wood)
			bar(t, (at * C(side * wide * 0.5, 9, 7.6)).Position, (at * C(side * (wide * 0.5 + 2.2), 12.8, 7.6)).Position, 0.7, TIMBER, nil, M.Wood)
		end
		at *= C(0, 13, 0)
		Build.skirt(Brush.inside(t, at, 1), -0.4, wide + 5, 20, 2.6, 1.8, ROOFS[2])
	end
	Brush.ivy(t, at * C(7, -20, 7.7) * A(0, PI, 0), 4, 26, HEDGE)
	-- The head of the tower, with the clock.
	at *= A(0, 0, -0.07)
	Build.storey(t, at, 24, 23, 17, ROOFS[1]:Lerp(STONE, 0.4), TIMBER)
	local face = at * C(0, 11.4, 8.8)
	t.Round(V(21.6, 1, 21.6), face * A(PI / 2, 0, 0), Build.Brass, nil, M.Metal)
	t.Round(V(20, 1.2, 20), face * A(PI / 2, 0, 0), TIMBER, nil, M.Wood)
	local dial = t.Round(V(18.6, 1.4, 18.6), face * A(PI / 2, 0, 0), WINDOW:Lerp(BLACK, 0.1), "Glow")
	ring(t, face * C(0, 0, 0.7), 7.6, 13, V(0.8, 1.8, 0.4), IRON, "Flat")
	ring(t, face * C(0, 0, 0.7), 5.2, 26, V(1.3, 0.16, 0.3), IRON, "Flat")
	Brush.crack(t, face * C(-4, 3, 0.75) * A(0, PI, 0), 5, IRON)
	for hand = 0, 2 do
		local reach = 5 + hand * 1.2
		local turn = face * A(0, 0, hand * 2.2 + 0.5)
		local color = if hand == 2 then PINK else IRON
		local pointer = t.Put(V(0.7, reach, 0.35), turn * C(0, reach / 2, 0.9 + hand * 0.12), color, "Flat", M.Metal)
		local tip = t.Oval(V(1.7, 2.2, 0.4), turn * C(0, reach, 0.9 + hand * 0.12), color, "Flat", M.Metal)
		WorldVfx.spin({ pointer, tip }, dial.Position, face.LookVector * -1, ({ -0.15, 0.6, -1.4 })[hand + 1])
	end
	t.Oval(V(1.8, 1.8, 1), face * C(0, 0, 1.2), Build.Brass, nil, M.Metal)
	-- A tall, bent roof.
	local top = at * C(0, 23, 0)
	Build.skirt(Brush.inside(t, top, 1), 0, 31, 24, 7, 5, ROOFS[3])
	Build.hipRoof(Brush.inside(t, top * C(0, 4.6, 0) * A(0.03, 0, 0.05), 1), 0, 17.4, 11, 19, ROOFS[3])
	local point = top * C(-1, 25, 0.8)
	t.Round(V(0.5, 8, 0.5), point * C(0, 1, 0), IRON, nil, M.Metal)
	local moon = t.Oval(V(3.4, 3.4, 1), point * C(0, 6, 0), WINDOW, "Glow") -- a weather vane, shaped like the moon
	local bite = t.Oval(V(2.6, 2.6, 1.2), point * C(0.9, 6.4, 0), IRON, "Flat", M.Metal)
	WorldVfx.spin({ moon, bite }, moon.Position, Vector3.yAxis, 0.6)
	WorldVfx.light(dial, WINDOW, 45, 0.6)
	WorldVfx.emit(dial, { Texture = WorldVfx.Star, Color = WINDOW, Color2 = PINK, Size = 1.6, Grow = 0, Rate = 7, Life = 3, Speed = 4, Spread = 180, Light = 1 })
	for side = -1, 1, 2 do
		crookedHouse(Brush.inside(t, C(side * 24, -8, -8) * A(0, PI + side * 0.2, 0), 0.9), side + 2)
		crookedHouse(Brush.inside(t, C(side * 45, -10, -22) * A(0, PI + side * 0.4, 0), 0.9), side + 3)
	end
end

-- The course ------------------------------------------------------------------------------

-- The roof of a tilting house. Platforms with a turning bar are clocks, and the ones that vanish
-- are open books that hang in the air.
local function rooftop(t: Tool, size: Vector3, index: number, kind: string?)
	local roof = ROOFS[index % 3 + 1]
	if kind == "Vanish" then
		t.Put(V(size.X * 0.99, 0.5, size.Z * 0.99), V(0, -2.3, 0), roof, nil, M.Leather)
		t.Round(V(1.6, size.Z * 0.98, 1.6), C(0, -2.4, 0) * A(PI / 2, 0, 0), roof:Lerp(BLACK, 0.25), nil, M.Leather)
		t.Put(V(0.25, 0.06, size.Z), V(0, 0.03, 0), rgb(168, 146, 120), "Flat", M.Leather)
		for side = -1, 1, 2 do
			t.Put(V(size.X * 0.46, 0.06, size.Z * 0.94), V(side * size.X * 0.245, 0.02, 0), PAPER, "Flat", M.Limestone)
			for line = -2, 2 do
				t.Put(V(size.X * (0.34 - line % 2 * 0.06), 0.06, 0.22), V(side * size.X * 0.245, 0.05, line * size.Z * 0.15), IRON:Lerp(PAPER, 0.25), "Flat", M.SmoothPlastic)
			end
			for corner = -1, 1, 2 do
				t.Oval(V(0.9, 0.7, 0.9), V(side * (size.X / 2 - 0.4), -2.3, corner * (size.Z / 2 - 0.4)), Build.Brass, "Flat", M.Metal)
			end
		end
		t.Put(V(0.7, 4, 0.12), V(size.X * 0.1, -4, size.Z * 0.46), PINK, "Flat", M.Fabric) -- a ribbon to mark the page
		return
	end
	-- The house below, with lit windows on the side players see.
	local at = C(0, -2, 0)
	local lean = if index % 2 == 0 then 0.045 else -0.045
	t.Put(V(size.X * 0.99, 0.7, size.Z * 0.99), at * C(0, -0.35, 0), roof:Lerp(BLACK, 0.25), nil, M.WoodPlanks)
	for floor = 0, 1 do
		at *= A(0, 0, if floor == 0 then lean else -lean * 1.6)
		local share = 0.88 - floor * 0.13
		local wide, deep = size.X * share, size.Z * share
		Build.storey(t, at * C(0, -8, 0), wide, 7.6, deep, vary(t, WALLS[(index + floor) % 3 + 1]), TIMBER)
		for side = -1, 1, 2 do
			Build.window(t, at * C(side * size.X * 0.2, -4, deep / 2) * A(0, PI, 0), size.X * 0.17, 2.6, WINDOW, true)
		end
		Build.window(t, at * C(wide / 2, -4, 0) * A(0, -PI / 2, 0), 1.6, 2.6, WINDOW, true)
		at *= C(0, -8, 0)
	end
	t.Put(V(size.X * 0.6, 30, size.Z * 0.6), at * C(0, -15, 0), vary(t, STONE), nil, M.Cobblestone)
	Brush.moss(t, at * C(0, 0, size.Z * 0.34) * A(0, PI, 0), size.X * 0.6, HEDGE)
	if kind == "Spinner" then
		-- A clock face, so the turning bar looks like its hand.
		local wide = math.min(size.X, size.Z) * 0.96
		t.Put(V(size.X * 0.99, 0.04, size.Z * 0.99), V(0, 0.01, 0), vary(t, TIMBER:Lerp(WHITE, 0.2)), "Flat", M.WoodPlanks)
		t.Round(V(wide, 0.06, wide), V(0, 0.03, 0), Build.Brass, "Flat", M.Metal)
		t.Round(V(wide * 0.93, 0.06, wide * 0.93), V(0, 0.05, 0), PAPER, "Flat", M.Limestone)
		for hour = 1, 13 do
			t.Put(V(0.35, 0.06, 1.3), A(0, hour / 13 * 2 * PI, 0) * C(0, 0.08, wide * 0.465 - 0.9), IRON, "Flat", M.SmoothPlastic)
		end
		return
	end
	-- Rows of tiles, and a crooked chimney on a back corner.
	for row = 0, 4 do
		t.Put(V(size.X * 0.98, 0.06, size.Z * 0.188), V(0, 0.02, (row - 2) * size.Z * 0.196), vary(t, roof:Lerp(WHITE, 0.08)), "Flat", M.RoofShingles)
	end
	local side = if index % 2 == 0 then 1 else -1
	local chimney = C(side * (size.X / 2 - 0.6), 0, size.Z / 2 - 0.6) * A(0, 0, side * -0.1)
	t.Round(V(1.1, 3, 1.1), chimney * C(0, 1.5, 0), BRICK, "Flat", M.Brick)
	t.Round(V(1.5, 0.35, 1.5), chimney * C(0, 3.1, 0), STONE, "Flat", M.Slate)
	t.Oval(V(0.8, 0.5, 0.8), chimney * C(0, 3.3, 0), WINDOW, "Glow")
end

-- Two bent street lamps, with washing and lights strung between them.
local function lampArch(t: Tool, index: number)
	for side = -1, 1, 2 do
		local foot = C(side * (ARCH_SIDE + 2), -4, 0)
		t.Round(V(5, 40, 5), foot * C(0, -20, 0), vary(t, STONE), nil, M.Cobblestone)
		t.Round(V(6, 1, 6), foot, STONE:Lerp(WHITE, 0.1), nil, M.Slate)
		Brush.moss(t, foot * C(0, 0.4, -2.6), 4, HEDGE)
		local light = lamp(t, foot * A(0, side * PI / 2, 0), ARCH_TOP + 7, 6)
		WorldVfx.light(light, WINDOW, 16, 0.4)
		WorldVfx.shaft(light, V(0, -0.8, 0), V(0, -20, 0), WINDOW, 1.5, 12)
	end
	local colors = { PINK, WINDOW, MINT, ROOFS[1]:Lerp(WHITE, 0.3) }
	local before: Vector3? = nil
	for hang = -4, 4 do
		local point = V(hang * 3.6, ARCH_TOP + 2.6 - (16 - hang * hang) * 0.13, 0)
		if before then
			bar(t, before, point, 0.15, IRON, "Flat", M.Fabric)
		end
		before = point
		if math.abs(hang) < 4 and hang ~= index - 1 then -- one has blown away
			local at = C(point - V(0, 1, 0)) * A(0, 0, hang * 0.06)
			local cloth = t.Put(V(1.7, 2, 0.14), at, vary(t, colors[(hang + index) % 4 + 1]), "Flat", M.Fabric)
			local hem = t.Oval(V(1.7, 0.9, 0.14), at * C(0, -1, 0), cloth.Color, "Flat", M.Fabric)
			WorldVfx.swing({ cloth, hem }, topOf(cloth), 0.2, hang * 0.7)
		end
	end
end

-- The land --------------------------------------------------------------------------------

-- A street through the middle, and hills with gardens on both sides.
local function ground(x: number, along: number, _: number): number
	local street = math.abs(x - math.sin(along * 0.035) * 6)
	local side = Land.ease(33, 53, math.abs(x))
	return -47 + Land.ease(9, 30, street) * 5 + side * (22 + math.noise(x * 0.05, along * 0.03, 4) * 22) + math.noise(x * 0.1, along * 0.1, 1) * 1.6
end

local function plants(t: Tool, heightAt: (x: number, along: number) -> number, length: number)
	local trees = { Trees.leafy({ rgb(58, 78, 106), rgb(78, 112, 130), rgb(116, 156, 160) }), Trees.leafy({ rgb(98, 62, 116), rgb(140, 92, 152), rgb(186, 138, 188) }) }
	for index = 1, 12 do
		local side = if index % 2 == 0 then 1 else -1
		local x, along = side * t.Random:NextNumber(41, 54), 34 + index / 12 * (length + 6)
		local at = C(x, heightAt(x, along) - 0.6, -along)
		if index % 3 == 0 then
			trees[index % 2 + 1](Brush.inside(t, at * Brush.spin(t), t.Random:NextNumber(1.1, 1.6)))
		else -- small houses further away
			local wide, tall = t.Random:NextNumber(9, 12), t.Random:NextNumber(11, 18)
			local place = at * A(0, side * PI / 2 + t.Random:NextNumber(-0.3, 0.3), t.Random:NextNumber(-0.06, 0.06))
			t.Put(V(wide + 1, 10, 10.6), place * C(0, -3, 0), vary(t, STONE), nil, M.Cobblestone)
			Build.storey(t, place * C(0, 2, 0), wide, tall, 10, vary(t, WALLS[index % 3 + 1]), TIMBER)
			for row = 0, 1 do
				for pane = -1, 1, 2 do
					t.Put(V(1.9, 2.6, 10.4), place * C(pane * wide * 0.24, 2 + tall * (0.28 + row * 0.42), 0), WINDOW, "Glow")
				end
			end
			Build.hipRoof(Brush.inside(t, place * C(0, 2, 0), 1), tall, wide + 4, 14, 8, ROOFS[index % 3 + 1])
		end
	end
	for index = 1, 26 do -- hedges and stones along the street
		local side = if index % 2 == 0 then 1 else -1
		local along = 36 + index / 26 * length
		local x = math.sin(along * 0.035) * 6 + side * t.Random:NextNumber(10, 13)
		local size = t.Random:NextNumber(2.6, 4.6)
		local at = C(x, heightAt(x, along), -along)
		if index % 5 == 0 then
			Brush.rock(t, at, V(size, size * 0.8, size), STONE)
		else
			t.Leaf(V(size * 1.4, size, size * 1.3), at * C(0, size * 0.2, 0) * Brush.spin(t), vary(t, HEDGE))
		end
	end
end

local world: Kit.World = {
	Name = "ODDWICK",
	Step = rgb(126, 118, 152),
	Platform = rooftop,
	Arch = lampArch,
	Side = crookedHouse,
	Finale = wrongClock,
	OwnOnly = true,
	Ground = ground,
	Cover = function(x, along, height, slope)
		if math.abs(x - math.sin(along * 0.035) * 6) < 9 and height > -58 then
			return M.Cobblestone, M.Rock
		end
		return if slope > 1.4 or height < -57 then M.Rock else M.Grass, M.Rock
	end,
	Plants = plants,
	Glow = PINK,
	Air = {
		{ Texture = WorldVfx.Square, Flutter = true, Color = rgb(250, 240, 220), Size = 0.45, Rate = 3, Life = 9, Speed = 2, Spread = 70, Pull = V(0.4, 0.1, 0), Turn = 90 },
		{ Texture = WorldVfx.Star, Color = WINDOW, Color2 = rgb(255, 120, 190), Size = 0.8, Rate = 5, Life = 5, Speed = 1.5, Spread = 180, Light = 1 },
	},
}

return world
