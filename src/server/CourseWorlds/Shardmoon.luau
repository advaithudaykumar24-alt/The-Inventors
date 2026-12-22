--!strict
-- Shardmoon: rocks that drift over the surface of a broken moon, with giant mushrooms and
-- crystals growing out of every crack. An original design.

local Brush = require(script.Parent.Parent.Decorations.Brush)
local Kit = require(script.Parent.Kit)
local Land = require(script.Parent.Parent.Land)
local WorldVfx = require(script.Parent.Parent.WorldVfx)

type Tool = Kit.Tool

local V, C, A, rgb = Vector3.new, CFrame.new, CFrame.Angles, Color3.fromRGB
local PI = math.pi
local BLACK, WHITE = Color3.new(0, 0, 0), Color3.new(1, 1, 1)
local M = Enum.Material
local crystal, vary, bar = Kit.crystal, Brush.vary, Brush.bar
local ARCH_SIDE, ARCH_TOP = Kit.ARCH_SIDE, Kit.ARCH_TOP

local ROCK = rgb(122, 108, 160)
local CRYSTALS = { rgb(104, 214, 232), rgb(232, 112, 190), rgb(164, 122, 236) }
local MOSS = rgb(92, 132, 146) -- pale moon moss

local function pickCrystal(index: number): Color3
	return CRYSTALS[index % 3 + 1]
end

-- A rock that floats, with its point down. top is the height of its flat side.
local function floatingRock(t: Tool, top: number, wide: number, deep: number, tall: number)
	t.Model("Rock1", V(wide * 0.68, tall, deep * 0.68), C(0, top - tall / 2, 0) * A(PI, t.Random:NextNumber(0, 6), 0), vary(t, ROCK))
	t.Model("Rock2", V(wide * 0.45, tall * 0.85, deep * 0.45), C(wide * 0.12, top - tall * 0.62, -deep * 0.08) * A(PI, t.Random:NextNumber(0, 6), 0.12), vary(t, ROCK:Lerp(BLACK, 0.12)))
	Brush.around(t, 5, function(turn)
		local size = (wide + deep) * 0.24
		local out = (turn * C(0, 0, 1)).Position
		t.Model("Boulder", V(size, size, size), C(out.X * wide * 0.3, top - size * 0.42, out.Z * deep * 0.3) * turn, vary(t, ROCK))
	end)
end

-- Drifting stones with a splinter of crystal in them.
local function pebble(t: Tool, at: CFrame, size: number, index: number, amount: number)
	local rock = t.Model("Boulder", V(size, size * 0.9, size), at, vary(t, ROCK:Lerp(WHITE, 0.08)))
	local splinter = t.Oval(V(size * 0.3, size * 1.05, size * 0.3), at * A(0.5, 0, 0.4), pickCrystal(index), "Flat", M.Glass)
	WorldVfx.float({ rock, splinter }, amount, index * 1.7)
end

local function mushroom(t: Tool, at: CFrame, height: number, color: Color3): Part
	local pale = rgb(214, 204, 224)
	local wide = height * 0.62
	-- The stalk bends a little and is thicker at its foot.
	bar(t, (at * C(0, -1, 0)).Position, (at * C(height * 0.05, height * 0.5, 0)).Position, height * 0.17, pale, nil, M.Limestone)
	bar(t, (at * C(height * 0.05, height * 0.48, 0)).Position, (at * C(0, height * 0.94, 0)).Position, height * 0.13, vary(t, pale), nil, M.Limestone)
	t.Oval(V(height * 0.32, height * 0.16, height * 0.32), at * C(0, 0, 0), vary(t, pale), nil, M.Limestone)
	t.Oval(V(wide * 0.36, wide * 0.12, wide * 0.36), at * C(0, height * 0.7, 0), pale, "Flat", M.Fabric) -- its skirt
	t.Oval(V(wide, wide * 0.62, wide), at * C(0, height * 0.95, 0), vary(t, color:Lerp(BLACK, 0.12)), nil, M.SmoothPlastic)
	t.Round(V(wide * 0.94, wide * 0.05, wide * 0.94), at * C(0, height * 0.94, 0), color:Lerp(BLACK, 0.4), "Flat", M.Fabric)
	local gills = t.Round(V(wide * 0.6, wide * 0.06, wide * 0.6), at * C(0, height * 0.93, 0), color, "Glow")
	for spot = 0, 6 do
		local turn, out = spot * 2.4, if spot == 0 then 0 else 0.2 + spot % 3 * 0.09
		local lift = 0.31 * math.sqrt(1 - (out / 0.5) ^ 2)
		t.Oval(V(1, 0.3, 1) * wide * (0.15 - spot % 3 * 0.025), at * C(math.sin(turn) * out * wide, height * 0.95 + lift * wide, math.cos(turn) * out * wide) * A(math.cos(turn) * out * 1.6, 0, -math.sin(turn) * out * 1.6), color:Lerp(WHITE, 0.72), "Flat", M.SmoothPlastic)
	end
	return gills
