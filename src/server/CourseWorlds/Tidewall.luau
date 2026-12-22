--!strict
-- Tidewall: an old sea fort on the reefs, overgrown with coral, with waves that froze just as they
-- were breaking. An original design.

local Brush = require(script.Parent.Parent.Decorations.Brush)
local Build = require(script.Parent.Parent.Decorations.Build)
local Kit = require(script.Parent.Kit)
local Land = require(script.Parent.Parent.Land)
local WorldVfx = require(script.Parent.Parent.WorldVfx)

type Tool = Kit.Tool

local V, C, A, rgb = Vector3.new, CFrame.new, CFrame.Angles, Color3.fromRGB
local PI = math.pi
local BLACK, WHITE = Color3.new(0, 0, 0), Color3.new(1, 1, 1)
local M = Enum.Material
local vary, bar, isBeam, eachCorner = Brush.vary, Brush.bar, Kit.isBeam, Kit.eachCorner
local ARCH_SIDE = Kit.ARCH_SIDE

local STONE, FOAM = rgb(150, 156, 164), rgb(226, 238, 240)
local CORALS = { rgb(222, 104, 104), rgb(232, 152, 88), rgb(196, 104, 156) }
local WAVE, SHALLOW = rgb(46, 118, 158), rgb(110, 190, 196)
local BEACON, WEED = rgb(240, 184, 108), rgb(82, 112, 74)
local PLANK, IRON = rgb(142, 104, 78), rgb(92, 78, 74)

-- A branching coral, with knobs at its ends.
local function coral(t: Tool, at: CFrame, color: Color3, size: number?)
	local big = size or 1
	local function branch(from: CFrame, long: number, thick: number)
		bar(t, from.Position, (from * C(0, long, 0)).Position, thick, vary(t, color), nil, M.Slate)
		t.Oval(V(1.35, 1.35, 1.35) * thick, from * C(0, long, 0), color:Lerp(WHITE, 0.3), "Flat", M.Slate)
	end
	branch(at * C(0, -0.5, 0), 5 * big, 1.2 * big)
	for arm = 0, 3 do
		local turn = at * C(0, (1 + arm * 0.75) * big, 0) * A(0, arm * 1.9, 0) * A(0.75, 0, 0)
		branch(turn, (3.2 - arm * 0.35) * big, 0.8 * big)
	end
end

-- A round, bumpy coral.
local function brainCoral(t: Tool, at: CFrame, size: number, color: Color3)
	t.Oval(V(size, size * 0.8, size), at, vary(t, color), nil, M.Pebble)
	t.Oval(V(size, size * 0.8, size) * 0.6, at * C(size * 0.5, -size * 0.1, size * 0.2), vary(t, color), nil, M.Pebble)
end

-- A round tower of old stone, thicker at its foot. at is its foot, and it returns its top.
local function roundTower(t: Tool, at: CFrame, wide: number, height: number): CFrame
	local rows = math.max(3, math.round(height / 7))
	for row = 0, rows - 1 do
		local share = row / (rows - 1)
		local across = wide * (1.16 - math.sin(share * PI / 2) * 0.16)
		t.Round(V(across, height / rows + 0.1, across), at * C(0, (row + 0.5) * height / rows, 0), vary(t, STONE:Lerp(WEED, math.max(0, 0.42 - share))), nil, if row % 3 == 1 then M.Slate else M.Cobblestone)
	end
	local top = at * C(0, height, 0)
	t.Round(V(wide * 1.16, 1.1, wide * 1.16), top * C(0, 0.4, 0), vary(t, STONE), nil, M.Slate)
	t.Round(V(wide * 1.28, 2.4, wide * 1.28), top * C(0, 2, 0), vary(t, STONE:Lerp(WHITE, 0.08)), nil, M.Cobblestone)
	local teeth = 8
	for tooth = 0, teeth - 1 do
		if tooth ~= 2 then -- one has fallen into the sea
			local worn = t.Random:NextNumber(1.8, 3)
			t.Put(V(wide * 0.23, worn, wide * 0.13), top * A(0, tooth * 2 * PI / teeth, 0) * C(0, 3.2 + worn / 2, wide * 0.57), vary(t, STONE:Lerp(WHITE, 0.08)), nil, M.Slate)
		end
	end
	return top * C(0, 3.2, 0)
