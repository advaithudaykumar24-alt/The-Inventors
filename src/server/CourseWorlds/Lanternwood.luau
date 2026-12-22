--!strict
-- Lanternwood: trees as big as towers, with rope walks, huts and hanging lanterns. It was
-- Level 1 until Iwagao Village took its place. No level uses it now, but it is ready for
-- another one: require it in CourseWorlds and put it in WORLDS.

local Kit = require(script.Parent.Kit)
local WorldVfx = require(script.Parent.Parent.WorldVfx)

type Tool = Kit.Tool

local V, C, A, rgb = Vector3.new, CFrame.new, CFrame.Angles, Color3.fromRGB
local PI = math.pi
local BLACK, WHITE = Color3.new(0, 0, 0), Color3.new(1, 1, 1)
local drum, wedge, topOf, eachCorner = Kit.drum, Kit.wedge, Kit.topOf, Kit.eachCorner
local ARCH_SIDE, ARCH_TOP = Kit.ARCH_SIDE, Kit.ARCH_TOP

local BARK, MOSS = rgb(105, 75, 58), rgb(80, 145, 75)
local LANTERNS = { rgb(255, 190, 90), rgb(255, 130, 90), rgb(255, 225, 130) }

local function lantern(t: Tool, x: number, y: number, z: number, index: number)
	local color = LANTERNS[index % 3 + 1]
	local cord = t.Put(V(0.2, 3, 0.2), V(x, y + 2.4, z), BARK, "Flat")
	local flame = drum(t, 1.5, 1.5, C(x, y, z), color, "Glow")
	local parts: { BasePart } = {
		cord,
		flame,
		drum(t, 2.2, 0.35, C(x, y + 0.9, z), BARK:Lerp(BLACK, 0.2), "Flat"),
		drum(t, 1.2, 0.4, C(x, y + 1.25, z), BARK, "Flat"),
		drum(t, 1.8, 0.3, C(x, y - 0.85, z), BARK, "Flat"),
		t.Put(V(0.25, 1.3, 0.25), V(x, y - 1.6, z), rgb(210, 70, 60), "Flat"), -- a tassel
	}
	WorldVfx.swing(parts, topOf(cord), 0.13, x + z + index)
	if index % 2 == 0 then
		WorldVfx.light(flame, color, 16)
	end
end

-- Leaves in many overlapping clumps, darker below and lighter on top.
local function crown(t: Tool, at: CFrame, radius: number)
	for index = 0, 10 do
		local layer = if index < 6 then 0 elseif index < 10 then 1 else 2
		local count = if layer == 0 then 6 else 4
		local out = if layer == 2 then 0 else radius * (0.62 - layer * 0.24)
		local wide = radius * (0.95 - layer * 0.12) * t.Random:NextNumber(0.85, 1.1)
		local color = MOSS:Lerp(BLACK, 0.22 - layer * 0.12):Lerp(rgb(200, 225, 100), layer * 0.2 + t.Random:NextNumber(0, 0.08))
		local spot = at * A(0, index / count * 2 * PI + layer, 0) * C(0, layer * radius * 0.3, out)
		t.Put(V(wide, radius * 0.42, wide), spot * A(t.Random:NextNumber(-0.16, 0.16), index, t.Random:NextNumber(-0.16, 0.16)), color)
	end
end

