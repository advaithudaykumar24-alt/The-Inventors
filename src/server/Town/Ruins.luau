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
local Props = require(script.Parent.Parent.Decorations.Props)
local WorldVfx = require(script.Parent.Parent.WorldVfx)
local Chains = require(script.Parent.Chains)
local Facets = require(script.Parent.Facets)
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

local RED = RGB(196, 66, 58)
local FADED = RGB(170, 84, 74)
local DARK_RED = RGB(122, 44, 50)
local ROOF = RGB(66, 86, 128)
local ROOF_LIGHT = RGB(92, 116, 162)
local WOOD = RGB(140, 98, 70)
local BARK = RGB(96, 68, 56)
local CREAM = RGB(222, 210, 190)
local STONE = RGB(150, 152, 172)
local STONE_DARK = RGB(108, 108, 134)
local STONE_LIGHT = RGB(186, 188, 206)
local MOSS = RGB(104, 160, 84)
local GRASS = RGB(108, 186, 90)
local GRASS_LIGHT = RGB(136, 206, 104)
local GOLD = RGB(232, 178, 70)
local WHITE = RGB(246, 246, 250)
local WATER = RGB(150, 214, 250)
local RUNE = RGB(60, 214, 206)
local WARM = RGB(255, 186, 92)
local EARTH, CLIFF, DEEP = RGB(142, 106, 96), RGB(132, 118, 146), RGB(98, 92, 134)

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
	draw({
		Put = function(size: Vector3, offset: Vector3 | CFrame, color: Color3, kind: string?): Part
			local inner = if typeof(offset) == "CFrame" then offset else CFrame.new(offset)
			return t.Put(size * scale, place * (inner.Rotation + inner.Position * scale), color, kind)
		end,
		Random = t.Random,
	})
end

-- Plants that hang down from along a line.
local function vines(t: Tool, from: Vector3, to: Vector3, count: number, long: number)
	for index = 1, count do
		local length = long * t.Random:NextNumber(0.4, 1)
		local spot = from:Lerp(to, (index - t.Random:NextNumber(0.2, 0.8)) / count)
		t.Put(V(0.7, length, 0.4), spot - V(0, length / 2, 0), mix(t, MOSS, GRASS_LIGHT, 0.7), "Flat")
	end
end

local function rubble(t: Tool, count: number, reach: number, color: Color3)
	for _ = 1, count do
		local size = t.Random:NextNumber(1.2, 3)
		local spot = A(0, t.Random:NextNumber(0, 2 * PI), 0) * C(0, size * 0.12, t.Random:NextNumber(0.4, 1) * reach)
		t.Put(V(size, size * 0.8, size * 0.9), spot * A(t.Random:NextNumber(-0.25, 0.25), t.Random:NextNumber(0, 3), t.Random:NextNumber(-0.25, 0.25)), mix(t, color, STONE_LIGHT, 0.4))
	end
end