end

local function spray(t: Tool, at: CFrame, size: Vector3)
	local anchor = t.Round(V(0.2, 0.2, 0.2), at, FOAM, "Flat")
	anchor.Transparency = 1
	local surf = WorldVfx.area(anchor.Parent :: Instance, anchor.CFrame, size)
	WorldVfx.emit(surf, { Texture = WorldVfx.Smoke, Color = FOAM, Size = 3, Grow = 2, Rate = 4, Life = 1.8, Speed = 9, Spread = 35, Pull = V(0, -9, 0), Fade = 0.45 })
end

local function fortTower(t: Tool, index: number)
	local top = roundTower(t, C(0, -70, 0), 13.5, 84)
	-- A fire under a tiled roof.
	local fire = t.Oval(V(3.6, 4.6, 3.6), top * C(0, 2.8, 0), rgb(240, 150, 66), "Glow")
	t.Round(V(5.4, 1.2, 5.4), top * C(0, 0.4, 0), IRON, nil, M.CorrodedMetal)
	for post = 0, 3 do
		t.Round(V(0.8, 6.6, 0.8), top * A(0, post * PI / 2, 0) * C(0, 3, 3.6), vary(t, PLANK), nil, M.Wood)
	end
	Build.hipRoof(Brush.inside(t, top, 1), 6.4, 11, 11, 4.6, CORALS[1]:Lerp(BLACK, 0.25))
	WorldVfx.light(fire, BEACON, 28)
	WorldVfx.emit(fire, { Texture = WorldVfx.Star, Color = BEACON, Size = 1, Grow = 0, Rate = 4, Life = 2, Speed = 4, Spread = 180, Light = 1 })
	for slit = 0, 2 do
		t.Put(V(1.2, 3.4, 0.6), A(0, (slit - 1) * 0.6, 0) * C(0, 2 - slit * 9, -6.7), rgb(34, 38, 50), "Flat", M.Slate)
	end
	for growth = 0, 4 do
		local at = A(0, (growth - 2) * 0.42, 0) * C(0, -12 + (growth % 2) * 5, -6.6) * A(-0.7, 0, 0)
		if growth % 2 == 0 then
			coral(t, at, CORALS[growth % 3 + 1])
		else
			brainCoral(t, at, 3.6, CORALS[growth % 3 + 1])
		end
	end
	Brush.ivy(t, C(4, -2, -6.4) * A(0, -0.6, 0), 3.4, 12, WEED)
	Brush.crack(t, C(-1.6, 6, -6.8), 5)
	-- The fort's banner, torn at the bottom.
	local pole = bar(t, V(-3.4, 13, -8.6), V(3.4, 13, -8.6), 0.5, PLANK, "Flat", M.Wood)
	local banner: { BasePart } = {}
	for strip = -2, 2 do
		local long = 8 - math.abs(strip) * 0.4 - (strip + index) % 3 * 0.9
		table.insert(banner, t.Put(V(1.05, long, 0.16), V(strip * 1.02, 12.8 - long / 2, -8.6), vary(t, WAVE), "Flat", M.Fabric))
	end
	table.insert(banner, t.Oval(V(2.6, 2.6, 0.3), V(0, 9.8, -8.7), CORALS[2], "Flat", M.Fabric))
	table.insert(banner, t.Oval(V(1.7, 1.7, 0.36), V(0.5, 10.1, -8.7), WAVE, "Flat", M.Fabric))
	WorldVfx.swing(banner, pole.Position, 0.06, index)
	spray(t, C(0, -58, 0), V(20, 4, 20))
