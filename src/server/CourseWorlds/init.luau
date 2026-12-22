--!strict
-- The world of each parkour course: Iwagao Village, Bellfall Dunes, Shardmoon, Oddwick and
-- Tidewall. The first one is in Village, and Lanternwood is a spare one. MapBuilder builds the plain platforms, and this turns them into part of the world,
-- with arches overhead and scenery on both sides. Every piece is walk-through, so it can't
-- block the course or be used to skip it. Anything wider than its platform has to stay well
-- below the top, so that it never looks like a place to land.

local CollectionService = game:GetService("CollectionService")

local Kit = require(script.Kit)
local Props = require(script.Parent.Decorations.Props)
local Village = require(script.Village)
local WorldVfx = require(script.Parent.WorldVfx)

type Tool = Kit.Tool
type World = Kit.World

local V, C, A, rgb = Vector3.new, CFrame.new, CFrame.Angles, Color3.fromRGB
local PI = math.pi
local BLACK, WHITE = Color3.new(0, 0, 0), Color3.new(1, 1, 1)

local SPACING = 21 -- studs between pieces of scenery on each side
local NEAREST, FARTHEST = 23, 29 -- from the middle of the course

local drum, ball, wedge, crystal, topOf, ring, isBeam, eachCorner = Kit.drum, Kit.ball, Kit.wedge, Kit.crystal, Kit.topOf, Kit.ring, Kit.isBeam, Kit.eachCorner
local ARCH_SIDE, ARCH_TOP = Kit.ARCH_SIDE, Kit.ARCH_TOP

-- Bellfall Dunes: giant bells half buried in the sand --------------------------------------

local SAND, BRONZE, CHIME = rgb(235, 200, 145), rgb(185, 130, 75), rgb(110, 240, 215)

local function bell(t: Tool, at: CFrame, scale: number): { BasePart }
	-- From the crown down to the lip: how wide, how tall, and how high its middle is.
	local shape = { { 4.4, 1.2, 7.8 }, { 7, 1.6, 6.4 }, { 8.6, 2.6, 4.4 }, { 9.4, 3, 1.8 }, { 10.4, 2.6, -0.8 }, { 12, 1.8, -2.9 }, { 14, 1.6, -4.5 } }
	local parts: { BasePart } = {}
	for index, layer in shape do
		local color = BRONZE:Lerp(if index % 2 == 0 then WHITE else BLACK, 0.07)
		table.insert(parts, drum(t, layer[1] * scale, layer[2] * scale, at * C(0, layer[3] * scale, 0), color))
	end
	for _, band in { { 9.7, 2.9 }, { 14.2, -4 } } do
		table.insert(parts, drum(t, band[1] * scale, 0.4 * scale, at * C(0, band[2] * scale, 0), CHIME, "Glow"))
	end
	table.insert(parts, ball(t, 3.4 * scale, at * C(0, -5.6 * scale, 0), BRONZE:Lerp(BLACK, 0.4))) -- the clapper
	table.insert(parts, drum(t, 1.8 * scale, 2.4 * scale, at * C(0, 9.4 * scale, 0), BRONZE:Lerp(BLACK, 0.3)))
	for stud = 0, 7 do
		table.insert(parts, ball(t, 1 * scale, at * A(0, stud * PI / 4, 0) * C(0, -0.8 * scale, 5.2 * scale), rgb(245, 205, 120)))
	end
	return parts
end

local function chime(t: Tool, x: number, top: number, z: number, length: number, index: number)
	local tube = drum(t, 1, length, C(x, top - 1 - length / 2, z), CHIME:Lerp(BLACK, 0.45), "Glow")
	local cord = t.Put(V(0.15, 1.2, 0.15), V(x, top - 0.5, z), BRONZE, "Flat")
	local cap = drum(t, 1.4, 0.4, C(x, top - 1.1, z), rgb(245, 205, 120), "Flat")
	WorldVfx.swing({ tube, cord, cap }, topOf(cord), 0.12, index * 0.8)
end

local function dune(t: Tool, index: number)
	-- Smooth sand in long, low slopes over a sandstone cliff.
	local cliff = SAND:Lerp(rgb(200, 130, 90), 0.3)
	t.Put(V(22, 12, 20), V(0, -13, 0), cliff)
	t.Put(V(20, 9, 18), C(0, -23, 0) * A(0, 0.15, 0), cliff:Lerp(BLACK, 0.08))
	t.Put(V(16, 12, 14), C(0, -33, 0) * A(0, -0.2, 0), cliff:Lerp(BLACK, 0.16))
	for band = 0, 1 do
		t.Put(V(22.4, 1, 20.4), V(0, -10 - band * 5, 0), SAND:Lerp(WHITE, 0.2))
	end
	for slope = 0, 3 do
		local at = A(0, slope * PI / 2 + 0.3, 0) * C(0, -5, 5)
		wedge(t, V(13 - slope, 5 - slope * 0.6, 9), at * A(0, PI, 0), SAND:Lerp(WHITE, slope * 0.07))
	end
	local crest = t.Put(V(9, 3, 8), C(0, -4, 0) * A(0, 0.6, 0.06), SAND:Lerp(WHITE, 0.15))
	WorldVfx.emit(crest, { Texture = WorldVfx.Smoke, Color = SAND, Size = 3, Grow = 2.6, Rate = 1.5, Life = 4, Speed = 5, Spread = 15, Fade = 0.7, Direction = Enum.NormalId.Left })
	if index % 3 == 0 then
		local parts = bell(t, C(0, 1, 0) * A(0.35, 0, t.Random:NextNumber(-0.45, 0.45)), 1.1)
		WorldVfx.emit(parts[4], { Texture = WorldVfx.Star, Color = CHIME, Size = 1, Grow = 0, Rate = 3, Life = 3, Speed = 2, Spread = 180, Light = 1 })
	elseif index % 3 == 1 then
		-- A temple frame of old pillars with a row of chimes.
		for _, side in { -1, 1 } do
			for piece = 0, 3 do
				drum(t, 3.1 - piece * 0.12, 5.6, C(side * 7, -1 + piece * 5.8, 0) * A(0, 0, (piece % 2 - 0.5) * 0.04), rgb(215, 175, 135):Lerp(WHITE, piece * 0.05))
			end
			drum(t, 4.6, 1.2, C(side * 7, -3.4, 0), BRONZE)
			drum(t, 4.4, 1.4, C(side * 7, 19.5, 0), BRONZE)
		end
		t.Put(V(20, 2, 3.4), V(0, 21, 0), rgb(215, 175, 135))
		for _, side in { -1, 1 } do
			wedge(t, V(4, 3, 10.5), C(side * 5.2, 23.5, 0) * A(0, side * -PI / 2, 0), BRONZE:Lerp(rgb(200, 90, 70), 0.4))
		end
		for number = -2, 2 do
			chime(t, number * 2.2, 20, 0, 6 + (number + 2) * 1.3, number + index)
		end
	else
		-- Glass left behind by lightning.
		for shard = 0, 5 do
			local turn = shard * 1.05
			local at = C(math.sin(turn) * 3.6, -4, math.cos(turn) * 3.6) * A(math.cos(turn) * 0.38, turn, -math.sin(turn) * 0.38)
			crystal(t, 2.4, 14 - shard * 1.3, at, CHIME:Lerp(rgb(80, 170, 255), shard * 0.12))
		end
		local glow = WorldVfx.area(crest.Parent :: Instance, crest.CFrame * C(0, 5, 0), V(8, 9, 8))
		WorldVfx.emit(glow, { Texture = WorldVfx.Star, Color = CHIME, Color2 = WHITE, Size = 1.1, Grow = 0, Rate = 5, Life = 2, Speed = 1.5, Spread = 180, Light = 1 })
		WorldVfx.light(glow, CHIME, 24)
	end
