--!strict
-- What is left of the old world around the town: floating islands with broken gates, a pagoda,
-- a shrine and houses, held by giant chains, and drowned ruins in the sea between them. It is
-- all out of reach, except the post on the town's island that one chain is tied to.
-- Scenery puts a few of the same pieces (Ruins.Designs) on the town's own island.
--
-- Places are given as an angle and how far, from the middle of the plaza, like in Mountains.
-- Designs are drawn around the point where they stand, with their front facing -Z.

local CollectionService = game:GetService("CollectionService")

local Kit = require(script.Parent.Parent.CourseWorlds.Kit)
local Brush = require(script.Parent.Parent.Decorations.Brush)
local Build = require(script.Parent.Parent.Decorations.Build)
local Props = require(script.Parent.Parent.Decorations.Props)
local WorldVfx = require(script.Parent.Parent.WorldVfx)
local Chains = require(script.Parent.Chains)
local Ground = require(script.Parent.Ground)

type Tool = Props.Tool
type Chain = {
	Long: number, -- of each link
	Sag: number?,
	HasCharms: boolean?,
	-- Where it goes, as one of these. If that is another island, give both the same Phase.
	To: { number }?, -- angle, far and height. Without a height, it goes into the sea.
	Post: { number }?, -- x and forward of a post on the town's island
	Hang: number?, -- nowhere. It snapped, and this many links are left.
	Side: number?, -- for those: the side of the island that it hangs from, as an angle
}
type Isle = {
	Angle: number,
	Far: number,
	Height: number, -- of the grass, over the plaza
	Radius: number,
	Turn: number?, -- in degrees. 0 faces the town.
	Falls: number?, -- how long its waterfall is
	Phase: number?, -- islands with the same one rise and sink together
	Belt: boolean?, -- a chain all the way round it
	Chains: { Chain }?,
	Draw: (t: Tool) -> (),
}

local V, C, A, RGB = Vector3.new, CFrame.new, CFrame.Angles, Color3.fromRGB
local PI = math.pi

local SEA = -60 -- height of the sea

local M = Enum.Material
local vary, spin, bar, around = Brush.vary, Brush.spin, Brush.bar, Brush.around

local RED, DARK_RED = RGB(170, 66, 52), Build.DarkRed
local WOOD, DARK_WOOD = Build.Wood, Build.DarkWood
local STONE = RGB(156, 152, 152)
local STONE_DARK = RGB(116, 112, 116)
local STONE_LIGHT = RGB(186, 182, 178)
local PLASTER = RGB(214, 204, 182)
local GRASS = RGB(104, 140, 68)
local BRASS = Build.Brass
local WHITE, BLACK = Color3.new(1, 1, 1), Color3.new(0, 0, 0)
local WATER = RGB(170, 206, 220)
local RUNE = RGB(60, 190, 180)
local WARM = Build.Paper
local CLIFF = RGB(138, 126, 124)

local THEMES = {}
for _, theme in Props.Themes do
	THEMES[theme.Name] = theme
end
local BLOSSOM = THEMES["Blossom Garden"].Tree
local AUTUMN = THEMES["Autumn Woods"].Tree

local Ruins = {}

-- Pieces --------------------------------------------------------------------------------

local function mix(t: Tool, color: Color3, other: Color3, most: number): Color3
	return color:Lerp(other, t.Random:NextNumber(0, most))
end

-- Draws a design somewhere on another one.
local function at(t: Tool, place: CFrame, scale: number, draw: (Tool) -> ())
	draw(Brush.inside(t, place, scale))
end

-- Plants that hang down from along a line.
local function vines(t: Tool, from: Vector3, to: Vector3, count: number, long: number)
	for index = 1, count do
		local length = long * t.Random:NextNumber(0.4, 1)
		local spot = from:Lerp(to, (index - t.Random:NextNumber(0.2, 0.8)) / count)
		local green = vary(t, RGB(84, 122, 58))
		t.Round(V(0.18, length, 0.18), spot - V(0, length / 2, 0), RGB(86, 82, 52), "Flat", M.Fabric)
		for clump = 1, math.clamp(math.round(length / 3), 1, 4) do
			local size = math.clamp(length * 0.2, 1.2, 2.8) * (1.15 - clump * 0.13)
			t.Leaf(V(size, size * 1.5, size * 0.9), C(spot - V(0, length * (clump - 0.5) / math.clamp(math.round(length / 3), 1, 4), 0)) * spin(t), green)
		end
	end
end

local function rubble(t: Tool, count: number, reach: number, color: Color3)
	for _ = 1, count do
		local size = t.Random:NextNumber(1.2, 3)
		local spot = spin(t) * C(0, -0.1, t.Random:NextNumber(0.4, 1) * reach)
		Brush.rock(t, spot, V(size * 1.2, size * 0.8, size), mix(t, color, STONE_LIGHT, 0.4))
	end
end

-- A gate. broken is the side (-1 or 1) where the post has snapped and the beams have come down.
local function gate(t: Tool, width: number, height: number, broken: number?)
	Build.torii(t, width, height, RED, broken)
	local left = if broken == -1 then 0 else -width / 2
	local right = if broken == 1 then 0 else width / 2
	vines(t, V(left, height * 0.99, -height * 0.07), V(right, height * 0.99, -height * 0.07), 4, height * 0.36)
end

-- A stone lantern. Some still burn.
local function lantern(t: Tool, isLit: boolean)
	Build.stoneLantern(t, not isLit)
end

-- A cracked pillar, in round pieces that have slipped.
local function pillar(t: Tool, height: number, width: number, hasTop: boolean)
	t.Round(V(width * 1.75, width * 0.3, width * 1.75), V(0, width * 0.15, 0), STONE_DARK, "Solid", M.Slate)
	t.Round(V(width * 1.4, width * 0.3, width * 1.4), V(0, width * 0.42, 0), STONE, "Solid", M.Slate)
	local count = math.max(2, math.round(height / (width * 1.5)))
	for index = 1, count do
		local slip = C(t.Random:NextNumber(-0.06, 0.06) * width, (index - 0.5) / count * height, t.Random:NextNumber(-0.06, 0.06) * width)
		t.Round(V(width, height / count - 0.05, width), slip * A(t.Random:NextNumber(-0.015, 0.015), 0, t.Random:NextNumber(-0.015, 0.015)), mix(t, STONE, STONE_LIGHT, 0.7), "Solid", M.Limestone)
	end
	if hasTop then
		t.Round(V(width * 1.25, width * 0.25, width * 1.25), V(0, height + width * 0.1, 0), STONE, nil, M.Slate)
		t.Put(V(width * 1.55, width * 0.35, width * 1.55), V(0, height + width * 0.4, 0), STONE_LIGHT, nil, M.Slate)
		Brush.moss(t, C(0, height + width * 0.6, -width * 0.7), width * 1.2)
	else
		Brush.rock(t, C(width * 0.05, height - width * 0.25, 0), V(width * 0.95, width * 0.8, width * 0.9), STONE)
	end
	Brush.ivy(t, C(0, height * 0.75, -width * 0.52) * A(0, 0, 0), width * 0.9, height * 0.6)
	Brush.crack(t, C(width * 0.12, height * 0.35, -width * 0.505), width * 0.9)
	Brush.weeds(t, width * 0.95, 4, STONE)
