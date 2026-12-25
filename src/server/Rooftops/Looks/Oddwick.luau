--!strict
-- The rooftops of Oddwick: crooked timber houses at midnight, with chimneys, washing, giant books and lamps that
-- bend over to look. Everything that starts a move is mint. An original design.

local Brush = require(script.Parent.Parent.Parent.Decorations.Brush)
local Draw = require(script.Parent.Parent.Draw)
local WorldVfx = require(script.Parent.Parent.Parent.WorldVfx)

type Tool = Brush.Tool

local V, C, A, rgb = Vector3.new, CFrame.new, CFrame.Angles, Color3.fromRGB
local PI = math.pi
local BLACK, WHITE = Color3.new(0, 0, 0), Color3.new(1, 1, 1)
local M = Enum.Material
local vary, bar = Brush.vary, Brush.bar

local ROOFS = { rgb(104, 90, 160), rgb(70, 118, 138), rgb(158, 78, 112) }
local WALLS = { rgb(196, 176, 198), rgb(214, 188, 146), rgb(154, 182, 184) }
local TIMBER, IRON = rgb(70, 54, 56), rgb(52, 50, 66)
local WINDOW, STONE = rgb(238, 172, 100), rgb(116, 112, 130)
local BRICK, PAPER = rgb(152, 86, 78), rgb(228, 214, 184)
local PINK, HEDGE = rgb(222, 84, 140), rgb(66, 104, 88)
local BOARD = rgb(150, 112, 92)
local MINT = rgb(90, 240, 205)
local CLOTHS = { rgb(222, 84, 140), rgb(238, 190, 110), rgb(120, 190, 200), rgb(236, 228, 214) }

-- An iron street lamp whose neck bends towards -Z. at is its foot.
local function lamp(t: Tool, at: CFrame, height: number, reach: number): Part
	t.Round(V(1.3, 1.1, 1.3), at * C(0, 0.5, 0), IRON, nil, M.Metal)
	local before = at.Position
	for step = 1, 5 do
		local share = step / 5
		local bend = math.sin(share ^ 2 * PI * 0.6)
		local point = (at * C(math.sin(share * 5) * 0.25, height * math.sin(share * PI * 0.56), -reach * bend)).Position
		bar(t, before, point, 0.55 - share * 0.15, IRON, nil, M.Metal)
		before = point
	end
	t.Round(V(1.9, 0.3, 1.9), C(before) * C(0, -0.2, 0), IRON, "Flat", M.Metal)
	return t.Oval(V(1.3, 1.6, 1.3), C(before) * C(0, -1.1, 0), WINDOW, "Glow")
end

-- A crooked chimney with a pot. at is its foot.
local function chimney(t: Tool, at: CFrame, height: number, smokes: boolean)
	t.Put(V(1.7, height, 1.5), at * C(0, height / 2, 0), vary(t, BRICK), nil, M.Brick)
	t.Put(V(2.2, 0.4, 2), at * C(0, height, 0), STONE, nil, M.Slate)
	local pot = t.Round(V(0.9, 1.1, 0.9), at * C(0, height + 0.6, 0), rgb(186, 106, 80), "Flat", M.Slate)
	if smokes then
		WorldVfx.emit(pot, { Texture = WorldVfx.Smoke, Color = rgb(190, 170, 220), Size = 1.2, Grow = 3, Rate = 1.5, Life = 4, Speed = 3.5, Spread = 8, Pull = V(0.8, 0, 0), Fade = 0.55, Turn = 30 })
	end
end