-- A gate. broken is the side (-1 or 1) where the post has snapped and the beams have come down.
local function gate(t: Tool, width: number, height: number, broken: number?)
	local s = height / 14
	for _, side in { -1, 1 } do
		local x = side * width / 2
		local isBroken = side == broken
		local tall = if isBroken then height * 0.46 else height
		t.Put(V(3, 1.8, 3) * s, V(x, 0.7 * s, 0), STONE_DARK, "Solid")
		t.Put(V(1.9 * s, tall, 1.9 * s), V(x, tall / 2, 0), if isBroken then FADED else RED, "Solid")
		t.Put(V(2.1 * s, height * 0.13, 2.1 * s), V(x, 1.6 * s + height * 0.065, 0), MOSS, "Flat")
		if isBroken then -- a splintered top
			t.Put(V(0.8, 1.8, 1.7) * s, C(x - 0.4 * s, tall + 0.7 * s, 0) * A(0, 0, 0.1), FADED)
			t.Put(V(0.7, 1, 0.8) * s, V(x + 0.5 * s, tall + 0.3 * s, 0.4 * s), CREAM:Lerp(WOOD, 0.4))
		else
			t.Put(V(3.2, 0.8, 2.4) * s, C(side * (width / 2 + 3 * s), height + 1.25 * s, 0) * A(0, 0, side * 0.28), DARK_RED)
		end
	end
	if broken then
		local reach = width * 0.62 -- of what still hangs on the good post
		local middle = -broken * (width / 2 - reach / 2)
		t.Put(V(reach + 2 * s, 1.3 * s, 1.3 * s), V(middle - broken * s, height * 0.76, 0), RED)
		t.Put(V(reach + 3 * s, 1.3 * s, 2 * s), V(middle - broken * 1.5 * s, height, 0), RED)
		t.Put(V(reach + 2 * s, 0.9 * s, 2.5 * s), V(middle - broken * 2 * s, height + s, 0), DARK_RED)
		t.Put(V(1.6 * s, 0.8 * s, 1.4 * s), C(middle + broken * (reach / 2 + 1.1 * s), height + 0.1 * s, 0) * A(0, 0, 0.3), FADED)
		-- The rest leans on the broken post.
		t.Put(V(width * 0.52, 1.5 * s, 2.2 * s), C(broken * width * 0.36, height * 0.24, -1.8 * s) * A(0, broken * 0.25, broken * 0.62), DARK_RED)
	else
		t.Put(V(width + 3.6 * s, 1.3 * s, 1.3 * s), V(0, height * 0.76, 0), RED)
		t.Put(V(width + 5 * s, 1.3 * s, 2 * s), V(0, height, 0), RED)
		t.Put(V(width + 5.6 * s, 0.9 * s, 2.6 * s), V(0, height + s, 0), DARK_RED)
	end
	t.Put(V(2.4 * s, height * 0.19, 0.8 * s), V(0, height * 0.88, 0), GOLD)
	local left = if broken == -1 then 0 else -width / 2
	local right = if broken == 1 then 0 else width / 2
	t.Put(V((right - left) * 0.6, 0.5 * s, 2.7 * s), V((left + right) / 2, height + 1.6 * s, 0), MOSS, "Flat")
	vines(t, V(left, height * 0.99, -1.1 * s), V(right, height * 0.99, -1.1 * s), 5, height * 0.4)
end

-- A stone lantern. Some still burn.
local function lantern(t: Tool, isLit: boolean)
	t.Put(V(2.4, 0.8, 2.4), V(0, 0.4, 0), STONE_DARK, "Solid")
	t.Put(V(1.1, 3, 1.1), V(0, 2.2, 0), STONE, "Solid")
	t.Put(V(2.1, 1.7, 2.1), V(0, 4.5, 0), if isLit then WARM else STONE_DARK, if isLit then "Glow" else nil)
	t.Put(V(3.2, 0.7, 3.2), V(0, 5.7, 0), STONE_DARK)
	t.Put(V(1.8, 0.7, 1.8), V(0, 6.4, 0), MOSS)
end

-- A cracked pillar, in slipped pieces.
local function pillar(t: Tool, height: number, width: number, hasTop: boolean)
	t.Put(V(width * 1.6, width * 0.5, width * 1.6), V(0, width * 0.25, 0), STONE_DARK, "Solid")
	local count = math.max(2, math.round(height / (width * 1.7)))
	for index = 1, count do
		local slip = C(t.Random:NextNumber(-0.08, 0.08) * width, (index - 0.5) / count * height, t.Random:NextNumber(-0.08, 0.08) * width)
		t.Put(V(width, height / count, width), slip * A(0, t.Random:NextNumber(-0.2, 0.2), 0), mix(t, STONE, STONE_LIGHT, 0.7), "Solid")
	end
	if hasTop then
		t.Put(V(width * 1.5, width * 0.5, width * 1.5), V(0, height + width * 0.25, 0), STONE_LIGHT)
		t.Put(V(width * 1.2, width * 0.2, width * 1.3), V(0, height + width * 0.6, 0), MOSS, "Flat")
	else
		t.Put(V(width * 0.6, width * 0.7, width * 0.9), C(width * 0.16, height + width * 0.2, 0) * A(0.2, 0.3, 0.3), STONE)
	end
	t.Put(V(width * 1.08, height * 0.2, width * 1.08), V(0, height * 0.2, 0), MOSS, "Flat")
end