end

local function cluster(t: Tool, at: CFrame, size: number, index: number): BasePart
	local heart = crystal(t, size * 0.42, size * 2.6, at * A(0.06, 0, -0.05), pickCrystal(index))[1]
	for shard = 1, 5 do
		local turn = at * A(0, shard * 1.256 + index, 0)
		local tall = size * (0.9 + shard * 37 % 5 * 0.17)
		crystal(t, size * (0.22 + shard % 2 * 0.06), tall, turn * C(0, -0.4, size * 0.36) * A(0.42 + shard % 3 * 0.08, 0, 0), pickCrystal(index + shard % 2))
	end
	for rock = 0, 3 do
		Brush.rock(t, at * A(0, rock * PI / 2 + 0.5, 0) * C(0, -size * 0.18, size * 0.5), V(size * 0.55, size * 0.4, size * 0.5), ROCK)
	end
	return heart
end

local function scenery(t: Tool, index: number)
	local lift = t.Random:NextNumber(-5, 3)
	floatingRock(t, lift, 21, 19, 21)
	t.Oval(V(20, 3, 18), V(0, lift - 0.6, 0), vary(t, ROCK:Lerp(WHITE, 0.06)), nil, M.Basalt)
	for under = 0, 2 do
		crystal(t, 1.6, 6 + under * 2, A(0, under * 2.1, 0) * C(0, lift - 7, 5) * A(PI - 0.35, 0, 0), pickCrystal(under + index))
	end
	-- A crater with a raised rim.
	for stone = 0, 6 do
		local place = C(-5.4, lift + 0.6, -4.4) * A(0, stone * 0.9, 0) * C(0, 0, 2.7)
		t.Oval(V(1.7, 0.9, 1.3), place, vary(t, ROCK), nil, M.Slate)
	end
	t.Oval(V(4.8, 0.5, 4.8), V(-5.4, lift + 0.62, -4.4), ROCK:Lerp(BLACK, 0.4), "Flat", M.Basalt)

	local source: BasePart
	if index % 2 == 0 then
		source = cluster(t, C(1.5, lift + 0.6, 1.5), 9, index)
		Brush.moss(t, C(-3, lift + 0.7, -7.4), 5, MOSS)
	else
		source = mushroom(t, C(4, lift + 0.4, 2) * A(0.04, 0, -0.08), 17, pickCrystal(index))
		mushroom(t, C(-3.6, lift + 0.5, 3.4) * A(-0.05, 1, 0.14), 11, pickCrystal(index + 1))
		mushroom(t, C(0.4, lift + 0.7, -4.6) * A(0.1, 2, 0), 6, pickCrystal(index + 2))
		Brush.weeds(t, 6, 7, ROCK)
	end
	WorldVfx.light(source, pickCrystal(index), 26)
	WorldVfx.emit(source, { Texture = WorldVfx.Star, Color = pickCrystal(index), Color2 = WHITE, Size = 1.1, Grow = 0, Rate = 5, Life = 3, Speed = 2, Spread = 180, Light = 1 })
	for stone = 1, 3 do
		pebble(t, C(t.Random:NextNumber(-10, 10), lift + 11 + stone * 6, t.Random:NextNumber(-7, 7)) * A(stone, stone * 2, 0), 2 + stone % 2, stone + index, 1.4)
	end
end

-- The broken moon -------------------------------------------------------------------------

