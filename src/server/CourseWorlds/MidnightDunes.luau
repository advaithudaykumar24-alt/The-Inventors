--!strict
-- Bellfall Dunes at midnight: silent, lonely and huge, as if something giant died here long ago.
-- A mountain of a cracked bell, the glass bones of sand whales, and light trapped in dark sand.
-- Keep it mostly empty: a few big shapes, smooth and worn down by the wind. Client/WorldSky makes
-- the night and the aurora. An original design. The daytime version is in DaytimeDunes.

local Brush = require(script.Parent.Parent.Decorations.Brush)
local Land = require(script.Parent.Parent.Land)
local Kit = require(script.Parent.Kit)
local WorldVfx = require(script.Parent.Parent.WorldVfx)

type Tool = Kit.Tool

local V, C, A, rgb = Vector3.new, CFrame.new, CFrame.Angles, Color3.fromRGB
local PI = math.pi
local BLACK, WHITE = Color3.new(0, 0, 0), Color3.new(1, 1, 1)
local M = Enum.Material
local drum, ball, topOf, isBeam, eachCorner = Kit.drum, Kit.ball, Kit.topOf, Kit.isBeam, Kit.eachCorner
local vary, bar = Brush.vary, Brush.bar

local SAND = rgb(118, 62, 104) -- dark plum
local TEAL, RIPPLE = rgb(90, 245, 220), rgb(28, 140, 140)
local BRONZE, DARK_BRONZE = rgb(186, 138, 82), rgb(112, 80, 62)
local PATINA = rgb(74, 128, 118) -- old bronze turns green
local GLASS, BONE = rgb(150, 190, 214), rgb(212, 202, 218)
local STONE = rgb(98, 84, 124)
local EDGE = rgb(255, 226, 160) -- around every place to land, and on nothing else

local function clear(part: Part, amount: number): Part
	part.Transparency = amount
	return part
end

local function glassBar(t: Tool, from: Vector3, to: Vector3, thick: number, color: Color3?): Part
	return bar(t, from, to, thick, color or GLASS, nil, M.Glass)
end

local function glassOval(t: Tool, size: Vector3, at: CFrame, color: Color3?): Part
	return t.Oval(size, at, color or GLASS, nil, M.Glass)
end

local function chime(t: Tool, top: Vector3, length: number, phase: number)
	local cord = t.Round(V(0.15, 2, 0.15), top - V(0, 1, 0), DARK_BRONZE, "Flat", M.Fabric)
	local tube = drum(t, 0.9, length, C(top - V(0, 2 + length / 2, 0)), vary(t, BRONZE), nil, M.Metal)
	WorldVfx.swing({ cord, tube }, topOf(cord), 0.08, phase)
end

-- Dunes -----------------------------------------------------------------------------------

-- How far through a dune this is, from 0 to 1. They curve across the course.
local function getPhase(x: number, along: number): number
	return (along + math.sin(x * 0.06) * 9 + math.noise(x * 0.03, along * 0.03) * 16) / 36
end

-- Long dunes: a slow climb, a sharp crest and a short drop. They grow to the sides.
local function ground(x: number, along: number, past: number): number
	local phase = getPhase(x, along) % 1
	local shape = if phase < 0.74 then (phase / 0.74) ^ 1.35 else 1 - Land.ease(0.74, 1, phase)
	local side = Land.ease(32, 52, math.abs(x))
	local height = -45 + shape * (10 + side * 8) + side * (15 + math.noise(x * 0.02, along * 0.018, 5) * 10)
	-- The bell crushed the sand into a heap.
	local heap = Land.ease(6, 34, past) * (1 - Land.ease(84, 140, past))
	return height + heap * (17 + 9 * math.sin(x * 0.07 + 1))
end

-- Light that glows under the sand, along the dunes.
local function ripples(t: Tool, heightAt: (x: number, along: number) -> number, length: number)
	for index = 1, 46 do
		local along = 34 + index / 46 * (length + 14)
		local start = t.Random:NextNumber(-50, 34)
		local phase = getPhase(start, along)
		local before: Vector3? = nil
		for step = 0, 4 do
			local x = start + step * 5
			-- Stay at the same height of the same dune.
			local there = along + (phase - getPhase(x, along)) * 36
			local point = V(x, heightAt(x, there) + 0.12, -there)
			if before and (point - before).Magnitude < 9 then
				bar(t, before, point, 0.42, RIPPLE, "Glow")
			end
			before = point
		end
	end
	for _ = 1, 9 do -- stones that the wind has uncovered
		local x, along = t.Random:NextNumber(-48, 48), t.Random:NextNumber(40, length)
		local size = t.Random:NextNumber(3, 7)
		Brush.rock(t, C(x, heightAt(x, along) - size * 0.2, -along), V(size * 1.3, size, size), STONE)
	end