end

-- A wave that curls towards the course, breaking into spray. Many thin slabs follow the curl, so
-- it looks smooth.
local function frozenWave(t: Tool, index: number)
	local wide = 24
	local at = C(0, -62, 20) * A(0, (index % 3 - 1) * 0.14, 0)
	local steps = 26
	for step = 0, steps - 1 do
		local share = step / steps
		local long = 4.2 - share * 2.1
		local thick = 9 * (1 - share) ^ 1.6 + 1.1
		local across = wide - share * 5
		local color = WAVE:Lerp(SHALLOW, share * 0.85)
		-- The front of every slab lies on the same curve.
		local water = t.Put(V(across, long + 0.5, thick), at * C(0, long / 2, thick / 2), color, nil, M.Glass)
		water.Transparency = 0.04 + share * 0.2
		for streak = -2, 2 do -- foam that runs up its face
			if (step + streak * 3) % 5 ~= 0 then
				t.Put(V(0.4 + share * 0.7, long + 0.5, 0.2), at * C(streak * across * 0.21 + math.sin(step * 0.45 + streak * 2) * 1.1, long / 2, -0.04), FOAM:Lerp(color, 0.45 - share * 0.3), "Flat", M.SmoothPlastic)
			end
		end
		at = at * C(0, long, 0) * A(-0.03 - share ^ 2 * 0.3, 0, 0)
	end
	-- Water that piles up at its foot.
	for heap = -2, 2 do
		local pile = t.Oval(V(9, 6, 13), C(heap * 5.4, -61, 25 + heap % 2 * 2), WAVE:Lerp(SHALLOW, 0.3), nil, M.Glass)
		pile.Transparency = 0.1
		t.Oval(V(5, 2, 4), C(heap * 5, -59.6, 18 + heap % 2), FOAM, "Flat", M.SmoothPlastic)
	end
	-- Foam along the edge, falling in drops.
	for foam = -5, 5 do
		local size = 3 + (foam * 7) % 3 * 0.7
		t.Oval(V(size * 1.15, size, size), at * C(foam * 1.75, 0.3 + (foam % 2) * 0.8, 0), FOAM, nil, M.SmoothPlastic)
		if foam % 2 == 0 then
			t.Oval(V(1, 1.6, 1), C((at * C(foam * 1.8, 0, 0)).Position - V(0, 3 + foam % 4, 0)), FOAM, "Flat", M.SmoothPlastic)
		end
	end
	local crest = t.Oval(V(17, 1.6, 2), at, FOAM, "Flat", M.SmoothPlastic)
	WorldVfx.emit(crest, { Texture = WorldVfx.Smoke, Color = FOAM, Size = 2, Grow = 2.4, Rate = 9, Life = 1.6, Speed = 8, Spread = 40, Pull = V(0, -14, 0), Fade = 0.35 })
	WorldVfx.emit(crest, { Texture = WorldVfx.Star, Color = WHITE, Color2 = rgb(140, 230, 255), Size = 0.8, Grow = 0, Rate = 6, Life = 1.4, Speed = 9, Spread = 60, Pull = V(0, -14, 0), Light = 0.8 })
end

local function seaWall(t: Tool, index: number)
	if index % 2 == 0 then
		fortTower(t, index)
	else
		frozenWave(t, index)
	end
end

-- The lighthouse --------------------------------------------------------------------------