-- A moon in pieces, held together by its glowing heart.
local function brokenMoon(t: Tool)
	local pale = rgb(206, 198, 222)
	local middle = C(0, 50, -46) * A(0.2, 0.3, 0)
	local radius = 25
	local body = t.Oval(V(2, 2, 2) * radius, middle, pale, nil, M.Limestone)
	local pivot = body.Position
	-- Something hit it here, from the side the players see.
	local wound = V(0.5, 0.42, 0.76).Unit
	local function on(out: Vector3, lift: number): CFrame
		local spot = middle.Position + out * (radius + lift)
		return CFrame.lookAt(spot, spot + out, if math.abs(out.Y) > 0.95 then Vector3.xAxis else Vector3.yAxis) * A(-PI / 2, 0, 0)
	end
	for index = 0, 21 do -- craters, each with a pale rim
		local y = 1 - (index + 0.5) / 22 * 2
		local flat = math.sqrt(1 - y * y)
		local out = V(math.cos(index * 2.4) * flat, y, math.sin(index * 2.4) * flat)
		if out:Dot(wound) < 0.72 then
			local wide = 5 + index * 7 % 5 * 1.7
			t.Oval(V(wide, 1.6, wide), on(out, -0.35), pale:Lerp(WHITE, 0.3), "Flat", M.Limestone)
			t.Oval(V(wide * 0.8, 1.5, wide * 0.8), on(out, 0), ROCK:Lerp(pale, 0.35), "Flat", M.Slate)
		end
	end
	-- The wound glows, and crystals burst out of it.
	local core = t.Oval(V(26, 6, 26), on(wound, -1.6), CRYSTALS[1]:Lerp(CRYSTALS[3], 0.35), "Glow")
	for rim = 0, 13 do
		local turn = on(wound, 0) * A(0, rim / 14 * 2 * PI, 0)
		local size = 6 + rim * 5 % 4 * 1.2
		t.Model("Boulder", V(size * 1.2, size, size), turn * C(0, -3.4, 12.4) * A(rim, 0, 0.3), vary(t, pale))
	end
	for shard = 0, 6 do
		local turn = on(wound, -3) * A(0, shard * 1.05, 0)
		local out = if shard == 0 then 0 else 5.4
		crystal(t, 4.6 - shard % 3 * 0.8, 21 - shard % 4 * 3.4, turn * C(0, 0, out) * A(out * 0.085, 0, 0), pickCrystal(shard))
	end
	-- Cracks run away from it, over the whole moon.
	for crack = 0, 7 do
		local side = on(wound, 0) * A(0, crack * PI / 4 + 0.2, 0)
		local away = side.LookVector
		local before: Vector3? = nil
		for step = 0, 5 do
			local turn = 0.5 + step * 0.24
			local bend = math.sin(step * 2.2 + crack) * 0.09
			local out = (wound * math.cos(turn) + away * math.sin(turn) + side.RightVector * bend).Unit
			local point = middle.Position + out * (radius + 0.15)
			if before then
				bar(t, before, point, 1.1 - step * 0.16, CRYSTALS[1], "Glow")
			end
			before = point
		end
	end
	-- Pieces that flew off and never came down.
	for piece = 1, 22 do
		local far = 9 + piece * 1.7
		local out = (wound + V(math.sin(piece * 2.4), math.cos(piece * 1.7), math.sin(piece * 3.1)) * 0.42).Unit
		local size = 7.5 - piece * 0.22
		local rock = t.Model("Boulder", V(size, size * 0.9, size), C(middle.Position + out * (radius + far)) * A(piece, piece * 2, 0), vary(t, pale:Lerp(ROCK, piece % 3 * 0.2)))
		WorldVfx.float({ rock }, 1 + piece % 3 * 0.6, piece)
	end
	-- Rings of ice and rubble.
	for loop = 0, 1 do
		local tilt = middle * A(1.32 - loop * 0.34, 0, 0.3 + loop * 0.5)
		for index = 1, 26 do
			local at = tilt * A(0, 0, index / 26 * 2 * PI) * C(0, 41 + loop * 9 + t.Random:NextNumber(-2, 2), 0) * A(index, index * 2, 0)
			local size = t.Random:NextNumber(1.6, 4)
			local piece = if index % 3 == 0 then t.Oval(V(1, 2.2, 1) * size * 0.6, at, pickCrystal(loop + 1), "Glow") else t.Model("Boulder", V(size, size, size), at, vary(t, pale))
			WorldVfx.spin({ piece }, pivot, tilt.LookVector, if loop == 0 then 0.16 else -0.11)
		end
	end
	WorldVfx.light(core, CRYSTALS[1], 60, 0.8)
	WorldVfx.emit(core, { Texture = WorldVfx.Glow, Color = CRYSTALS[1], Size = 40, Grow = 1.3, Rate = 1, Life = 3, Light = 1, Fade = 0.7 })
	WorldVfx.emit(core, { Texture = WorldVfx.Star, Color = WHITE, Color2 = CRYSTALS[2], Size = 2.8, Grow = 0, Rate = 12, Life = 4, Speed = 14, Spread = 180, Light = 1 })
	for ray = 0, 5 do
		local turn = ray * PI / 3 + 0.3
		WorldVfx.shaft(core, Vector3.zero, V(math.cos(turn) * 34, 74, math.sin(turn) * 34), pickCrystal(ray), 5, 20)
	end
	-- Crystals reach up towards it.
	for side = -1, 1, 2 do
		cluster(t, C(side * 32, -14, -22) * A(0, 0, side * 0.14), 17, side + 2)
		cluster(t, C(side * 49, -12, -48) * A(0, 0, side * 0.2), 22, side + 4)
	end