end

-- A tower that sank on one side, with a silent bell in its top.
local function bellTower(t: Tool, index: number)
	local at = C(0, -18, 4) * A(0.05, 0, if index % 2 == 0 then 0.16 else -0.13)
	for floor = 0, 2 do
		local wide = 11 - floor * 1.4
		drum(t, wide, 13.4, at * C(0, 6.5 + floor * 13, 0), vary(t, STONE:Lerp(WHITE, floor * 0.05)), nil, if floor == 1 then M.Slate else M.Cobblestone)
		drum(t, wide + 1.4, 0.9, at * C(0, 13 + floor * 13, 0), vary(t, STONE:Lerp(WHITE, 0.12)), nil, M.Slate)
		drum(t, wide + 0.9, 0.7, at * C(0, 12.2 + floor * 13, 0), DARK_BRONZE, nil, M.CorrodedMetal)
	end
	Brush.crack(t, at * C(1.6, 21, -4.86), 7, rgb(34, 24, 48))
	local top = at * C(0, 39.4, 0)
	for corner = 0, 5 do
		local post = top * A(0, corner * PI / 3 + 0.3, 0)
		if corner ~= index % 6 then
			drum(t, 1.1, 8, post * C(0, 4, 3.4), vary(t, STONE:Lerp(WHITE, 0.12)), nil, M.Slate)
		else
			drum(t, 1.1, 2.6, post * C(0, 1.3, 3.4), STONE, nil, M.Slate) -- a pillar that broke off
		end
	end
	drum(t, 9.6, 1, top * C(0, 8.4, 0), DARK_BRONZE, nil, M.CorrodedMetal)
	t.Oval(V(9.2, 9, 9.2), top * C(0, 8.8, 0), PATINA, nil, M.CorrodedMetal)
	drum(t, 0.6, 4, top * C(0, 14.6, 0), BRONZE, nil, M.Metal)
	ball(t, 1.4, top * C(0, 16.4, 0), BRONZE, nil, M.Metal)
	Kit.lathe(t, top, { { 1.6, 7.8 }, { 2.8, 6.8 }, { 3.4, 4.6 }, { 5, 2.8 } }, 2, function(ring)
		return BRONZE:Lerp(PATINA, ring % 3 * 0.15), M.Metal
	end)
	t.Oval(V(1.7, 5.4, 0.8), at * C(0, 20, -4.6), RIPPLE, "Glow") -- one window, still lit
end

-- Lightning that struck the sand and stayed, as glass.
local function frozenLightning(t: Tool, index: number)
	local lean = if index % 2 == 0 then 1 else -1
	local points = { V(0, -16, 3), V(3 * lean, -7, 2), V(-1.5 * lean, 2, 3), V(3.5 * lean, 11, 1), V(0, 21, 3), V(4.5 * lean, 33, 2) }
	for piece = 1, #points - 1 do
		local thick = 2.4 - piece * 0.34
		glassBar(t, points[piece], points[piece + 1], thick)
		glassOval(t, V(1, 1, 1) * thick * 1.15, C(points[piece + 1]))
	end
	for _, arm in { { points[2], V(10 * lean, 1, 1), 1.1 }, { V(10 * lean, 1, 1), V(8.5 * lean, 9, 2), 0.7 }, { points[4], V(-7 * lean, 18, 4), 1 }, { V(-7 * lean, 18, 4), V(-6 * lean, 26, 4), 0.6 }, { points[3], V(-7 * lean, 5, 1), 0.7 } } do
		glassBar(t, arm[1] :: Vector3, arm[2] :: Vector3, arm[3] :: number)
	end
	local heart = t.Oval(V(4, 1.4, 4), C(0, -13, 2), TEAL, "Glow")
	WorldVfx.light(heart, TEAL, 28, 0.8)
	for shard = 0, 4 do -- sand that melted around it
		local turn = shard * 1.26
		glassOval(t, V(1.6, 4 - shard % 2 * 1.4, 1.6), C(math.sin(turn) * 3.4, -13, 2 + math.cos(turn) * 3.4) * A(math.cos(turn) * 0.4, 0, -math.sin(turn) * 0.4), TEAL:Lerp(GLASS, 0.6))
	end
