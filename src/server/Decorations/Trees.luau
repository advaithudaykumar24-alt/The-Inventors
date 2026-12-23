--!strict
-- Trees and plants, for the home islands, the town and the courses. Each is drawn around the
-- point where it stands, and varies a little every time. A tree is a trunk with painted clumps
-- of leaves, darker below and lighter on top, so one shape gives every kind and season.

local Brush = require(script.Parent.Brush)

type Tool = Brush.Tool
type Design = Brush.Design

local V, C, A, RGB = Vector3.new, CFrame.new, CFrame.Angles, Color3.fromRGB
local WHITE, BLACK = Color3.new(1, 1, 1), Color3.new(0, 0, 0)
local PI = math.pi
local M = Enum.Material
local vary, around, spin = Brush.vary, Brush.around, Brush.spin

local Trees = {}

Trees.Bark = RGB(104, 74, 56)
Trees.Green = { RGB(52, 104, 46), RGB(84, 142, 58), RGB(136, 184, 82) }
Trees.Pink = { RGB(206, 120, 152), RGB(240, 162, 190), RGB(255, 208, 222) }
Trees.Autumn = { RGB(158, 58, 34), RGB(206, 98, 40), RGB(238, 164, 66) }
Trees.Gold = { RGB(176, 118, 36), RGB(220, 164, 52), RGB(246, 206, 96) }

-- Where the clumps sit, for a tree 1 high: x, y, z and how wide.
local CROWN = {
	{ 0.02, 0.63, 0.27, 0.42 }, { 0, 0.69, -0.27, 0.42 }, { -0.25, 0.73, 0.06, 0.44 }, { 0.26, 0.78, 0.05, 0.44 },
	{ -0.12, 0.8, -0.13, 0.42 }, { 0.15, 0.82, -0.12, 0.4 }, { 0, 0.84, 0.15, 0.4 }, { 0, 0.99, 0.01, 0.4 },
}

local function drift(part: BasePart, color: Color3, rate: number)
	local emitter = Instance.new("ParticleEmitter")
	emitter.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	emitter.Color = ColorSequence.new(color)
	emitter.Size = NumberSequence.new(0.4, 0.2)
	emitter.Transparency = NumberSequence.new(0.1, 1)
	emitter.Lifetime = NumberRange.new(4, 6)
	emitter.Speed = NumberRange.new(0.3, 1)
	emitter.SpreadAngle = Vector2.new(180, 180)
	emitter.Acceleration = V(0.4, -1.2, 0)
	emitter.Rate = rate
	emitter.Parent = part
end

-- What nobody can see but everyone bumps into, because the trunk's own shape is only for show.
local function trunkBlock(t: Tool, width: number, height: number, at: CFrame?)
	local block = t.Round(V(width, height, width), (at or C()) * C(0, height / 2, 0), Trees.Bark, "Solid")
	block.Transparency = 1
	block.CastShadow = false
end

-- Roots that spread over the ground.
local function roots(t: Tool, bark: Color3, reach: number, thick: number)
	around(t, 5, function(turn)
		local size = thick * t.Random:NextNumber(0.7, 1.15)
		t.Oval(V(size, size * 0.8, reach * 1.6), turn * C(0, size * 0.12, reach * 0.62) * A(0.22, t.Random:NextNumber(-0.25, 0.25), 0), vary(t, bark), nil, M.Wood)
	end)
end