end

-- One floor of a pagoda. gone is how much damage it has. The top one has a whole roof, and the
-- others only a strip of roof around them.
local function pagodaFloor(t: Tool, width: number, height: number, roofWidth: number, gone: number, isTop: boolean?)
	local half = width / 2
	Build.storey(t, C(), width, height, width, PLASTER, RED)
	Build.window(t, C(-width * 0.24, height * 0.52, -half - 0.12), width * 0.3, height * 0.5, WARM, true)
	Build.window(t, C(half + 0.12, height * 0.52, 0) * A(0, -PI / 2, 0), width * 0.3, height * 0.5, WARM, gone == 0)
	if gone > 0 then -- a hole in the wall, with beams across it
		t.Oval(V(width * 0.42, height * 0.72, 0.3), V(width * 0.24, height * 0.42, -half), RGB(40, 34, 34), "Flat", M.Slate)
		bar(t, V(width * 0.04, height * 0.3, -half - 0.2), V(width * 0.44, height * 0.62, -half - 0.2), 0.4, DARK_WOOD, nil, M.Wood)
		Brush.bricks(t, C(width * 0.12, height * 0.72, -half - 0.02), width * 0.2)
	else
		Build.window(t, C(width * 0.24, height * 0.52, -half - 0.12), width * 0.3, height * 0.5, WARM, true)
	end
	Brush.bricks(t, C(-width * 0.05, height * 0.2, -half - 0.02), width * 0.16)
	if isTop then
		Build.templeRoof(t, height, roofWidth, roofWidth, nil, gone > 0)
	else
		local reach = (roofWidth - width) / 2
		Build.skirt(t, height, roofWidth, roofWidth, reach + 0.6, reach * 0.62)
		for turn = 0, 3 do -- corners that curl up
			local tip = A(0, turn * PI / 2, 0) * C(roofWidth / 2, height + 0.2, roofWidth / 2)
			local inner = A(0, turn * PI / 2, 0) * C(half, height + reach * 0.6, half)
			bar(t, inner.Position, tip.Position, 0.5, Build.Tile:Lerp(BLACK, 0.2), nil, M.Slate)
			bar(t, tip.Position, (tip * C(0.9, 1.1, 0.9)).Position, 0.45, Build.Tile:Lerp(BLACK, 0.2), nil, M.Slate)
		end
	end
	vines(t, V(-roofWidth / 2, height, -roofWidth / 2), V(roofWidth * 0.1, height, -roofWidth / 2), 3, height * 0.8)
end

local function spire(t: Tool, place: CFrame)
	t.Round(V(0.5, 7, 0.5), place, BRASS, nil, M.Metal)
	for index = 1, 4 do
		t.Round(V(2.4 - index * 0.36, 0.3, 2.4 - index * 0.36), place * C(0, index * 1.1 - 2, 0), BRASS, "Flat", M.Metal)
	end
	t.Oval(V(0.9, 1.3, 0.9), place * C(0, 3.5, 0), BRASS, nil, M.Metal)
end

local function pagoda(t: Tool)
	t.Put(V(22, 2, 22), V(0, 1, 0), STONE, nil, M.Slate)
	Brush.moss(t, C(0, 2, -11), 14)
	at(t, C(0, 2, 0), 1, function(f)
		pagodaFloor(f, 13, 8, 22, 0)
	end)
	at(t, C(0, 12, 0), 1, function(f)
		pagodaFloor(f, 10.5, 7, 18.5, 0.36)
	end)
	at(t, C(-1, 21, 0.4) * A(0.05, 0.1, 0.12), 1, function(f) -- the top has slipped
		pagodaFloor(f, 8, 6, 15, 0.44, true)
	end)
	spire(t, C(-2.6, 35.2, 0.4) * A(0.06, 0, 0.24))
	-- What fell off lies in front.
	t.Put(V(7, 0.6, 5), C(11, 2.4, -11) * A(0.3, 0.5, -0.35), Build.Tile, nil, M.ClayRoofTiles)
	t.Put(V(5, 0.6, 4), C(14, 1.6, -5) * A(-0.2, 1.1, 0.3), Build.Tile:Lerp(WHITE, 0.08), nil, M.ClayRoofTiles)
	bar(t, V(5, 0.6, -14), V(13, 1.6, -10), 0.7, DARK_WOOD, nil, M.Wood)
	rubble(t, 6, 15, STONE)
end

-- A stone circle around a crystal that still floats.
local function altar(t: Tool)
	t.Round(V(35, 0.8, 35), V(0, 0.3, 0), STONE_DARK, nil, M.Slate)
	t.Round(V(20, 0.8, 20), V(0, 0.9, 0), STONE, nil, M.Slate)
	t.Round(V(10, 0.9, 10), V(0, 1.6, 0), STONE_LIGHT, nil, M.Slate)
	for index = 1, 24 do -- a ring of runes
		local turn = A(0, index * PI / 12, 0)
		t.Put(V(0.3, 0.12, if index % 3 == 0 then 1.7 else 0.9), turn * C(0, 1.32, 7.6) * A(0, index % 2 * 0.7, 0), RUNE, "Glow")
	end
	local heights = { 17, 15, 7, 17, 11, 17, 16, 5 }
	for index, height in heights do
		local turn = A(0, index * PI / 4, 0)
		at(t, turn * C(0, 0, 15) * A(0, PI, 0), 1, function(f)
			pillar(f, height, 2.8, height > 14)
		end)
		if height > 14 and heights[index % 8 + 1] > 14 then -- a stone beam from one to the next
			for piece = -1, 1 do
				t.Put(V(4.2, 1.7, 2.6), turn * A(0, PI / 8 + piece * 0.27, 0) * C(0, 19 - math.abs(piece) * 0.4, 14.4) * A(0, 0, t.Random:NextNumber(-0.05, 0.05)), mix(t, STONE_LIGHT, STONE, 0.8), nil, M.Slate)
			end
		end
	end
	bar(t, V(4, 1.6, -15), V(12, 1.8, -10), 2.7, STONE, nil, M.Limestone) -- one that fell
	local heart = Kit.crystal(t, 3.6, 10, C(0, 4.6, 0) * A(0.05, 0.3, 0.06), RUNE:Lerp(WHITE, 0.15))[1]
	for index = 1, 5 do
		Kit.crystal(t, 0.8, 2.4, A(0, index * 1.257, 0) * C(0, 6 + index % 3 * 2, 4.4) * A(0.3, index, 0.2), RUNE:Lerp(WHITE, index * 0.06))
	end
	WorldVfx.shaft(heart, V(0, 0, 0), heart.CFrame:VectorToObjectSpace(V(0, 70, 0)), RUNE, 5, 13)