end

local function greatBell(t: Tool)
	for _, side in { -1, 1 } do
		for piece = 0, 5 do
			drum(t, 6 - piece * 0.25, 8, C(side * (19 - piece * 0.6), -8 + piece * 8.2, 0) * A(0, 0, side * 0.07), rgb(200, 150, 110):Lerp(WHITE, piece * 0.05))
			if piece % 2 == 1 then
				drum(t, 6.8, 1, C(side * (19 - piece * 0.6), -4 + piece * 8.2, 0), BRONZE)
			end
		end
		wedge(t, V(9, 6, 26), C(side * 13, 43, 0) * A(0, side * -PI / 2, 0), BRONZE:Lerp(rgb(200, 90, 70), 0.4))
	end
	t.Put(V(46, 4, 7), V(0, 38, 0), rgb(200, 150, 110))
	t.Put(V(38, 1, 7.4), V(0, 35.6, 0), CHIME:Lerp(BLACK, 0.3), "Glow")
	local parts = bell(t, C(0, 21, 0), 1.35)
	WorldVfx.swing(parts, topOf(parts[1]) + V(0, 4, 0), 0.16, 0)
	WorldVfx.light(parts[4], CHIME, 40, 0.6)
	-- Rings of sound, spreading out from the bell.
	local center = WorldVfx.area(parts[1].Parent :: Instance, parts[4].CFrame.Rotation:Inverse() * CFrame.identity + parts[4].Position, V(1, 1, 1))
	WorldVfx.emit(center, { Texture = WorldVfx.Wave, Color = CHIME, Size = 8, Grow = 5, Rate = 0.6, Life = 3, Light = 1, Fade = 0.5 })
	for index = -3, 3 do
		if index ~= 0 then
			chime(t, index * 5 + (if index > 0 then 1.5 else -1.5), 35, 0, 4 + math.abs(index) * 2, index)
		end
	end
end

-- Shardmoon: glowing crystals, mushrooms and drifting rock ---------------------------------

local MOONROCK = rgb(118, 100, 165)
local CRYSTALS = { rgb(120, 240, 255), rgb(255, 120, 210), rgb(180, 130, 255) }

local function moonRock(t: Tool, index: number)
	local lift = t.Random:NextNumber(-5, 4)
	t.Put(V(19, 4, 17), C(0, lift - 3, 0) * A(0, 0.2, 0), MOONROCK:Lerp(WHITE, 0.08))
	t.Put(V(16, 4, 14), C(1, lift - 6.6, 0) * A(0.05, 0.55, 0), MOONROCK)
	t.Put(V(11, 5, 10), C(0.5, lift - 10.6, 0) * A(0, 0.9, 0.06), MOONROCK:Lerp(BLACK, 0.15))
	t.Put(V(5, 6, 5), C(0, lift - 15.6, 1) * A(0, 0.3, 0), MOONROCK:Lerp(BLACK, 0.3))
	for under = 0, 2 do
		crystal(t, 1.6, 6 + under * 2, A(0, under * 2.1, 0) * C(0, lift - 9, 4) * A(PI - 0.35, 0, 0), CRYSTALS[(under + index) % 3 + 1])
	end
	drum(t, 6, 0.3, C(-5, lift - 0.9, 4), MOONROCK:Lerp(BLACK, 0.2)) -- a crater
	drum(t, 4, 0.36, C(-5, lift - 0.9, 4), MOONROCK:Lerp(BLACK, 0.4))
	local source: BasePart
	if index % 2 == 0 then
		for shard = 0, 6 do
			local turn = shard * 1.05
			local height = if shard == 0 then 24 else 8 + (shard * 5) % 8
			local out = if shard == 0 then 0 else 4.2
			local at = C(math.sin(turn) * out, lift - 2, math.cos(turn) * out) * A(math.cos(turn) * out * 0.08, turn, -math.sin(turn) * out * 0.08)
			local parts = crystal(t, if shard == 0 then 3.8 else 2.6, height, at, CRYSTALS[(shard + index) % 3 + 1])
			if shard == 0 then
				source = parts[1]
			end
		end
	else
		for stalk = 0, 2 do
			local x, z = (stalk - 1) * 5, (stalk % 2) * 5 - 2
			local height = 8 + stalk * 4
			local color = CRYSTALS[(stalk + index) % 3 + 1]
			drum(t, 2.2, height * 0.6, C(x, lift + height * 0.3 - 1, z), rgb(235, 225, 245))
			drum(t, 1.7, height * 0.5, C(x, lift + height * 0.75 - 1, z), rgb(245, 238, 250))
			local gills = drum(t, 7.4, 0.4, C(x, lift + height - 1.9, z), color, "Glow")
			for layer = 0, 3 do
				drum(t, 9 - layer * layer * 0.7, 1, C(x, lift + height - 1.2 + layer * 0.95, z), color:Lerp(BLACK, 0.35 - layer * 0.06))
			end
			for spot = 0, 5 do
				ball(t, 1, C(x, lift + height + 0.4, z) * A(0, spot * PI / 3 + stalk, 0) * C(0, 0, 3.4), WHITE:Lerp(color, 0.25), "Glow")
			end
			source = gills
		end
	end
	WorldVfx.light(source, CRYSTALS[index % 3 + 1], 26)
	WorldVfx.emit(source, { Texture = WorldVfx.Star, Color = CRYSTALS[index % 3 + 1], Color2 = WHITE, Size = 1.1, Grow = 0, Rate = 5, Life = 3, Speed = 2, Spread = 180, Light = 1 })
	for pebble = 1, 4 do
		local at = C(t.Random:NextNumber(-9, 9), lift + 8 + pebble * 5, t.Random:NextNumber(-7, 7)) * A(pebble, pebble * 2, 0)
		local rock = t.Put(V(2.4, 2, 2.4), at, MOONROCK:Lerp(WHITE, 0.15))
		local vein = t.Put(V(2.5, 0.4, 2.5), at, CRYSTALS[pebble % 3 + 1], "Glow")
		WorldVfx.float({ rock, vein }, 1.4, pebble * 1.7 + index)
	end
end

