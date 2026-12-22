--!strict
-- Bellfall Dunes by day: giant bells half buried in golden sand. It was Level 2 until the
-- midnight version in MidnightDunes took its place. To bring it back, require this one in
-- CourseWorlds instead, and use SPARE_DAYTIME_DUNES in Client/PortalWorlds.

local Kit = require(script.Parent.Kit)
local WorldVfx = require(script.Parent.Parent.WorldVfx)

type Tool = Kit.Tool

local V, C, A, rgb = Vector3.new, CFrame.new, CFrame.Angles, Color3.fromRGB
local PI = math.pi
local BLACK, WHITE = Color3.new(0, 0, 0), Color3.new(1, 1, 1)
local drum, ball, wedge, crystal, topOf, isBeam = Kit.drum, Kit.ball, Kit.wedge, Kit.crystal, Kit.topOf, Kit.isBeam
local ARCH_SIDE, ARCH_TOP = Kit.ARCH_SIDE, Kit.ARCH_TOP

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

local world: Kit.World = { Name = "BELLFALL DUNES", Step = rgb(240, 205, 145), Platform = bellTop, Arch = chimeArch, Side = dune, Finale = greatBell, Glow = CHIME, Air = {
	{ Texture = WorldVfx.Smoke, Color = rgb(240, 210, 160), Size = 5, Grow = 1.8, Rate = 3, Life = 5, Speed = 12, Spread = 8, Fade = 0.82, Direction = Enum.NormalId.Right },
	{ Texture = WorldVfx.Star, Color = CHIME, Color2 = rgb(255, 225, 150), Size = 0.8, Rate = 5, Life = 5, Speed = 3, Spread = 25, Light = 1, Direction = Enum.NormalId.Right },
} }

return world