-- The house under a roof: lit windows, beams that don't quite fit, and a foot of stone.
local function house(t: Tool, size: Vector3, index: number)
	local wide, long = size.X, size.Z
	local lean = if index % 2 == 0 then 0.03 else -0.03
	Draw.belt(t, size, -1, 0.9, 0.45, TIMBER, M.Wood)
	Draw.belt(t, size, -9.4, 0.8, 0.4, TIMBER, M.Wood, lean)
	Draw.belt(t, size, -18, 0.8, 0.4, TIMBER, M.Wood, -lean)
	for x = -1, 1, 2 do
		for z = -1, 1, 2 do
			Draw.post(t, x * wide / 2, z * long / 2, -size.Y, -1, 1.1, TIMBER, M.Wood)
		end
		bar(t, V(x * wide * 0.45, -9, long / 2 + 0.1), V(x * wide * 0.18, -1.6, long / 2 + 0.1), 0.5, TIMBER, "Flat", M.Wood)
	end
	local columns = if wide >= 9.5 then 2 else 1
	for row = 0, 1 do
		local y = -5.4 - row * 8.6
		for column = 1, columns do
			local x = (column - (columns + 1) / 2) * wide * 0.44
			Draw.window(t, C(x, y, 0) * A(0, 0, (column - 1.5) * lean * 3), 1.9, 2.9, long, if (index + row + column) % 5 == 0 then rgb(86, 92, 130) else WINDOW, TIMBER, true)
		end
		local panes = math.clamp(math.floor(long / 6.5), 1, 3)
		for pane = 1, panes do
			local z = (pane - (panes + 1) / 2) * long / panes
			Draw.window(t, C(0, y, z) * A(0, PI / 2, 0), 1.9, 2.9, wide, if (index + row + pane) % 4 == 0 then rgb(86, 92, 130) else WINDOW, TIMBER)
		end
	end
	t.Put(V(wide * 0.92, 26, long * 0.92), C(0, -size.Y - 12.5, 0), vary(t, STONE), nil, M.Cobblestone)
end

local function roof(t: Tool, size: Vector3, index: number, kind: string)
	local wide, long = size.X, size.Z
	if kind == "Plank" then
		Draw.rows(t, size, 1.5, BOARD, M.WoodPlanks, 0.2)
		Draw.rim(t, size, PAPER, M.Wood, 0.3)
		for side = -1, 1, 2 do
			bar(t, V(side * wide * 0.3, -1.5, long / 2), V(side * wide * 0.3, -1.5, -long / 2), 0.6, TIMBER, nil, M.Wood)
			-- The ropes that hold it.
			Draw.post(t, side * (wide / 2 + 0.5), 0, -1, 9, 0.22, PAPER, M.Fabric)
		end
		t.Put(V(wide + 1.6, 0.5, 0.6), V(0, -1.4, 0), TIMBER, nil, M.Wood)
		local balloon = t.Oval(V(7, 7.6, 7), V(0, 15, 0), vary(t, CLOTHS[index % 3 + 1]), nil, M.Fabric)
		t.Round(V(7.1, 0.5, 7.1), V(0, 15, 0), PAPER, "Flat", M.Fabric)
		for side = -1, 1, 2 do
			bar(t, V(side * (wide / 2 + 0.5), 9, 0), V(side * 2.6, 12.6, 0), 0.22, PAPER, "Flat", M.Fabric)
		end
		WorldVfx.light(balloon, WINDOW, 14, 0.3)
		return
	end
	house(t, size, index)
	if kind == "Hub" then
		Draw.rows(t, size, 2.2, BOARD, M.WoodPlanks)
		Draw.rim(t, size, PAPER, M.Limestone)
		-- A skylight like a clock, with thirteen hours.
		t.Round(V(7.4, 0.06, 7.4), V(0, 0.05, 0.4), IRON, "Flat", M.Metal)
		t.Round(V(6.6, 0.06, 6.6), V(0, 0.08, 0.4), WINDOW:Lerp(BLACK, 0.12), "Glow")
		for hour = 1, 13 do
			t.Put(V(0.22, 0.06, 0.9), C(0, 0.11, 0.4) * A(0, hour / 13 * 2 * PI, 0) * C(0, 0, 2.6), IRON, "Flat", M.SmoothPlastic)
		end
		local before: Vector3? = nil
		for side = -1, 1, 2 do
			local light = lamp(t, C(side * (wide / 2 - 1), 0, 0) * A(0, side * PI / 2, 0), 13, 3)
			WorldVfx.light(light, WINDOW, 18, 0.5)
		end
		for hang = -5, 5 do -- washing between the lamps
			local point = V(hang / 5 * (wide / 2 - 4.4), 13.6 - (25 - hang * hang) * 0.09, 0)
			if before then
				bar(t, before, point, 0.14, IRON, "Flat", M.Fabric)
			end
			before = point
			if math.abs(hang) < 5 and (hang + index) % 4 ~= 0 then
				local cloth = t.Put(V(1.8, 2.2, 0.14), C(point - V(0, 1.1, 0)) * A(0, 0, hang * 0.05), vary(t, CLOTHS[(hang + index) % 4 + 1]), "Flat", M.Fabric)
				WorldVfx.swing({ cloth }, point, 0.16, hang * 0.7)
			end
		end
		return
	end
	local tile = ROOFS[index % 3 + 1]
	Draw.rows(t, size, 2.4, tile, M.RoofShingles)
	Draw.rim(t, size, tile:Lerp(WHITE, 0.55), M.Slate)
	-- Something in a back corner, where nobody runs.
	local side = if index % 2 == 0 then 1 else -1
	local corner = C(side * (wide / 2 - 0.6), 0, long / 2 - 0.9)
	if index % 3 == 0 then
		chimney(t, corner * A(0, 0, side * -0.1), 3.6, index % 2 == 0)
	elseif index % 3 == 1 then
		-- A weather vane shaped like the moon.
		t.Round(V(0.3, 5, 0.3), corner * C(0, 2.5, 0), IRON, "Flat", M.Metal)
		local moon = t.Oval(V(1.7, 1.7, 0.4), corner * C(0, 5.4, 0), WINDOW, "Glow")
		local bite = t.Oval(V(1.3, 1.3, 0.5), corner * C(0.45, 5.6, 0), IRON, "Flat", M.Metal)
		WorldVfx.spin({ moon, bite }, moon.Position, Vector3.yAxis, 0.6)
	else
		-- A flower box over the edge.
		t.Put(V(0.9, 0.8, 3.4), C(side * (wide / 2 + 0.4), -0.3, long * 0.1), BOARD, "Flat", M.WoodPlanks)
		for flower = -1, 1 do
			t.Leaf(V(1, 1, 1.5), C(side * (wide / 2 + 0.4), 0.3, long * 0.1 + flower), vary(t, if flower == 0 then PINK else HEDGE))
		end
	end