-- leaves goes from the darkest, lowest colour to the lightest.
function Trees.leafy(leaves: { Color3 }, bark: Color3?, petals: Color3?): Design
	local wood = bark or Trees.Bark
	return function(t)
		local height = t.Random:NextNumber(11.5, 15)
		local wide = height * t.Random:NextNumber(0.94, 1.12)
		local lean = A(t.Random:NextNumber(-0.05, 0.05), 0, t.Random:NextNumber(-0.05, 0.05)) * spin(t)
		t.Model("Trunk", V(height * 0.5, height, height * 0.51), lean * C(0, height / 2 - 0.3, 0), wood, nil, M.Wood)
		trunkBlock(t, 1.7, height * 0.6)
		roots(t, wood, 1.7, 0.9)
		t.Shade(V(0, 0.14, 0), wide * 1.5, 0.5)
		for index, clump in CROWN do
			local size = clump[4] * wide * t.Random:NextNumber(0.92, 1.12)
			local shade = if index <= 2 then leaves[1]:Lerp(leaves[2], 0.25) elseif index <= 5 then leaves[2] else leaves[3]:Lerp(leaves[2], if index == 8 then 0.1 else 0.45)
			local at = lean * C(clump[1] * wide, clump[2] * height, clump[3] * wide)
			local part = t.Leaf(V(size, size * 0.86, size), at * spin(t) * A(t.Random:NextNumber(-0.2, 0.2), 0, 0), vary(t, shade))
			if index == 8 and petals then
				drift(part, petals :: Color3, 3)
			end
		end
		-- Fallen leaves, and what grows in the shade.
		for _ = 1, 3 do
			local spot = spin(t) * C(0, 0.12, t.Random:NextNumber(1.8, 5))
			t.Leaf(V(1.9, 0.3, 1.6), spot * spin(t), vary(t, leaves[2]))
		end
		Brush.weeds(t, 1.6, 3)
	end
end

-- An old pine with flat, windswept shelves of needles, as in ink paintings.
function Trees.oldPine(needles: Color3?): Design
	local green = needles or RGB(58, 104, 66)
	return function(t)
		local height = t.Random:NextNumber(11, 15)
		local turn = spin(t)
		t.Model("TwistedTrunk", V(height * 0.6, height, height * 0.65), turn * C(0, height / 2 - 0.3, 0), RGB(112, 78, 60), nil, M.Wood)
		trunkBlock(t, 1.7, height * 0.6)
		roots(t, RGB(112, 78, 60), 1.8, 0.9)
		t.Shade(V(0, 0.14, 0), height * 1.25, 0.5)
		for index, shelf in { { 0.18, 0.52, -0.2, 0.42 }, { -0.26, 0.66, 0.08, 0.46 }, { 0.26, 0.8, 0.14, 0.44 }, { -0.1, 0.92, -0.14, 0.42 }, { 0.02, 1.02, 0.02, 0.46 } } do
			local size = shelf[4] * height
			local at = turn * C(shelf[1] * height, shelf[2] * height, shelf[3] * height)
			local shade = vary(t, green:Lerp(RGB(140, 176, 96), index * 0.09))
			t.Leaf(V(size, size * 0.42, size * 0.9), at * spin(t), shade)
			t.Leaf(V(size * 0.62, size * 0.36, size * 0.62), at * C(size * 0.12, size * 0.16, 0), shade:Lerp(WHITE, 0.08))
		end
		Brush.weeds(t, 1.7, 3)
	end
end

-- A tall fir. With snow, every layer carries some.
function Trees.fir(needles: Color3, snow: Color3?): Design
	return function(t)
		local height = t.Random:NextNumber(13, 18)
		local wide = height * 0.52
		t.Round(V(1.5, height * 0.8, 1.5), V(0, height * 0.4, 0), Trees.Bark, "Solid", M.Wood)
		roots(t, Trees.Bark, 1.4, 0.8)
		t.Shade(V(0, 0.14, 0), wide * 1.5, 0.55)
		local layers = 6
		for layer = 0, layers - 1 do
			local share = layer / (layers - 1)
			local size = wide * (1 - share * 0.76)
			local y = height * (0.24 + share * 0.7)
			local turn = spin(t)
			t.Leaf(V(size, size * 0.62 + 0.6, size), C(0, y, 0) * turn, vary(t, needles:Lerp(WHITE, share * 0.1)))
			if snow then
				t.Leaf(V(size * 0.86, size * 0.4 + 0.5, size * 0.86), C(0, y + size * 0.16 + 0.3, 0) * turn, snow :: Color3)
			end
		end
		t.Leaf(V(wide * 0.18, wide * 0.42, wide * 0.18), C(0, height * 1.02, 0), snow or needles)
	end