end

-- A very old tree with a holy rope round it.
local function oldTree(t: Tool)
	local bark = RGB(98, 74, 58)
	t.Model("Trunk", V(26, 40, 26), V(0, 18.5, 0), bark, nil, M.Wood)
	t.Round(V(6.6, 15, 6.2), C(0, 6.5, 0) * A(0.02, 0, 0.03), bark, nil, M.Wood)
	around(t, 9, function(turn, index)
		local size = t.Random:NextNumber(1.8, 3)
		t.Oval(V(size, size * 0.9, 13), turn * C(0, 0.6, 5.4) * A(0.3, index % 2 * 0.3 - 0.15, 0), vary(t, bark), nil, M.Wood)
	end)
	local leaves = { RGB(206, 120, 152), RGB(240, 162, 190), RGB(255, 208, 222) }
	for index = 1, 11 do
		local wide = t.Random:NextNumber(12, 15)
		t.Leaf(V(wide, wide * 0.7, wide), A(0, index * 2 * PI / 11, 0) * C(0, 23 + index % 3 * 3, 12.6) * spin(t), vary(t, leaves[index % 2 + 1]))
	end
	for index = 1, 6 do
		t.Leaf(V(15, 10, 15), A(0, index * PI / 3, 0) * C(0, 32 + index % 2 * 2, 7) * spin(t), vary(t, leaves[index % 2 + 2]))
	end
	t.Leaf(V(17, 12, 17), V(0, 39, 0), leaves[3])
	-- The rope and its paper.
	local rope: Vector3? = nil
	for index = 0, 12 do
		local point = (A(0, index * PI / 6, 0) * C(0, 8.6 + math.sin(index * PI / 6) * 0.5, 3.7)).Position
		if rope then
			bar(t, rope, point, 1.3, vary(t, RGB(200, 172, 112)), nil, M.Fabric)
		end
		rope = point
	end
	for index = 1, 4 do
		local turn = A(0, index * PI / 2, 0)
		for fold = 0, 2 do
			t.Put(V(0.9, 1.1, 0.1), turn * C(fold % 2 * 0.4, 7.2 - fold, 4.4) * A(0, 0, (fold % 2 - 0.5) * 0.7), RGB(238, 232, 214), "Flat", M.Fabric)
		end
	end
	at(t, C(-11, 0, -9) * A(0, 0.4, 0), 1, function(f)
		lantern(f, true)
	end)
	at(t, C(11, 0, -9), 1, function(f)
		lantern(f, false)
	end)
	local crown = t.Put(V(26, 2, 26), V(0, 24, 0), WHITE, "Flat", M.SmoothPlastic)
	crown.Transparency = 1
	WorldVfx.emit(crown, { Texture = WorldVfx.Square, Flutter = true, Color = leaves[2], Color2 = leaves[3], Size = 0.9, Rate = 5, Life = 10, Speed = 1, Pull = V(0.5, -0.8, 0.2), Turn = 90 })
end

local function house(t: Tool)
	t.Put(V(17, 1.6, 13), V(0, 0.8, 0), STONE_DARK, nil, M.Cobblestone)
	at(t, C(0, 1.6, 0), 1, function(f)
		Build.storey(f, C(), 14, 7, 9.2, PLASTER)
		Build.window(f, C(-3.8, 3.4, -4.7), 3, 3.4, WARM, true)
		f.Oval(V(4.4, 5.6, 0.3), V(3.6, 2.8, -4.62), RGB(40, 34, 34), "Flat", M.Slate) -- a hole
		bar(f, V(1.8, 1.4, -4.9), V(5.6, 4.6, -4.9), 0.45, DARK_WOOD, nil, M.Wood)
		Brush.bricks(f, C(0.8, 5, -4.64), 2)
		Brush.ivy(f, C(-7.1, 6.6, 1) * A(0, PI / 2, 0), 5, 6)
		local top = Build.gable(f, 7, 18, 13, 5)
		-- Where the roof fell in, its rafters show.
		local slope = C(4, 8.3, -3.7) * A(-0.62, 0, 0)
		f.Put(V(5.6, 0.2, 4.2), slope * C(0, 0.55, 0), RGB(44, 36, 34), "Flat", M.Slate)
		for index = -1, 1 do
			bar(f, (slope * C(index * 1.9, 0.75, -2.3)).Position, (slope * C(index * 1.9, 0.75, 2.3)).Position, 0.35, WOOD, nil, M.Wood)
		end
		f.Leaf(V(6, 0.8, 3), C(-4, top - 2.4, -2.6) * A(-0.7, 0, 0), Brush.Moss)
	end)
	t.Put(V(6, 0.6, 4), C(8, 1.6, -8) * A(-0.4, 0.4, 0.2), Build.Tile, nil, M.ClayRoofTiles)
	rubble(t, 5, 11, STONE)
end

-- An arched bridge along Z that broke in the middle. Planks still hang in the air.
local function bridge(t: Tool, length: number, width: number)
	local count = math.round(length / 1.9)
	for index = 1, count do
		local share = (index - 0.5) / count * 2 - 1
		local isGap = math.abs(share) < 0.34
		local place = C(0, length * 0.14 * (1 - share * share), share * length / 2) * A(math.atan(0.56 * share), 0, 0)
		if isGap then
			place *= C(t.Random:NextNumber(-2.5, 2.5), t.Random:NextNumber(-5, 1), 0) * A(t.Random:NextNumber(-0.7, 0.7), t.Random:NextNumber(-0.7, 0.7), t.Random:NextNumber(-0.7, 0.7))
		end
		t.Put(V((if isGap then width * 0.7 else width) + t.Random:NextNumber(-0.6, 0.4), 0.6, 1.8), place, mix(t, WOOD, DARK_WOOD, 0.6), nil, M.Wood)
		if not isGap and index % 3 == 1 then
			for _, side in { -1, 1 } do
				t.Round(V(0.75, 4, 0.75), place * C(side * width / 2, 1.8, 0), vary(t, RED), nil, M.Wood)
				bar(t, (place * C(side * width / 2, 3.2, -2.8)).Position, (place * C(side * width / 2, 3.2, 2.8)).Position, 0.45, DARK_RED, nil, M.Wood)
			end
		end
	end