end

local function slope(t: Tool, size: Vector3, index: number)
	local wide, fall, long = size.X, size.Y, size.Z
	house(t, V(wide, 26 - fall, long), index)
	local tile = ROOFS[index % 3 + 1]
	local turn = math.atan(fall / long)
	local whole = math.sqrt(fall * fall + long * long)
	local top = C(0, fall / 2, 0) * A(-turn, 0, 0)
	for row = 1, 7 do
		t.Put(V(wide - 0.2, 0.08, whole / 7 - 0.14), top * C(0, 0.03, (row - 4) * whole / 7), vary(t, tile), "Flat", M.RoofShingles)
	end
	for side = -1, 1, 2 do
		t.Put(V(0.5, 0.5, whole), top * C(side * wide / 2, 0, 0), tile:Lerp(WHITE, 0.55), "Flat", M.Slate)
	end
	for arrow = -1, 1 do
		Draw.arrow(t, top * C(0, 0.1, arrow * 6), 4.4, MINT)
	end
end

-- A garden fence that nobody has painted for years.
local function fence(t: Tool, size: Vector3, index: number)
	local count = math.round(size.X / 1.15)
	for picket = 1, count do
		local x = (picket - (count + 1) / 2) * size.X / count
		local high = size.Y + t.Random:NextNumber(-0.25, 0.3)
		t.Put(V(0.8, high, 0.28), C(x, high / 2 - size.Y, 0.15) * A(0, 0, t.Random:NextNumber(-0.07, 0.07)), vary(t, PAPER), "Flat", M.Wood)
	end
	for _, y in { -0.8, -2.3 } do
		t.Put(V(size.X, 0.4, 0.4), C(0, y, -0.2) * A(0, 0, (index % 2 - 0.5) * 0.03), TIMBER, "Flat", M.Wood)
	end
end

-- A pile of giant books.
local function block(t: Tool, size: Vector3, index: number)
	local books = 3
	local thick = size.Y / books
	for book = 1, books do
		local color = CLOTHS[(index + book) % 3 + 1]:Lerp(BLACK, 0.18)
		local at = C(0, -(book - 0.5) * thick, 0) * A(0, (book - 2) * 0.09 * (if index % 2 == 0 then 1 else -1), 0)
		t.Put(V(size.X * 0.96, thick * 0.74, size.Z * 0.94), at * C(0.12, 0, 0), PAPER, nil, M.Limestone)
		for lid = -1, 1, 2 do
			t.Put(V(size.X, thick * 0.16, size.Z), at * C(0, lid * thick * 0.42, 0), color, nil, M.Leather)
		end
		t.Put(V(size.X * 0.06, thick, size.Z), at * C(-size.X * 0.48, 0, 0), color, nil, M.Leather)
		t.Put(V(size.X * 0.07, thick * 0.4, size.Z * 0.5), at * C(-size.X * 0.49, 0, 0), WINDOW, "Flat", M.Metal)
	end