local function brokenMoon(t: Tool)
	-- A moon in pieces, held together by light.
	local moon = rgb(225, 215, 245)
	local middle = C(0, 30, -8)
	local core = ball(t, 13, middle, CRYSTALS[1]:Lerp(BLACK, 0.2), "Glow")
	local shell = ball(t, 16, middle, CRYSTALS[1], "Flat")
	shell.Material = Enum.Material.Glass
	shell.Transparency = 0.7
	local pivot = core.Position
	for index = 0, 11 do
		local at = middle * A(0, 0, index * PI / 6) * C(0, 14 + (index % 3) * 2, (index % 2) * 3 - 1.5) * A(index, 0.4, index * 0.7)
		local wide = 7 + (index * 5) % 4
		local piece = t.Put(V(wide, 6, wide), at, moon:Lerp(MOONROCK, (index % 3) * 0.2))
		local edge = t.Put(V(wide + 0.2, 0.6, wide + 0.2), at, CRYSTALS[index % 3 + 1], "Glow")
		local crater = drum(t, wide * 0.5, 6.3, at, MOONROCK)
		WorldVfx.spin({ piece, edge, crater }, pivot, Vector3.zAxis, 0.12)
	end
	for loop = 0, 1 do
		local tilt = middle * A(1.2 - loop * 0.5, 0.2, loop * 0.8)
		for index = 1, 20 do
			local bar = t.Put(V(5.4, 0.6, 1.2), tilt * A(0, 0, index / 20 * 2 * PI) * C(0, 25 + loop * 4, 0), CRYSTALS[loop + 2], "Glow")
			WorldVfx.spin({ bar }, pivot, tilt.LookVector, if loop == 0 then 0.35 else -0.25)
		end
	end
	WorldVfx.light(core, CRYSTALS[1], 50, 0.5)
	WorldVfx.emit(core, { Texture = WorldVfx.Glow, Color = CRYSTALS[1], Size = 26, Grow = 1.3, Rate = 1, Life = 3, Light = 1, Fade = 0.6 })
	WorldVfx.emit(core, { Texture = WorldVfx.Star, Color = WHITE, Color2 = CRYSTALS[2], Size = 2.4, Grow = 0, Rate = 12, Life = 3, Speed = 9, Spread = 180, Light = 1 })
	for ray = 0, 5 do
		local turn = ray * PI / 3
		WorldVfx.shaft(core, Vector3.zero, V(math.cos(turn) * 48, math.sin(turn) * 48, 0), CRYSTALS[ray % 3 + 1], 2, 12)
	end
end

-- Oddwick: a little town at midnight where nothing stands up straight ----------------------

local ROOFS = { rgb(75, 60, 125), rgb(45, 95, 115), rgb(140, 60, 100) }
local WALLS = { rgb(215, 190, 220), rgb(240, 215, 170), rgb(170, 205, 210) }
local WINDOW, SLATE = rgb(255, 220, 120), rgb(75, 75, 100)

local function window(t: Tool, at: CFrame, width: number, height: number)
	t.Put(V(width + 0.7, height + 0.7, 0.4), at, SLATE, "Flat")
	t.Put(V(width, height, 0.6), at, WINDOW, "Glow")
	t.Put(V(0.25, height, 0.7), at, SLATE, "Flat")
	t.Put(V(width, 0.25, 0.7), at, SLATE, "Flat")
end

-- A pointed roof with eaves. at is the middle of its bottom, and the point runs along X.
local function gable(t: Tool, size: Vector3, at: CFrame, color: Color3)
	for _, side in { 1, -1 } do
		local half = at * A(0, if side == 1 then 0 else PI, 0) * C(0, size.Y / 2, -size.Z / 4)
		wedge(t, V(size.X, size.Y, size.Z / 2), half, color)
	end
	t.Put(V(size.X + 0.8, 0.7, 0.9), at * C(0, size.Y, 0), color:Lerp(WHITE, 0.25))
	t.Put(V(size.X + 1, 0.6, size.Z + 1), at, SLATE)
end

local function crookedHouse(t: Tool, index: number)
	local lean = if index % 2 == 0 then 0.1 else -0.1
	t.Put(V(20, 26, 16), V(0, -17, 0), SLATE)
	t.Put(V(23, 1.4, 19), V(0, -3.6, 0), SLATE:Lerp(WHITE, 0.2))
	local at = C(0, -3, 0)
	for floor = 1, 2 + index % 2 do
		local width, depth = 11 + floor * 1.6, 11 + floor -- each floor is wider than the one below
		at = at * A(0, 0, if floor % 2 == 0 then -lean * 1.6 else lean)
		t.Put(V(width, 9, depth), at * C(0, 4.5, 0), WALLS[(index + floor) % 3 + 1])
		t.Put(V(width + 1, 0.9, depth + 1), at * C(0, 9, 0), SLATE)
		for _, side in { -1, 1 } do
			t.Put(V(0.8, 9, 0.8), at * C(side * width / 2, 4.5, -depth / 2), SLATE, "Flat") -- timber corners
			t.Put(V(0.6, 7, 0.4), at * C(side * width * 0.41, 4.4, -depth / 2 - 0.05) * A(0, 0, side * 0.35), SLATE, "Flat")
			if floor > 1 or side > 0 then
				local spot = at * C(side * 3, 5, -depth / 2 - 0.1) * A(0, 0, side * 0.1)
				window(t, spot, 2.4, 3.2)
				t.Put(V(3.4, 0.7, 1), spot * C(0, -2.2, -0.3), rgb(140, 90, 70), "Flat")
				for flower = -1, 1 do
					ball(t, 0.8, spot * C(flower, -1.7, -0.5), ({ rgb(255, 80, 150), rgb(110, 230, 220), rgb(255, 170, 90) })[flower + 2])
				end
			end
		end
		if floor == 1 then
			local door = at * C(-3, 2.6, -depth / 2 - 0.1)
			t.Put(V(3.4, 5.4, 0.4), door, SLATE, "Flat")
			t.Put(V(2.7, 4.8, 0.6), door, ROOFS[(index + 1) % 3 + 1], "Flat")
			ball(t, 0.5, door * C(0.9, -0.2, -0.4), WINDOW)
		end
		at = at * C(0, 9.3, 0)
	end
	local roof = ROOFS[index % 3 + 1]
	gable(t, V(18, 9, 17), at, roof)
	local dormer = at * C(0, 3.2, -5.6)
	t.Put(V(4, 4, 4), dormer, WALLS[index % 3 + 1])
	gable(t, V(5, 2.4, 5), dormer * C(0, 2.2, 0) * A(0, PI / 2, 0), roof:Lerp(WHITE, 0.1))
	window(t, dormer * C(0, 0, -2.1), 1.8, 2)
	local chimney = at * C(5.5, 7, 3) * A(0, 0, -lean * 2)
	t.Put(V(2.2, 8, 2.2), chimney, rgb(175, 95, 95))
	local pot = t.Put(V(2.8, 0.8, 2.8), chimney * C(0, 4.2, 0), SLATE)
	WorldVfx.emit(pot, { Texture = WorldVfx.Smoke, Color = rgb(190, 170, 220), Size = 1.6, Grow = 3, Rate = 2, Life = 5, Speed = 4, Spread = 8, Pull = V(0.8, 0, 0), Fade = 0.5, Turn = 30 })
	-- A street lamp bending over the course, with moths.
	local dark = SLATE:Lerp(BLACK, 0.4)
	drum(t, 1.8, 1.2, C(8, -2.6, -9), dark)
	drum(t, 0.9, 13, C(8, 3, -9) * A(0.12, 0, 0), dark)
	t.Put(V(0.6, 0.6, 5), V(8, 9.6, -11), dark, "Flat")
	drum(t, 2.8, 0.5, C(8, 9.2, -13), dark)
	local lamp = ball(t, 2, C(8, 8, -13), WINDOW, "Glow")
	WorldVfx.light(lamp, WINDOW, 12, 0.3)
	WorldVfx.shaft(lamp, V(0, -0.5, 0), V(0, -9, 0), WINDOW, 1, 7)
	WorldVfx.emit(lamp, { Texture = WorldVfx.Star, Color = WINDOW, Size = 0.5, Rate = 3, Life = 2, Speed = 2, Spread = 180, Light = 1 })
end