end

-- A round gate in what is left of a wall, to look through. Its top right has crumbled.
local function moonGate(t: Tool)
	local radius = 7.4
	for index = 0, 23 do
		local angle = index * PI / 12
		if index < 3 or index > 5 then
			local place = C(0, radius - 0.9, 0) * A(0, 0, -angle) * C(0, radius, 0)
			t.Put(V(2.15, 2.4 + index % 2 * 0.25, 2.5 + index % 3 * 0.12), place, mix(t, STONE, STONE_LIGHT, 0.8), "Solid", M.Slate)
		end
	end
	for _, side in { -1, 1 } do
		local tall = if side < 0 then 7.4 else 4.2
		at(t, C(side * 10.4, 0, 0), 1, function(f)
			f.Put(V(4.2, tall, 1.6), V(0, tall / 2, 0), STONE_DARK, "Solid", M.Cobblestone)
			Build.stoneWall(f, 4.8, tall + 0.6)
		end)
	end
	Brush.ivy(t, C(-9.6, 7, -0.9), 3.4, 6)
	Brush.moss(t, C(-1.6, 14.9, -1), 4)
	Brush.rock(t, C(8.6, -0.1, -5), V(3, 2.6, 2.6), STONE_LIGHT, "Solid")
	Brush.rock(t, C(5.6, -0.1, -6.4), V(2.6, 2.2, 2.6), STONE, "Solid")
	vines(t, V(-5.5, 13.4, -1.4), V(1.5, 14.8, -1.4), 5, 5)
	Brush.weeds(t, 7, 8, STONE)
end

-- Drowned things --------------------------------------------------------------------------

-- White water where something stands in the sea.
local function foam(t: Tool, width: number)
	for ring = 0, 2 do
		local part = t.Round(V(width * (1 + ring * 0.13), 0.3, width * (1 + ring * 0.13)), C(0, 0.55 - ring * 0.12, 0), WHITE:Lerp(WATER, ring * 0.35), "Flat", M.SmoothPlastic)
		part.Transparency = 0.45 + ring * 0.16
	end
end

local function drownedGate(t: Tool, width: number, height: number, broken: number?)
	for _, side in { -1, 1 } do
		at(t, C(side * width / 2, 0, 0), 1, function(f)
			foam(f, height * 0.26)
		end)
	end
	gate(t, width, height, broken)
end

-- A stone hand that reaches out of the sea, with a tree in its palm.
local function hand(t: Tool)
	foam(t, 40)
	t.Round(V(25, 36, 21), C(0, 13, 2) * A(-0.06, 0, 0), STONE, nil, M.Slate)
	t.Round(V(21, 27, 17), C(0, 40, 0) * A(-0.1, 0, 0), STONE_LIGHT, nil, M.Slate)
	t.Round(V(27, 6, 23), C(0, 30, 1) * A(-0.08, 0, 0), BRASS:Lerp(STONE_DARK, 0.4), nil, M.CorrodedMetal) -- a bracelet
	for index = -2, 2 do
		t.Oval(V(2, 3, 1), C(index * 4.4, 30, -10.6 + math.abs(index) * 0.7) * A(-0.08, 0, 0), RUNE, "Glow")
	end
	-- The palm looks up and at the town, and the fingers curl up behind the tree.
	local palm = C(0, 57, 3) * A(0.85, 0, 0)
	t.Oval(V(33, 32, 13), palm, STONE, nil, M.Slate)
	t.Oval(V(26, 22, 4), palm * C(0, -0.5, -5), GRASS, "Flat", M.Grass)
	for finger = 0, 3 do
		local joint = palm * C(-11.4 + finger * 7.6, 12, 0) * A(0, 0, (finger - 1.5) * -0.08)
		local long = ({ 0.86, 1.04, 1, 0.8 })[finger + 1]
		for bone, size in { V(7.4, 13, 7.6), V(6.6, 11, 6.8), V(5.8, 8, 6) } do
			joint *= A(-0.46, 0, 0)
			local length = size.Y * long
			if finger ~= 2 or bone < 3 then -- one fingertip is gone
				t.Oval(V(size.X * 1.08, size.X * 1.05, size.Z * 1.08), joint, STONE, nil, M.Slate)
				t.Round(V(size.X, length, size.Z), joint * C(0, length / 2, 0), mix(t, STONE_LIGHT, STONE, 0.8), nil, M.Slate)
				if bone == 3 then
					t.Oval(V(size.X, 7, size.Z), joint * C(0, length, 0), STONE_LIGHT, nil, M.Slate)
				end
			end
			joint *= C(0, length * 0.94, 0)
		end
	end
	local thumb = palm * C(14, -6, -2) * A(-0.5, 0, -0.85)
	t.Round(V(8, 14, 8), thumb * C(0, 6, 0), STONE_LIGHT, nil, M.Slate)
	local tip = thumb * C(0, 12.4, 0) * A(-0.5, 0, 0.5)
	t.Oval(V(8.4, 8.4, 8.4), tip, STONE, nil, M.Slate)
	t.Round(V(7, 8, 7), tip * C(0, 4, 0), STONE, nil, M.Slate)
	t.Oval(V(7, 7, 7), tip * C(0, 8, 0), STONE_LIGHT, nil, M.Slate)
	at(t, C((palm * C(-1, -3, -5)).Position), 2, BLOSSOM)
	vines(t, V(-13, 50, -8.6), V(13, 50, -8.6), 6, 14)
	for index = 1, 5 do
		Brush.crack(t, C(index * 3.6 - 10, 12 + index % 3 * 9, -9.4), 9)
	end
	rubble(t, 8, 26, STONE_DARK)
end