-- One floor of a roof with its corner at +X, -Z gone. Returns its top.
local function brokenRoof(t: Tool, y: number, width: number, gone: number): number
	for layer, look in { { 1, ROOF }, { 0.76, ROOF_LIGHT }, { 0.5, ROOF } } do
		local share, color = look[1] :: number, look[2] :: Color3
		local w, lift, cut = width * share, y + (layer - 1) * 0.9, gone * share
		t.Put(V(w, 0.95, w * (1 - cut)), V(0, lift, w * cut / 2), color)
		if cut > 0 then
			t.Put(V(w * (1 - cut), 0.93, w * cut), V(-w * cut / 2, lift, -w * (1 - cut) / 2), color)
		end
	end
	for _, corner in { V(-1, 0, -1), V(-1, 0, 1), V(1, 0, 1), V(1, 0, -1) } do
		if gone == 0 or corner ~= V(1, 0, -1) then
			local spot = C(corner.X * width / 2, y + 0.6, corner.Z * width / 2) * A(0, corner.X * corner.Z * PI / 4, 0)
			t.Put(V(2.4, 0.8, 2.4), spot, ROOF_LIGHT)
			t.Put(V(0.9, 1, 0.9), spot * C(0, 0.8, 0), GOLD, "Flat")
		end
	end
	if gone > 0 then -- bare rafters
		for index = 0, 2 do
			t.Put(V(0.5, 0.5, width * gone * 0.9), V(width * (0.5 - gone) + index * width * gone * 0.4, y - 0.3, -width * (0.5 - gone / 2)), WOOD)
		end
	end
	return y + 2.4
end

-- One floor of a pagoda. gone is how much of its roof has gone.
local function pagodaFloor(t: Tool, width: number, height: number, roofWidth: number, gone: number)
	local half = width / 2
	t.Put(V(width + 2, 0.6, width + 2), V(0, 0.3, 0), WOOD)
	for _, x in { -1, 1 } do
		for _, z in { -1, 1 } do
			t.Put(V(1.1, height, 1.1), V(x * half, height / 2, z * half), RED)
		end
	end
	t.Put(V(width, height, 0.7), V(0, height / 2, half), CREAM)
	t.Put(V(0.7, height, width), V(-half, height / 2, 0), CREAM)
	t.Put(V(0.7, height * 0.45, width * 0.6), V(half, height * 0.22, width * 0.2), CREAM)
	t.Put(V(width * 0.34, height, 0.7), V(-width * 0.33, height / 2, -half), CREAM)
	t.Put(V(width * 0.3, height * 0.4, 0.7), V(width * 0.35, height * 0.2, -half), CREAM)
	t.Put(V(width * 0.24, height * 0.62, 0.5), V(-width * 0.3, height * 0.5, -half - 0.3), WARM, "Glow")
	brokenRoof(t, height + 0.4, roofWidth, gone)
	vines(t, V(-roofWidth / 2, height, -roofWidth / 2), V(roofWidth * 0.1, height, -roofWidth / 2), 4, height * 0.8)
end

local function spire(t: Tool, place: CFrame)
	t.Put(V(0.9, 7, 0.9), place, GOLD)
	for index = 1, 3 do
		t.Put(V(2.6 - index * 0.4, 0.4, 2.6 - index * 0.4), place * C(0, index * 1.3 - 2, 0), GOLD, "Flat")
	end
end

local function pagoda(t: Tool)
	t.Put(V(22, 2, 22), V(0, 1, 0), STONE)
	t.Put(V(23, 0.6, 9), V(0, 2, 7), MOSS, "Flat")
	at(t, C(0, 2, 0), 1, function(f)
		pagodaFloor(f, 13, 8, 22, 0)
	end)
	at(t, C(0, 12.6, 0), 1, function(f)
		pagodaFloor(f, 10.5, 7, 18.5, 0.36)
	end)
	at(t, C(-1.4, 21.6, 0.6) * A(0.06, 0.12, 0.17), 1, function(f) -- the top has slipped
		pagodaFloor(f, 8, 6, 15, 0.44)
	end)
	spire(t, C(-3.6, 34, 0.8) * A(0.06, 0, 0.3))
	-- What fell off lies in front.
	t.Put(V(8, 0.9, 7), C(11, 2.4, -11) * A(0.3, 0.5, -0.35), ROOF)
	t.Put(V(5, 0.9, 4), C(14, 1.6, -5) * A(-0.2, 1.1, 0.3), ROOF_LIGHT)
	rubble(t, 6, 15, STONE)
end