end

function Trees.palm(t: Tool)
	local height = t.Random:NextNumber(12, 16)
	-- The model lies on its side, so it has to be stood up.
	t.Model("Palm", V(height * 0.78, height * 0.78, height), spin(t) * C(0, height / 2 - 0.3, 0) * A(PI / 2, 0, 0), RGB(150, 168, 96), nil, M.Wood)
	trunkBlock(t, 1.3, height * 0.6)
	around(t, 4, function(turn)
		t.Oval(V(1.3, 0.7, 1.6), turn * C(0, 0.1, 0.8), RGB(150, 120, 84), nil, M.Wood)
	end)
	Brush.weeds(t, 1.4, 3, RGB(205, 190, 165))
end

function Trees.bamboo(t: Tool)
	around(t, 7, function(turn, index)
		local height = t.Random:NextNumber(12, 19)
		local lean = t.Random:NextNumber(0.02, 0.12)
		local stalk = turn * C(0, 0, if index == 1 then 0.2 else t.Random:NextNumber(0.9, 2.6)) * A(lean, 0, 0)
		-- Old stalks turn yellow.
		local green = vary(t, if index == 3 then RGB(176, 158, 84) else RGB(112, 152, 66))
		t.Round(V(0.62, height, 0.62), stalk * C(0, height / 2, 0), green, "Solid", M.SmoothPlastic)
		for joint = 1, 5 do
			t.Round(V(0.76, 0.16, 0.76), stalk * C(0, height * joint / 6, 0), green:Lerp(BLACK, 0.28), "Flat", M.Wood)
		end
		-- Long leaves that hang outwards.
		for leaf = 1, 4 do
			local high = height * (0.52 + leaf * 0.12)
			local size = t.Random:NextNumber(3, 4.4)
			t.Leaf(V(size * 0.42, size * 0.3, size), stalk * C(0, high, 0) * spin(t) * A(t.Random:NextNumber(0.25, 0.6), 0, 0) * C(0, 0, size * 0.42), vary(t, RGB(116, 158, 72)))
		end
		t.Leaf(V(1.3, 2.4, 1.3), stalk * C(0, height, 0), vary(t, RGB(132, 172, 82)))
	end)
	for _ = 1, 3 do
		t.Leaf(V(2.6, 0.5, 2.2), spin(t) * C(0, 0.1, t.Random:NextNumber(0.6, 2.8)), vary(t, RGB(164, 150, 84)))
	end
end

-- A mushroom as tall as a tree, with gills that glow.
function Trees.giantMushroom(t: Tool)
	local cap = ({ RGB(196, 72, 112), RGB(82, 124, 204), RGB(142, 88, 190) })[t.Random:NextInteger(1, 3)]
	local height = t.Random:NextNumber(6, 11)
	local stem = RGB(232, 220, 200)
	local bend = A(t.Random:NextNumber(-0.07, 0.07), 0, t.Random:NextNumber(-0.07, 0.07))
	t.Oval(V(3.2, 2.6, 3.2), V(0, 0.4, 0), vary(t, stem), nil, M.Sandstone)
	t.Round(V(1.7, height, 1.7), bend * C(0, height / 2, 0), stem, "Solid", M.Sandstone)
	t.Round(V(2.6, 0.35, 2.6), bend * C(0, height * 0.7, 0) * A(0.1, 0, 0.06), stem:Lerp(BLACK, 0.08), nil, M.Fabric)
	local top = bend * C(0, height, 0)
	local gills = t.Round(V(6.4, 0.3, 6.4), top * C(0, 0.12, 0), RGB(255, 214, 160), "Glow")
	Brush.light(gills, 13)
	t.Oval(V(8.8, 4.6, 8.8), top * C(0, 1, 0), cap, nil, M.SmoothPlastic)
	t.Round(V(8.1, 0.7, 8.1), top * C(0, 0.4, 0), cap:Lerp(BLACK, 0.16), nil, M.Fabric)
	for index = 1, 9 do
		local down = 0.35 + index % 3 * 0.42
		local size = t.Random:NextNumber(0.7, 1.5)
		local out = V(0, math.cos(down) * 2.28, math.sin(down) * 4.36)
		t.Oval(V(size, 0.3, size), top * C(0, 1, 0) * A(0, index * 2.4, 0) * C(out) * A(math.atan2(math.sin(down) * 2.28, math.cos(down) * 4.36), 0, 0), RGB(240, 232, 220), "Flat", M.Fabric)
	end
	Brush.weeds(t, 1.7, 4, RGB(120, 104, 150))