-- A giant's sword, where it landed.
local function sword(t: Tool)
	foam(t, 48)
	local blade = C(0, -32, 0) * A(-0.14, 0, 0.17)
	local steel = RGB(170, 178, 192)
	-- Shaped like a lens, so it is sharp on both sides.
	t.Round(V(20, 150, 4.4), blade * C(0, 52, 0), steel, nil, M.SmoothPlastic)
	t.Round(V(4.4, 146, 4.9), blade * C(0, 52, 0), steel:Lerp(BLACK, 0.22), nil, M.SmoothPlastic)
	for _, crack in { { 28, 0.5, 11 }, { 34, -0.7, 9 }, { 66, 0.6, 12 }, { 71, -0.4, 7 }, { 96, 0.7, 8 } } do
		t.Put(V(0.9, crack[3], 5.1), blade * C(crack[3] * 0.12, crack[1], 0) * A(0, 0, crack[2]), RUNE, "Glow")
	end
	for _, patch in { { -5, 40, 6, 24 }, { 4, 78, 7, 18 }, { -3, 108, 5, 14 } } do -- rust
		t.Oval(V(patch[3], patch[4], 4.6), blade * C(patch[1], patch[2], 0) * A(0, 0, 0.12), RGB(132, 88, 66), "Flat", M.CorrodedMetal)
	end
	local guard = blade * C(-1, 128, 0)
	t.Round(V(34, 3, 22), guard, BRASS:Lerp(STONE_DARK, 0.3), nil, M.CorrodedMetal)
	t.Round(V(28, 4.4, 17), guard, BRASS, nil, M.Metal)
	t.Round(V(8, 46, 7), guard * C(0, 25, 0), RGB(56, 46, 58), nil, M.Fabric)
	for index = 0, 8 do -- the wrapping
		t.Round(V(8.9, 2.6, 7.9), guard * C(0, 5 + index * 5, 0) * A(0, 0, if index % 2 == 0 then 0.22 else -0.22), DARK_RED, nil, M.Fabric)
	end
	t.Oval(V(12, 8, 11), guard * C(0, 50, 0), BRASS, nil, M.Metal)
	-- Torn cloth.
	local cloth = guard * C(5, 8, -4)
	for index = 1, 7 do
		cloth *= A(0.12 * math.sin(index), 0, -0.16) * C(1.2, -5.4, -0.6)
		t.Put(V(6.4 - index * 0.5, 6.6, 0.4), cloth, vary(t, RED), "Flat", M.Fabric)
	end
	Brush.moss(t, blade * C(0, 30, -2.4), 12)
	Brush.moss(t, blade * C(-3, 38, -2.4), 8)
	around(t, 10, function(turn, index)
		local size = t.Random:NextNumber(10, 18)
		Brush.rock(t, turn * C(0, -4, 17 + index % 3 * 4), V(size, size, size), mix(t, STONE_DARK, STONE, 0.7))
	end)
end

-- A pagoda that has sunk up to its top floors.
local function drownedPagoda(t: Tool, width: number, gone: number)
	foam(t, width * 1.05)
	at(t, C(0, -4, 0) * A(t.Random:NextNumber(-0.1, 0.1), 0, t.Random:NextNumber(0.08, 0.16) * (if gone > 0.35 then 1 else -1)), width / 22, function(f)
		pagodaFloor(f, 13, 8, 22, gone * 0.7)
		at(f, C(0, 10, 0), 1, function(top)
			pagodaFloor(top, 10, 7, 18, gone, true)
			spire(top, C(0, 16.4, 0))
		end)
	end)
end

-- What is left of the stone road to the mountains. It goes away along +Z, and its top is at the
-- height of the town.
local function oldRoad(t: Tool)
	local top = -SEA - 5
	for index = 0, 4 do
		local z = index * 36
		local width = 13 - index % 2
		local tall = if index == 2 then top * 0.72 else top - 4
		at(t, C(0, 0, z), 1, function(f)
			foam(f, 21)
			f.Round(V(19, 8, 17), V(0, 1, 0), STONE_DARK, nil, M.Slate)
			f.Put(V(width, tall, 9), V(0, tall / 2, 0), STONE_DARK:Lerp(STONE, 0.5), nil, M.Cobblestone)
			for _, side in { -1, 1 } do -- rounded ends, against the waves
				f.Round(V(9, tall, 9), V(side * width / 2, tall / 2, 0), STONE_DARK:Lerp(STONE, 0.5), nil, M.Cobblestone)
			end
			for band = 1, 3 do
				f.Put(V(width + 9, 1.6, 9.8), V(0, tall * band / 3.4, 0), STONE, nil, M.Slate)
			end
			Brush.ivy(f, C(0, tall * 0.9, -4.7), 7, 18)
			if index == 2 then
				Brush.rock(f, C(-2, tall - 2, 0), V(12, 8, 9), STONE)
			else
				f.Put(V(width + 5, 3, 14), V(0, top - 1.5, 0), STONE_LIGHT, nil, M.Slate)
			end
		end)
		-- The arch to the next pillar. The middle two have come down.
		if index == 0 or index == 3 then
			t.Put(V(15, 3.4, 27), V(0, top - 1.7, z + 18), mix(t, STONE, STONE_LIGHT, 0.7), nil, M.Cobblestone)
			for step = 0, 8 do -- a round arch below it
				local turn = (step / 8 - 0.5) * PI
				t.Put(V(13, 3, 5.6), C(0, top - 16.4, z + 18) * A(turn, 0, 0) * C(0, 13.2, 0), mix(t, STONE_DARK, STONE, 0.9), nil, M.Slate)
			end
			for _, side in { -1, 1 } do
				for post = 0, 6 do
					if t.Random:NextNumber() < 0.85 then
						t.Round(V(1.1, 2.4, 1.1), V(side * 7.2, top + 1.2, z + 4 + post * 4.7), STONE_LIGHT, nil, M.Slate)
					end
				end
				t.Put(V(1.4, 0.6, 31), C(side * 7.2, top + 2.6, z + 18) * A(0, 0, side * 0.03), STONE, nil, M.Slate)
				vines(t, V(side * 7.8, top - 3, z + 6), V(side * 7.8, top - 3, z + 30), 4, 20)
			end
			for clump = 1, 6 do
				t.Leaf(V(4, 0.8, 3), C(t.Random:NextNumber(-5, 5), top + 0.2, z + clump * 5), vary(t, Brush.Moss))
			end
			at(t, C(-5, top, z + 2), 1.3, function(f)
				lantern(f, true)
			end)
		elseif index == 1 then
			t.Put(V(15, 3.4, 12), C(0, top - 3.4, z + 10) * A(0.24, 0, 0), STONE, nil, M.Cobblestone)
			t.Put(V(14, 4, 17), C(3, 4, z + 20) * A(-0.7, 0.3, 0.3), STONE, nil, M.Cobblestone)
			Brush.rock(t, C(-4, -2, z + 16), V(12, 9, 10), STONE_DARK)
		end
	end