-- A stone circle around a crystal that still floats.
local function altar(t: Tool)
	for index = 0, 3 do
		t.Put(V(20, 1 + index * 0.03, 8.3), C(0, 0.5, 0) * A(0, index * PI / 4, 0), STONE)
	end
	for index = 0, 2 do
		t.Put(V(9, 0.9 + index * 0.03, 5.2), C(0, 1.4, 0) * A(0, index * PI / 3, 0), STONE_LIGHT)
		t.Put(V(12.6, 0.3, 0.6), C(0, 1.05, 0) * A(0, index * PI / 3 + 0.4, 0) * C(0, 0, 0), RUNE, "Glow")
	end
	local heights = { 17, 15, 7, 17, 11, 17, 16, 5 }
	for index, height in heights do
		local turn = A(0, index * PI / 4, 0)
		at(t, turn * C(0, 0, 15), 1, function(f)
			pillar(f, height, 2.8, height > 14)
		end)
		if height > 14 and heights[index % 8 + 1] > 14 then
			t.Put(V(13.4, 2, 2.8), turn * A(0, PI / 8, 0) * C(0, 17, 13.9) * A(0, 0, (heights[index % 8 + 1] - height) * -0.05), STONE_LIGHT)
		end
	end
	t.Put(V(2.8, 9, 2.8), C(8, 1.6, -13) * A(PI / 2 - 0.1, 0.7, 0), STONE)
	local heart: { BasePart } = {}
	for index, width in { 3.4, 2.6, 3 } do
		table.insert(heart, t.Put(V(width, width * 1.7, width), C(0, 9.5, 0) * A(0, index * 0.6, 0) * A(PI / 5, 0, PI / 4), RUNE:Lerp(WHITE, index * 0.15), "Glow"))
	end
	WorldVfx.shaft(heart[1], V(0, 0, 0), heart[1].CFrame:VectorToObjectSpace(V(0, 70, 0)), RUNE, 5, 13)
end

-- A very old tree with a holy rope round it.
local function oldTree(t: Tool)
	t.Put(V(7, 13, 7), C(0, 5.5, 0) * A(0, 0.3, 0.04), BARK)
	t.Put(V(5.4, 12, 5.4), C(-0.8, 15, 0) * A(0, 0.8, 0.12), mix(t, BARK, WOOD, 0.3))
	for index = 1, 6 do -- roots
		local turn = A(0, index * PI / 3, 0)
		t.Put(V(2.6, 2.6, 9), turn * C(0, 1, 6) * A(0.28, 0, 0), BARK)
		t.Put(V(1.7, 1.7, 8), turn * C(0.6, -1.2, 12.4) * A(0.5, 0.15, 0), BARK)
	end
	for index = 1, 5 do -- branches
		t.Put(V(2.2, 2.2, 13), A(0, index * PI * 0.4 + 0.3, 0) * C(0, 21, 5) * A(-0.55, 0, 0), BARK)
	end
	local leaves = { RGB(232, 118, 168), RGB(250, 156, 194), RGB(255, 196, 220) }
	for index = 1, 9 do
		local turn = A(0, index * 2 * PI / 9, 0)
		local wide = t.Random:NextNumber(10, 13)
		t.Put(V(wide, t.Random:NextNumber(5, 7), wide), turn * C(0, 24 + index % 3 * 2.6, 12.5) * A(0, t.Random:NextNumber(0, 1.5), 0), leaves[index % 2 + 1])
		if index % 2 == 0 then
			t.Put(V(6, 3.4, 6), turn * C(0, 20.6, 17.5) * A(0, index, 0), leaves[1])
		end
	end
	t.Put(V(21, 8, 21), C(0, 28, 0) * A(0, 0.4, 0), leaves[1])
	t.Put(V(17, 7, 17), C(0.8, 34, 0) * A(0, 0.9, 0), leaves[2])
	t.Put(V(11, 5, 11), C(-0.6, 39, 0.6) * A(0, 0.2, 0), leaves[3])
	t.Put(V(6, 3, 6), C(0.6, 42.4, 0) * A(0, 0.7, 0), leaves[3])
	for index = 1, 8 do -- the rope and its paper
		local turn = A(0, index * PI / 4, 0)
		t.Put(V(3.9, 1.5, 1.5), turn * C(0, 8.6, 4.5) * A(0, 0, 0.12), GOLD:Lerp(CREAM, 0.45))
		if index % 2 == 0 then
			t.Put(V(1, 2, 0.25), turn * C(0, 6.8, 5) * A(0, 0, 0.1), WHITE, "Flat")
			t.Put(V(1, 1.6, 0.25), turn * C(0.6, 5.2, 5.1) * A(0, 0, -0.1), WHITE, "Flat")
		end
	end
	at(t, C(-11, 0, -9) * A(0, 0.4, 0), 1, function(f)
		lantern(f, true)
	end)
	at(t, C(11, 0, -9), 1, function(f)
		lantern(f, false)
	end)
	local crown = t.Put(V(26, 2, 26), V(0, 24, 0), WHITE, "Flat")
	crown.Transparency = 1
	WorldVfx.emit(crown, { Texture = WorldVfx.Square, Color = leaves[2], Color2 = leaves[3], Size = 0.9, Rate = 5, Life = 10, Speed = 1, Pull = V(0.5, -0.8, 0.2), Turn = 90 })