end

-- A shop sign across the whole roof, to slide under.
local function beam(t: Tool, size: Vector3, index: number, above: number)
	local wide = size.X
	t.Put(size, V(0, -size.Y / 2, 0), TIMBER, nil, M.Wood)
	t.Put(V(wide * 0.62, 2, 0.5), C(0, 0.9, 0) * A(0, 0, if index % 2 == 0 then 0.05 else -0.05), ROOFS[index % 3 + 1], nil, M.WoodPlanks)
	t.Put(V(wide * 0.56, 1.5, 0.6), C(0, 0.9, 0) * A(0, 0, if index % 2 == 0 then 0.05 else -0.05), PAPER, "Flat", M.Limestone)
	for eye = -1, 1, 2 do -- a cat, winking
		t.Oval(V(0.7, if eye * (index % 2 * 2 - 1) > 0 then 0.8 else 0.16, 0.7), V(eye * 0.9, 1, 0.1), IRON, "Flat", M.SmoothPlastic)
		t.Wedge(V(0.5, 0.8, 0.8), C(eye * 1.7, 2.1, 0) * A(0, eye * -PI / 2, 0), PAPER, "Flat", M.Limestone)
		Draw.post(t, eye * (wide / 2 - 0.1), 0, -above - size.Y, 1.6, 0.9, TIMBER, M.Wood)
		t.Oval(V(1.1, 1.1, 1.1), V(eye * (wide / 2 - 0.1), 2, 0), WINDOW, "Glow")
	end
	t.Put(V(wide - 1, 0.24, 0.2), V(0, -size.Y + 0.14, size.Z / 2), MINT, "Glow")
end

-- A wall of posters. Players run along it.
local function panel(t: Tool, size: Vector3, index: number, side: number, roof: number)
	local long, high = size.Z, size.Y
	local face = -side * size.X / 2
	t.Put(V(size.X * 0.7, high - 0.6, long), V(side * 0.2, -high / 2, 0), BOARD, nil, M.WoodPlanks)
	for edge = -1, 1, 2 do
		t.Put(V(size.X + 0.3, 0.9, long + 1), V(0, if edge > 0 then -0.4 else -high + 0.4, 0), TIMBER, nil, M.Wood)
		Draw.post(t, side * 0.4, edge * (long / 2 - 0.4), -high - 34, 0.6, 1.3, TIMBER, M.Wood)
	end
	-- Posters above the lane that players run on: a hat, a moon and an eye.
	local count = math.max(2, math.round(long / 9))
	for poster = 1, count do
		local z = long / 2 - (poster - 0.5) * long / count
		local at = C(face + side * 0.1, -4.4, z) * A(0, -side * PI / 2, 0) * A(0, 0, t.Random:NextNumber(-0.05, 0.05))
		local paint = CLOTHS[(poster + index) % 3 + 1]
		t.Put(V(6, 7, 0.24), at, PAPER, "Flat", M.Limestone)
		t.Put(V(5.3, 6.3, 0.3), at, paint:Lerp(BLACK, 0.25), "Flat", M.SmoothPlastic)
		if poster % 3 == 0 then
			t.Oval(V(4.2, 2.6, 0.5), at, PAPER, "Flat", M.SmoothPlastic)
			t.Oval(V(1.8, 1.8, 0.7), at, IRON, "Flat", M.SmoothPlastic)
		elseif poster % 3 == 1 then
			t.Oval(V(3.4, 3.4, 0.5), at * C(0, 0.6, 0), WINDOW, "Glow")
			t.Oval(V(2.8, 2.8, 0.6), at * C(0.9, 1, 0), paint:Lerp(BLACK, 0.25), "Flat", M.SmoothPlastic)
		else
			t.Put(V(2.2, 2.8, 0.5), at * C(0, 0.5, 0), IRON, "Flat", M.SmoothPlastic)
			t.Put(V(4, 0.6, 0.5), at * C(0, -1, 0), IRON, "Flat", M.SmoothPlastic)
			t.Put(V(2.3, 0.6, 0.6), at * C(0, -0.4, 0), PINK, "Flat", M.SmoothPlastic)
		end
	end
	Draw.runway(t, face + side * 0.1, roof + 4, long - 3, side, 3, MINT)