end

function Trees.cactus(t: Tool)
	local height = t.Random:NextNumber(8, 12)
	local green = vary(t, RGB(86, 134, 82))
	t.Model("Cactus", V(height * 0.66, height, height * 0.21), spin(t) * C(0, height / 2 - 0.2, 0), green, nil, M.Fabric)
	trunkBlock(t, 1.9, height)
	around(t, 3, function(turn, index)
		t.Oval(V(0.7, 0.6, 0.7), turn * C(0, height * (0.5 + index * 0.13), 0.85), RGB(236, 96, 140), "Flat", M.Fabric)
	end)
	t.Leaf(V(1.3, 0.8, 1.3), C(0, height, 0), RGB(238, 110, 150))
	Brush.weeds(t, 1.4, 4, RGB(206, 150, 104))
end

-- A dead tree, for places where something went wrong.
function Trees.bare(color: Color3?): Design
	return function(t)
		local height = t.Random:NextNumber(9, 13)
		t.Model("TwistedTrunk", V(height * 0.62, height, height * 0.67), spin(t) * C(0, height / 2 - 0.3, 0), color or RGB(98, 88, 84), nil, M.Wood)
		trunkBlock(t, 1.5, height * 0.5)
	end
end

function Trees.bush(leaves: Color3, berries: Color3?): Design
	return function(t)
		t.Leaf(V(3.2, 2.5, 3), C(0, 0.95, 0) * spin(t), vary(t, leaves:Lerp(BLACK, 0.06)))
		t.Leaf(V(2.3, 1.9, 2.2), C(1.3, 0.7, 0.5) * spin(t), vary(t, leaves))
		t.Leaf(V(2.1, 1.7, 2), C(-1.1, 0.6, -0.6) * spin(t), vary(t, leaves:Lerp(WHITE, 0.1)))
		if berries then
			around(t, 6, function(turn)
				t.Oval(V(0.34, 0.34, 0.34), turn * C(0, t.Random:NextNumber(0.7, 1.7), 1.5), berries :: Color3, "Flat", M.SmoothPlastic)
			end)
		end
	end
end

function Trees.flowers(petals: { Color3 }): Design
	return function(t)
		for _ = 1, 3 do
			local size = t.Random:NextNumber(1.7, 2.5)
			local at = spin(t) * C(0, 0, t.Random:NextNumber(0.2, 1.4))
			t.Model("Flowers", V(size, size * 0.75, size * 0.84), at * C(0, size * 0.36, 0) * spin(t), petals[t.Random:NextInteger(1, #petals)], "Flat", M.Fabric)
		end
		t.Leaf(V(2.2, 0.8, 2), C(0, 0.15, 0) * spin(t), vary(t, t.Moss))
	end
end

function Trees.rocks(stone: Color3, top: Color3?): Design
	return function(t)
		local tall = t.Random:NextNumber(1.9, 3.2)
		local turn = spin(t)
		Brush.rock(t, turn, V(tall * 1.15, tall, tall), stone, "Solid")
		Brush.rock(t, turn * C(1.6, 0, 0.5), V(1.9, 1.3, 1.7), vary(t, stone), "Solid")
		Brush.rock(t, turn * C(-1.4, 0, -0.8), V(1.2, 0.8, 1.1), vary(t, stone))
		if top then
			t.Leaf(V(tall * 0.95, 0.6, tall * 0.8), turn * C(0, tall * 0.84, 0), top)
		end
		Brush.weeds(t, tall * 0.7, 3)
	end
end

return Trees
