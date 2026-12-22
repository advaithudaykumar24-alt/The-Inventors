--!strict
-- The world around each parkour course: Lanternwood, Bellfall Dunes, Shardmoon, Oddwick and
-- Tidewall. Every piece is walk-through and stands well to the side, so it can't block the
-- course or be used to skip it. MapBuilder builds the course itself.

local Props = require(script.Parent.Decorations.Props)

type Tool = Props.Tool
export type World = {
	Name: string,
	Step: Color3, -- the platforms
	Trim: Color3, -- under the platforms
	Side: (t: Tool, index: number) -> (), -- scenery, facing the course along -Z
	Finale: (t: Tool) -> (), -- the landmark behind the safe zone, facing it along +Z
}

local V, C, A, rgb = Vector3.new, CFrame.new, CFrame.Angles, Color3.fromRGB
local PI = math.pi
local BLACK, WHITE = Color3.new(0, 0, 0), Color3.new(1, 1, 1)

local SPACING = 21 -- studs between pieces of scenery on each side
local NEAREST, FARTHEST = 25, 33 -- from the middle of the course

local function ring(t: Tool, at: CFrame, radius: number, count: number, size: Vector3, color: Color3, kind: string?)
	for index = 1, count do
		t.Put(size, at * A(0, 0, index / count * 2 * PI) * C(0, radius, 0), color, kind)
	end
end

-- Lanternwood: trees as big as towers, with rope walks, huts and hanging lanterns ----------

local BARK, MOSS = rgb(105, 75, 58), rgb(80, 145, 75)
local LANTERNS = { rgb(255, 190, 90), rgb(255, 130, 90), rgb(255, 225, 130) }

local function lantern(t: Tool, x: number, y: number, z: number, index: number)
	t.Put(V(0.2, 3, 0.2), V(x, y + 2.2, z), BARK, "Flat")
	t.Put(V(1.7, 0.4, 1.7), V(x, y + 0.95, z), BARK, "Flat")
	t.Put(V(1.3, 1.6, 1.3), V(x, y, z), LANTERNS[index % 3 + 1], "Glow")
end

local function giantTree(t: Tool, index: number)
	local height = t.Random:NextNumber(46, 58)
	local base = -30
	t.Put(V(8, height, 8), V(0, base + height / 2, 0), BARK)
	t.Put(V(6, height, 6), C(0, base + height / 2, 0) * A(0, PI / 4, 0), BARK:Lerp(BLACK, 0.12))
	for turn = 0, 3 do
		t.Put(V(3, 11, 5), A(0, turn * PI / 2 + 0.4, 0) * C(0, base + 4, 5) * A(-0.5, 0, 0), BARK:Lerp(WHITE, 0.06))
	end
	local top = base + height
	t.Put(V(27, 5, 27), V(0, top - 2, 0), MOSS:Lerp(BLACK, 0.18))
	t.Put(V(22, 5, 22), C(1, top + 2.5, 0) * A(0, 0.5, 0), MOSS)
	t.Put(V(14, 5, 14), C(-1, top + 6.5, 1) * A(0, 0.2, 0), MOSS:Lerp(rgb(210, 230, 110), 0.3))
	t.Put(V(4, 3, 13), C(0, top - 9, -6) * A(0.3, 0, 0), BARK) -- a branch over the course
	lantern(t, 0, top - 14, -11, index)
	if index % 2 == 0 then
		-- A hut on a round deck.
		t.Put(V(15, 1, 15), V(0, 3, 0), BARK:Lerp(WHITE, 0.2))
		t.Put(V(10, 7, 10), V(0, 7, 0), rgb(205, 170, 120))
		t.Put(V(13, 1.6, 13), V(0, 11, 0), rgb(170, 75, 60))
		t.Put(V(9, 2, 9), V(0, 12.6, 0), rgb(190, 90, 70))
		t.Put(V(3, 3, 0.4), V(0, 7.4, -5.1), LANTERNS[1], "Glow")
		lantern(t, -6, 6, -6, index)
	else
		lantern(t, -4, top - 13, -8, index + 1)
		for step = 0, 4 do
			t.Put(V(5, 1, 3), A(0, step * 0.7, 0) * C(0, -4 + step * 3.5, -5), rgb(225, 120, 80)) -- shelf mushrooms
		end
	end
end

