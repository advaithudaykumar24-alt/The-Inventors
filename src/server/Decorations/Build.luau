--!strict
-- Pieces of buildings that several places share: tiled roofs, gates, lanterns, bridges, fences
-- and barrels. Everything looks used: paint has faded, posts lean, tiles are missing and moss
-- grows where it is damp.

local Brush = require(script.Parent.Brush)

type Tool = Brush.Tool

local V, C, A, RGB = Vector3.new, CFrame.new, CFrame.Angles, Color3.fromRGB
local WHITE, BLACK = Color3.new(1, 1, 1), Color3.new(0, 0, 0)
local PI = math.pi
local M = Enum.Material
local vary, spin, bar = Brush.vary, Brush.spin, Brush.bar

local Build = {}

-- The colours of the festival islands: faded lacquer, old brass, slate tiles and warm paper.
Build.Red = RGB(178, 58, 44)
Build.DarkRed = RGB(120, 44, 40)
Build.Wood = RGB(142, 98, 66)
Build.DarkWood = RGB(86, 62, 50)
Build.Stone = RGB(150, 150, 156)
Build.Tile = RGB(72, 92, 122)
Build.Plaster = RGB(236, 226, 204)
Build.Brass = RGB(198, 156, 76)
Build.Paper = RGB(236, 156, 86)
Build.Water = RGB(98, 162, 178)
Build.Foam = RGB(226, 240, 246)

-- Roofs ---------------------------------------------------------------------------------

-- One storey of a roof that slopes to all four sides, from its lower edge to a smaller top.
local function slopes(t: Tool, y: number, wide: number, deep: number, topWide: number, topDeep: number, rise: number, color: Color3, isOpen: boolean?)
	local x, z = (wide - topWide) / 2, (deep - topDeep) / 2
	for _, side in { -1, 1 } do
		local turn = if side < 0 then C() else A(0, PI, 0)
		t.Wedge(V(topWide, rise, z), turn * C(0, y + rise / 2, -topDeep / 2 - z / 2), color, nil, M.ClayRoofTiles)
		t.Wedge(V(topDeep, rise, x), turn * A(0, PI / 2, 0) * C(0, y + rise / 2, -topWide / 2 - x / 2), color, nil, M.ClayRoofTiles)
		t.Corner(V(x, rise, z), turn * C(-topWide / 2 - x / 2, y + rise / 2, -topDeep / 2 - z / 2), color, nil, M.ClayRoofTiles)
		t.Corner(V(z, rise, x), turn * A(0, -PI / 2, 0) * C(-topDeep / 2 - z / 2, y + rise / 2, -topWide / 2 - x / 2), color, nil, M.ClayRoofTiles)
	end
	if not isOpen then
		t.Put(V(topWide, rise, topDeep), V(0, y + rise / 2, 0), color, nil, M.ClayRoofTiles)
	end
end

-- A strip of roof round a wall, between two floors of a house. wide and deep are its outside.
function Build.skirt(t: Tool, y: number, wide: number, deep: number, reach: number, rise: number, color: Color3?)
	slopes(t, y, wide, deep, wide - reach * 2, deep - reach * 2, rise, color or Build.Tile, true)
end

-- A plain roof that slopes to all four sides. Much lighter than a temple's, for villages.
function Build.hipRoof(t: Tool, y: number, wide: number, deep: number, rise: number, color: Color3?): number
	local tile = color or Build.Tile
	local ridge = math.max(wide - deep * 0.8, 0.8)
	t.Put(V(wide, 0.5, deep), V(0, y, 0), tile:Lerp(BLACK, 0.3), nil, M.WoodPlanks)
	slopes(t, y + 0.2, wide, deep, ridge, 0.6, rise, tile)
	bar(t, V(-ridge / 2 - 0.5, y + rise + 0.3, 0), V(ridge / 2 + 0.5, y + rise + 0.3, 0), 0.9, tile:Lerp(BLACK, 0.25), nil, M.Slate)
	return y + rise + 0.6
end

-- A pointed round roof. at is the middle of its lower edge.
function Build.cone(t: Tool, at: CFrame, wide: number, rise: number, color: Color3?)
	local tile = color or Build.Tile
	t.Round(V(wide * 0.985, 0.5, wide * 0.985), at * C(0, -0.1, 0), tile:Lerp(BLACK, 0.35), nil, M.WoodPlanks)
	t.Model("Cone", V(wide, rise, wide), at * C(0, rise / 2, 0), tile, nil, M.ClayRoofTiles)