local function wrongClock(t: Tool)
	-- A clock tower with thirteen hours and one hand too many.
	local dark = SLATE:Lerp(BLACK, 0.5)
	t.Put(V(15, 44, 12), C(0, 6, -4) * A(0, 0, 0.05), WALLS[1])
	for _, side in { -1, 1 } do
		t.Put(V(1.6, 44, 1.6), C(side * 7.4, 6, 2) * A(0, 0, 0.05), SLATE)
	end
	for row = 0, 2 do
		window(t, C(-0.3 - row * 0.4, 6 + row * 7, 2.1) * A(0, PI, 0.05), 3, 4)
	end
	t.Put(V(20, 18, 14), C(-1.5, 35, -4) * A(0, 0, -0.06), SLATE:Lerp(ROOFS[1], 0.5))
	local face = C(-1.5, 35, 3.2) * A(0, 0, -0.06)
	drum(t, 16.4, 0.8, face * A(PI / 2, 0, 0), rgb(225, 175, 90))
	local dial = drum(t, 14.6, 1, face * A(PI / 2, 0, 0), WINDOW:Lerp(BLACK, 0.12), "Glow")
	ring(t, face * C(0, 0, 0.6), 6, 13, V(0.7, 1.4, 0.4), dark, "Flat")
	for hand = 0, 2 do
		local pointer = t.Put(V(0.7, 4 + hand, 0.4), face * A(0, 0, hand * 2.2 + 0.5) * C(0, 2 + hand / 2, 0.8 + hand * 0.1), if hand == 2 then rgb(255, 80, 150) else dark, "Flat")
		WorldVfx.spin({ pointer }, dial.Position, Vector3.zAxis, ({ -0.15, 0.6, -1.4 })[hand + 1])
	end
	ball(t, 1.4, face * C(0, 0, 0.9), rgb(225, 175, 90))
	gable(t, V(17, 15, 23), C(-1.2, 44.3, -4) * A(0, PI / 2, 0) * A(0.06, 0, 0), ROOFS[3])
	local star = t.Put(V(2.4, 2.4, 0.8), C(-0.6, 62, -4) * A(0, 0, PI / 4), WINDOW, "Glow")
	WorldVfx.spin({ star }, star.Position, Vector3.yAxis, 1)
	WorldVfx.light(dial, WINDOW, 40, 0.5)
	WorldVfx.emit(dial, { Texture = WorldVfx.Star, Color = WINDOW, Color2 = rgb(255, 80, 150), Size = 1.6, Grow = 0, Rate = 7, Life = 3, Speed = 4, Spread = 180, Light = 1 })
	for _, side in { -1, 1 } do
		crookedHouse({ Put = function(size, at, color, kind)
			local place = if typeof(at) == "CFrame" then at else C(at)
			return t.Put(size * 0.8, C(side * 21, -2, -3) * A(0, PI, 0) * (place.Rotation + place.Position * 0.8), color, kind)
		end, Random = t.Random }, side + 2)
	end
end

-- Tidewall: a sea fort of coral and stone, with waves frozen as they break -----------------

local STONE, FOAM, CORAL = rgb(150, 165, 185), rgb(235, 250, 255), rgb(245, 110, 120)
local WAVE, BEACON = rgb(50, 140, 195), rgb(255, 235, 150)

local function coral(t: Tool, at: CFrame, color: Color3)
	drum(t, 1.5, 5, at * C(0, 2.2, 0), color)
	for _, side in { -1, 1 } do
		local arm = at * C(0, 3.4, 0) * A(0, 0, side * 0.6)
		drum(t, 1.1, 4, arm * C(0, 1.8, 0), color:Lerp(WHITE, 0.12))
		ball(t, 1.6, arm * C(0, 4, 0), color:Lerp(WHITE, 0.45))
	end
	ball(t, 1.9, at * C(0, 5, 0), color:Lerp(WHITE, 0.35))
end

local function seaWall(t: Tool, index: number)
	if index % 2 == 0 then
		-- A round tower with battlements, overgrown with coral.
		for band = 0, 5 do
			drum(t, 14 - band * 0.35, 8, C(0, -30 + band * 8.4, 0), STONE:Lerp(if band % 2 == 0 then BLACK else WHITE, 0.07))
		end
		drum(t, 15.4, 1.2, C(0, -5, 0), STONE:Lerp(WHITE, 0.2))
		drum(t, 17.5, 2.6, C(0, 15, 0), STONE:Lerp(WHITE, 0.15))
		for tooth = 0, 7 do
			t.Put(V(3.2, 3, 2), A(0, tooth * PI / 4, 0) * C(0, 17.6, 7.4), STONE:Lerp(WHITE, 0.15))
		end
		local fire = ball(t, 4.4, C(0, 19.5, 0), BEACON:Lerp(BLACK, 0.1), "Glow")
		for post = 0, 3 do
			drum(t, 0.7, 6, A(0, post * PI / 2, 0) * C(0, 19, 3), STONE:Lerp(BLACK, 0.3))
		end
		for layer = 0, 2 do
			drum(t, 8 - layer * 2.4, 1.3, C(0, 22.4 + layer * 1.2, 0), CORAL:Lerp(BLACK, layer * 0.06))
		end
		WorldVfx.light(fire, BEACON, 28)
		WorldVfx.emit(fire, { Texture = WorldVfx.Star, Color = BEACON, Size = 1, Grow = 0, Rate = 4, Life = 2, Speed = 4, Spread = 180, Light = 1 })
		for branch = 0, 3 do
			local at = A(0, (branch - 1.5) * 0.45, 0) * C(0, -9 + (branch % 2) * 5, -6.4) * A(-0.55, 0, 0)
			coral(t, at, if branch % 2 == 0 then CORAL else rgb(255, 170, 100))
		end
		-- The fort's banner, in the wind.
		local pole = t.Put(V(5.6, 0.5, 0.5), V(0, 13, -8.4), STONE:Lerp(BLACK, 0.4), "Flat")
		local cloth = t.Put(V(5, 8, 0.4), V(0, 8.9, -8.4), WAVE, "Flat")
		local trim = t.Put(V(5, 1, 0.5), V(0, 5.4, -8.4), FOAM, "Flat")
		local badge = t.Put(V(2.2, 2.2, 0.6), C(0, 9.4, -8.5) * A(0, 0, PI / 4), BEACON, "Glow")
		WorldVfx.swing({ cloth, trim, badge }, pole.Position, 0.06, index)
		local surf = WorldVfx.area(fire.Parent :: Instance, pole.CFrame * C(0, -38, 6), V(16, 3, 16))
		WorldVfx.emit(surf, { Texture = WorldVfx.Smoke, Color = FOAM, Size = 3, Grow = 2, Rate = 4, Life = 1.8, Speed = 9, Spread = 35, Pull = V(0, -9, 0), Fade = 0.45 })
	else
		-- A wave that curls towards the course, breaking into spray.
		local at = C(0, -26, 14)
		for piece = 0, 7 do
			local size = V(19 - piece * 0.7, 7.4, 6 - piece * 0.55)
			local color = WAVE:Lerp(rgb(120, 225, 235), piece * 0.09)
			local water = t.Put(size, at * C(0, 3.6, 0), color)
			water.Transparency = piece * 0.03
			t.Put(V(size.X * 0.12, 7.4, size.Z + 0.3), at * C((piece % 3 - 1) * 5, 3.6, 0), FOAM:Lerp(color, 0.45), "Flat") -- streaks of foam
			at = at * C(0, 6.2, 0) * A(-0.09 - piece * 0.045, 0, 0)
		end
		for foam = -4, 4 do
			ball(t, 3.4 + (foam * 7) % 3 * 0.5, at * C(foam * 1.9, 0.3 + (foam % 2) * 0.8, 0), FOAM)
		end
		local crest = t.Put(V(16, 1.6, 2), at, FOAM)
		WorldVfx.emit(crest, { Texture = WorldVfx.Smoke, Color = FOAM, Size = 2, Grow = 2.4, Rate = 9, Life = 1.6, Speed = 8, Spread = 40, Pull = V(0, -14, 0), Fade = 0.35 })
		WorldVfx.emit(crest, { Texture = WorldVfx.Star, Color = WHITE, Color2 = rgb(140, 230, 255), Size = 0.8, Grow = 0, Rate = 6, Life = 1.4, Speed = 9, Spread = 60, Pull = V(0, -14, 0), Light = 0.8 })
	end