end

-- Where everything is ----------------------------------------------------------------------

local ISLES: { Isle } = {
	-- Beside the great portal, for players who join.
	{ Angle = 207, Far = 234, Height = 48, Radius = 33, Turn = -34, Falls = 54, Chains = {
		{ To = { 215.5, 244, -31 }, Long = 19 }, -- the bracelet of the stone hand
		{ To = { 198, 202 }, Long = 20, Sag = 6 },
	}, Draw = function(t)
		for index = -2, 3 do
			t.Put(V(9, 0.5, 6.4), C(t.Random:NextNumber(-0.6, 0.6), 0.2, index * 9 - 3) * A(0, t.Random:NextNumber(-0.12, 0.12), 0), mix(t, STONE_LIGHT, STONE, 0.7), "Flat")
		end
		for index, broken in { 0, 1, 0 } do
			at(t, C(0, 0, index * 15 - 32), 1, function(f)
				gate(f, 15, 17, if broken == 0 then nil else broken)
			end)
		end
		at(t, C(-17, 0, 8), 1.7, BLOSSOM)
		at(t, C(17, 0, 13), 1.3, BLOSSOM)
		for index = -1, 1 do
			at(t, C(11, 0, index * 13 - 4), 1.1, function(f)
				lantern(f, index ~= 0)
			end)
		end
		rubble(t, 5, 24, STONE)
	end },
	{ Angle = 148, Far = 278, Height = 47, Radius = 33, Turn = 24, Phase = 1, Chains = {
		{ To = { 163, 218, 24 }, Long = 17, Sag = 9 }, -- the small island beside it
		{ To = { 134, 264 }, Long = 20, Sag = 6 },
	}, Draw = function(t)
		at(t, C(2, 0, 3), 1.15, pagoda)
		at(t, C(-20, 0, -7), 1.3, AUTUMN)
		at(t, C(19, 0, -17), 1.1, function(f)
			lantern(f, true)
		end)
	end },
	-- On both sides of the shrine, for players who come by portal.
	{ Angle = 339, Far = 246, Height = 52, Radius = 31, Turn = 16, Falls = 54, Chains = {
		{ To = { 325, 240 }, Long = 20, Sag = 8 },
		{ Hang = 4, Side = 130, Long = 18 },
	}, Draw = function(t)
		at(t, C(0, 0, 2), 1, function(f)
			gate(f, 27, 31, 1)
		end)
		for index = 0, 5 do
			t.Put(V(12 - index * 0.4, 1, 5), C(t.Random:NextNumber(-0.5, 0.5), 0.3 - index * 2.4, -10 - index * 5) * A(t.Random:NextNumber(-0.1, 0.1), t.Random:NextNumber(-0.15, 0.15), t.Random:NextNumber(-0.1, 0.1)), mix(t, STONE_LIGHT, STONE, 0.8))
		end
		at(t, C(-20, 0, 8), 1.5, BLOSSOM)
		at(t, C(20, 0, 12), 1.1, BLOSSOM)
		at(t, C(-9, 0, -8), 1.2, function(f)
			lantern(f, true)
		end)
	end },
	{ Angle = 20, Far = 246, Height = 60, Radius = 30, Turn = 10, Belt = true, Chains = {
		{ To = { 40.6, 300, 35 }, Long = 20, Sag = 13, HasCharms = true }, -- the guard of the giant's sword
	}, Draw = function(t)
		altar(t)
		at(t, C(-21, 0, 10), 1.2, BLOSSOM)
	end },
	{ Angle = 61, Far = 236, Height = 46, Radius = 31, Turn = 0, Falls = 50, Chains = {
		{ To = { 45.8, 302, 30 }, Long = 20, Sag = 13, HasCharms = true }, -- the other side of the guard
	}, Draw = oldTree },
	{ Angle = 120, Far = 234, Height = 56, Radius = 27, Turn = -20, Chains = {
		{ To = { 107, 226 }, Long = 19, Sag = 5 },
	}, Draw = function(t)
		at(t, C(-7, 0, 4) * A(0, 0.3, 0), 1.05, house)
		at(t, C(12, 0, -8) * A(0, -0.8, 0), 0.8, house)
		at(t, C(15, 0, 9), 1.3, AUTUMN)
	end },
	-- The broken bridge goes between these two.
	{ Angle = 246, Far = 232, Height = 50, Radius = 21, Turn = 0, Phase = 2, Chains = {
		{ To = { 261.4, 236, 47 }, Long = 16, Sag = 7 },
	}, Draw = function(t)
		at(t, C(-4, 0, 6), 1.5, BLOSSOM)
		at(t, C(9, 0, -7), 1.1, function(f)
			lantern(f, true)
		end)
		at(t, C(-10, 0, -8), 1, function(f)
			pillar(f, 9, 2.6, false)
		end)
	end },
	{ Angle = 266, Far = 236, Height = 55, Radius = 23, Turn = -30, Phase = 2, Draw = function(t)
		gate(t, 17, 19, -1)
		at(t, C(11, 0, 9), 1.4, AUTUMN)
	end },
	{ Angle = 296, Far = 236, Height = 60, Radius = 28, Turn = 20, Falls = 56, Chains = {
		{ Hang = 6, Side = 100, Long = 19 },
	}, Draw = function(t)
		for index, height in { 17, 9, 17, 5 } do
			at(t, C(index * 9 - 22, 0, -4), 1, function(f)
				pillar(f, height, 3.2, height > 12)
			end)
			at(t, C(index * 9 - 22, 0, 9), 1, function(f)
				pillar(f, 22 - height, 3.2, height < 8)
			end)
		end
		at(t, C(17, 0, 4), 1.5, BLOSSOM)
	end },
	-- Steps climb from the low one to the high one.
	{ Angle = 84, Far = 214, Height = 26, Radius = 14, Turn = 0, Draw = function(t)
		at(t, C(-5, 0, 3), 1.1, BLOSSOM)
		at(t, C(6, 0, -4), 1, function(f)
			lantern(f, true)
		end)
	end },
	{ Angle = 97, Far = 246, Height = 84, Radius = 19, Turn = 14, Draw = function(t)
		gate(t, 14, 16)
		t.Round(V(9, 0.3, 12.4), C(0, 6.4, 0) * A(PI / 2, 0, 0), RUNE, "Glow").Transparency = 0.45
	end },
	-- Small ones, to fill the sky.
	{ Angle = 5, Far = 262, Height = 118, Radius = 12, Turn = 20, Draw = function(t)
		gate(t, 11, 13)
	end },
	{ Angle = 36, Far = 276, Height = 104, Radius = 11, Draw = function(t)
		at(t, C(0, 0, 1), 1.3, BLOSSOM)
	end },
	{ Angle = 180, Far = 268, Height = 98, Radius = 13, Turn = -12, Draw = function(t)
		gate(t, 12, 14, 1)
	end },
	{ Angle = 166, Far = 214, Height = 30, Radius = 11, Phase = 1, Chains = {
		{ Post = { 24, -106 }, Long = 18, Sag = 5 },
	}, Draw = function(t)
		at(t, C(1, 0, 1), 1.2, BLOSSOM)
	end },
	{ Angle = 192, Far = 208, Height = 24, Radius = 10, Turn = 30, Draw = function(t)
		pillar(t, 12, 3, true)
		at(t, C(5, 0, -4), 0.9, function(f)
			lantern(f, true)
		end)
	end },
	{ Angle = 230, Far = 262, Height = 108, Radius = 12, Draw = function(t)
		at(t, C(0, 0, 0), 1.2, AUTUMN)
	end },
	{ Angle = 316, Far = 226, Height = 34, Radius = 12, Turn = -30, Draw = function(t)
		at(t, C(-4, 0, 3), 1.1, BLOSSOM)
		at(t, C(5, 0, -3), 1, function(f)
			pillar(f, 8, 2.6, false)
		end)
	end },
	-- These two are held down like balloons.
	{ Angle = 322, Far = 280, Height = 112, Radius = 13, Chains = {
		{ To = { 316, 262 }, Long = 15, Sag = 12 },
	}, Draw = function(t)
		at(t, C(0, 0, 0), 1.4, BLOSSOM)
	end },
	{ Angle = 134, Far = 286, Height = 112, Radius = 13, Turn = 30, Chains = {
		{ To = { 128, 268 }, Long = 15, Sag = 12 },
	}, Draw = function(t)
		gate(t, 12, 14)
	end },
}