end

-- Two lamps that hold the bar between them.
local function swingBar(t: Tool, long: number, _: number, down: number)
	for side = -1, 1, 2 do
		local x = side * (long / 2 + 0.3)
		Draw.post(t, x, 0, -down, 2.4, 0.9, IRON, M.Metal)
		t.Round(V(1.6, 0.7, 1.6), V(x, 0, 0), IRON, "Flat", M.Metal)
		t.Oval(V(1.7, 2, 1.7), V(x, 3.3, 0), WINDOW, "Glow")
		t.Round(V(2.1, 0.35, 2.1), V(x, 4.3, 0), IRON, "Flat", M.Metal)
	end
end

-- A washing line. Someone's washing still hangs beside it.
local function line(t: Tool, way: Vector3, index: number, above: number)
	for finish = 0, 1 do
		-- The gate at its end is higher, because players let go upwards there.
		local z = if finish == 0 then 1.4 else way.Z - 0.6
		local y, over = way.Y * finish, 1.2 + finish * 6
		for side = -1, 1, 2 do
			Draw.post(t, side * 3.6, z, y - above - finish * 0.5, y + over + 0.4, 0.8, TIMBER, M.Wood)
			bar(t, V(side * 2.6 * finish, y + over, z), V(0, y, z), 0.24, IRON, "Flat", M.Metal)
		end
		t.Put(V(8.4, 0.7, 0.8), C(0, y + over, z) * A(0, 0, if finish == 0 then 0.03 else -0.04), TIMBER, nil, M.Wood)
		t.Oval(V(1, 1, 0.5), V(0, y + 0.1, z), MINT, "Glow")
	end
	local before: Vector3? = nil
	for hang = 0, 6 do
		local share = hang / 6
		local point = V(-3.6 - 1.6 * math.sin(share * PI), way.Y * share + 0.9 - math.sin(share * PI) * 1.6, 1.4 + (way.Z - 2.8) * share)
		if before then
			bar(t, before, point, 0.14, PAPER, "Flat", M.Fabric)
		end
		before = point
		if hang > 0 and hang < 6 then
			local cloth = t.Put(V(0.14, 2.4, 2), C(point - V(0, 1.2, 0)), vary(t, CLOTHS[(hang + index) % 4 + 1]), "Flat", M.Fabric)
			WorldVfx.swing({ cloth }, point, 0.18, hang)
		end
	end
end

-- A big round cushion, or a parasol on a crooked pole if it stands in the air.
local function pad(t: Tool, size: Vector3, index: number, down: number?)
	local wide = size.X
	local color = CLOTHS[index % 2 * 2 + 1]
	t.Round(V(wide, 0.7, wide), V(0, -0.36, 0), color, nil, M.Fabric)
	t.Oval(V(wide * 0.98, 0.7, wide * 0.98), V(0, -0.1, 0), color, "Flat", M.Fabric)
	for stripe = 0, 2 do
		t.Put(V(wide * 0.99, 0.1, 0.7), C(0, 0.21, 0) * A(0, stripe * PI / 3, 0), PAPER, "Flat", M.Fabric)
	end
	local ring = t.Round(V(wide + 0.5, 0.3, wide + 0.5), V(0, -0.7, 0), MINT, "Glow")
	t.Oval(V(1.3, 0.6, 1.3), V(0, 0.3, 0), MINT, "Glow")
	if down then
		t.Oval(V(wide * 0.9, 2.6, wide * 0.9), V(0, -1, 0), color:Lerp(BLACK, 0.2), nil, M.Fabric)
		bar(t, V(0, -1, 0), V(1.4, -down * 0.45, 0.6), 0.8, IRON, nil, M.Metal)
		bar(t, V(1.4, -down * 0.45, 0.6), V(0, -down, 0), 0.9, IRON, nil, M.Metal)
	end
	WorldVfx.light(ring, MINT, 12, 0.4)
end

local look: Draw.Look = {
	Walls = WALLS,
	WallMaterial = M.Plaster,
	Tall = 26,
	Sign = MINT,
	Roof = roof,
	Slope = slope,
	Fence = fence,
	Block = block,
	Beam = beam,
	Panel = panel,
	Bar = swingBar,
	Line = line,
	Pad = pad,
}

return look