local function giantTree(t: Tool, index: number)
	local height = t.Random:NextNumber(46, 58)
	local base = -30
	local top = base + height
	drum(t, 9, height * 0.45, C(0, base + height * 0.225, 0), BARK:Lerp(BLACK, 0.08))
	drum(t, 7.4, height * 0.6, C(0.2, base + height * 0.68, 0) * A(0, 0, 0.03), BARK)
	for turn = 0, 5 do -- roots, and ridges of bark
		wedge(t, V(1.8, 13, 5), A(0, turn * PI / 3, 0) * C(0, base + 6, 5.6) * A(0, PI, 0), BARK:Lerp(BLACK, 0.05 * (turn % 3)))
		t.Put(V(1.3, height * 0.8, 1), A(0, turn * PI / 3 + 0.5, 0) * C(0, base + height * 0.42, 3.9), BARK:Lerp(WHITE, 0.08), "Flat")
	end
	crown(t, C(0, top - 2, 0), 14)
	for vine = 0, 4 do
		local length = 5 + (vine * 3 + index) % 7
		local at = A(0, vine * 1.25, 0) * C(0, top - 4 - length / 2, 9)
		local hanging = t.Put(V(0.4, length, 0.4), at, MOSS:Lerp(rgb(190, 220, 90), 0.3), "Flat")
		WorldVfx.swing({ hanging }, topOf(hanging), 0.07, vine)
	end
	t.Put(V(3, 2.6, 13), C(0, top - 9, -6) * A(0.3, 0, 0), BARK) -- a branch over the course
	crown(t, C(0, top - 6.5, -12), 4.5)
	lantern(t, 0, top - 14, -10, index)
	if index % 2 == 0 then
		-- A round hut on a deck, with a pointed roof and a railing.
		drum(t, 16, 1, C(0, 3, 0), BARK:Lerp(WHITE, 0.2))
		drum(t, 11, 7, C(0, 7, 0), rgb(214, 178, 128))
		for layer = 0, 3 do
			drum(t, 15 - layer * 3.2, 1.5, C(0, 11 + layer * 1.4, 0), rgb(170, 75, 60):Lerp(rgb(225, 125, 80), layer * 0.25))
		end
		for post = 0, 9 do
			local at = A(0, post * PI / 5, 0) * C(0, 4.6, 7.5)
			t.Put(V(0.5, 2.6, 0.5), at, BARK, "Flat")
			t.Put(V(4.6, 0.35, 0.35), at * C(0, 0.9, 0), BARK:Lerp(WHITE, 0.12), "Flat")
		end
		for side = -1, 1 do
			local frame = A(0, side * 0.75, 0) * C(0, 7.2, -5.45)
			t.Put(V(2.9, 3.4, 0.5), frame, BARK, "Flat")
			t.Put(V(2.2, 2.7, 0.7), frame, LANTERNS[1], "Glow")
			t.Put(V(0.3, 2.7, 0.8), frame, BARK, "Flat")
		end
		lantern(t, -6, 6.4, -6.5, index + 1)
	else
		lantern(t, -4, top - 13, -8, index + 1)
		for step = 0, 5 do -- shelf mushrooms that glow underneath
			local at = A(0, step * 0.75 - 1.8, 0) * C(0, -5 + step * 3.3, -4.6)
			drum(t, 5 - step * 0.3, 0.9, at, rgb(225, 110, 75))
			drum(t, 3.4 - step * 0.3, 0.5, at * C(0, 0.6, 0), rgb(245, 150, 100))
			drum(t, 4.2 - step * 0.3, 0.2, at * C(0, -0.5, 0), rgb(255, 205, 120), "Glow")
		end
	end
end

local function lanternGate(t: Tool)
	for _, side in { -1, 1 } do
		drum(t, 8, 46, C(side * 19, 6, 0), BARK)
		for turn = 0, 5 do
			wedge(t, V(1.8, 14, 5), C(side * 19, -11, 0) * A(0, turn * PI / 3, 0) * C(0, 0, 5) * A(0, PI, 0), BARK:Lerp(BLACK, 0.1))
		end
		crown(t, C(side * 19, 30, 0), 11)
		drum(t, 4, 15, C(side * 13, 24, 0) * A(0, 0, side * 0.9), BARK)
	end
	crown(t, C(0, 32, 0), 14)
	for index = -3, 3 do
		lantern(t, index * 4.2, 19 + math.abs(index) * 1.2, 0, index + 3)
	end
	-- One great lantern in the middle.
	local heart = drum(t, 6, 6.5, C(0, 20.5, -3), LANTERNS[1], "Glow")
	for band = -1, 1 do
		drum(t, 6.6, 0.5, C(0, 20.5 + band * 3, -3), rgb(190, 70, 55), "Flat")
	end
	drum(t, 8.4, 0.9, C(0, 24.4, -3), BARK:Lerp(BLACK, 0.2))
	drum(t, 5, 1, C(0, 25.3, -3), BARK)
	WorldVfx.light(heart, LANTERNS[1], 40, 1)
	WorldVfx.emit(heart, { Texture = WorldVfx.Star, Color = LANTERNS[3], Size = 1.6, Grow = 0, Rate = 7, Life = 3, Speed = 4, Spread = 180, Light = 1 })
end