type Drowned = { Angle: number, Far: number, Turn: number, Draw: (t: Tool) -> () }
local DROWNED: { Drowned } = {
	-- The old way into the bay, seen from the lookout.
	{ Angle = 180, Far = 236, Turn = 0, Draw = function(t)
		drownedGate(t, 62, 74)
	end },
	{ Angle = 178, Far = 306, Turn = 8, Draw = function(t)
		drownedGate(t, 62, 78, 1)
	end },
	{ Angle = 183, Far = 366, Turn = -6, Draw = function(t)
		drownedGate(t, 62, 84)
	end },
	{ Angle = 218, Far = 250, Turn = 20, Draw = hand },
	{ Angle = 39, Far = 318, Turn = 0, Draw = sword },
	{ Angle = 152, Far = 226, Turn = 30, Draw = function(t)
		drownedPagoda(t, 34, 0.4)
	end },
	{ Angle = 160, Far = 286, Turn = -20, Draw = function(t)
		drownedPagoda(t, 40, 0)
	end },
	{ Angle = 116, Far = 206, Turn = 10, Draw = function(t)
		drownedPagoda(t, 30, 0.36)
	end },
	{ Angle = 236, Far = 208, Turn = 50, Draw = function(t)
		drownedPagoda(t, 32, 0.3)
	end },
	-- It starts at the end of the market street.
	{ Angle = 273.5, Far = 166, Turn = 0, Draw = oldRoad },
	{ Angle = 330, Far = 246, Turn = 20, Draw = function(t)
		drownedPagoda(t, 36, 0.4)
	end },
	{ Angle = 12, Far = 236, Turn = -14, Draw = function(t)
		drownedGate(t, 34, 40, -1)
	end },
	{ Angle = 74, Far = 226, Turn = 24, Draw = function(t)
		drownedPagoda(t, 34, 0.34)
	end },
}