end

-- A round strip of roof between two floors of a round house. inner is how wide the wall is.
local TAPER = 0.55 -- how wide the top of that model is, as a share of its foot
function Build.ringRoof(t: Tool, at: CFrame, wide: number, inner: number, rise: number, color: Color3?)
	local tile = color or Build.Tile
	-- Tall enough to go on inside the wall, so its flat top is never seen.
	local tall = rise * (1 - TAPER) / (1 - inner / wide)
	t.Round(V(wide * 0.985, 0.45, wide * 0.985), at * C(0, -0.1, 0), tile:Lerp(BLACK, 0.35), nil, M.WoodPlanks)
	t.Model("Taper", V(wide, tall, wide), at * C(0, tall / 2, 0), tile, nil, M.ClayRoofTiles)
end

-- Walls -----------------------------------------------------------------------------------

-- One floor of a timber house, from the middle of its foot. The beams show on the outside.
function Build.storey(t: Tool, at: CFrame, wide: number, high: number, deep: number, wall: Color3, wood: Color3?)
	local timber = wood or Build.DarkWood
	t.Put(V(wide, high, deep), at * C(0, high / 2, 0), wall, nil, M.Plaster)
	t.Put(V(wide + 1.1, 0.8, deep + 1.1), at * C(0, 0.35, 0), vary(t, timber), nil, M.Wood)
	t.Put(V(wide + 0.9, 0.7, deep + 0.9), at * C(0, high - 0.3, 0), vary(t, timber), nil, M.Wood)
	for _, x in { -1, 1 } do
		for _, z in { -1, 1 } do
			t.Round(V(1.3, high, 1.3), at * C(x * wide / 2, high / 2, z * deep / 2), vary(t, timber), nil, M.Wood)
		end
	end
end

-- A paper window with a wooden grid. at is on the wall, facing out along -Z.
function Build.window(t: Tool, at: CFrame, wide: number, high: number, light: Color3, isLit: boolean?)
	-- The glass lies deep between thick beams, with a sill below and a small ledge above.
	t.Put(V(wide, high, 0.3), at, light, if isLit then "Glow" else "Flat", M.SmoothPlastic)
	for _, side in { -1, 1 } do
		t.Put(V(0.42, high + 0.5, 0.95), at * C(side * (wide / 2 + 0.16), 0, 0), Build.DarkWood, nil, M.Wood)
	end
	t.Put(V(wide + 1.1, 0.42, 1.3), at * C(0, high / 2 + 0.2, 0), Build.DarkWood, nil, M.Wood)
	t.Put(V(wide + 1.3, 0.38, 1.7), at * C(0, -high / 2 - 0.2, 0), Build.Wood, nil, M.Wood)
	t.Put(V(0.2, high, 0.6), at, Build.DarkWood, "Flat", M.Wood)
	t.Put(V(wide, 0.2, 0.6), at * C(0, high * 0.12, 0), Build.DarkWood, "Flat", M.Wood)
end

