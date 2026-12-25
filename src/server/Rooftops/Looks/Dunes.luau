--!strict
-- The rooftops of Bellfall Dunes: what still stands of a city of bell founders, at midnight. Dark stone, bronze
-- that has gone green, glass that lightning made, and warm light only along the edges to land on. Everything that
-- starts a move is orange. An original design.

local Brush = require(script.Parent.Parent.Parent.Decorations.Brush)
local Draw = require(script.Parent.Parent.Draw)
local WorldVfx = require(script.Parent.Parent.Parent.WorldVfx)

type Tool = Brush.Tool

local V, C, A, rgb = Vector3.new, CFrame.new, CFrame.Angles, Color3.fromRGB
local PI = math.pi
local BLACK, WHITE = Color3.new(0, 0, 0), Color3.new(1, 1, 1)
local M = Enum.Material
local vary, bar = Brush.vary, Brush.bar

local STONE, PALE = rgb(112, 96, 142), rgb(150, 132, 176)
local TEAL, RIPPLE, NIGHT = rgb(90, 245, 220), rgb(28, 140, 140), rgb(34, 24, 48)
local BRONZE, DARK_BRONZE, PATINA = rgb(186, 138, 82), rgb(112, 80, 62), rgb(74, 128, 118)
local GLASS, BONE = rgb(150, 190, 214), rgb(212, 202, 218)
local EDGE = rgb(255, 226, 160)
local ORANGE = rgb(255, 146, 60)
local RUGS = { rgb(150, 54, 78), rgb(64, 96, 132), rgb(158, 104, 58) }

-- A bell, by its top.
local function bell(t: Tool, at: CFrame, size: number, color: Color3): { BasePart }
	return {
		t.Oval(V(1.7, 1.7, 1.7) * size, at * C(0, -0.85 * size, 0), color, nil, M.Metal),
		t.Round(V(1.72, 0.9, 1.72) * size, at * C(0, -1.3 * size, 0), color, nil, M.Metal),
		t.Round(V(2.2, 0.4, 2.2) * size, at * C(0, -1.9 * size, 0), color:Lerp(PATINA, 0.5), nil, M.CorrodedMetal),
		t.Oval(V(0.5, 0.7, 0.5) * size, at * C(0, -2.3 * size, 0), DARK_BRONZE, "Flat", M.Metal),
	}
end

local function tower(t: Tool, size: Vector3, index: number)
	local wide, tall, long = size.X, size.Y, size.Z
	Draw.belt(t, size, -1.1, 0.8, 0.35, DARK_BRONZE, M.CorrodedMetal)
	Draw.belt(t, size, -9.6, 1.1, 0.5, PALE, M.Slate)
	Draw.belt(t, size, -18.6, 1.1, 0.5, PALE, M.Slate)
	-- Round windows that go right through. Only a few are still lit.
	local columns = if wide >= 10 then 2 else 1
	for column = 1, columns do
		local x = (column - (columns + 1) / 2) * wide * 0.42
		local isLit = (index + column) % 3 == 0
		t.Round(V(2, long + 0.16, 4.6), C(x, -5.4, 0) * A(PI / 2, 0, 0), if isLit then RIPPLE:Lerp(TEAL, 0.35) else NIGHT, if isLit then "Glow" else "Flat", M.SmoothPlastic)
		t.Round(V(2, long + 0.16, 4.6), C(x, -14.2, 0) * A(PI / 2, 0, 0), NIGHT, "Flat", M.SmoothPlastic)
	end
	local rows = math.clamp(math.floor(long / 7), 1, 3)
	for row = 1, rows do
		local z = (row - (rows + 1) / 2) * long / rows
		local isLit = (index + row) % 4 == 0
		t.Round(V(4.6, wide + 0.16, 2), C(0, -5.4, z) * A(0, 0, PI / 2) * A(0, PI / 2, 0), if isLit then RIPPLE:Lerp(TEAL, 0.35) else NIGHT, if isLit then "Glow" else "Flat", M.SmoothPlastic)
	end
	-- It gets wider towards its foot, and sand has blown up against it.
	t.Put(V(wide + 1.6, 26, long + 1.6), C(0, -tall - 12, 0), vary(t, STONE:Lerp(BLACK, 0.12)), nil, M.Cobblestone)
	if index % 4 == 1 then
		Brush.crack(t, C(wide * 0.2, -8, long / 2 + 0.03) * A(0, PI, 0), 8, NIGHT)
	end
end