local function lanternGate(t: Tool)
	for _, side in { -1, 1 } do
		t.Put(V(7, 44, 7), V(side * 19, 6, 0), BARK)
		t.Put(V(16, 5, 12), V(side * 19, 28, 0), MOSS)
		t.Put(V(4, 14, 4), C(side * 13, 24, 0) * A(0, 0, side * 0.9), BARK)
	end
	t.Put(V(34, 6, 11), V(0, 31, 0), MOSS:Lerp(rgb(210, 230, 110), 0.25))
	for index = -3, 3 do
		lantern(t, index * 4.2, 19 + math.abs(index) * 1.2, 0, index + 3)
	end
	t.Put(V(6, 7, 6), V(0, 20.5, -2), LANTERNS[1], "Glow")
end

-- Bellfall Dunes: giant bells half buried in the sand --------------------------------------

local SAND, BRONZE, CHIME = rgb(235, 200, 145), rgb(185, 130, 75), rgb(110, 240, 215)

local function bell(t: Tool, at: CFrame, scale: number)
	t.Put(V(5, 3, 5) * scale, at * C(0, 6.5 * scale, 0), BRONZE:Lerp(WHITE, 0.12))
	t.Put(V(9, 5, 9) * scale, at * C(0, 3 * scale, 0), BRONZE)
	t.Put(V(11, 5, 11) * scale, at * C(0, -1.5 * scale, 0), BRONZE:Lerp(BLACK, 0.08))
	t.Put(V(14, 2, 14) * scale, at * C(0, -4.8 * scale, 0), BRONZE:Lerp(WHITE, 0.08))
	t.Put(V(9.3, 0.7, 9.3) * scale, at * C(0, 1.5 * scale, 0), CHIME, "Glow")
	t.Put(V(2, 2.4, 2) * scale, at * C(0, 9 * scale, 0), BRONZE:Lerp(BLACK, 0.3))
end

local function dune(t: Tool, index: number)
	t.Put(V(22, 34, 20), V(0, -24, 0), SAND:Lerp(rgb(200, 130, 90), 0.3))
	t.Put(V(20, 4, 18), C(0, -6, 0) * A(0, 0.2, 0.08), SAND)
	t.Put(V(14, 4, 13), C(-1, -3, 1) * A(0, -0.3, -0.1), SAND:Lerp(WHITE, 0.15))
	if index % 3 == 0 then
		bell(t, C(0, 1, 0) * A(0.35, 0, t.Random:NextNumber(-0.45, 0.45)), 1.1)
	elseif index % 3 == 1 then
		-- A frame of old pillars with a row of chimes.
		for _, side in { -1, 1 } do
			t.Put(V(2.4, 24, 2.4), V(side * 7, 8, 0), rgb(215, 175, 135))
			t.Put(V(3.4, 1.4, 3.4), V(side * 7, 19.5, 0), BRONZE)
		end
		t.Put(V(20, 2, 3), V(0, 21, 0), rgb(215, 175, 135))
		for chime = -2, 2 do
			local length = 6 + (chime + 2) * 1.3
			t.Put(V(1, length, 1), V(chime * 2.3, 19 - length / 2, 0), CHIME:Lerp(BRONZE, 0.25), "Glow")
		end
	else
		-- Glass left behind by lightning.
		for shard = 0, 4 do
			local turn = shard * 1.3
			t.Put(V(2, 11 - shard, 2), C(math.sin(turn) * 4, 1, math.cos(turn) * 4) * A(math.cos(turn) * 0.4, turn, -math.sin(turn) * 0.4), CHIME:Lerp(WHITE, shard * 0.15), "Glow")
		end
		t.Put(V(4, 6, 4), C(3, 0, -5) * A(0.3, 0.5, 0.2), BRONZE)
	end
end

local function greatBell(t: Tool)
	for _, side in { -1, 1 } do
		t.Put(V(5, 48, 5), C(side * 17, 14, 0) * A(0, 0, side * 0.08), rgb(200, 150, 110))
		t.Put(V(8, 4, 8), V(side * 19, 1, 0), BRONZE)
	end
	t.Put(V(44, 4, 6), V(0, 38, 0), rgb(200, 150, 110))
	t.Put(V(36, 1.4, 4), V(0, 35.5, 0), CHIME, "Glow")
	bell(t, C(0, 20, 0) * A(0, 0, 0.12), 1.35)
	t.Put(V(4, 4, 4), C(1, 11, 0), CHIME, "Glow")
end