-- A temple roof: shallow at the edge and steep at the top, with corners that turn up. y is the
-- bottom of its eaves. Returns the height of its ridge.
function Build.templeRoof(t: Tool, y: number, wide: number, deep: number, color: Color3?, old: boolean?): number
	local tile = color or Build.Tile
	local rise = math.min(wide, deep) * 0.13
	local midWide, midDeep = wide - deep * 0.42, deep * 0.58
	local ridge = math.max(wide - deep * 0.86, 0.6)
	t.Put(V(wide * 0.93, 0.35, deep * 0.93), V(0, y - 0.1, 0), Build.DarkWood, nil, M.WoodPlanks)
	t.Put(V(wide, 0.4, deep), V(0, y + 0.2, 0), tile:Lerp(BLACK, 0.18), nil, M.ClayRoofTiles)
	slopes(t, y + 0.4, wide, deep, midWide, midDeep, rise, tile)
	slopes(t, y + 0.4 + rise, midWide, midDeep, ridge, 0.7, rise * 1.75, tile:Lerp(WHITE, 0.05))
	local top = y + 0.4 + rise * 2.75
	-- The ridge along the top, with a round tile at each end.
	if ridge > 2 then
		bar(t, V(-ridge / 2 - 0.4, top + 0.15, 0), V(ridge / 2 + 0.4, top + 0.15, 0), 0.95, tile:Lerp(BLACK, 0.22), nil, M.Slate)
		for _, x in { -1, 1 } do
			t.Oval(V(0.6, 1.8, 1.3), C(x * (ridge / 2 + 0.3), top + 0.75, 0) * A(0, 0, x * -0.25), Build.Brass, nil, M.Metal)
		end
	end
	-- Rounded tiles down the four corners, and tips that curl up.
	local thick = math.clamp(math.min(wide, deep) * 0.035, 0.35, 0.75)
	for _, x in { -1, 1 } do
		for _, z in { -1, 1 } do
			local edge = V(x * wide / 2, y + 0.45, z * deep / 2)
			local bend = V(x * midWide / 2, y + 0.45 + rise, z * midDeep / 2)
			bar(t, edge, bend, thick, tile:Lerp(BLACK, 0.2), nil, M.Slate)
			bar(t, bend, V(x * ridge / 2, top, z * 0.35), thick, tile:Lerp(BLACK, 0.2), nil, M.Slate)
			local out = (edge - bend) * V(1, 0, 1)
			local tip = edge + out.Unit * thick * 2.4 + V(0, thick * 2.2, 0)
			bar(t, edge, tip, thick * 0.9, tile:Lerp(BLACK, 0.2), nil, M.Slate)
			t.Oval(V(thick, thick, thick) * 1.3, tip, Build.Brass, nil, M.Metal)
		end
	end
	-- Moss on the shady side, and in old roofs a hole where tiles fell in.
	local spots = math.clamp(math.round(wide / 7), 1, 4)
	for index = 1, spots do
		local x = t.Random:NextNumber(-0.42, 0.42) * wide
		t.Leaf(V(t.Random:NextNumber(1.4, 3), 0.5, t.Random:NextNumber(1, 1.8)), C(x, y + 0.75, (deep / 2 - 0.9) * (if index % 2 == 0 then 1 else -1)) * A(0, t.Random:NextNumber(-0.4, 0.4), 0), vary(t, Brush.Moss))
	end
	if old then
		local slope = math.atan2(rise, (deep - midDeep) / 2)
		local hole = C(wide * 0.16, y + 0.45 + rise * 0.55, -(deep + midDeep) / 4) * A(-slope, 0.3, 0)
		t.Put(V(wide * 0.12, 0.12, deep * 0.11), hole, RGB(38, 32, 32), "Flat", M.Wood)
		for beam = -1, 1 do
			t.Put(V(0.28, 0.2, deep * 0.13), hole * C(beam * wide * 0.04, 0.08, 0), Build.DarkWood, "Flat", M.Wood)
		end
	end
	return top
end

-- A simple roof with two sides, for huts and stalls. It bends, so it is flatter at its edges.
function Build.gable(t: Tool, y: number, wide: number, deep: number, rise: number, color: Color3?, material: Enum.Material?): number
	local tile = color or Build.Tile
	local rows = 3
	for _, side in { -1, 1 } do
		local from = V(0, y, side * deep / 2)
		for row = 1, rows do
			local share = row / rows
			local to = V(0, y + rise * share ^ 1.45, side * deep / 2 * (1 - share))
			local place = CFrame.lookAt((from + to) / 2, to)
			t.Put(V(wide - 0.15 * row, 0.42, (to - from).Magnitude + 0.35), place, vary(t, tile), nil, material or M.ClayRoofTiles)
			from = to
		end
		bar(t, V(-wide / 2, y - 0.1, side * deep / 2), V(wide / 2, y - 0.1, side * deep / 2), 0.4, tile:Lerp(BLACK, 0.25), nil, M.Slate)
	end
	bar(t, V(-wide / 2 - 0.4, y + rise + 0.15, 0), V(wide / 2 + 0.4, y + rise + 0.15, 0), 0.75, tile:Lerp(BLACK, 0.25), nil, M.Slate)
	return y + rise
end

-- Lanterns ------------------------------------------------------------------------------