local function roof(t: Tool, size: Vector3, index: number, kind: string)
	local wide, long = size.X, size.Z
	if kind == "Plank" then -- the backbone of a sand whale
		t.Put(V(wide, 0.06, long), V(0, 0.02, 0), BONE, "Flat", M.Limestone)
		Draw.rim(t, size, EDGE, nil, 0.24)
		local count = math.round(long / 2.6)
		for piece = 1, count do
			local z = (piece - (count + 1) / 2) * long / count
			t.Oval(V(wide * 0.9, 2.6, 2.2), V(0, -1.9, z), vary(t, BONE), nil, M.Limestone)
			for side = -1, 1, 2 do
				bar(t, V(side * wide * 0.3, -2, z), V(side * wide * 0.72, -4.6, z), 0.5, vary(t, BONE), nil, M.Limestone)
			end
		end
		return
	end
	tower(t, size, index)
	Draw.rim(t, size, EDGE, nil, 0.3)
	if kind == "Hub" then
		Draw.rows(t, size, 2.75, PALE, M.Slate)
		-- A bronze plate with a star in it, where the great bell once hung.
		t.Round(V(8.4, 0.06, 8.4), V(0, 0.06, 0), BRONZE, "Flat", M.Metal)
		t.Round(V(7.2, 0.06, 7.2), V(0, 0.09, 0), STONE:Lerp(BLACK, 0.3), "Flat", M.Slate)
		for ray = 0, 3 do
			t.Put(V(0.5, 0.06, 6.6), C(0, 0.12, 0) * A(0, ray * PI / 4, 0), if ray % 2 == 0 then BRONZE else PATINA, "Flat", M.Metal)
		end
		for side = -1, 1, 2 do -- a bell in a frame at each end
			local x = side * (wide / 2 - 1.8)
			for z = -1, 1, 2 do
				Draw.post(t, x, z * 3.6, 0, 9, 0.8, DARK_BRONZE, M.CorrodedMetal)
			end
			bar(t, V(x, 9, -4.6), V(x, 9, 4.6), 0.8, DARK_BRONZE, nil, M.CorrodedMetal)
			local parts = bell(t, C(x, 8.6, 0), 2.1, BRONZE)
			WorldVfx.swing(parts, (parts[1].CFrame * C(0, 1.8, 0)).Position, 0.05, index + side)
			t.Put(V(3.2, 0.08, 8), V(side * (wide / 2 - 8), 0.07, 0), RUGS[(index + side) % 3 + 1], "Flat", M.Fabric)
			t.Put(V(2.2, 0.08, 7), V(side * (wide / 2 - 8), 0.1, 0), RUGS[(index + side + 1) % 3 + 1], "Flat", M.Fabric)
		end
		return
	end
	Draw.rows(t, size, 3, PALE:Lerp(STONE, 0.3), M.Slate)
	local side = if index % 2 == 0 then 1 else -1
	if index % 3 == 0 then -- a rug, hung out over the front
		t.Put(V(3.4, 0.1, 4), V(side * wide * 0.2, 0.08, long / 2 - 2), RUGS[index % 3 + 1], "Flat", M.Fabric)
		t.Put(V(3.4, 5, 0.12), V(side * wide * 0.2, -2.4, long / 2 + 0.5), RUGS[index % 3 + 1], "Flat", M.Fabric)
		t.Put(V(2.4, 4, 0.16), V(side * wide * 0.2, -2.4, long / 2 + 0.52), RUGS[(index + 1) % 3 + 1], "Flat", M.Fabric)
	elseif index % 3 == 1 then -- jars
		for jar = 0, 1 do
			local at = C(side * (wide / 2 - 0.9 - jar * 1.5), 0, long / 2 - 0.9 + jar * 0.1)
			local high = 2.2 - jar * 0.8
			t.Oval(V(1.5 - jar * 0.4, high, 1.5 - jar * 0.4), at * C(0, high * 0.48, 0), vary(t, RUGS[3]), "Flat", M.Slate)
			t.Round(V(0.8, 0.3, 0.8), at * C(0, high * 0.96, 0), RUGS[3]:Lerp(BLACK, 0.3), "Flat", M.Slate)
		end
	else -- a chime over the corner
		local x, z = side * (wide / 2 - 0.4), long / 2 - 0.5
		t.Round(V(0.3, 6, 0.3), V(x, 3, z), DARK_BRONZE, "Flat", M.CorrodedMetal)
		bar(t, V(x, 5.8, z), V(x + side * 2, 6.2, z), 0.25, DARK_BRONZE, "Flat", M.CorrodedMetal)
		local parts = bell(t, C(x + side * 1.9, 6.1, z), 0.7, BRONZE)
		WorldVfx.swing(parts, (parts[1].CFrame * C(0, 0.6, 0)).Position, 0.12, index)
	end
end