end

-- The course ------------------------------------------------------------------------------

-- A floating piece of the moon. Sliding ones ride on a glowing crystal.
local function moonPiece(t: Tool, size: Vector3, index: number, kind: string?)
	local tint = pickCrystal(index)
	if kind == "Slide" then
		t.Oval(V(size.X * 0.94, 3.4, size.Z * 0.94), V(0, -2.6, 0), vary(t, ROCK), nil, M.Slate)
		t.Round(V(size.X * 0.9, 0.5, size.Z * 0.9), V(0, -2, 0), tint, "Glow")
		local engine = crystal(t, 2.6, 5, C(0, -3.6, 0) * A(PI, 0, 0), tint)[1]
		WorldVfx.emit(engine, { Texture = WorldVfx.Star, Color = tint, Color2 = WHITE, Size = 1.3, Grow = 0, Rate = 8, Life = 1.2, Speed = 6, Spread = 30, Light = 1, Pull = V(0, -10, 0) })
		for side = -1, 1, 2 do -- arrows that show which way it slides
			for lean = -1, 1, 2 do
				t.Put(V(0.35, 0.06, 1.6), C(side * (size.X / 2 - 1), 0.02, lean * 0.5) * A(0, side * lean * 0.7, 0), tint, "Glow")
			end
		end
		return
	end
	floatingRock(t, -1.6, size.X * 0.98, size.Z * 0.98, 9)
	for shard = -1, 1 do
		crystal(t, 1.3, 5 - math.abs(shard), C(shard * size.X * 0.26, -5, shard * size.Z * 0.18) * A(0, shard, shard * 0.35) * A(PI, 0, 0), pickCrystal(index + shard))
	end
	for crater = 0, 2 do -- flat craters
		local wide = math.min(size.X, size.Z) * (0.36 - crater * 0.08)
		local at = C((crater - 1) * size.X * 0.27, 0.02, ((crater * 2) % 3 - 1) * size.Z * 0.24)
		t.Round(V(wide, 0.06, wide), at, ROCK:Lerp(WHITE, 0.16), "Flat", M.Slate)
		t.Round(V(wide * 0.8, 0.06, wide * 0.8), at * C(0.06, 0.02, 0.06), ROCK:Lerp(BLACK, 0.25), "Flat", M.Basalt)
	end
	local side = if index % 2 == 0 then 1 else -1
	for shard = 0, 2 do
		crystal(t, 0.6, 3 - shard * 0.8, C(side * (size.X / 2 - 0.4 - shard * 0.5), -0.1, size.Z / 2 - 0.4) * A(0, shard, side * (shard - 1) * 0.3), tint)
	end
end