end

-- The skull of a sand whale, resting on its chin. It points along the course.
local function whaleSkull(t: Tool)
	local at = C(0, -6, 3) * A(0, PI / 2 + 0.25, 0.1)
	glassOval(t, V(15, 14, 18), at * C(0, 4, 8))
	glassOval(t, V(12, 10, 16), at * C(0, 3, -2))
	glassOval(t, V(7, 5.4, 24), at * C(0, 1.4, -11) * A(-0.08, 0, 0))
	for side = -1, 1, 2 do
		for piece = 0, 3 do -- the jaw, bending in towards its tip
			local from = V(side * (5.6 - piece ^ 1.6 * 0.6), -3.4 - math.sin(piece / 4 * PI) * 1.2, 9 - piece * 7)
			local to = V(side * (5.6 - (piece + 1) ^ 1.6 * 0.6), -3.4 - math.sin((piece + 1) / 4 * PI) * 1.2, 2 - piece * 7)
			glassBar(t, at * from, at * to, 2.1 - piece * 0.3)
		end
		t.Oval(V(1.4, 4, 4.6), at * C(side * 5.5, 4.4, -2), rgb(30, 22, 52), "Flat", M.SmoothPlastic) -- an empty eye
		local spark = ball(t, 1.5, at * C(side * 6.1, 4.4, -2), TEAL, "Glow")
		if side == 1 then
			WorldVfx.light(spark, TEAL, 22, 0.6)
		end
	end
	for piece = 0, 4 do -- its neck, sinking into the dune
		local bone = at * C(0, 3 - piece * 2, 18 + piece * 3.6) * A(0.3, 0, 0)
		glassOval(t, V(5.4 - piece * 0.4, 5 - piece * 0.4, 3.4), bone)
		glassBar(t, (bone * C(0, 1, 0)).Position, (bone * C(0, 5 - piece * 0.6, 1.4)).Position, 0.9)
	end
end

-- A tree that dried out long ago.
local function deadTree(t: Tool, index: number)
	t.Model("TwistedTrunk", V(17, 28, 18), C(0, -2, 2) * A(0.06, index, 0.14), rgb(92, 74, 92), nil, M.Wood)
	for side = -1, 1, 2 do
		chime(t, V(side * 5, 7, -2), 2.4, index + side)
	end
end

-- Lower than other worlds' scenery, because it stands in the sand.
local function scenery(place: Tool, index: number)
	local t = Brush.inside(place, C(0, -19, 0), 1.2)
	local kind = index % 6
	if kind == 0 then
		whaleSkull(t)
	elseif kind == 2 then
		bellTower(t, index)
	elseif kind == 3 then
		frozenLightning(t, index)
	elseif kind == 5 then
		deadTree(t, index)
	end
	if kind % 3 == 1 then -- lights that drift up out of the sand
		local source = t.Oval(V(6, 1, 1.4), C(3, -14, -3) * A(0, 0.4, 0), TEAL, "Glow")
		WorldVfx.emit(source, { Texture = WorldVfx.Glow, Color = TEAL, Color2 = rgb(190, 150, 255), Size = 1.8, Grow = 0.4, Rate = 0.8, Life = 9, Speed = 2.2, Spread = 12, Pull = V(0.1, 0.05, 0), Light = 1, Fade = 0.25 })
	end
end

-- Over the course: ribs of a sand whale ----------------------------------------------------

local function rib(t: Tool, z: number, wide: number, high: number, broken: boolean)
	for side = -1, 1, 2 do
		local last = if broken and side == 1 then 5 else 7
		local before: Vector3? = nil
		for piece = 0, last do
			local turn = piece / 7 * PI / 2
			local at = V(side * math.cos(turn) * wide, -14 + math.sin(turn) * (high + 14), z + math.sin(turn * 2) * 1.2)
			if before then
				glassBar(t, before, at, 1 + piece * 0.14)
				glassOval(t, V(1, 1, 1) * (1.05 + piece * 0.14), C(at))
			end
			before = at
		end
	end
end