-- The stump of a giant tree, with rings on top.
local function stump(t: Tool, size: Vector3, index: number)
	for layer = 0, 2 do
		local shrink = 0.94 - layer * 0.14
		drum(t, math.min(size.X, size.Z) * shrink, 7, C(0, -5 - layer * 6.5, 0), BARK:Lerp(BLACK, layer * 0.12))
	end
	for root = 0, 5 do -- roots that grip the platform from below
		wedge(t, V(1.1, 4.5, size.Z * 0.3), C(0, -4.3, 0) * A(0, root * PI / 3, 0) * C(0, 0, size.Z * 0.33) * A(PI, 0, 0), BARK:Lerp(WHITE, 0.05))
	end
	for ringIndex = 0, 2 do
		local share = 0.84 - ringIndex * 0.26
		t.Put(V(size.X * share, 0.06, size.Z * share), V(0, 0.02 + ringIndex * 0.03, 0), rgb(225, 175, 115):Lerp(BARK, if ringIndex % 2 == 0 then 0.05 else 0.35), "Flat")
	end
	eachCorner(size, 0.6, function(x, z, corner)
		t.Put(V(2.6, 1.3, 2.6), C(x, -1.6, z) * A(0, corner, 0), MOSS:Lerp(rgb(210, 230, 110), corner * 0.07))
		t.Put(V(0.35, 3 + corner, 0.35), V(x, -3.4 - corner / 2, z), MOSS, "Flat") -- hanging vines
	end)
	-- A lantern on one back corner, and small mushrooms on the other.
	local side = if index % 2 == 0 then 1 else -1
	local x, z = side * (size.X / 2 - 0.4), size.Z / 2 - 0.4
	t.Put(V(0.4, 4.6, 0.4), V(x, 2.3, z), BARK, "Flat")
	t.Put(V(1.3, 0.3, 1.3), V(x, 5.7, z), BARK, "Flat")
	local flame = drum(t, 1.05, 1.1, C(x, 5, z), LANTERNS[index % 3 + 1], "Glow")
	WorldVfx.light(flame, LANTERNS[index % 3 + 1], 12)
	WorldVfx.emit(flame, { Texture = WorldVfx.Star, Color = LANTERNS[3], Size = 0.6, Grow = 0, Rate = 1.5, Life = 2, Speed = 1.5, Spread = 180, Light = 1 })
	for cap = 0, 1 do
		t.Put(V(0.3, 0.7, 0.3), V(-x + side * cap * 0.9, 0.35, z), WHITE, "Flat")
		t.Put(V(0.9, 0.35, 0.9), V(-x + side * cap * 0.9, 0.8, z), rgb(225, 95, 75), "Flat")
	end
end

-- Two branches that grow together over the course.
local function branchArch(t: Tool, index: number)
	for _, side in { -1, 1 } do
		drum(t, 4.2, 44, C(side * ARCH_SIDE, -5, 0), BARK)
		for ridge = 0, 3 do
			t.Put(V(0.8, 40, 0.6), C(side * ARCH_SIDE, -5, 0) * A(0, ridge * PI / 2 + 0.4, 0) * C(0, 0, 1.95), BARK:Lerp(WHITE, 0.1), "Flat")
		end
		t.Put(V(2.8, 9, 2.8), C(side * (ARCH_SIDE - 2.4), 19, 0) * A(0, 0, side * 0.65), BARK:Lerp(WHITE, 0.05))
		t.Put(V(2.2, 11, 2.2), C(side * 7, ARCH_TOP + 3, 0) * A(0, 0, side * 1.3), BARK:Lerp(WHITE, 0.1))
		crown(t, C(side * 13, ARCH_TOP + 3.4, 0), 6)
		drum(t, 6, 0.9, C(side * ARCH_SIDE, 3, 0), rgb(225, 110, 75))
		drum(t, 5, 0.2, C(side * ARCH_SIDE, 2.4, 0), rgb(255, 205, 120), "Glow")
	end
	crown(t, C(0, ARCH_TOP + 5, 0), 7)
	for hang = -1, 1 do
		lantern(t, hang * 6, ARCH_TOP - 1 + math.abs(hang), 0, index + hang + 1)
	end
end

local world: Kit.World = { Name = "LANTERNWOOD", Step = rgb(190, 130, 80), Platform = stump, Arch = branchArch, Side = giantTree, Finale = lanternGate, Glow = LANTERNS[1], Air = {
	{ Texture = WorldVfx.Square, Flutter = true, Color = rgb(225, 130, 60), Color2 = rgb(130, 180, 70), Size = 0.55, Rate = 6, Life = 9, Speed = 1.5, Spread = 60, Pull = V(0.5, -0.7, 0), Turn = 120 },
	{ Texture = WorldVfx.Star, Color = rgb(255, 235, 120), Size = 0.8, Rate = 6, Life = 5, Speed = 1.5, Spread = 180, Light = 1 },
} }

return world