end

local function house(t: Tool)
	t.Put(V(17, 1.6, 13), V(0, 0.8, 0), STONE_DARK)
	t.Put(V(14, 7, 0.8), V(0, 5, 4.6), CREAM)
	t.Put(V(0.8, 7, 9), V(-7, 5, 0), CREAM)
	t.Put(V(0.8, 3.2, 5), V(7, 3.2, 2), CREAM)
	t.Put(V(5, 7, 0.8), V(-4.4, 5, -4.6), CREAM)
	t.Put(V(2.4, 5.4, 0.5), V(-3.6, 4.4, -4.9), WARM, "Glow")
	for _, x in { -7, 7 } do
		for _, z in { -4.6, 4.6 } do
			t.Put(V(1, 7.6, 1), V(x, 5, z), BARK)
		end
	end
	-- One side of the roof still stands. The other is down to its rafters.
	t.Put(V(18, 0.9, 9), C(0, 10.8, 3.6) * A(0.55, 0, 0), ROOF)
	t.Put(V(9, 0.9, 8.6), C(-4.6, 10.8, -3.4) * A(-0.55, 0, 0), ROOF_LIGHT)
	for index = 0, 3 do
		t.Put(V(0.5, 0.5, 8.4), C(1 + index * 2.4, 10.7, -3.4) * A(-0.55, 0, 0), WOOD)
	end
	t.Put(V(18.6, 1, 1.6), V(0, 13.2, 0), DARK_RED)
	t.Put(V(8, 0.6, 5), C(0, 11.8, 4.4) * A(0.55, 0, 0), MOSS, "Flat")
	t.Put(V(7, 0.9, 6), C(8, 2.6, -7) * A(-0.5, 0.4, 0.2), ROOF)
	rubble(t, 4, 11, CREAM)
end

-- An arched bridge along Z that broke in the middle. Planks still hang in the air.
local function bridge(t: Tool, length: number, width: number)
	local count = math.round(length / 2.2)
	for index = 1, count do
		local share = (index - 0.5) / count * 2 - 1
		local isGap = math.abs(share) < 0.34
		local place = C(0, length * 0.14 * (1 - share * share), share * length / 2) * A(math.atan(0.56 * share), 0, 0)
		if isGap then
			place *= C(t.Random:NextNumber(-2.5, 2.5), t.Random:NextNumber(-5, 1), 0) * A(t.Random:NextNumber(-0.7, 0.7), t.Random:NextNumber(-0.7, 0.7), t.Random:NextNumber(-0.7, 0.7))
		end
		t.Put(V(if isGap then width * 0.7 else width, 0.8, 2.4), place, mix(t, WOOD, BARK, 0.6))
		if not isGap and index % 3 == 1 then
			for _, side in { -1, 1 } do
				t.Put(V(0.9, 4, 0.9), place * C(side * width / 2, 1.8, 0), RED)
				t.Put(V(0.6, 0.6, 6.8), place * C(side * width / 2, 3.2, 0), DARK_RED)
			end
		end
	end
end