local function stormLight(t: Tool)
	local base = C(0, -12, -26)
	t.Model("Rock1", V(58, 66, 50), base * C(0, -30, 0) * A(0, 0.5, 0), STONE)
	for rock = 0, 8 do
		local size = 13 + rock * 5 % 4 * 2.4
		t.Model(if rock % 2 == 0 then "Rock4" else "Rock3", V(size * 1.2, size, size), base * A(0, rock * 0.7, 0) * C(0, -4 - rock % 3 * 3, 19 + rock % 2 * 4), vary(t, STONE))
	end
	-- It gets narrower towards the top. Its red bands have faded, and some paint has gone.
	Kit.lathe(t, base, { { 21, 58 }, { 22.4, 42 }, { 25, 22 }, { 29, 6 }, { 35, -4 } }, 4, function(row)
		local isRed = row // 2 % 2 == 1
		return if isRed then vary(t, CORALS[1]:Lerp(STONE, 0.15)) else vary(t, rgb(226, 220, 206)), if row > 13 then M.Cobblestone else M.Plaster
	end)
	local front = base * A(0, PI, 0)
	for row = 0, 3 do
		Build.window(t, front * C(0, 12 + row * 12, -13.4 + row * 0.85), 2.4, 4, BEACON, true)
	end
	for patch = 0, 8 do
		local y = 6 + patch * 5.4
		Brush.bricks(t, front * A(0, math.sin(patch * 2.3) * 0.9, 0) * C(0, y, -14.6 + y * 0.072), 3)
	end
	Brush.ivy(t, front * A(0, 0.5, 0) * C(0, 26, -12.6), 6, 24, WEED)
	-- The gallery, with a rusty railing.
	local top = base * C(0, 58, 0)
	t.Round(V(27, 1.6, 27), top * C(0, 0.6, 0), vary(t, STONE), nil, M.Slate)
	t.Round(V(24, 1.4, 24), top * C(0, -0.8, 0), vary(t, STONE), nil, M.Slate)
	for post = 0, 15 do
		local place = top * A(0, post * PI / 8, 0)
		t.Round(V(0.4, 3.6, 0.4), place * C(0, 3, 12.6), IRON, "Flat", M.CorrodedMetal)
		if post ~= 5 then
			for _, y in { 3, 4.7 } do
				t.Round(V(0.3, 5.1, 0.3), place * A(0, PI / 16, 0) * C(0, y, 12.4) * A(0, 0, PI / 2), IRON, "Flat", M.CorrodedMetal)
			end
		end
	end
	local lamp = t.Round(V(8, 9, 8), top * C(0, 6, 0), BEACON, "Glow")
	local pane = t.Round(V(13, 10, 13), top * C(0, 6.2, 0), rgb(200, 226, 232), "Flat", M.Glass)
	pane.Transparency = 0.65
	for post = 0, 7 do
		t.Round(V(0.6, 10, 0.6), top * A(0, post * PI / 4, 0) * C(0, 6.2, 6.5), IRON, "Flat", M.Metal)
	end
	t.Round(V(16, 1, 16), top * C(0, 11.4, 0), IRON, nil, M.Metal)
	t.Oval(V(15, 12, 15), top * C(0, 11.8, 0), CORALS[1]:Lerp(BLACK, 0.15), nil, M.Metal)
	t.Round(V(0.6, 6, 0.6), top * C(0, 20, 0), IRON, nil, M.Metal)
	t.Oval(V(2, 2, 2), top * C(0, 19, 0), Build.Brass, nil, M.Metal)
	WorldVfx.light(lamp, BEACON, 50, 0.8)
	-- Two great beams of light that sweep around.
	local head = WorldVfx.area(lamp.Parent :: Instance, C(lamp.Position), V(1, 1, 1))
	for side = -1, 1, 2 do
		WorldVfx.shaft(head, Vector3.zero, V(side * 95, -6, 0), BEACON, 5, 26)
	end
	WorldVfx.spin({ head }, head.Position, Vector3.yAxis, 0.7)

	-- A gatehouse in front of it, with a wall that has broken.
	for side = -1, 1, 2 do
		local tower = roundTower(t, C(side * 30, -72, -12), 15, 76)
		t.Round(V(0.5, 12, 0.5), tower * C(0, 6, 0), PLANK, "Flat", M.Wood)
		t.Wedge(V(0.16, 4, 7), tower * C(side * -3.6, 10, 0) * A(0, side * PI / 2, 0), WAVE, "Flat", M.Fabric)
		for growth = -1, 1 do
			local at = C(side * 30, 0, -12) * A(0, growth * 0.5, 0) * C(0, -10 + math.abs(growth) * 7, 7.4) * A(0.7, 0, 0)
			coral(t, at, CORALS[growth + 2], 1.2)
		end
		for block = 0, 4 do -- the wall, lower where it fell down
			local tall = 62 - block * 5 - block % 2 * 4
			t.Put(V(6.4, tall, 6), C(side * (39 + block * 6), -72 + tall / 2, -16 - block * 3) * A(0, side * 0.45, 0), vary(t, STONE:Lerp(WEED, 0.12)), nil, M.Cobblestone)
		end
		spray(t, C(side * 30, -60, -2), V(22, 4, 18))
		frozenWave(Brush.inside(t, C(side * 62, 4, -40) * A(0, PI + side * 0.5, 0), 1.1), side + 1)
	end