-- A hanging paper lantern, by its top.
function Build.paperLantern(t: Tool, at: CFrame, size: number, color: Color3): { BasePart }
	local parts: { BasePart } = {
		t.Round(V(0.8, 0.22, 0.8) * size, at * C(0, -0.12 * size, 0), Build.DarkWood, "Flat", M.Wood),
		t.Oval(V(1.75, 1.95, 1.75) * size, at * C(0, -1.15 * size, 0), color, "Glow"),
		t.Round(V(0.8, 0.22, 0.8) * size, at * C(0, -2.18 * size, 0), Build.DarkWood, "Flat", M.Wood),
		t.Round(V(0.12, 0.8, 0.12) * size, at * C(0, -2.6 * size, 0), Build.Red, "Flat", M.Fabric),
	}
	for ring = -1, 1 do
		local wide = 1.77 * math.sqrt(1 - (ring * 0.5 / 0.975) ^ 2)
		table.insert(parts, t.Round(V(wide, 0.07, wide) * size, at * C(0, (-1.15 + ring * 0.5) * size, 0), color:Lerp(BLACK, 0.5), "Flat", M.Wood))
	end
	return parts
end

-- A garden lantern of old stone. broken leaves out its light and tips its roof.
function Build.stoneLantern(t: Tool, broken: boolean?)
	local stone = Build.Stone
	local turn = A(t.Random:NextNumber(-0.04, 0.04), 0, t.Random:NextNumber(-0.04, 0.04))
	t.Round(V(2.6, 0.5, 2.6), V(0, 0.25, 0), vary(t, stone), "Solid", M.Slate)
	t.Round(V(1.9, 0.5, 1.9), V(0, 0.7, 0), vary(t, stone), nil, M.Slate)
	t.Round(V(0.95, 2.4, 0.95), turn * C(0, 1.9, 0), stone, "Solid", M.Slate)
	t.Round(V(2, 0.45, 2), turn * C(0, 3.15, 0), vary(t, stone), nil, M.Slate)
	local head = if broken then turn * C(0.35, 0, 0) * A(0, 0, -0.18) else turn
	for corner = 0, 3 do
		t.Put(V(0.28, 1.15, 0.28), head * A(0, corner * PI / 2, 0) * C(0.55, 3.9, 0.55), stone, nil, M.Slate)
	end
	if not broken then
		local lamp = t.Oval(V(0.95, 0.95, 0.95), head * C(0, 3.9, 0), Build.Paper, "Glow")
		Brush.light(lamp, 11)
	end
	t.Round(V(2.5, 0.28, 2.5), head * C(0, 4.55, 0), stone:Lerp(BLACK, 0.15), nil, M.Slate)
	t.Oval(V(2.3, 1.5, 2.3), head * C(0, 4.7, 0), stone:Lerp(BLACK, 0.1), nil, M.Slate)
	t.Oval(V(0.55, 0.75, 0.55), head * C(0, 5.6, 0), vary(t, stone), nil, M.Slate)
	Brush.moss(t, head * C(0, 4.75, -0.9), 1.4)
	Brush.weeds(t, 1.4, 4, stone)
end

-- Gates ---------------------------------------------------------------------------------