end

local function stormLight(t: Tool)
	for layer = 0, 5 do
		drum(t, 18 - layer * 1.6, 7.6, C(0, -7 + layer * 7.6, -6), if layer % 2 == 0 then FOAM else CORAL)
		if layer > 1 then
			window(t, C(0, -7 + layer * 7.6, -6 + 9 - layer * 0.8) * A(0, PI, 0), 1.6, 3)
		end
	end
	drum(t, 15, 1.4, C(0, 36, -6), STONE)
	for post = 0, 11 do
		local at = C(0, 38, -6) * A(0, post * PI / 6, 0) * C(0, 0, 7)
		t.Put(V(0.4, 3, 0.4), at, STONE:Lerp(BLACK, 0.35), "Flat")
		t.Put(V(3.8, 0.3, 0.3), at * C(0, 1.4, 0), STONE:Lerp(BLACK, 0.35), "Flat")
	end
	local lamp = drum(t, 6, 7, C(0, 40.4, -6), BEACON, "Glow")
	for layer = 0, 4 do
		drum(t, 11 - layer * 2.2, 1.6, C(0, 44.6 + layer * 1.5, -6), CORAL:Lerp(BLACK, layer * 0.05))
	end
	ball(t, 2, C(0, 53, -6), BEACON, "Glow")
	WorldVfx.light(lamp, BEACON, 50, 0.8)
	-- Two great beams of light that sweep around.
	local head = WorldVfx.area(lamp.Parent :: Instance, C(lamp.Position), V(1, 1, 1))
	for _, side in { -1, 1 } do
		WorldVfx.shaft(head, Vector3.zero, V(side * 75, -4, 0), BEACON, 4, 20)
	end
	WorldVfx.spin({ head }, head.Position, Vector3.yAxis, 0.7)
	for _, side in { -1, 1 } do
		drum(t, 13, 30, C(side * 17, -2, -6), STONE)
		drum(t, 14.6, 2, C(side * 17, 13, -6), STONE:Lerp(WHITE, 0.15))
		for tooth = 0, 7 do
			t.Put(V(2.8, 3, 1.8), C(side * 17, 15.4, -6) * A(0, tooth * PI / 4, 0) * C(0, 0, 6), STONE:Lerp(WHITE, 0.15))
		end
		for branch = -1, 1 do
			coral(t, C(side * 17 + branch * 3.6, 1 + math.abs(branch) * 3, 0.2) * A(0.5, 0, branch * -0.3), if branch == 0 then rgb(255, 170, 100) else CORAL)
		end
		local surf = WorldVfx.area(lamp.Parent :: Instance, C(lamp.Position + V(side * 17, -52, 8)), V(18, 3, 12))
		WorldVfx.emit(surf, { Texture = WorldVfx.Smoke, Color = FOAM, Size = 4, Grow = 2, Rate = 6, Life = 2.4, Speed = 16, Spread = 25, Pull = V(0, -14, 0), Fade = 0.4 })
	end
end

-- Platforms and arches ---------------------------------------------------------------------

-- The crown of a buried bell. Long, narrow platforms are fallen pillars hung with chimes.
local function bellTop(t: Tool, size: Vector3, index: number)
	if isBeam(size) then
		for band = -1, 1 do
			t.Put(V(size.X + 0.3, 2.2, 1), V(0, -1.2, band * size.Z * 0.42), BRONZE)
		end
		for chime = -2, 2 do
			local length = 3.5 + (chime + index) % 3 * 1.6
			t.Put(V(0.2, 1.4, 0.2), V(0, -2.7, chime * 2.5), BRONZE, "Flat")
			t.Put(V(0.9, length, 0.9), V(0, -3.3 - length / 2, chime * 2.5), CHIME:Lerp(BRONZE, 0.2), "Glow")
		end
		return
	end
	bell(t, C(0, -2 - math.min(size.X, size.Z) * 0.65, 0), math.min(size.X, size.Z) / 14)
	-- A bronze rim around the top, with sand blown over one side.
	for _, side in { -1, 1 } do
		t.Put(V(0.5, 0.08, size.Z), V(side * (size.X / 2 - 0.25), 0.02, 0), BRONZE, "Flat")
		t.Put(V(size.X, 0.08, 0.5), V(0, 0.03, side * (size.Z / 2 - 0.25)), BRONZE, "Flat")
	end
	t.Put(V(size.X * 0.5, 0.06, size.Z * 0.4), C(size.X * 0.12, 0.02, size.Z * 0.1) * A(0, 0.5, 0), SAND:Lerp(WHITE, 0.35), "Flat")
	-- A little chime stand on a back corner.
	local x = (if index % 2 == 0 then 1 else -1) * (size.X / 2 - 0.4)
	t.Put(V(0.35, 4.4, 0.35), V(x, 2.2, size.Z / 2 - 0.4), BRONZE, "Flat")
	t.Put(V(1.1, 0.9, 1.1), V(x, 4.6, size.Z / 2 - 0.4), BRONZE:Lerp(WHITE, 0.15), "Flat")
	local rim = drum(t, 1.6, 0.25, C(x, 4.1, size.Z / 2 - 0.4), CHIME, "Glow")
	WorldVfx.emit(rim, { Texture = WorldVfx.Wave, Color = CHIME, Size = 0.6, Grow = 4, Rate = 0.5, Life = 1.6, Light = 1, Fade = 0.4 })
end

local function chimeArch(t: Tool, index: number)
	for _, side in { -1, 1 } do
		for piece = 0, 5 do -- old stones, no longer quite in line
			drum(t, 3.6, 7.6, C(side * ARCH_SIDE + (piece % 2 - 0.5) * 0.3, -18 + piece * 7.8, 0), rgb(215, 175, 135):Lerp(WHITE, piece * 0.04))
		end
		drum(t, 5, 1.6, C(side * ARCH_SIDE, ARCH_TOP + 2.4, 0), BRONZE)
		drum(t, 4, 0.6, C(side * ARCH_SIDE, 6, 0), CHIME, "Glow")
	end
	t.Put(V(ARCH_SIDE * 2 + 7, 2.4, 3.4), C(0, ARCH_TOP + 4.6, 0) * A(0, 0, if index % 2 == 0 then 0.04 else -0.04), rgb(215, 175, 135))
	for hang = -2, 2 do
		if hang == 0 then
			local parts = bell(t, C(0, ARCH_TOP + 0.4, 0), 0.32)
			WorldVfx.swing(parts, topOf(parts[1]) + V(0, 1.5, 0), 0.22, index)
		else
			chime(t, hang * 5, ARCH_TOP + 3.6, 0, 2 + math.abs(hang) * 1.4, hang + index)
		end
	end