end

-- The course ------------------------------------------------------------------------------

-- The top of a sea fort's tower. Sliding ones are rafts, vanishing ones are sea foam, and long
-- ones are the planks of a pier.
local function towerTop(t: Tool, size: Vector3, index: number, kind: string?)
	if kind == "Vanish" then
		t.Oval(V(size.X * 0.98, 3.4, size.Z * 0.98), V(0, -2.4, 0), FOAM, nil, M.SmoothPlastic)
		eachCorner(size, 1, function(x, z, corner)
			t.Oval(V(3, 2.6, 3), V(x, -2.4, z), FOAM:Lerp(WAVE, corner * 0.07), nil, M.SmoothPlastic)
			t.Round(V(1.4, 0.06, 1.4), V(x * 0.7, 0.02, z * 0.7), FOAM, "Flat", M.SmoothPlastic)
			t.Round(V(0.8, 0.06, 0.8), V(x * 0.2, 0.02, z * 0.5), SHALLOW, "Flat", M.SmoothPlastic)
		end)
		local spout = t.Oval(V(size.X * 0.5, 7, size.Z * 0.5), V(0, -5.6, 0), WAVE, nil, M.Glass)
		WorldVfx.emit(spout, { Texture = WorldVfx.Smoke, Color = FOAM, Size = 1.4, Grow = 2, Rate = 6, Life = 1.2, Speed = 5, Spread = 60, Pull = V(0, -12, 0), Fade = 0.4 })
		return
	end
	if kind == "Slide" or isBeam(size) then
		for board = -2, 2 do
			t.Put(V(size.X * 0.98, 0.06, size.Z * 0.188), V(0, 0.02, board * size.Z * 0.197), vary(t, if board == 1 then PLANK:Lerp(WHITE, 0.18) else PLANK), "Flat", M.Wood)
		end
		if kind == "Slide" then
			for side = -1, 1, 2 do -- barrels that keep it afloat
				t.Round(V(2.2, size.Z * 0.96, 2.2), C(side * (size.X / 2 - 1.2), -3, 0) * A(PI / 2, 0, 0), vary(t, PLANK), nil, M.WoodPlanks)
				for hoop = -1, 1 do
					t.Round(V(2.34, 0.3, 2.34), C(side * (size.X / 2 - 1.2), -3, hoop * size.Z * 0.32) * A(PI / 2, 0, 0), IRON, "Flat", M.CorrodedMetal)
				end
			end
			t.Oval(V(size.X * 1.12, 2, size.Z * 1.16), V(0, -5, 0), WAVE, nil, M.Glass)
			local x, z = -size.X / 2 + 0.3, size.Z / 2 - 0.3
			t.Round(V(0.4, 9, 0.4), V(x, 4.5, z), PLANK, "Flat", M.Wood)
			t.Wedge(V(0.12, 1.8, 2.8), C(x + 1.5, 7.9, z) * A(0, -PI / 2, 0), CORALS[1], "Flat", M.Fabric)
		else
			for post = -1, 1 do
				t.Put(V(size.X * 0.9, 0.9, 1), V(0, -2.4, post * size.Z * 0.4), PLANK:Lerp(BLACK, 0.25), nil, M.Wood)
				for side = -1, 1, 2 do
					t.Round(V(0.9, 62, 0.9), C(side * size.X * 0.36, -33, post * size.Z * 0.4) * A(0, 0, side * 0.012), vary(t, PLANK:Lerp(BLACK, 0.2)), nil, M.Wood)
				end
				bar(t, V(-size.X * 0.36, -12, post * size.Z * 0.4), V(size.X * 0.36, -4, post * size.Z * 0.4), 0.4, PLANK, nil, M.Wood)
			end
		end
		return
	end
	local wide = math.min(size.X, size.Z)
	t.Put(V(size.X * 0.99, 1, size.Z * 0.99), V(0, -2.5, 0), STONE:Lerp(WHITE, 0.1), nil, M.Slate)
	t.Round(V(wide * 0.99, 1.2, wide * 0.99), V(0, -3.6, 0), vary(t, STONE), nil, M.Slate)
	for band = 0, 3 do
		local across = wide * (0.86 + band * 0.05)
		t.Round(V(across, 17, across), V(0, -12 - band * 16.6, 0), vary(t, STONE:Lerp(WEED, band * 0.13)), nil, if band % 2 == 0 then M.Cobblestone else M.Slate)
	end
	Build.window(t, C(0, -7.6, wide * 0.43) * A(0, PI, 0), 1.6, 2.8, BEACON, true)
	eachCorner(size, 1, function(x, z, corner)
		if corner % 2 == 0 then
			coral(t, C(x * 0.62, -15 - corner, z * 0.62) * A(z * 0.12, 0, x * -0.12), CORALS[corner % 3 + 1], 0.7)
		else
			brainCoral(t, C(x * 0.66, -13 - corner, z * 0.66), 2.6, CORALS[corner % 3 + 1])
		end
	end)
	Brush.moss(t, C(0, -3.2, wide * 0.5) * A(0, PI, 0), wide * 0.7, WEED)
	for slab = 0, 3 do -- worn paving
		local x, z = (slab % 2 - 0.5) * size.X * 0.49, (math.floor(slab / 2) - 0.5) * size.Z * 0.49
		t.Put(V(size.X * 0.47, 0.06, size.Z * 0.47), V(x, 0.02, z), vary(t, STONE:Lerp(WHITE, 0.14)), "Flat", M.Slate)
	end
	if kind ~= "Spinner" then
		local x = (if index % 2 == 0 then 1 else -1) * (size.X / 2 - 0.45)
		t.Round(V(0.4, 2.4, 0.4), V(x, 1.2, size.Z / 2 - 0.45), IRON, "Flat", M.CorrodedMetal)
		t.Oval(V(0.9, 1.1, 0.9), V(x, 2.7, size.Z / 2 - 0.45), rgb(240, 160, 74), "Glow")
	end