-- A round gate in what is left of a wall, to look through. Its top right has crumbled.
local function moonGate(t: Tool)
	local radius = 7.4
	for index = 0, 17 do
		local angle = index * PI / 9
		if index ~= 2 and index ~= 3 then
			local place = C(0, radius - 0.9, 0) * A(0, 0, -angle) * C(0, radius, 0)
			t.Put(V(3, 2.6, 2.6), place, mix(t, STONE, STONE_LIGHT, 0.8), "Solid")
			if index % 5 == 0 then
				t.Put(V(2.4, 0.5, 2.8), place * C(0, 1.4, 0), MOSS, "Flat")
			end
		end
	end
	for _, block in { { -10.4, 6.6, 4.2 }, { 10.4, 3.6, 4.2 } } do
		t.Put(V(block[3], block[2], 2.2), V(block[1], block[2] / 2, 0), mix(t, STONE, STONE_DARK, 0.5), "Solid")
		t.Put(V(block[3] + 0.3, 0.6, 2.6), V(block[1], block[2] + 0.2, 0), MOSS, "Flat")
	end
	t.Put(V(3, 2.6, 2.6), C(8.6, 0.9, -5) * A(0.4, 0.7, 0.2), STONE_LIGHT)
	t.Put(V(2.6, 2.2, 2.6), C(5.6, 0.7, -6.4) * A(0.2, 0.2, 0.6), STONE)
	vines(t, V(-5.5, 13.4, -1.4), V(1.5, 14.8, -1.4), 5, 5)
end

-- Drowned things --------------------------------------------------------------------------

local function foam(t: Tool, width: number)
	Kit.drum(t, width, 0.5, C(0, 0.2, 0), WHITE, "Flat")
	Kit.drum(t, width * 0.78, 0.6, C(0, 0.25, 0), WATER, "Flat")
end

local function drownedGate(t: Tool, width: number, height: number, broken: number?)
	for _, side in { -1, 1 } do
		at(t, C(side * width / 2, 0, 0), 1, function(f)
			foam(f, height * 0.3)
		end)
	end
	gate(t, width, height, broken)
end

-- A stone hand that reaches out of the sea, with a tree in its palm.
local function hand(t: Tool)
	foam(t, 46)
	t.Put(V(24, 34, 20), C(0, 14, 2) * A(-0.06, 0, 0), STONE)
	t.Put(V(20, 26, 16.5), C(0, 40, 0) * A(-0.1, 0, 0), STONE_LIGHT)
	t.Put(V(26, 7, 22), C(0, 30, 1) * A(-0.08, 0, 0), GOLD:Lerp(STONE_DARK, 0.35)) -- a bracelet
	for index = -2, 2 do
		t.Put(V(2, 3, 0.6), C(index * 4.6, 30, -10.4) * A(-0.08, 0, 0), RUNE, "Glow")
	end
	-- The palm looks up and at the town, and the fingers curl up behind the tree.
	local palm = C(0, 57, 3) * A(0.85, 0, 0)
	t.Put(V(30, 26, 9), palm, STONE)
	t.Put(V(25, 21, 1), palm * C(0, -0.5, -4.7), MOSS, "Flat")
	for finger = 0, 3 do
		local joint = palm * C(-11.4 + finger * 7.6, 12, 0) * A(0, 0, (finger - 1.5) * -0.08)
		local long = ({ 0.86, 1.04, 1, 0.8 })[finger + 1]
		for bone, size in { V(6.8, 13, 7.6), V(6.2, 11, 6.8), V(5.4, 8, 5.8) } do
			joint *= A(-0.46, 0, 0)
			local length = size.Y * long
			if finger ~= 2 or bone < 3 then -- one fingertip is gone
				t.Put(V(size.X, length, size.Z), joint * C(0, length / 2, 0), mix(t, STONE_LIGHT, STONE, 0.8))
			end
			joint *= C(0, length * 0.94, 0)
		end
	end
	local thumb = palm * C(14, -6, -2) * A(-0.5, 0, -0.85)
	t.Put(V(7.6, 14, 7.8), thumb * C(0, 6, 0), STONE_LIGHT)
	t.Put(V(6.6, 10, 6.6), thumb * C(0, 12.4, 0) * A(-0.5, 0, 0.5) * C(0, 4, 0), STONE)
	at(t, C((palm * C(-1, -3, -4)).Position), 2, BLOSSOM)
	vines(t, V(-13, 50, -8.6), V(13, 50, -8.6), 6, 14)
end