end

-- A floating piece of the moon. Sliding ones ride on a glowing crystal.
local function moonPiece(t: Tool, size: Vector3, index: number, kind: string?)
	local tint = CRYSTALS[index % 3 + 1]
	t.Put(V(size.X * 0.9, 2.6, size.Z * 0.9), C(0, -3, 0) * A(0, 0.1, 0), MOONROCK)
	if kind == "Slide" then
		t.Put(V(size.X * 0.94, 0.5, size.Z * 0.94), V(0, -1.9, 0), tint, "Glow")
		local engine = t.Put(V(size.X * 0.4, size.X * 0.4, size.Z * 0.4), C(0, -5, 0) * A(PI / 4, 0, PI / 4), tint, "Glow")
		WorldVfx.emit(engine, { Texture = WorldVfx.Star, Color = tint, Color2 = WHITE, Size = 1.3, Grow = 0, Rate = 8, Life = 1.2, Speed = 6, Spread = 30, Light = 1, Pull = V(0, -10, 0) })
		for _, side in { -1, 1 } do -- arrows that show which way it slides
			for _, lean in { -1, 1 } do
				t.Put(V(0.35, 0.06, 1.6), C(side * (size.X / 2 - 1), 0.02, lean * 0.5) * A(0, side * lean * 0.7, 0), tint, "Glow")
			end
		end
		return
	end
	t.Put(V(size.X * 0.62, 3, size.Z * 0.62), C(0, -5.6, 0) * A(0, 0.5, 0), MOONROCK:Lerp(BLACK, 0.15))
	t.Put(V(size.X * 0.3, 4, size.Z * 0.3), C(0, -8.6, 0) * A(0, 0.9, 0), MOONROCK:Lerp(BLACK, 0.3))
	for shard = -1, 1 do
		crystal(t, 1.3, 5 - math.abs(shard), C(shard * size.X * 0.3, -6.6, shard * size.Z * 0.18) * A(0, shard, shard * 0.35) * A(PI, 0, 0), CRYSTALS[(index + shard) % 3 + 1])
	end
	for crater = 0, 2 do -- flat craters
		local wide = size.X * (0.34 - crater * 0.08)
		local at = C((crater - 1) * size.X * 0.27, 0.02, ((crater * 2) % 3 - 1) * size.Z * 0.24) * A(0, crater, 0)
		t.Put(V(wide, 0.06, wide), at, MOONROCK:Lerp(BLACK, 0.12), "Flat")
		t.Put(V(wide * 0.6, 0.06, wide * 0.6), at * C(0, 0.03, 0), MOONROCK:Lerp(BLACK, 0.3), "Flat")
	end
	local side = if index % 2 == 0 then 1 else -1
	for shard = 0, 2 do
		t.Put(V(0.55, 3 - shard * 0.8, 0.55), C(side * (size.X / 2 - 0.4 - shard * 0.5), 1 - shard * 0.25, size.Z / 2 - 0.4) * A(0, shard, side * (shard - 1) * 0.3), tint, "Glow")
	end
end

local function crystalArch(t: Tool, index: number)
	for _, side in { -1, 1 } do
		t.Put(V(9, 5, 9), C(side * (ARCH_SIDE + 3), -5, 0) * A(0, 0.4, 0), MOONROCK)
		local parts = crystal(t, 4, 28, C(side * (ARCH_SIDE + 0.6), -4, 0) * A(0, 0.6, side * 0.08), CRYSTALS[(index + side) % 3 + 1])
		crystal(t, 2.8, 16, C(side * (ARCH_SIDE + 2.4), -4, 2) * A(0, 0.2, side * -0.25), CRYSTALS[(index + side + 1) % 3 + 1])
		crystal(t, 2, 9, C(side * (ARCH_SIDE + 1.4), -4, -3) * A(-0.35, 0.2, side * -0.1), CRYSTALS[(index + side + 2) % 3 + 1])
		WorldVfx.emit(parts[1], { Texture = WorldVfx.Star, Color = CRYSTALS[(index + side) % 3 + 1], Color2 = WHITE, Size = 1, Grow = 0, Rate = 3, Life = 2.5, Speed = 1.5, Spread = 180, Light = 1 })
	end
	for rock = -2, 2 do -- stones that float in a curve between the crystals
		local at = C(rock * 5, ARCH_TOP + 5 - math.abs(rock) * 1.6, 0) * A(rock, rock * 2, 0.4)
		local stone = t.Put(V(4, 2.8, 4), at, MOONROCK:Lerp(WHITE, 0.1 + math.abs(rock) * 0.05))
		local vein = t.Put(V(4.1, 0.4, 4.1), at, CRYSTALS[(index + rock) % 3 + 1], "Glow")
		WorldVfx.float({ stone, vein }, 0.8, rock * 0.9 + index)
	end
end

-- The roof of a tilting house. Platforms with a turning bar are clocks, and the ones that
-- vanish are open books that hang in the air.
local function rooftop(t: Tool, size: Vector3, index: number, kind: string?)
	local roof = ROOFS[index % 3 + 1]
	if kind == "Vanish" then
		local paper = rgb(245, 235, 215)
		t.Put(V(size.X * 0.96, 0.6, size.Z * 0.96), V(0, -2.3, 0), roof)
		t.Put(V(0.25, 0.06, size.Z), V(0, 0.03, 0), rgb(200, 180, 160), "Flat")
		for _, side in { -1, 1 } do
			t.Put(V(size.X * 0.46, 0.06, size.Z * 0.94), V(side * size.X * 0.245, 0.02, 0), paper, "Flat")
			for line = -2, 2 do
				t.Put(V(size.X * 0.34, 0.06, 0.25), V(side * size.X * 0.245, 0.05, line * size.Z * 0.15), SLATE, "Flat")
			end
		end
		t.Put(V(0.6, 0.1, 3), V(size.X * 0.1, -3.2, size.Z * 0.3), WINDOW, "Glow")
		return
	end
	-- The house below, with lit windows on the side players see.
	local at = C(0, -2.4, 0)
	local lean = if index % 2 == 0 then 0.06 else -0.06
	t.Put(V(size.X * 0.98, 0.7, size.Z * 0.98), at, roof)
	for floor = 0, 1 do
		at = at * A(0, 0, lean)
		local share = 0.88 - floor * 0.14
		t.Put(V(size.X * share, 7, size.Z * share), at * C(0, -3.7, 0), WALLS[(index + floor) % 3 + 1])
		t.Put(V(size.X * share + 0.4, 0.6, size.Z * share + 0.4), at * C(0, -7.2, 0), SLATE)
		for _, side in { -1, 1 } do
			t.Put(V(size.X * 0.17, 2.6, 0.3), at * C(side * size.X * 0.2, -3.4, size.Z * share / 2 + 0.05), WINDOW, "Glow")
			t.Put(V(0.3, 2.6, size.Z * 0.2), at * C(side * (size.X * share / 2 + 0.05), -3.4, 0), WINDOW, "Glow")
		end
		at = at * C(0, -7, 0)
	end
	if kind == "Spinner" then
		-- A clock face, so the turning bar looks like its hand.
		local face = math.min(size.X, size.Z) * 0.94
		t.Put(V(face, 0.06, face), V(0, 0.02, 0), rgb(250, 240, 220), "Flat")
		for hour = 1, 13 do
			t.Put(V(0.35, 0.06, 1.3), A(0, hour / 13 * 2 * PI, 0) * C(0, 0.06, face / 2 - 0.9), SLATE, "Flat")
		end
		return
	end
	-- Rows of tiles, and a crooked chimney on a back corner.
	for row = 0, 2 do
		t.Put(V(size.X * 0.96, 0.06, size.Z * 0.15), V(0, 0.02, (row - 1) * size.Z * 0.31), roof:Lerp(WHITE, 0.12), "Flat")
	end
	local side = if index % 2 == 0 then 1 else -1
	local chimney = C(side * (size.X / 2 - 0.6), 0, size.Z / 2 - 0.6) * A(0, 0, side * -0.12)
	t.Put(V(1.1, 3, 1.1), chimney * C(0, 1.5, 0), rgb(175, 95, 95), "Flat")
	t.Put(V(1.5, 0.4, 1.5), chimney * C(0, 3.1, 0), SLATE, "Flat")
	t.Put(V(0.7, 0.3, 0.7), chimney * C(0, 3.4, 0), WINDOW, "Glow")