end

-- Coral that has grown into an arch, between two pillars of the fort.
local function coralArch(t: Tool, index: number)
	for side = -1, 1, 2 do
		local foot = C(side * (ARCH_SIDE + 1), -70, 0)
		for band = 0, 6 do
			local across = 6.2 - band * 0.16
			t.Round(V(across, 11.8, across), foot * C(0, 5.8 + band * 11.7, 0), vary(t, STONE:Lerp(WEED, math.max(0, 0.4 - band * 0.09))), nil, if band % 2 == 0 then M.Cobblestone else M.Slate)
		end
		t.Round(V(7.4, 1.4, 7.4), foot * C(0, 82.4, 0), vary(t, STONE:Lerp(WHITE, 0.1)), nil, M.Slate)
		coral(t, C(side * (ARCH_SIDE + 1), -7, 2.6) * A(0.6, 0, 0), CORALS[2])
		brainCoral(t, C(side * (ARCH_SIDE + 1), -2, -3), 3, CORALS[3])
		Brush.ivy(t, C(side * (ARCH_SIDE + 1), 11, -2.8), 2.4, 10, WEED)
		local before = V(side * ARCH_SIDE, 12, 0)
		for piece = 1, 8 do
			local turn = piece / 8 * PI / 2
			local point = V(side * math.cos(turn) * ARCH_SIDE, 12 + math.sin(turn) * 14.5, math.sin(piece * 1.7) * 0.7)
			local thick = 2.8 - piece * 0.12
			local color = CORALS[1]:Lerp(CORALS[2], piece / 8)
			bar(t, before, point, thick, vary(t, color), nil, M.Slate)
			t.Oval(V(1.08, 1.08, 1.08) * thick, point, vary(t, color), nil, M.Slate)
			if piece % 2 == 0 and piece < 8 then
				local out = V(side * math.cos(turn), math.sin(turn), 0)
				coral(t, CFrame.lookAt(point, point + out) * A(-PI / 2, 0, 0), CORALS[(piece + index) % 3 + 1], 0.62)
			end
			before = point
		end
	end
	-- Glowing pearls where the two halves meet.
	for pearl = -1, 1 do
		t.Oval(V(1.5, 1.5, 1.5), V(pearl * 2.2, 25 + math.abs(pearl) * -0.5, -1.4), if pearl == 0 then BEACON else FOAM, "Glow")
	end