-- Sand that melted into glass, with light under it.
local function slope(t: Tool, size: Vector3, index: number)
	local wide, fall, long = size.X, size.Y, size.Z
	tower(t, V(wide, 26 - fall, long), index)
	local top, whole = Draw.onSlope(size)
	local sheet = t.Put(V(wide - 0.3, 0.12, whole), top * C(0, 0.05, 0), GLASS, "Flat", M.Glass)
	sheet.Transparency = 0.15
	for side = -1, 1, 2 do
		t.Put(V(0.4, 0.4, whole), top * C(side * wide / 2, 0, 0), EDGE, "Glow")
		t.Put(V(0.25, 0.06, whole * 0.9), top * C(side * wide * 0.3, 0.12, 0), RIPPLE, "Glow")
	end
	for arrow = -1, 1 do
		Draw.arrow(t, top * C(0, 0.16, arrow * 6), 4.4, ORANGE)
	end
end

local function fence(t: Tool, size: Vector3, index: number)
	bar(t, V(-size.X / 2, -0.3, 0), V(size.X / 2, -0.3, 0), 0.6, BRONZE, "Flat", M.Metal)
	bar(t, V(-size.X / 2, -2.7, 0), V(size.X / 2, -2.7, 0), 0.45, DARK_BRONZE, "Flat", M.CorrodedMetal)
	local count = math.round(size.X / 2.4)
	for post = 0, count do
		local x = (post / count - 0.5) * (size.X - 0.7)
		t.Put(V(0.7, size.Y, 0.7), V(x, -size.Y / 2, 0), PALE, "Flat", M.Slate)
		if post < count then
			local parts = bell(t, C(x + (size.X - 0.7) / count / 2, -0.6, 0), 0.62, if (post + index) % 2 == 0 then BRONZE else PATINA)
			WorldVfx.swing(parts, (parts[1].CFrame * C(0, 0.5, 0)).Position, 0.14, post)
		end
	end
end

-- A stone chest with a bronze lid that nobody could open.
local function block(t: Tool, size: Vector3, index: number)
	t.Put(V(size.X - 0.5, size.Y - 0.6, size.Z - 0.5), V(0, -size.Y / 2 - 0.3, 0), STONE, nil, M.Slate)
	t.Put(V(size.X, 0.7, size.Z), V(0, -0.35, 0), BRONZE, nil, M.Metal)
	t.Put(V(size.X, 0.5, size.Z), V(0, -size.Y + 0.25, 0), PALE, nil, M.Slate)
	for band = -1, 1, 2 do
		t.Put(V(0.6, size.Y, size.Z + 0.1), V(band * size.X * 0.3, -size.Y / 2, 0), DARK_BRONZE, nil, M.CorrodedMetal)
	end
	t.Oval(V(1.5, 1.5, size.Z + 0.3), V(0, -size.Y * 0.5, 0), if index % 2 == 0 then TEAL else ORANGE, "Glow")
end

local function beam(t: Tool, size: Vector3, _: number, above: number)
	local wide = size.X
	bar(t, V(-wide / 2, -size.Y / 2, 0), V(wide / 2, -size.Y / 2, 0), size.Z * 0.8, BRONZE, nil, M.Metal)
	for side = -1, 1, 2 do
		Draw.post(t, side * (wide / 2 - 0.2), 0, -above - size.Y, 0.6, 1.1, PALE, M.Slate)
		t.Oval(V(1.6, 1.6, 1.6), V(side * (wide / 2 - 0.2), 0.8, 0), BRONZE, nil, M.Metal)
	end
	for gong = -1, 1 do -- gongs that stand on it
		local disc = t.Round(V(2.2, 0.3, 2.2), C(gong * wide * 0.24, 1, 0) * A(PI / 2, 0, 0), if gong == 0 then BRONZE else PATINA, "Flat", M.Metal)
		t.Oval(V(0.8, 0.8, 0.5), disc.Position - V(0, 0, 0), DARK_BRONZE, "Flat", M.Metal).CFrame = disc.CFrame
	end
	t.Put(V(wide - 1.4, 0.24, 0.3), V(0, -size.Y + 0.1, size.Z / 2 - 0.1), ORANGE, "Glow")
end