-- Shardmoon: glowing crystals, mushrooms and drifting rock ---------------------------------

local MOONROCK = rgb(118, 100, 165)
local CRYSTALS = { rgb(120, 240, 255), rgb(255, 120, 210), rgb(180, 130, 255) }

local function moonRock(t: Tool, index: number)
	local lift = t.Random:NextNumber(-5, 4)
	t.Put(V(19, 6, 17), C(0, lift - 4, 0) * A(0, 0.2, 0), MOONROCK)
	t.Put(V(13, 6, 12), C(1, lift - 9, 0) * A(0, 0.7, 0), MOONROCK:Lerp(BLACK, 0.15))
	t.Put(V(6, 6, 6), C(0, lift - 14, 1) * A(0, 0.3, 0), MOONROCK:Lerp(BLACK, 0.3))
	if index % 2 == 0 then
		for shard = 0, 5 do
			local turn = shard * 1.05
			local height = if shard == 0 then 22 else 8 + (shard * 5) % 7
			local out = if shard == 0 then 0 else 4.5
			t.Put(V(3, height, 3), C(math.sin(turn) * out, lift + height / 2 - 2, math.cos(turn) * out) * A(math.cos(turn) * out * 0.07, turn, -math.sin(turn) * out * 0.07), CRYSTALS[(shard + index) % 3 + 1], "Glow")
		end
	else
		for stalk = 0, 2 do
			local x, z = (stalk - 1) * 5, (stalk % 2) * 5 - 2
			local height = 8 + stalk * 4
			local cap = CRYSTALS[(stalk + index) % 3 + 1]
			t.Put(V(1.8, height, 1.8), V(x, lift + height / 2 - 1, z), rgb(235, 225, 245))
			t.Put(V(8, 1.8, 8), V(x, lift + height - 1, z), cap:Lerp(BLACK, 0.3))
			t.Put(V(5.5, 1.8, 5.5), V(x, lift + height + 0.7, z), cap:Lerp(BLACK, 0.2))
			t.Put(V(6.5, 0.4, 6.5), V(x, lift + height - 2.1, z), cap, "Glow")
		end
	end
	for pebble = 1, 3 do
		t.Put(V(2.4, 2, 2.4), C(t.Random:NextNumber(-9, 9), lift + 10 + pebble * 5, t.Random:NextNumber(-7, 7)) * A(pebble, pebble * 2, 0), MOONROCK:Lerp(WHITE, 0.15))
	end
end

local function brokenMoon(t: Tool)
	-- A moon in pieces, held together by light.
	local moon = rgb(225, 215, 245)
	local middle = C(0, 30, -8)
	t.Put(V(13, 13, 13), middle, CRYSTALS[1], "Glow")
	for index = 0, 7 do
		local turn = index * PI / 4
		local out = 13 + (index % 3) * 2
		t.Put(V(10, 8, 10), middle * A(0, 0, turn) * C(0, out, 0) * A(index, 0.4, index * 0.7), moon:Lerp(MOONROCK, (index % 3) * 0.2))
	end
	ring(t, middle * A(1.2, 0.2, 0), 25, 20, V(6, 0.8, 1.6), CRYSTALS[2], "Glow")
end

-- Oddwick: a little town at midnight where nothing stands up straight ----------------------

local ROOFS = { rgb(75, 60, 125), rgb(45, 95, 115), rgb(140, 60, 100) }
local WALLS = { rgb(215, 190, 220), rgb(240, 215, 170), rgb(170, 205, 210) }
local WINDOW, SLATE = rgb(255, 220, 120), rgb(75, 75, 100)