local function whaleRibs(t: Tool, index: number)
	for piece = -1, 1 do
		local high = 33 - math.abs(piece) * 1.5 - index
		rib(t, piece * 7, 23 - math.abs(piece), high, piece == index % 3 - 1)
		glassOval(t, V(5, 4.4, 7), C(0, high + 1, piece * 7))
		glassBar(t, V(0, high + 2, piece * 7), V(0, high + 6.4, piece * 7 + 1.6), 1.3)
		for side = -1, 1, 2 do
			glassBar(t, V(side * 1.6, high + 1.4, piece * 7), V(side * 4.4, high + 3, piece * 7 + 0.6), 0.9)
		end
	end
	for side = -1, 1, 2 do
		chime(t, V(side * 17.5, 15.5, 0), 4 + index, index + side)
		chime(t, V(side * 16.5, 17, 7), 2.6 + index, index - side)
	end
end

-- The platforms ---------------------------------------------------------------------------
-- Nothing here is wider than the platform at the top, and what lies on top is paper thin.

local function edges(t: Tool, size: Vector3)
	for side = -1, 1, 2 do
		t.Put(V(0.4, 0.1, size.Z), V(side * (size.X / 2 - 0.2), 0.04, 0), EDGE, "Glow")
		t.Put(V(size.X, 0.1, 0.4), V(0, 0.04, side * (size.Z / 2 - 0.2)), EDGE, "Glow")
	end
end

local function whaleBone(t: Tool, size: Vector3)
	t.Put(V(size.X * 0.98, 0.05, size.Z * 0.98), V(0, 0.01, 0), BONE, "Flat", M.Limestone)
	for side = -1, 1, 2 do
		for half = -1, 1, 2 do
			ball(t, 2.8, C(half * 0.9, -2.2, side * (size.Z / 2 - 1.4)), vary(t, BONE), nil, M.Limestone)
		end
	end
	drum(t, 2.2, size.Z - 3, C(0, -2.2, 0) * A(PI / 2, 0, 0), BONE:Lerp(BLACK, 0.1), nil, M.Limestone)
	Brush.crack(t, C(size.X / 2 - 1.95, 0.05, 1) * A(PI / 2, 0, 0), 3, rgb(120, 100, 128))
end

local function bellBeam(t: Tool, size: Vector3, index: number)
	t.Put(V(size.X * 0.98, 0.05, size.Z * 0.98), V(0, 0.01, 0), BRONZE, "Flat", M.Metal)
	for band = -1, 1 do
		t.Put(V(size.X - 0.1, 1.2, 1.2), V(0, -2.4, band * size.Z * 0.4), DARK_BRONZE, nil, M.CorrodedMetal)
	end
	for hang = -1, 1, 2 do
		chime(t, V(0, -2, hang * 3), 3.6 + hang, index + hang)
	end
end

local PADS: { (t: Tool, size: Vector3, index: number) -> () } = {
	-- The lip of an upturned bell.
	function(t, size)
		local wide = math.min(size.X, size.Z)
		t.Put(V(size.X * 0.98, 0.05, size.Z * 0.98), V(0, 0.01, 0), BRONZE, "Flat", M.Metal)
		drum(t, wide * 0.99, 1.5, C(0, -2.75, 0), vary(t, BRONZE), nil, M.Metal)
		Kit.lathe(t, C(), { { wide * 0.94, -3.5 }, { wide * 0.8, -6 }, { wide * 0.72, -10 }, { wide * 0.5, -13 } }, 3, function(ring)
			return BRONZE:Lerp(PATINA, 0.1 + ring * 0.07), if ring % 4 == 3 then M.CorrodedMetal else M.Metal
		end)
		t.Oval(V(wide * 0.5, 4, wide * 0.5), V(0, -13, 0), PATINA, nil, M.CorrodedMetal)
	end,
	-- A thick slab of glass, on glass that lightning left.
	function(t, size)
		t.Put(V(size.X * 0.98, 0.05, size.Z * 0.98), V(0, 0.01, 0), rgb(140, 185, 220), "Flat", M.Glass)
		clear(t.Put(V(size.X * 0.94, 1.8, size.Z * 0.94), C(0, -2.9, 0), GLASS, "Flat", M.Glass), 0.18)
		glassOval(t, V(size.X * 0.8, 4, size.Z * 0.8), C(0, -4, 0))
		t.Oval(V(size.X * 0.55, 1, size.Z * 0.55), V(0, -5.6, 0), RIPPLE, "Glow")
		glassBar(t, V(0, -4.4, 0), V(1.4, -11, 0.5), 2.2)
		glassBar(t, V(1.4, -11, 0.5), V(-1, -19, -0.5), 1.6)
		glassBar(t, V(1.4, -11, 0.5), V(3, -16, 1), 0.9)
	end,
	-- The backbone of a whale.
	function(t, size, index)
		t.Put(V(size.X * 0.98, 0.05, size.Z * 0.98), V(0, 0.01, 0), BONE, "Flat", M.Limestone)
		local wide = math.min(size.X, size.Z)
		for piece = 0, 3 do
			local at = C(0, -3.8 - piece * 3.6, 0) * A(0, 0, (piece + index) % 2 * 0.1 - 0.05)
			local color = vary(t, BONE:Lerp(SAND, piece * 0.12))
			t.Oval(V(1, 0, 1) * wide * (0.8 - piece * 0.07) + V(0, 3.9, 0), at, color, nil, M.Limestone)
			for side = -1, 1, 2 do
				bar(t, at.Position, (at * A(0, piece * 0.25, 0) * C(side * wide * (0.47 - piece * 0.04), 0.7, 0)).Position, 0.9, color, nil, M.Limestone)
			end
		end
	end,
}