-- A giant's sword, where it landed.
local function sword(t: Tool)
	foam(t, 60)
	local blade = C(0, -32, 0) * A(-0.14, 0, 0.17)
	local steel = RGB(172, 184, 214)
	for index = 0, 5 do
		local shade = if index % 2 == 0 then steel else steel:Lerp(WHITE, 0.16)
		t.Put(V(15, 25, 3.4), blade * C(0, index * 24.6 - 10, 0), shade)
		t.Put(V(4, 25, 1.8), blade * C(-9, index * 24.6 - 10, 0), WHITE)
	end
	for _, crack in { { 28, 0.5, 11 }, { 34, -0.7, 9 }, { 66, 0.6, 12 }, { 71, -0.4, 7 }, { 96, 0.7, 8 } } do
		t.Put(V(1.1, crack[3], 3.9), blade * C(crack[3] * 0.12, crack[1], 0) * A(0, 0, crack[2]), RUNE, "Glow")
	end
	local guard = blade * C(-1, 128, 0)
	t.Put(V(32, 5, 15), guard, GOLD:Lerp(STONE_DARK, 0.2))
	t.Put(V(25, 5.8, 18), guard, GOLD)
	for index = 0, 4 do
		t.Put(V(8.4, 9.4, 7.4), guard * C(0, 7 + index * 9, 0) * A(0, index * 0.04, 0), if index % 2 == 0 then DARK_RED else RGB(64, 52, 78))
		t.Put(V(5, 5, 7.9), guard * C(0, 7 + index * 9, 0) * A(0, 0, PI / 4), CREAM, "Flat")
	end
	t.Put(V(11, 6, 10), guard * C(0, 51, 0), GOLD)
	-- Torn cloth.
	local cloth = guard * C(5, 8, -4)
	for index = 1, 7 do
		cloth *= A(0.12 * math.sin(index), 0, -0.16) * C(1.2, -5.4, -0.6)
		t.Put(V(6.4 - index * 0.5, 6.4, 0.8), cloth, if index % 2 == 0 then RED else FADED, "Flat")
	end
	for _, patch in { { -3, 28, 9, 16 }, { 4, 34, 7, 22 }, { 3, 60, 6, 8 }, { -4, 84, 6, 6 } } do
		t.Put(V(patch[3], patch[4], 4.2), blade * C(patch[1], patch[2], 0) * A(0, 0, 0.12), mix(t, MOSS, GRASS_LIGHT, 0.4), "Flat")
	end
	for index = 1, 9 do
		local size = t.Random:NextNumber(9, 17)
		t.Put(V(size, size * 0.8, size), A(0, index * 2 * PI / 9, 0) * C(0, 1, 18 + index % 3 * 4) * A(0.4, index, 0.3), mix(t, STONE_DARK, STONE, 0.7))
	end
end