local function crookedHouse(t: Tool, index: number)
	local lean = if index % 2 == 0 then 0.1 else -0.1
	t.Put(V(20, 26, 16), V(0, -17, 0), SLATE)
	t.Put(V(23, 1.4, 19), V(0, -3.6, 0), SLATE:Lerp(WHITE, 0.2))
	local at = C(0, -3, 0)
	for floor = 1, 2 + index % 2 do
		local width = 11 + floor * 1.6 -- each floor is wider than the one below
		at = at * A(0, 0, if floor % 2 == 0 then -lean * 1.6 else lean)
		t.Put(V(width, 9, 11 + floor), at * C(0, 4.5, 0), WALLS[(index + floor) % 3 + 1])
		t.Put(V(width + 1, 0.9, 12 + floor), at * C(0, 9, 0), SLATE)
		for _, side in { -1, 1 } do
			t.Put(V(2.4, 3.4, 0.4), at * C(side * 3.2, 5, -(11 + floor) / 2 - 0.1) * A(0, 0, side * 0.12), WINDOW, "Glow")
		end
		at = at * C(0, 9.3, 0)
	end
	local roof = ROOFS[index % 3 + 1]
	for layer = 0, 3 do
		at = at * A(0, 0, lean * 0.8)
		t.Put(V(17 - layer * 4, 3.4, 15 - layer * 3.4), at * C(0, 1.5 + layer * 2.8, 0), roof:Lerp(WHITE, layer * 0.06))
	end
	-- A street lamp bending over the course.
	t.Put(V(0.9, 13, 0.9), C(8, 3, -9) * A(0.12, 0, 0), SLATE:Lerp(BLACK, 0.4))
	t.Put(V(0.8, 0.8, 5), V(8, 9.6, -11), SLATE:Lerp(BLACK, 0.4))
	t.Put(V(1.8, 2.2, 1.8), V(8, 8, -13), WINDOW, "Glow")
end

local function wrongClock(t: Tool)
	-- A clock tower with thirteen hours and one hand too many.
	t.Put(V(15, 44, 12), C(0, 6, -4) * A(0, 0, 0.05), WALLS[1])
	t.Put(V(20, 18, 14), C(-1.5, 35, -4) * A(0, 0, -0.06), SLATE:Lerp(ROOFS[1], 0.5))
	local face = C(-1.5, 35, 3.2) * A(0, 0, -0.06)
	t.Put(V(14, 14, 0.6), face, WINDOW, "Glow")
	ring(t, face * C(0, 0, 0.4), 6, 13, V(0.7, 1.4, 0.4), SLATE:Lerp(BLACK, 0.5), "Flat")
	for hand = 0, 2 do
		t.Put(V(0.7, 4 + hand, 0.4), face * A(0, 0, hand * 2.2 + 0.5) * C(0, 2 + hand / 2, 0.7), if hand == 2 then rgb(255, 80, 150) else SLATE:Lerp(BLACK, 0.5), "Flat")
	end
	for layer = 0, 3 do
		t.Put(V(23 - layer * 6, 4.4, 17 - layer * 4.4), C(-1.5 + layer * 0.7, 46 + layer * 4, -4) * A(0, 0, -0.06 - layer * 0.05), ROOFS[3])
	end
	for _, side in { -1, 1 } do
		crookedHouse({ Put = function(size, at, color, kind)
			local place = if typeof(at) == "CFrame" then at else C(at)
			return t.Put(size * 0.8, C(side * 20, -2, -3) * A(0, PI, 0) * (place.Rotation + place.Position * 0.8), color, kind)
		end, Random = t.Random }, side + 2)
	end
end

-- Tidewall: a sea fort of coral and stone, with waves frozen as they break -----------------

local STONE, FOAM, CORAL = rgb(150, 165, 185), rgb(235, 250, 255), rgb(245, 110, 120)
local WAVE, BEACON = rgb(50, 140, 195), rgb(255, 235, 150)

local function seaWall(t: Tool, index: number)
	if index % 2 == 0 then
		-- A round-shouldered tower, overgrown with coral.
		t.Put(V(13, 48, 13), V(0, -10, 0), STONE)
		t.Put(V(13, 48, 13) * V(0.92, 1, 0.92), C(0, -10, 0) * A(0, PI / 4, 0), STONE:Lerp(BLACK, 0.1))
		t.Put(V(17, 3, 17), V(0, 15, 0), STONE:Lerp(WHITE, 0.15))
		for corner = 0, 3 do
			t.Put(V(4, 3.4, 4), A(0, corner * PI / 2, 0) * C(6.4, 18, 6.4), STONE:Lerp(WHITE, 0.15))
		end
		t.Put(V(4, 5, 4), V(0, 19, 0), BEACON, "Glow")
		t.Put(V(6, 1.4, 6), V(0, 22, 0), CORAL)
		for branch = 0, 4 do
			local at = C(-5 + branch * 2.5, -4 + (branch % 2) * 4, -7) * A(-0.4, 0, (branch - 2) * -0.25)
			t.Put(V(1.5, 8, 1.5), at * C(0, 3, 0), if branch % 2 == 0 then CORAL else rgb(255, 180, 110))
			t.Put(V(2.2, 2.2, 2.2), at * C(0, 7.4, 0), if branch % 2 == 0 then rgb(255, 190, 190) else FOAM, "Glow")
		end
		t.Put(V(5, 9, 0.5), V(0, 8, -6.9), WAVE) -- the fort's banner
		t.Put(V(2.4, 2.4, 0.6), C(0, 9, -7) * A(0, 0, PI / 4), BEACON, "Glow")
	else
		-- A wave that curls towards the course.
		local at = C(0, -26, 14)
		for piece = 0, 6 do
			local size = V(19 - piece * 0.7, 8, 6 - piece * 0.55)
			t.Put(size, at * C(0, 4, 0), WAVE:Lerp(FOAM, piece * 0.1))
			at = at * C(0, 7, 0) * A(-0.09 - piece * 0.05, 0, 0)
		end
		for foam = -2, 2 do
			t.Put(V(4, 3.4, 4), at * C(foam * 3.4, 0.5 + (foam % 2), 0) * A(foam, 0.5, 0), FOAM)
		end
	end