-- A shrine gate with round pillars. Its paint is worn off near the ground. broken is the side (-1
-- or 1) where the pillar has snapped and the beams have come down.
function Build.torii(t: Tool, width: number, height: number, color: Color3?, broken: number?)
	local red = color or Build.Red
	local thick = math.clamp(height * 0.115, 0.9, 2.4)
	local beam = thick * 0.72
	local function beams(side: number)
		-- The ends of the top beam curve up.
		for step = 0, 2 do
			local x = width / 2 + step * width * 0.075
			local lift = step * step * height * 0.012
			local at = C(side * (x + width * 0.0375), height + thick * 0.35 + lift, 0) * A(0, 0, side * step * 0.075)
			t.Put(V(width * 0.08 + 0.2, beam, beam * 1.25), at, red, nil, M.Wood)
			t.Put(V(width * 0.085 + 0.2, beam * 0.5, beam * 1.75), at * C(0, beam * 0.72, 0), Build.DarkRed, nil, M.Wood)
		end
	end
	for _, side in { -1, 1 } do
		local isBroken = side == broken
		local tall = if isBroken then height * 0.44 else height
		local foot = C(side * (width / 2 + height * 0.035), 0, 0)
		local pillar = foot * A(0, 0, side * 0.035)
		t.Round(V(thick * 1.7, thick * 0.5, thick * 1.7), foot * C(0, thick * 0.25, 0), Build.Stone, "Solid", M.Slate)
		t.Round(V(thick, tall, thick), pillar * C(0, tall / 2, 0), vary(t, red), "Solid", M.Wood)
		t.Round(V(thick * 1.1, height * 0.13, thick * 1.1), pillar * C(0, height * 0.065 + thick * 0.4, 0), RGB(52, 46, 46), nil, M.Wood)
		t.Round(V(thick * 1.03, height * 0.07, thick * 1.03), pillar * C(0, height * 0.2, 0), Build.Wood, "Flat", M.Wood) -- bare wood
		if isBroken then
			for splinter = 1, 6 do -- a splintered top
				local tip = t.Random:NextNumber(0.5, 1.5) * thick
				t.Round(V(thick * 0.26, tip, thick * 0.2), pillar * C(0, tall, 0) * A(0, splinter * 1.05, 0) * C(0, tip * 0.35, thick * 0.3) * A(t.Random:NextNumber(-0.12, 0.12), 0, 0), RGB(178, 138, 98), nil, M.Wood)
			end
		else
			t.Round(V(thick * 1.25, thick * 0.3, thick * 1.25), pillar * C(0, height * 0.97, 0), Build.DarkRed, nil, M.Wood)
			beams(side)
		end
	end
	if broken then
		-- What still hangs on the good pillar, and the rest leaning on the broken one.
		local reach = width * 0.64
		local middle = -broken * (width / 2 - reach / 2)
		t.Put(V(reach, beam, beam * 1.25), V(middle, height + thick * 0.35, 0), vary(t, red), nil, M.Wood)
		t.Put(V(reach - thick, beam * 0.5, beam * 1.75), V(middle - broken * thick * 0.5, height + thick * 0.35 + beam * 0.72, 0), Build.DarkRed, nil, M.Wood)
		bar(t, V(-broken * width * 0.6, height * 0.78, 0), V(broken * width * 0.02, height * 0.78, 0), beam * 0.9, vary(t, red), nil, M.Wood)
		bar(t, V(broken * width * 0.52, height * 0.42, -thick), V(broken * width * 0.12, 0, -thick * 2.6), beam, Build.DarkRed, nil, M.Wood)
		Brush.moss(t, C(-broken * width * 0.25, height + thick * 0.35 + beam, -beam * 0.5), width * 0.3)
		Brush.ivy(t, C(-broken * (width / 2 + thick * 0.3), height * 0.7, -thick * 0.52), thick, height * 0.55)
	else
		t.Put(V(width + 0.4, beam, beam * 1.25), V(0, height + thick * 0.35, 0), vary(t, red), nil, M.Wood)
		t.Put(V(width + 0.4, beam * 0.5, beam * 1.75), V(0, height + thick * 0.35 + beam * 0.72, 0), Build.DarkRed, nil, M.Wood)
		bar(t, V(-width * 0.6, height * 0.78, 0), V(width * 0.6, height * 0.78, 0), beam * 0.9, vary(t, red), nil, M.Wood)
		t.Put(V(thick * 1.3, height * 0.17, 0.4), V(0, height * 0.885, 0), Build.DarkWood, nil, M.Wood)
		t.Put(V(thick * 0.95, height * 0.13, 0.5), V(0, height * 0.885, 0), Build.Brass, nil, M.Metal)
		Brush.moss(t, C(width * 0.22, height + thick * 0.35 + beam, -beam * 0.5), width * 0.2)
	end
	for _, side in { -1, 1 } do
		local around = t.Random:NextNumber(0, 3)
		for index = 1, 3 do
			local size = t.Random:NextNumber(0.8, 1.4)
			t.Leaf(V(size * 1.3, size, size), C(side * width / 2, size * 0.25, 0) * A(0, around + index * 2.1, 0) * C(0, 0, thick * 0.95), vary(t, Brush.Moss))
		end
	end
end

-- Bridges and fences --------------------------------------------------------------------