end

-- Two bent street lamps, with washing and lights strung between them.
local function lampArch(t: Tool, index: number)
	for _, side in { -1, 1 } do
		t.Put(V(6, 20, 6), V(side * (ARCH_SIDE + 1), -14, 0), SLATE)
		t.Put(V(1.4, 14, 1.4), C(side * (ARCH_SIDE + 0.6), 2.5, 0) * A(0, 0, side * -0.08), SLATE:Lerp(BLACK, 0.4))
		t.Put(V(1.2, 15, 1.2), C(side * (ARCH_SIDE + 0.2), 16, 0) * A(0, 0, side * 0.12), SLATE:Lerp(BLACK, 0.4))
		t.Put(V(5, 1, 1), V(side * (ARCH_SIDE - 2.5), ARCH_TOP + 2.4, 0), SLATE:Lerp(BLACK, 0.4))
		t.Put(V(3, 0.6, 3), V(side * (ARCH_SIDE - 4.4), ARCH_TOP + 1.7, 0), SLATE:Lerp(BLACK, 0.4))
		local lamp = ball(t, 2.4, C(side * (ARCH_SIDE - 4.4), ARCH_TOP + 0.2, 0), WINDOW, "Glow")
		WorldVfx.light(lamp, WINDOW, 16, 0.3)
		WorldVfx.shaft(lamp, V(0, -0.8, 0), V(0, -20, 0), WINDOW, 1.5, 12)
	end
	local colors = { rgb(255, 80, 150), WINDOW, rgb(110, 230, 220), rgb(170, 130, 255) }
	for hang = -3, 3 do
		local y = ARCH_TOP + 2.4 - (9 - hang * hang) * 0.16
		t.Put(V(3, 0.15, 0.15), C(hang * 2.9, y, 0) * A(0, 0, hang * 0.1), SLATE, "Flat")
		local flag = t.Put(V(1.7, 2, 0.15), C(hang * 2.9, y - 1.1, 0) * A(0, 0, hang * 0.1 + 0.05), colors[(hang + index) % 4 + 1], "Flat")
		WorldVfx.swing({ flag }, topOf(flag), 0.2, hang * 0.7)
	end
end

-- The top of a sea fort's tower. Sliding ones are rafts, vanishing ones are sea foam, and long
-- ones are the planks of a pier.
local function towerTop(t: Tool, size: Vector3, index: number, kind: string?)
	local plank = rgb(165, 115, 80)
	if kind == "Vanish" then
		t.Put(V(size.X * 0.94, 1.2, size.Z * 0.94), V(0, -2.4, 0), FOAM)
		eachCorner(size, 1, function(x, z, corner)
			t.Put(V(2.6, 2.4, 2.6), C(x, -2.6, z) * A(corner, corner, 0), FOAM:Lerp(WAVE, corner * 0.08))
			t.Put(V(1.2, 0.06, 1.2), C(x * 0.7, 0.02, z * 0.7) * A(0, corner, 0), FOAM, "Flat")
		end)
		local spray = t.Put(V(size.X * 0.5, 4, size.Z * 0.5), C(0, -5, 0) * A(0, 0.5, 0), WAVE)
		WorldVfx.emit(spray, { Texture = WorldVfx.Smoke, Color = FOAM, Size = 1.4, Grow = 2, Rate = 6, Life = 1.2, Speed = 5, Spread = 60, Pull = V(0, -12, 0), Fade = 0.4 })
		return
	end
	if kind == "Slide" or isBeam(size) then
		for board = -2, 2 do
			t.Put(V(size.X * 0.98, 0.06, size.Z * 0.17), V(0, 0.02, board * size.Z * 0.2), plank:Lerp(BLACK, (board % 2) * 0.12), "Flat")
		end
		if kind == "Slide" then
			for _, side in { -1, 1 } do
				t.Put(V(1.6, 1.8, size.Z * 0.98), V(side * (size.X / 2 - 0.8), -2.8, 0), CORAL)
				t.Put(V(1.7, 0.5, size.Z), V(side * (size.X / 2 - 0.8), -2.8, 0), FOAM, "Flat")
			end
			t.Put(V(size.X * 1.1, 1, size.Z * 1.15), V(0, -4.4, 0), WAVE)
			t.Put(V(0.4, 9, 0.4), V(-size.X / 2 + 0.3, 4.5, size.Z / 2 - 0.3), plank, "Flat")
			t.Put(V(2.6, 1.6, 0.15), V(-size.X / 2 + 1.7, 8, size.Z / 2 - 0.3), CORAL, "Flat")
		else
			for post = -1, 1 do
				t.Put(V(size.X * 0.9, 1, 1), V(0, -2.4, post * size.Z * 0.4), plank:Lerp(BLACK, 0.25))
				t.Put(V(1, 22, 1), V(0, -13, post * size.Z * 0.4), plank:Lerp(BLACK, 0.25))
			end
		end
		return
	end
	t.Put(V(size.X * 0.98, 1, size.Z * 0.98), V(0, -2.5, 0), STONE:Lerp(WHITE, 0.2))
	for band = 0, 2 do
		drum(t, math.min(size.X, size.Z) * (0.94 - band * 0.05), 7.2, C(0, -6.4 - band * 7.4, 0), STONE:Lerp(if band % 2 == 0 then BLACK else WHITE, 0.07))
	end
	t.Put(V(size.X * 0.22, 3, 0.3), V(0, -6, size.Z * 0.42 + 0.05), BEACON, "Glow")
	eachCorner(size, 1, function(x, z, corner)
		t.Put(V(1, 5, 1), C(x * 0.95, -8 - corner, z * 0.95) * A(corner * 0.1, 0, x * 0.03), if corner % 2 == 0 then CORAL else rgb(255, 180, 110))
	end)
	for slab = 0, 3 do -- worn paving
		local x, z = (slab % 2 - 0.5) * size.X * 0.48, (math.floor(slab / 2) - 0.5) * size.Z * 0.48
		t.Put(V(size.X * 0.44, 0.06, size.Z * 0.44), V(x, 0.02, z), STONE:Lerp(WHITE, 0.25 + slab * 0.08), "Flat")
	end
	if kind ~= "Spinner" then
		local x = (if index % 2 == 0 then 1 else -1) * (size.X / 2 - 0.45)
		t.Put(V(0.4, 2.4, 0.4), V(x, 1.2, size.Z / 2 - 0.45), CORAL, "Flat")
		t.Put(V(0.9, 0.9, 0.9), V(x, 2.7, size.Z / 2 - 0.45), BEACON, "Glow")
	end