end

local function stormLight(t: Tool)
	for layer = 0, 4 do
		local width = 17 - layer * 2
		t.Put(V(width, 9, width), C(0, -6 + layer * 9, -6) * A(0, layer * 0.12, 0), if layer % 2 == 0 then FOAM else CORAL)
	end
	t.Put(V(14, 1.6, 14), V(0, 36, -6), STONE)
	t.Put(V(7, 7, 7), V(0, 40, -6), BEACON, "Glow")
	t.Put(V(12, 2, 12), V(0, 44.4, -6), CORAL)
	t.Put(V(7, 3, 7), V(0, 46.8, -6), CORAL)
	for _, side in { -1, 1 } do
		t.Put(V(14, 26, 8), V(side * 16, 0, -6), STONE)
		for tooth = -1, 1 do
			t.Put(V(3, 3.4, 8), V(side * 16 + tooth * 5, 14.6, -6), STONE:Lerp(WHITE, 0.15))
		end
		for beam = 0, 2 do
			t.Put(V(8, 1.4 + beam * 1.3, 1), C(side * (8 + beam * 8), 40 + beam * 0.4, -6), BEACON:Lerp(WHITE, beam * 0.3), "Glow").Transparency = 0.35 + beam * 0.2
		end
	end
end

-- One for each level, in order.
local WORLDS: { World } = {
	{ Name = "LANTERNWOOD", Step = rgb(190, 130, 80), Trim = MOSS, Side = giantTree, Finale = lanternGate },
	{ Name = "BELLFALL DUNES", Step = rgb(240, 205, 145), Trim = BRONZE, Side = dune, Finale = greatBell },
	{ Name = "SHARDMOON", Step = rgb(165, 145, 225), Trim = CRYSTALS[1], Side = moonRock, Finale = brokenMoon },
	{ Name = "ODDWICK", Step = rgb(130, 125, 165), Trim = WINDOW, Side = crookedHouse, Finale = wrongClock },
	{ Name = "TIDEWALL", Step = rgb(175, 195, 215), Trim = CORAL, Side = seaWall, Finale = stormLight },
}

local CourseWorlds = { List = WORLDS }

-- middle is the middle of the course where it starts, far is the Z of the end platform's back
-- edge, and rise is how much higher the end is than the start.
function CourseWorlds.build(parent: Instance, level: number, middle: Vector3, far: number, rise: number)
	local world = WORLDS[level]
	local folder = Instance.new("Folder")
	folder.Name = "World"
	local random = Random.new()

	local length = middle.Z - far
	local count = math.floor((length - 14) / SPACING)
	for _, side in { -1, 1 } do
		local first = random:NextInteger(0, 5)
		for index = 1, count do
			local along = 8 + (index - 0.5) * SPACING + random:NextNumber(-2, 2)
			local place = middle + V(side * random:NextNumber(NEAREST, FARTHEST), rise * along / length, -along)
			-- Facing -Z, turned so that it looks at the course.
			local at = C(place) * A(0, side * PI / 2 + random:NextNumber(-0.12, 0.12), 0)
			world.Side(Props.tool(folder, at, 0.8, random, false), first + index)
		end
	end
	world.Finale(Props.tool(folder, C(middle.X, middle.Y + rise, far - 9), 1, random, false))
	folder.Parent = parent
end

return CourseWorlds