-- An arched bridge along Z. Its boards don't match, because some have been replaced.
function Build.bridge(t: Tool, length: number, width: number, rise: number)
	local count = math.round(length / 1.5)
	local function getPoint(share: number): CFrame -- share goes from -1 to 1
		return C(0, rise * (1 - share * share), share * length / 2) * A(math.atan(4 * rise * share / length), 0, 0)
	end
	for index = 1, count do
		local place = getPoint((index - 0.5) / count * 2 - 1)
		local shade = if t.Random:NextNumber() < 0.14 then RGB(178, 140, 100) else vary(t, Build.Wood)
		t.Put(V(width + t.Random:NextNumber(-0.35, 0.25), 0.6, length / count + 0.18), place, shade, "Solid", M.Wood)
	end
	local posts = math.round(length / 5)
	for _, side in { -1, 1 } do
		local x = side * (width / 2 - 0.4)
		bar(t, (C(x, -0.6, 0) * getPoint(-1)).Position, (C(x, -0.6, 0) * getPoint(-0.33)).Position, 0.8, Build.DarkWood, nil, M.Wood)
		bar(t, (C(x, -0.6, 0) * getPoint(-0.33)).Position, (C(x, -0.6, 0) * getPoint(0.33)).Position, 0.8, Build.DarkWood, nil, M.Wood)
		bar(t, (C(x, -0.6, 0) * getPoint(0.33)).Position, (C(x, -0.6, 0) * getPoint(1)).Position, 0.8, Build.DarkWood, nil, M.Wood)
		for index = 0, posts do
			local place = C(x, 0, 0) * C(getPoint(index / posts * 2 - 1).Position)
			t.Put(V(0.75, 3.3, 0.75), place * C(0, 1.4, 0), vary(t, Build.Red), "Solid", M.Wood)
			t.Oval(V(0.95, 0.95, 0.95), place * C(0, 3.35, 0), Build.Brass, "Flat", M.Metal)
			if index > 0 then
				local before = getPoint((index - 1) / posts * 2 - 1).Position
				local here = getPoint(index / posts * 2 - 1).Position
				for _, height in { 1.35, 2.6 } do
					bar(t, before + V(x, height, 0), here + V(x, height, 0), 0.38, vary(t, Build.DarkRed), nil, M.Wood)
				end
			end
		end
	end
	for _, side in { -1, 1 } do
		Brush.moss(t, C(side * width / 2, 0.1, -length * 0.42) * A(0, side * -PI / 2, 0), 2.6)
	end
end

-- Cloth, rope and water -----------------------------------------------------------------

-- A row of points along a curve that hangs between two places.
function Build.hang(from: Vector3, to: Vector3, sag: number, count: number): { Vector3 }
	local points = {}
	for index = 0, count do
		local share = index / count
		points[index + 1] = from:Lerp(to, share) - V(0, 4 * sag * share * (1 - share), 0)
	end
	return points
end

-- A cloth roof that hangs down a little in the middle of every strip, with a scalloped edge.
-- The cloth is too thin to be solid, so players stand on invisible boards just under it. The camera
-- ignores those, so it stays where it is for someone at the counter below.
function Build.awning(t: Tool, y: number, wide: number, deep: number, color: Color3, front: number)
	local strips = math.round(wide / 1.7)
	local function getPoint(x: number, step: number): Vector3
		local share = step / 4
		return V(x, y + 1.5 * (1 - share) - math.sin(share * PI) * 0.45, front + deep * (1 - share))
	end
	for step = 1, 4 do
		local from, to = getPoint(0, step - 1), getPoint(0, step)
		local board = t.Put(V(wide, 0.4, (to - from).Magnitude + 0.12), CFrame.lookAt((from + to) / 2, to) * C(0, -0.13, 0), color, "Solid", M.SmoothPlastic)
		board.Name = "AwningFloor"
		board.Transparency = 1
		board.CastShadow = false
	end
	for strip = 1, strips do
		local shade = vary(t, if strip % 2 == 0 then color else Build.Plaster)
		local x = (strip - 0.5) / strips * wide - wide / 2
		local last: Vector3? = nil
		for step = 0, 4 do
			local point = getPoint(x, step)
			if last then
				t.Put(V(wide / strips + 0.02, 0.14, (point - last).Magnitude + 0.12), CFrame.lookAt((last + point) / 2, point), shade, nil, M.Fabric)
			end
			last = point
		end
		t.Round(V(wide / strips, 0.12, wide / strips * 1.1), C(x, y - 0.35, front - 0.05) * A(PI / 2, 0, 0), shade, "Flat", M.Fabric)
	end
end