end

-- The land --------------------------------------------------------------------------------

-- Reefs and sandbanks that only just reach out of the water.
local function ground(x: number, along: number, past: number): number
	local bank = math.noise(x * 0.045, along * 0.045, 3) * 17 + math.noise(x * 0.12, along * 0.12, 9) * 4
	local side = Land.ease(38, 54, math.abs(x)) * math.max(0, math.noise(along * 0.05, x * 0.02, 6) + 0.25) * 34
	local rock = Land.ease(6, 26, past) * (1 - Land.ease(52, 96, past)) * (1 - Land.ease(22, 50, math.abs(x))) * 26
	return -63 + bank + side + rock
end

local function plants(t: Tool, heightAt: (x: number, along: number) -> number, length: number)
	for index = 1, 34 do
		local x, along = t.Random:NextNumber(-54, 54), t.Random:NextNumber(36, length + 40)
		local height = heightAt(x, along)
		local at = C(x, height, -along)
		local size = t.Random:NextNumber(3, 8)
		if index % 4 == 0 then
			coral(t, at * A(0.1, index, 0.1), CORALS[index % 3 + 1], size * 0.28)
		elseif index % 4 == 1 then
			brainCoral(t, at, size, CORALS[index % 3 + 1])
		else
			Brush.rock(t, C(x, math.max(height, -62), -along), V(size * 1.5, size * 1.5, size * 1.3), STONE:Lerp(WEED, 0.15))
		end
	end
end

local world: Kit.World = {
	Name = "TIDEWALL",
	Step = rgb(158, 168, 178),
	Platform = towerTop,
	Arch = coralArch,
	Side = seaWall,
	Finale = stormLight,
	OwnOnly = true,
	Ground = ground,
	Cover = function(_, _, height, slope)
		return if slope > 0.9 or height > -52 then M.Rock else M.Sand, M.Rock
	end,
	Plants = plants,
	Glow = rgb(110, 220, 255),
	Air = {
		{ Texture = WorldVfx.Smoke, Color = FOAM, Size = 5, Grow = 1.8, Rate = 3, Life = 5, Speed = 7, Spread = 12, Fade = 0.8, Direction = Enum.NormalId.Left },
		{ Texture = WorldVfx.Star, Color = rgb(170, 235, 255), Size = 0.7, Rate = 6, Life = 4, Speed = 5, Spread = 40, Pull = V(0, -1.5, 0), Light = 0.8 },
	},
}

return world