-- A pagoda that has sunk up to its top floors.
local function drownedPagoda(t: Tool, width: number, gone: number)
	foam(t, width * 1.35)
	at(t, C(0, -4, 0) * A(t.Random:NextNumber(-0.1, 0.1), 0, t.Random:NextNumber(0.08, 0.16) * (if gone > 0.35 then 1 else -1)), width / 22, function(f)
		pagodaFloor(f, 13, 8, 22, gone * 0.7)
		at(f, C(0, 10.6, 0), 1, function(top)
			pagodaFloor(top, 10, 7, 18, gone)
			spire(top, C(0, 12.6, 0))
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
			foam(f, 27)
			f.Put(V(17, 6, 14), V(0, 2, 0), STONE_DARK)
			f.Put(V(width, tall, 9), V(0, tall / 2, 0), STONE_DARK:Lerp(STONE, 0.5))
			for band = 1, 3 do
				f.Put(V(width + 0.8, 2.4, 9.8), V(0, tall * band / 3.4, 0), STONE)
			end
			f.Put(V(width + 0.4, tall * 0.2, 9.4), V(0, tall * 0.13, 0), MOSS, "Flat")
			if index == 2 then
				f.Put(V(7, 6, 6), C(-2, tall + 1.6, 0) * A(0.1, 0.4, 0.25), STONE)
			else
				f.Put(V(width + 5, 4, 14), V(0, top - 2, 0), STONE_LIGHT)
			end
		end)
		-- The arch to the next pillar. The middle two have come down.
		if index == 0 or index == 3 then
			t.Put(V(15, 4.4, 27), V(0, top - 2, z + 18), mix(t, STONE, STONE_LIGHT, 0.7))
			for _, side in { -1, 1 } do
				t.Put(V(12, 11, 11), C(0, top - 8.6, z + 18 + side * 11.6) * A(PI / 4, 0, 0), STONE_DARK:Lerp(STONE, 0.7))
				t.Put(V(1.4, 2.6, 33), V(side * 7.4, top + 1, z + 18), STONE_LIGHT)
				vines(t, V(side * 7.8, top - 3, z + 6), V(side * 7.8, top - 3, z + 30), 4, 20)
			end
			t.Put(V(11, 0.6, 24), V(1, top + 0.3, z + 18), MOSS, "Flat")
			at(t, C(-5, top, z + 2), 1.3, function(f)
				lantern(f, true)
			end)
		elseif index == 1 then
			t.Put(V(15, 4.4, 12), C(0, top - 3.4, z + 10) * A(0.24, 0, 0), STONE)
			t.Put(V(14, 5, 17), C(3, 4, z + 20) * A(-0.7, 0.3, 0.3), STONE)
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
		t.Put(V(9, 13, 0.4), V(0, 6.6, 0), RUNE, "Glow").Transparency = 0.45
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
	Lantern = lantern,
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

		-- The rock below, and grass on top.
		local rows: { Facets.Row } = {
			{ Height = -1.4, Radius = radius, Color = EARTH },
			{ Height = -radius * 0.26, Radius = radius * 0.9, Jag = radius * 0.05, Color = CLIFF },
			{ Height = -radius * 0.72, Radius = radius * 0.5, Jag = radius * 0.1, Color = DEEP },
			{ Height = -radius * 1.4, Radius = 0, Color = DEEP },
		}
		if not isBig then
			table.remove(rows, 2)
		end
		local corners = Facets.tool(model, center, random).Rock(place, if isBig then 10 else 7, 0.1, rows, V(random:NextNumber(-0.2, 0.2) * radius, 0, random:NextNumber(-0.2, 0.2) * radius))
		Kit.drum(t, radius * 1.94, 1.6, C(0, -0.8, 0), GRASS)
		for index, corner in corners do
			local next = corners[index % #corners + 1]
			local from, to = place:PointToObjectSpace(corner), place:PointToObjectSpace(next)
			local middle = (from + to) / 2
			local size = V(3.4 + radius * 0.06, 2.8, (to - from).Magnitude + 2)
			local edge = CFrame.lookAt(middle, to) * C(0, 0.1, 0)
			t.Put(size, edge, mix(t, GRASS, GRASS_LIGHT, 0.8))
			vines(t, from - V(0, 1, 0), to - V(0, 1, 0), if isBig then 3 else 2, 3 + radius * 0.28)
		end
		if isle.Falls then
			local x = radius * 0.34
			local z = -radius * 0.92
			for index, look in { { 0.3, 0.05 }, { 0.36, 0.35 }, { 0.34, 0.68 } } do
				local length = isle.Falls * look[1]
				local above = isle.Falls * (if index == 1 then 0 elseif index == 2 then 0.3 else 0.66)
				for strip = -1, 1 do
					local water = t.Put(V(2.2, length, 1), V(x + strip * 2.1, 0.4 - above - length / 2, z - 2.6 - strip % 2 * 0.3), WATER:Lerp(WHITE, 0.25 + strip * 0.25), "Flat")
					water.Transparency = look[2]
				end
			end
			t.Put(V(6.6, 0.6, radius * 0.7), V(x, 0.3, z + radius * 0.32), WATER, "Flat")
		end
		at(t, A(0, math.rad(isle.Turn or 0), 0), 1, isle.Draw)

		-- Loose rocks that float beside it.
		for index = 1, if isBig then 7 else 3 do
			local size = random:NextNumber(0.07, 0.17) * radius + 1
			local angle = random:NextNumber(0, 2 * PI)
			local spot = V(math.sin(angle), 0, math.cos(angle)) * radius * random:NextNumber(1.15, 1.5) + V(0, random:NextNumber(-0.7, 0.35) * radius, 0)
			local turn = C(spot) * A(random:NextNumber(-0.5, 0.5), random:NextNumber(0, 3), random:NextNumber(-0.5, 0.5))
			t.Put(V(size, size * 0.8, size), turn, mix(t, CLIFF, DEEP, 1))
			if index % 2 == 0 then
				t.Put(V(size * 1.06, size * 0.24, size * 1.06), turn * C(0, size * 0.45, 0), GRASS, "Flat")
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
			t.Put(V(8, 1.4, 3.6), step, mix(t, STONE_LIGHT, STONE, 0.8))
			if index % 3 == 0 then
				t.Put(V(8.2, 0.4, 2.4), step * C(0, 0.8, 0), MOSS, "Flat")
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