end

-- Coral that has grown into an arch, between two pillars of the fort.
local function coralArch(t: Tool, index: number)
	for _, side in { -1, 1 } do
		for band = 0, 4 do
			drum(t, 5.4, 7.8, C(side * (ARCH_SIDE + 1), -23 + band * 8, 0), STONE:Lerp(if band % 2 == 0 then BLACK else WHITE, 0.07))
		end
		drum(t, 7, 1.6, C(side * (ARCH_SIDE + 1), 12.6, 0), STONE:Lerp(WHITE, 0.2))
		coral(t, C(side * (ARCH_SIDE + 1), -6, 2.2) * A(0.5, 0, 0), rgb(255, 170, 100))
		for piece = 0, 3 do
			local turn = 0.25 + piece * 0.36
			local at = C(side * math.cos(turn) * ARCH_SIDE, 12 + math.sin(turn) * 13.5, 0) * A(0, 0, side * turn)
			t.Put(V(2.6 - piece * 0.2, 6.4, 2.6), at, if piece % 2 == 0 then CORAL else CORAL:Lerp(rgb(255, 180, 110), 0.6))
			t.Put(V(0.8, 4, 0.8), at * C(side * 2.2, 1, 0) * A(0, 0, side * -0.6), rgb(255, 180, 110))
			ball(t, 1.6, at * C(side * 3.4, 2.8, 0), if (piece + index) % 2 == 0 then BEACON else FOAM, "Glow")
		end
	end
end

-- One for each level, in order.
local WORLDS: { World } = {
	Village,
	{ Name = "BELLFALL DUNES", Step = rgb(240, 205, 145), Platform = bellTop, Arch = chimeArch, Side = dune, Finale = greatBell, Glow = CHIME, Air = {
		{ Texture = WorldVfx.Smoke, Color = rgb(240, 210, 160), Size = 5, Grow = 1.8, Rate = 3, Life = 5, Speed = 12, Spread = 8, Fade = 0.82, Direction = Enum.NormalId.Right },
		{ Texture = WorldVfx.Star, Color = CHIME, Color2 = rgb(255, 225, 150), Size = 0.8, Rate = 5, Life = 5, Speed = 3, Spread = 25, Light = 1, Direction = Enum.NormalId.Right },
	} },
	{ Name = "SHARDMOON", Step = rgb(165, 145, 225), Platform = moonPiece, Arch = crystalArch, Side = moonRock, Finale = brokenMoon, Glow = CRYSTALS[2], Air = {
		{ Texture = WorldVfx.Star, Color = CRYSTALS[1], Color2 = CRYSTALS[2], Size = 1, Rate = 8, Life = 7, Speed = 1.6, Spread = 25, Light = 1 },
		{ Texture = WorldVfx.Square, Color = CRYSTALS[3], Size = 0.35, Rate = 4, Life = 8, Speed = 2, Spread = 20, Light = 0.8, Turn = 60 },
	} },
	{ Name = "ODDWICK", Step = rgb(130, 125, 165), Platform = rooftop, Arch = lampArch, Side = crookedHouse, Finale = wrongClock, Glow = rgb(255, 80, 150), Air = {
		{ Texture = WorldVfx.Square, Color = rgb(250, 240, 220), Size = 0.8, Rate = 3, Life = 9, Speed = 2, Spread = 70, Pull = V(0.4, 0.1, 0), Turn = 90 },
		{ Texture = WorldVfx.Star, Color = WINDOW, Color2 = rgb(255, 120, 190), Size = 0.8, Rate = 5, Life = 5, Speed = 1.5, Spread = 180, Light = 1 },
	} },
	{ Name = "TIDEWALL", Step = rgb(175, 195, 215), Platform = towerTop, Arch = coralArch, Side = seaWall, Finale = stormLight, Glow = rgb(110, 220, 255), Air = {
		{ Texture = WorldVfx.Smoke, Color = FOAM, Size = 5, Grow = 1.8, Rate = 3, Life = 5, Speed = 7, Spread = 12, Fade = 0.8, Direction = Enum.NormalId.Left },
		{ Texture = WorldVfx.Star, Color = rgb(170, 235, 255), Size = 0.7, Rate = 6, Life = 4, Speed = 5, Spread = 40, Pull = V(0, -1.5, 0), Light = 0.8 },
	} },
}

local CourseWorlds = { List = WORLDS }

-- Turns a plain platform into part of the world. kind is "Slide", "Vanish", "Spinner" or nil.
function CourseWorlds.dress(parent: Instance, level: number, platform: BasePart, index: number, kind: string?)
	local folder = Instance.new("Folder")
	folder.Name = `{platform.Name}Look`
	local size = platform.Size
	local random = Random.new(level * 100 + index)
	WORLDS[level].Platform(Props.tool(folder, platform.CFrame * C(0, size.Y / 2, 0), 1, random, false), size, index, kind)
	if kind == "Slide" or kind == "Vanish" then
		-- Held on by welds, so it goes wherever the platform goes.
		for _, piece in folder:GetChildren() do
			if piece:IsA("BasePart") then
				local weld = Instance.new("WeldConstraint")
				weld.Part0 = platform
				weld.Part1 = piece
				weld.Parent = piece
				piece.Massless = true
				piece.Anchored = false
			end
		end
	end
	folder.Parent = parent
end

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
	-- One arch is the way in, and the others are spread along the course.
	local arches = 4
	for index = 0, arches - 1 do
		local along = 2 + index * (length - 44) / arches
		world.Arch(Props.tool(folder, C(middle + V(0, rise * along / length, -along)), 1, random, false), index)
	end
	-- What drifts in the air, in three stretches along the course.
	for stretch = 0, 2 do
		local along = (stretch + 0.5) * length / 3
		local area = WorldVfx.area(folder, C(middle + V(0, 14 + rise * along / length, -along)), V(46, 26, length / 3))
		for _, look in world.Air do
			WorldVfx.emit(area, look)
		end
	end
	-- A swirl of light over the safe zone.
	local swirl = Instance.new("Attachment")
	swirl.Name = "SafeZoneSwirl"
	local pad = WorldVfx.area(folder, C(middle.X, middle.Y + rise + 0.4, far + 23), V(30, 0.4, 20))
	swirl.Parent = pad
	WorldVfx.emit(swirl, { Texture = WorldVfx.Circle, Color = world.Glow, Color2 = WHITE, Size = 22, Grow = 1.15, Rate = 0.7, Life = 4, Turn = 50, Light = 1, Fade = 0.25, Flat = true })
	WorldVfx.emit(swirl, { Texture = WorldVfx.Wave, Color = world.Glow, Size = 4, Grow = 7, Rate = 0.6, Life = 2.2, Light = 1, Fade = 0.3, Flat = true })
	WorldVfx.emit(pad, { Texture = WorldVfx.Star, Color = world.Glow, Color2 = WHITE, Size = 1.3, Grow = 0, Rate = 14, Life = 2.2, Speed = 9, Light = 1 })
	local landmark = Instance.new("Folder")
	landmark.Name = "Landmark"
	if world.OwnOnly then
		CollectionService:AddTag(landmark, "OwnLandmark") -- Client/VillageSky hides the others
	end
	landmark.Parent = folder
	world.Finale(Props.tool(landmark, C(middle.X, middle.Y + rise, far - 9), 1, random, false))
	folder.Parent = parent
end

return CourseWorlds