local function platform(t: Tool, size: Vector3, index: number)
	edges(t, size)
	if isBeam(size) then
		if index % 2 == 0 then
			whaleBone(t, size)
		else
			bellBeam(t, size, index)
		end
	else
		PADS[index % #PADS + 1](t, size, index)
	end
	-- Small lights hang below the corners, so the platform can be found from the side too.
	eachCorner(size, 0.3, function(x, z)
		t.Oval(V(0.45, 1.5, 0.45), V(x, -2.6, z), EDGE, "Glow")
	end)
end

-- The great bell --------------------------------------------------------------------------

-- From the crown down to the lip: how wide and how high.
local BELL = { { 12, 77.5 }, { 34, 73 }, { 48, 65 }, { 58, 53 }, { 65, 37 }, { 71, 20 }, { 78, 3 }, { 87, -12 }, { 103, -28 } }

local function greatBell(t: Tool)
	-- Half buried, and leaning away as if it fell from the sky.
	local at = C(4, 14, -86) * A(-0.16, 0, -0.24)
	Kit.lathe(t, at, BELL, 9, function(_, share)
		return BRONZE:Lerp(DARK_BRONZE, 0.3):Lerp(PATINA, share ^ 3 * 0.55), M.SmoothPlastic -- greener near the damp sand
	end)
	-- The wide it is at a height, on its side.
	local function on(y: number): number
		for index = 1, #BELL - 1 do
			local high, low = BELL[index], BELL[index + 1]
			if y <= high[2] and y >= low[2] then
				return (low[1] + (high[1] - low[1]) * (y - low[2]) / (high[2] - low[2])) / 2
			end
		end
		return BELL[#BELL][1] / 2
	end
	for _, y in { 38, 34.6, 8, 4.5, -10 } do -- raised bands
		drum(t, on(y) * 2 + 2.2, 1.5, at * C(0, y, 0), BRONZE:Lerp(WHITE, 0.15), nil, M.SmoothPlastic)
	end
	for stud = 0, 17 do
		local turn = at * A(0, stud / 18 * 2 * PI, 0)
		t.Oval(V(3.4, 3.4, 2.4), turn * C(0, 45, on(45) + 0.3), BRONZE:Lerp(PATINA, stud % 3 * 0.25), nil, M.SmoothPlastic)
	end
	local loop: Vector3? = nil -- what it once hung from
	for step = 0, 6 do
		local turn = step / 6 * PI
		local point = (at * C(math.cos(turn) * 9, 76 + math.sin(turn) * 14, 0)).Position
		if loop then
			bar(t, loop, point, 5, DARK_BRONZE, nil, M.CorrodedMetal)
			ball(t, 5, C(point), DARK_BRONZE, nil, M.CorrodedMetal)
		end
		loop = point
	end
	for patch = 0, 8 do -- old bronze that has gone green
		local y = -16 + patch * 7
		local size = t.Random:NextNumber(9, 17)
		t.Oval(V(size, size * 0.7, 2), at * A(0, patch * 2.4 - 1, 0) * C(0, y, on(y) - 0.2) * A(-0.18, 0, patch), PATINA:Lerp(BRONZE, 0.25), "Flat", M.CorrodedMetal)
	end

	-- The crack, from the lip up to the shoulder. Each piece lies on the bell's side.
	local crack = { { -27, 0.02 }, { -15, -0.09 }, { -4, 0.05 }, { 8, -0.07 }, { 20, 0.06 }, { 32, -0.05 }, { 44, 0.09 }, { 56, 0 } }
	local pieces: { Part } = {}
	for index = 1, #crack - 1 do
		local low, high = crack[index], crack[index + 1]
		local wide = 9 - index
		for layer = 0, 1 do
			local out = 0.5 + layer * 0.7
			local from = (at * A(0, low[2], 0) * C(0, low[1], on(low[1]) + out)).Position
			local to = (at * A(0, high[2], 0) * C(0, high[1], on(high[1]) + out)).Position
			local place = CFrame.lookAt((from + to) / 2, to, at.LookVector) * A(PI / 2, 0, 0)
			local width = if layer == 0 then wide + 3.4 else wide
			local part = t.Oval(V(width, (to - from).Magnitude * 1.35, 2.6), place, if layer == 0 then rgb(38, 24, 42) else TEAL, if layer == 0 then "Flat" else "Glow", if layer == 0 then M.Slate else nil)
			if layer == 1 then
				table.insert(pieces, part)
			end
		end
	end
	-- Smaller cracks that branch off.
	for _, branch in { { 8, -0.07, 18, -0.3 }, { 20, 0.06, 33, 0.27 }, { -4, 0.05, 2, 0.28 } } do
		local from = (at * A(0, branch[2], 0) * C(0, branch[1], on(branch[1]) + 0.6)).Position
		local to = (at * A(0, branch[4], 0) * C(0, branch[3], on(branch[3]) + 0.6)).Position
		bar(t, from, to, 1.3, TEAL, "Glow")
	end
	-- Ghostly light pours out of it.
	for _, index in { 2, 4, 6 } do
		local part = pieces[index]
		local out = part.CFrame:VectorToObjectSpace(V(0, -14, 62))
		WorldVfx.shaft(part, Vector3.zero, out, TEAL, 8, 34)
	end
	WorldVfx.light(pieces[3], rgb(150, 215, 255), 45, 0.5) -- bluer, because teal turns bronze green
	WorldVfx.emit(pieces[2], { Texture = WorldVfx.Smoke, Color = TEAL, Color2 = rgb(130, 110, 230), Size = 9, Grow = 2, Rate = 2, Life = 6, Speed = 4, Spread = 30, Pull = V(0, -0.8, 0.6), Light = 0.6, Fade = 0.75 })
	WorldVfx.emit(pieces[4], { Texture = WorldVfx.Glow, Color = TEAL, Color2 = WHITE, Size = 2.2, Grow = 0.3, Rate = 2, Life = 8, Speed = 3, Spread = 50, Light = 1, Fade = 0.2 })

	-- Shards that broke off.
	for _, shard in { { V(18, 3, 13), C(-29, -3, -26) * A(0.7, 0.4, 0.3) }, { V(12, 2.6, 16), C(33, -7, -25) * A(0.5, -0.5, -0.3) }, { V(8, 2.2, 10), C(24, -10, -17) * A(0.2, 0.9, 0.5) } } do
		local size, place = shard[1] :: Vector3, shard[2] :: CFrame
		t.Round(size, place, BRONZE:Lerp(PATINA, 0.3), nil, M.CorrodedMetal)
		t.Round(size * V(0.86, 1.1, 0.86), place, DARK_BRONZE, nil, M.Metal)
	end
end

-- Its front looks along +Z, at the players.
local function wasteland(t: Tool)
	greatBell(t)
	for side = -1, 1, 2 do -- bells that no one will ever reach
		Kit.lathe(t, C(side * 118, 2 + side * 5, -128) * A(0, 0, side * 0.3), { { 10, 36 }, { 24, 28 }, { 31, 8 }, { 45, -14 }, { 48, -60 } }, 5, function()
			return rgb(84, 60, 104), M.SmoothPlastic
		end)
	end
end

local world: Kit.World = {
	Name = "BELLFALL DUNES",
	Step = rgb(150, 128, 178),
	Platform = platform,
	Arch = whaleRibs,
	Side = scenery,
	Finale = wasteland,
	Ground = ground,
	Cover = function(_, _, _, _)
		return M.Mud, M.Mud -- the same dark, soft ground as Mystic Hollow
	end,
	Plants = ripples,
	OwnOnly = true,
	Glow = TEAL,
	Air = {
		{ Texture = WorldVfx.Glow, Color = TEAL, Color2 = rgb(180, 140, 255), Size = 1.1, Grow = 0.4, Rate = 1.2, Life = 8, Speed = 1.2, Spread = 180, Light = 1, Fade = 0.3 },
	},
}

return world