-- A wall of glass in a bronze frame, hung with gongs.
local function panel(t: Tool, size: Vector3, index: number, side: number, roofs: number)
	local long, high = size.Z, size.Y
	local face = -side * size.X / 2
	local sheet = t.Put(V(size.X * 0.6, high - 1, long - 0.6), V(0, -high / 2, 0), GLASS:Lerp(STONE, 0.4), nil, M.Glass)
	sheet.Transparency = 0.12
	for edge = -1, 1, 2 do
		t.Put(V(size.X + 0.3, 1, long + 1), V(0, if edge > 0 then -0.5 else -high + 0.5, 0), DARK_BRONZE, nil, M.CorrodedMetal)
		Draw.post(t, 0, edge * (long / 2 - 0.2), -high - 30, 1.6, 1.8, DARK_BRONZE, M.CorrodedMetal)
		t.Oval(V(2.2, 2.2, 2.2), V(0, 2.2, edge * (long / 2 - 0.2)), BRONZE, nil, M.Metal)
	end
	local count = math.max(2, math.round(long / 9.5))
	for gong = 1, count do
		local at = C(face + side * 0.2, -4.4, long / 2 - (gong - 0.5) * long / count) * A(0, 0, PI / 2)
		t.Round(V(7.4, 0.5, 7.4), at, vary(t, if (gong + index) % 3 == 0 then PATINA else BRONZE), "Flat", M.Metal)
		t.Round(V(5.6, 0.6, 5.6), at, DARK_BRONZE, "Flat", M.CorrodedMetal)
		t.Round(V(4.9, 0.7, 4.9), at, BRONZE:Lerp(WHITE, 0.08), "Flat", M.Metal)
		t.Oval(V(1.9, 1.3, 1.9), at, BRONZE:Lerp(WHITE, 0.2), "Flat", M.Metal)
	end
	Draw.runway(t, face + side * 0.1, roofs + 4, long - 3, side, 3, ORANGE)
end

local function swingBar(t: Tool, long: number, index: number, down: number)
	for side = -1, 1, 2 do
		local x = side * (long / 2 + 0.3)
		Draw.post(t, x, 0, -down, 2.6, 1.1, DARK_BRONZE, M.CorrodedMetal)
		t.Round(V(1.9, 0.9, 1.9), V(x, 0, 0), BRONZE, nil, M.Metal)
		t.Oval(V(1.8, 1.8, 1.8), V(x, 3, 0), BRONZE, nil, M.Metal)
		bar(t, V(x, 2, 0), V(x + side * 2.2, 2.2, 0), 0.35, DARK_BRONZE, "Flat", M.CorrodedMetal)
		local parts = bell(t, C(x + side * 2, 2.1, 0), 0.9, BRONZE)
		WorldVfx.swing(parts, (parts[1].CFrame * C(0, 0.8, 0)).Position, 0.1, index + side)
	end
end

local function line(t: Tool, way: Vector3, index: number, above: number)
	Draw.gates(t, way, above, function(x, z, low, high)
		Draw.post(t, x, z, low, high, 0.9, DARK_BRONZE, M.CorrodedMetal)
		t.Oval(V(1.3, 1.3, 1.3), V(x, high + 0.4, z), BRONZE, "Flat", M.Metal)
	end, function(at)
		bar(t, at * V(-4.4, 0, 0), at * V(4.4, 0, 0), 0.8, BRONZE, nil, M.Metal)
		for side = -1, 1, 2 do
			local parts = bell(t, at * C(side * 4.2, -0.3, 0), 0.7, PATINA)
			WorldVfx.swing(parts, (parts[1].CFrame * C(0, 0.6, 0)).Position, 0.12, index + side)
		end
	end, BONE, ORANGE)
end

-- A great drum. In the air it stands on a pillar of the old city.
local function pad(t: Tool, size: Vector3, _: number, down: number?)
	local wide = size.X
	t.Round(V(wide * 0.94, 0.14, wide * 0.94), V(0, 0.03, 0), BONE, "Flat", M.Fabric)
	t.Round(V(wide * 0.4, 0.14, wide * 0.4), V(0, 0.07, 0), RUGS[1], "Flat", M.Fabric)
	t.Round(V(wide * 0.3, 0.14, wide * 0.3), V(0, 0.1, 0), BONE, "Flat", M.Fabric)
	local ring = t.Round(V(wide + 0.3, 0.34, wide + 0.3), V(0, -0.24, 0), ORANGE, "Glow")
	t.Round(V(wide, if down then 3.4 else 0.6, wide), V(0, if down then -2 else -0.5, 0), RUGS[1]:Lerp(BLACK, 0.25), nil, M.Wood)
	if down then
		for stud = 0, 9 do
			t.Oval(V(0.5, 0.5, 0.5), A(0, stud * PI / 5, 0) * C(0, -0.9, wide / 2), BRONZE, "Flat", M.Metal)
		end
		t.Round(V(wide + 0.3, 0.4, wide + 0.3), V(0, -3.6, 0), BRONZE, nil, M.Metal)
		t.Round(V(wide * 0.62, down - 3.6, wide * 0.62), V(0, -(down + 3.6) / 2, 0), STONE, nil, M.Slate)
		t.Round(V(wide * 0.8, 1.2, wide * 0.8), V(0, -8, 0), PALE, nil, M.Slate)
	end
	WorldVfx.light(ring, ORANGE, 12, 0.4)
end

local look: Draw.Look = {
	Walls = { STONE, STONE:Lerp(BLACK, 0.1), STONE:Lerp(WHITE, 0.06) },
	WallMaterial = M.Slate,
	Tall = 26,
	Sign = ORANGE,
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