-- For the town's own island, where players can walk up to them.
Ruins.Designs = {
	Gate = function(width: number, height: number, broken: number?): Props.Design
		return function(t)
			gate(t, width, height, broken)
			rubble(t, 4, width * 0.7, STONE)
		end
	end,
	Pillars = function(heights: { number }): Props.Design
		return function(t)
			for index, height in heights do
				at(t, C((index - (#heights + 1) / 2) * 7, 0, index % 2 * 1.4), 1, function(f)
					pillar(f, height, 2.4, height > 11)
				end)
			end
			rubble(t, 3 + #heights, 5 + #heights * 2, STONE)
		end
	end,
	MoonGate = moonGate :: Props.Design,
	-- The end of a giant chain, half in the ground. The first link is an arch to walk through.
	Links = function(t: Tool)
		local long = 20
		Chains.link(t, C(0, 1.4, 0) * A(PI / 2, 0, 0.06), long, false, "Solid")
		Chains.link(t, C(0.8, -0.5, -13) * A(0.05, 0.1, 0.04), long, false, "Solid")
		Chains.link(t, C(2.6, 0.6, -25.4) * A(-0.62, 0.16, PI / 2 - 0.16), long, true, "Solid")
		rubble(t, 4, 9, STONE)
	end,
}

-- Nothing out here has a shadow. They would only make dark spots on the mountains. The solid
-- end of a chain is on the town's island, so that one does.
local function finish(model: Model, parent: Instance)
	for _, part in model:GetDescendants() do
		if part:IsA("BasePart") and not part.CanCollide then
			part.CastShadow = false
		end
	end
	model.Parent = parent
end

-- center faces the way players look when they arrive.
function Ruins.build(parent: Instance, center: CFrame)
	local random = Random.new(23)
	local function placeAt(angle: number, far: number, height: number): CFrame
		return center * A(0, math.rad(-angle), 0) * C(0, height, -far) * A(0, PI, 0)
	end

	-- The sea is at the same height all around, so what floats on it doesn't move with the islands.
	local still = Instance.new("Model")
	still.Name = "OldPaths"

	-- Its model goes into the island's, so Client/TownLife moves it too.
	local function putChain(isle: Isle, island: Model, chain: Chain)
		local model = Instance.new("Model")
		model.Name = "Chain"
		local t = Props.tool(model, center, 1, random, true)
		local function spot(angle: number, far: number, height: number): Vector3
			return (center:Inverse() * placeAt(angle, far, height)).Position
		end
		local middle, radius = spot(isle.Angle, isle.Far, isle.Height), isle.Radius

		if chain.Hang then
			local angle = math.rad(chain.Side or 0)
			local from = middle + V(math.sin(angle) * radius * 0.8, -radius * 0.26, -math.cos(angle) * radius * 0.8)
			Chains.socket(t, C(from) * A(PI / 2, 0, 0), chain.Long)
			Chains.hanging(t, from, chain.Hang, chain.Long)
		else
			local look: Chains.Look = { Long = chain.Long, HasCharms = chain.HasCharms }
			local goal: Vector3
			if chain.Post then
				local x, forward = chain.Post[1], chain.Post[2]
				local base = V(x, Ground.getHeight(x, forward), -forward)
				local pull = ((middle - base) * V(1, 0, 1)).Unit
				at(t, CFrame.lookAt(base, base + pull), 1, Chains.post)
				goal = base + V(0, Chains.PostHeight, 0) - pull * (Chains.PostWidth / 2)
				look.Solid = 2
			else
				local to = chain.To :: { number }
				goal = spot(to[1], to[2], to[3] or SEA)
			end
			-- From the side of a big island, or from under a small one.
			local out = ((goal - middle) * V(1, 0, 1)).Unit
			local from = middle + (if radius > 16 then out * radius * 0.82 - V(0, radius * 0.3, 0) else V(0, -radius, 0))
			Chains.socket(t, CFrame.lookAt(from, goal), chain.Long)
			if chain.To and not chain.To[3] then
				at(Props.tool(still, center, 1, random, false), C(goal), 1, function(f)
					foam(f, chain.Long * 1.1)
				end)
				goal += (goal - from).Unit * 8
			elseif chain.Post or not isle.Phase then -- this end stays where it is
				model:SetAttribute("Fixed", center * goal)
				model:SetAttribute("Free", center * from)
			end
			Chains.between(t, from, goal, chain.Sag or 0, look)
		end
		model.Parent = island
	end

	for index, isle in ISLES do
		local model = Instance.new("Model")
		model.Name = "FloatingIsle"
		local radius = isle.Radius
		local place = placeAt(isle.Angle, isle.Far, isle.Height)
		local t = Props.tool(model, place, 1, random, false)
		local isBig = radius > 16

		-- The rock below, and grass on top that spills over the edge.
		Brush.hanging(t, C(0, -0.8, 0), radius, radius * 1.5, CLIFF)
		t.Round(V(radius * 1.94, 1.6, radius * 1.94), C(0, -0.8, 0), GRASS, nil, M.Grass)
		t.Round(V(radius * 1.8, 2.4, radius * 1.8), C(0, -2.4, 0), RGB(122, 98, 78), nil, M.Ground)
		local edges = if isBig then 16 else 9
		for index = 1, edges do
			local turn = A(0, index / edges * 2 * PI + t.Random:NextNumber(-0.1, 0.1), 0)
			local size = radius * t.Random:NextNumber(0.24, 0.36) + 1.6
			t.Leaf(V(size * 1.3, size * 0.5, size), turn * C(0, -0.7, radius * 0.95), vary(t, GRASS))
			if index % 2 == 0 then
				local from = (turn * C(-1.5, -1.5, radius * 0.98)).Position
				vines(t, from, from + V(2, 0, 0), 1, 4 + radius * 0.35)
			end
		end
		if isle.Falls then
			local x, z = radius * 0.34, -radius * 0.94
			Build.cascade(t, { V(x, 0.3, z + 2), V(x, -0.6, z - 1.6), V(x, -isle.Falls * 0.4, z - 2.8), V(x, -isle.Falls, z - 3.4) }, 7, 0.45)
			local stream = t.Oval(V(7, 0.7, radius * 0.9), C(x, 0.05, z + radius * 0.4), Build.Water, "Flat", M.Glass)
			stream.Transparency = 0.2
		end
		at(t, A(0, math.rad(isle.Turn or 0), 0), 1, isle.Draw)

		-- Loose rocks that float beside it.
		for index = 1, if isBig then 7 else 3 do
			local size = random:NextNumber(0.07, 0.17) * radius + 1
			local angle = random:NextNumber(0, 2 * PI)
			local spot = V(math.sin(angle), 0, math.cos(angle)) * radius * random:NextNumber(1.15, 1.5) + V(0, random:NextNumber(-0.7, 0.35) * radius, 0)
			local turn = C(spot) * A(random:NextNumber(-0.5, 0.5), random:NextNumber(0, 3), random:NextNumber(-0.5, 0.5))
			t.Model("Boulder", V(size * 1.2, size, size * 1.1), turn, vary(t, CLIFF))
			if index % 2 == 0 then
				t.Leaf(V(size * 1.05, size * 0.4, size), C(spot + V(0, size * 0.42, 0)), vary(t, GRASS))
			end
		end
		if isle.Belt then
			Chains.belt(t, C(0, -radius * 0.4, 0) * A(0.12, 0, 0.1), radius * 0.9, { Long = 18 })
		end
		for _, chain in isle.Chains or {} do
			putChain(isle, model, chain)
		end
		model:SetAttribute("Phase", isle.Phase or index * 2.4)
		CollectionService:AddTag(model, "FloatingIsle")
		finish(model, parent)
	end

	for _, spot in DROWNED do
		local model = Instance.new("Model")
		model.Name = "DrownedRuin"
		spot.Draw(Props.tool(model, placeAt(spot.Angle, spot.Far, SEA) * A(0, math.rad(spot.Turn), 0), 1, random, false))
		finish(model, parent)
	end

	-- Steps from the low island to the high one, and the bridge that broke.
	local t = Props.tool(still, center, 1, random, false)
	local low, high = (center:Inverse() * placeAt(85, 219, 27)).Position, (center:Inverse() * placeAt(95.5, 232, 83)).Position
	for index = 1, 22 do
		if index % 7 ~= 4 then
			local share = index / 23
			local bend = math.sin(share * PI) * 26
			local spot = low:Lerp(high, share) + V(0, 0, bend)
			local step = CFrame.lookAt(spot, V(high.X, spot.Y, high.Z)) * A(random:NextNumber(-0.08, 0.08), random:NextNumber(-0.2, 0.2), random:NextNumber(-0.08, 0.08))
			t.Round(V(8, 1.2, 4.4), step, mix(t, STONE_LIGHT, STONE, 0.8), nil, M.Slate)
			if index % 3 == 0 then
				t.Leaf(V(5, 0.8, 3), step * C(1, 0.6, 0), vary(t, Brush.Moss))
			end
		end
	end
	local from, to = (center:Inverse() * placeAt(251, 232, 51)).Position, (center:Inverse() * placeAt(260.6, 235, 55.5)).Position
	at(t, CFrame.lookAt((from + to) / 2, to), 1, function(f)
		bridge(f, (to - from).Magnitude, 9)
	end)
	finish(still, parent)
end

return Ruins