-- Falling water that follows a line of points, from the top down. The sheets overlap, so it
-- doesn't look like a flat board. fade is how much thinner it gets on the way down.
function Build.cascade(t: Tool, points: { Vector3 }, wide: number, fade: number?)
	for index = 1, #points - 1 do
		local from, to = points[index], points[index + 1]
		local place = CFrame.lookAt((from + to) / 2, to, if math.abs((to - from).Unit.Y) > 0.98 then Vector3.zAxis else Vector3.yAxis) * A(PI / 2, 0, 0)
		local long = (to - from).Magnitude
		for strand = -2, 2 do
			local wave = math.sin(strand * 2.1 + index * 1.7) * 0.3
			local sheet = t.Round(V(wide * 0.46, long * 1.04, 1.1), place * C(strand * wide * 0.14, 0, wave), Build.Water:Lerp(Build.Foam, 0.55 + wave), "Flat", M.SmoothPlastic)
			sheet.Transparency = 0.5 + (fade or 0) * index / #points
		end
		-- Lines of foam that run down it.
		for line = 1, math.round(wide * 0.7) do
			local x = (line / (wide * 0.7) - 0.55) * wide * 0.86
			local share = t.Random:NextNumber(0.35, 0.95)
			local foam = t.Oval(V(t.Random:NextNumber(0.25, 0.7), long * share, 0.5), place * C(x, (t.Random:NextNumber(-0.5, 0.5)) * (1 - share) * long, -0.55), WHITE, "Flat", M.SmoothPlastic)
			foam.Transparency = 0.35 + (fade or 0) * 1.3 * index / #points
		end
	end
end

-- Things ----------------------------------------------------------------------------------

function Build.barrel(t: Tool, at: CFrame, size: number, color: Color3?)
	local wood = vary(t, color or Build.Wood)
	t.Round(V(1.7, 2.3, 1.7) * size, at * C(0, 1.15 * size, 0), wood, "Solid", M.WoodPlanks)
	t.Round(V(1.95, 1.1, 1.95) * size, at * C(0, 1.15 * size, 0), wood, nil, M.WoodPlanks)
	for _, y in { 0.45, 1.85 } do
		t.Round(V(1.84, 0.16, 1.84) * size, at * C(0, y * size, 0), RGB(120, 92, 78), "Flat", M.CorrodedMetal)
	end
end

function Build.crate(t: Tool, at: CFrame, size: number, color: Color3?)
	local wood = vary(t, color or Build.Wood)
	t.Put(V(2, 2, 2) * size, at * C(0, size, 0), wood, "Solid", M.WoodPlanks)
	for _, x in { -0.95, 0.95 } do
		for _, z in { -0.95, 0.95 } do
			t.Put(V(0.24, 2.06, 0.24) * size, at * C(x * size, size, z * size), wood:Lerp(BLACK, 0.25), nil, M.Wood)
		end
	end
	t.Put(V(2.08, 0.24, 2.08) * size, at * C(0, 1.95 * size, 0), wood:Lerp(BLACK, 0.2), nil, M.Wood)
end

-- A low wall of loose stones along X.
function Build.stoneWall(t: Tool, length: number, height: number, color: Color3?)
	local stone = color or Build.Stone
	local rows = math.max(1, math.round(height / 1.1))
	for row = 1, rows do
		local x = -length / 2 + (row % 2) * 0.6
		while x < length / 2 - 0.4 do
			local wide = t.Random:NextNumber(1.2, 2.3)
			if row < rows or t.Random:NextNumber() < 0.7 then
				t.Oval(V(wide * 1.12, height / rows * 1.35, 1.7), C(x + wide / 2, (row - 0.5) * height / rows, t.Random:NextNumber(-0.12, 0.12)) * A(0, t.Random:NextNumber(-0.2, 0.2), 0), vary(t, stone), if row == 1 then "Solid" else nil, M.Slate)
			end
			x += wide
		end
	end
	Brush.moss(t, C(0, height, -0.5), length * 0.5)
end

-- Paving stones scattered in a strip along Z, some of them cracked or sunk.
function Build.flagstones(t: Tool, wide: number, length: number, color: Color3)
	local z = -length / 2
	while z < length / 2 do
		local row = t.Random:NextNumber(1.9, 2.7)
		local x = -wide / 2 + t.Random:NextNumber(-0.3, 0.3)
		while x < wide / 2 - 0.6 do
			local size = t.Random:NextNumber(1.8, 2.9)
			t.Round(V(size, 0.24, row * 0.96), C(x + size / 2, 0.03 + t.Random:NextNumber(-0.05, 0.03), z + row / 2) * A(0, t.Random:NextNumber(-0.14, 0.14), 0), vary(t, color), "Flat", M.Slate)
			x += size + 0.12
		end
		z += row + 0.1
	end
end

Build.spin = spin

return Build