local function crystalArch(t: Tool, index: number)
	for side = -1, 1, 2 do
		local foot = C(side * (ARCH_SIDE + 3), -4, 0)
		floatingRock(Brush.inside(t, foot, 1), -1, 12, 12, 15)
		local parts = crystal(t, 4, 30, C(side * (ARCH_SIDE + 0.8), -5, 0) * A(0, 0.6, side * 0.08), pickCrystal(index + side))
		crystal(t, 2.8, 17, C(side * (ARCH_SIDE + 2.6), -5, 2) * A(0, 0.2, side * -0.25), pickCrystal(index + side + 1))
		crystal(t, 2, 10, C(side * (ARCH_SIDE + 1.6), -5, -3) * A(-0.35, 0.2, side * -0.1), pickCrystal(index + side + 2))
		for rock = 0, 2 do
			Brush.rock(t, foot * A(0, rock * 2.1, 0) * C(0, -1, 4), V(4, 3, 3.4), ROCK)
		end
		WorldVfx.emit(parts[1], { Texture = WorldVfx.Star, Color = pickCrystal(index + side), Color2 = WHITE, Size = 1, Grow = 0, Rate = 3, Life = 2.5, Speed = 1.5, Spread = 180, Light = 1 })
	end
	for rock = -2, 2 do -- stones that float in a curve between the crystals
		pebble(t, C(rock * 5, ARCH_TOP + 5.6 - math.abs(rock) * 1.6, 0) * A(rock, rock * 2, 0.4), 4.4, rock + index + 2, 0.8)
	end
end

-- The land --------------------------------------------------------------------------------

-- Where the big craters are, for every course: x, along, and how wide.
local CRATERS = { { -18, 48, 17 }, { 20, 74, 21 }, { -30, 98, 24 }, { 8, 118, 14 }, { 34, 134, 19 }, { -12, 150, 20 }, { -48, 60, 13 }, { 48, 104, 12 }, { -44, 142, 15 }, { 4, 190, 26 }, { -40, 200, 18 }, { 42, 216, 20 } }

local function ground(x: number, along: number, _: number): number
	local side = Land.ease(34, 54, math.abs(x))
	local height = -40 + math.noise(x * 0.05, along * 0.05, 3) * 6 + math.noise(x * 0.14, along * 0.14, 8) * 1.6 + side * (13 + math.noise(x * 0.06, along * 0.04, 6) * 16)
	for _, crater in CRATERS do
		local far = math.sqrt((x - crater[1]) ^ 2 + (along - crater[2]) ^ 2) / (crater[3] * 0.62)
		if far < 1.7 then
			local bowl = if far < 1 then -(1 - far * far) * crater[3] * 0.4 else 0
			height += bowl + math.exp(-((far - 1) / 0.22) ^ 2) * crater[3] * 0.13
		end
	end
	return height
end

local function plants(t: Tool, heightAt: (x: number, along: number) -> number, length: number)
	for index = 1, 9 do
		local side = if index % 2 == 0 then 1 else -1
		local x, along = side * t.Random:NextNumber(14, 50), 40 + index / 9 * length
		cluster(t, C(x, heightAt(x, along) + 0.5, -along) * A(0, index, 0), t.Random:NextNumber(4, 7), index)
	end
	for index = 1, 12 do
		local x, along = t.Random:NextNumber(-52, 52), t.Random:NextNumber(38, length + 40)
		local size = t.Random:NextNumber(3, 8)
		Brush.rock(t, C(x, heightAt(x, along), -along), V(size * 1.3, size, size), ROCK)
		if index % 3 == 0 then
			local spot = C(x + 5, heightAt(x + 5, along + 3), -along - 3)
			mushroom(t, spot * A(0.05, index, 0.08), t.Random:NextNumber(7, 12), pickCrystal(index // 3))
		end
	end
end

local world: Kit.World = {
	Name = "SHARDMOON",
	Step = rgb(152, 136, 200),
	Platform = moonPiece,
	Arch = crystalArch,
	Side = scenery,
	Finale = brokenMoon,
	OwnOnly = true,
	Ground = ground,
	Cover = function()
		return M.Slate, M.Slate
	end,
	Plants = plants,
	Glow = CRYSTALS[2],
	Air = {
		{ Texture = WorldVfx.Star, Color = CRYSTALS[1], Color2 = CRYSTALS[2], Size = 1, Rate = 8, Life = 7, Speed = 1.6, Spread = 25, Light = 1 },
		{ Texture = WorldVfx.Square, Color = CRYSTALS[3], Size = 0.35, Rate = 4, Life = 8, Speed = 2, Spread = 20, Light = 0.8, Turn = 60 },
	},
}

return world
