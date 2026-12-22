--!strict
-- The themes of the home islands: their colours, trees, two landmarks each, and small things.
-- Each design is drawn around the point where it stands, with its front facing -Z, and varies a
-- little every time. Brush draws, Trees has everything that grows, and Build has roofs, gates
-- and lanterns. Decorations/init decides where things go.

local Brush = require(script.Parent.Brush)
local Build = require(script.Parent.Build)
local Trees = require(script.Parent.Trees)

export type Tool = Brush.Tool
export type Design = Brush.Design

local V, C, A, RGB = Vector3.new, CFrame.new, CFrame.Angles, Color3.fromRGB
local WHITE, BLACK = Color3.new(1, 1, 1), Color3.new(0, 0, 0)
local PI = math.pi
local M = Enum.Material

local BARK = RGB(104, 74, 56)
local WOOD = RGB(150, 106, 72)
local STONE = RGB(150, 150, 158)
local SNOW = RGB(242, 246, 252)
local GOLD = RGB(214, 168, 76)
local RED = RGB(182, 60, 48)
local DARK = RGB(58, 52, 60)
local WARM = RGB(255, 184, 96)

local vary, around, spin, bar, addLight = Brush.vary, Brush.around, Brush.spin, Brush.bar, Brush.light

local Props = {}

Props.tool = Brush.tool

local function addSparkles(part: Part, color: Color3, rate: number, fall: number)
	local emitter = Instance.new("ParticleEmitter")
	emitter.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	emitter.Color = ColorSequence.new(color)
	emitter.Size = NumberSequence.new(0.45, 0.2)
	emitter.Transparency = NumberSequence.new(0.1, 1)
	emitter.Lifetime = NumberRange.new(4, 6)
	emitter.Speed = NumberRange.new(0.3, 1)
	emitter.SpreadAngle = Vector2.new(180, 180)
	emitter.Acceleration = V(0.4, fall, 0)
	emitter.Rate = rate
	emitter.Parent = part
end

local function addFire(part: Part, size: number)
	local fire = Instance.new("ParticleEmitter")
	fire.Texture = "rbxasset://textures/particles/fire_main.dds"
	fire.Color = ColorSequence.new(RGB(255, 200, 110), RGB(255, 96, 40))
	fire.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, size), NumberSequenceKeypoint.new(0.4, size * 0.8), NumberSequenceKeypoint.new(1, 0) })
	fire.Transparency = NumberSequence.new(0.35, 1)
	fire.Lifetime = NumberRange.new(0.6, 1)
	fire.Speed = NumberRange.new(2.5, 4)
	fire.SpreadAngle = Vector2.new(10, 10)
	fire.Rotation = NumberRange.new(-180, 180)
	fire.RotSpeed = NumberRange.new(-60, 60)
	fire.LightEmission = 0.8
	fire.Rate = 16
	fire.Parent = part
end

-- Landmarks -----------------------------------------------------------------------------
-- Each belongs to one theme, so no two islands ever share one. About 11 studs wide at most.

local function pagoda(t: Tool)
	t.Round(V(10.6, 0.7, 10.6), V(0, 0.35, 0), STONE, "Solid", M.Cobblestone)
	t.Round(V(9, 0.6, 9), V(0, 0.95, 0), vary(t, STONE), "Solid", M.Slate)
	t.Round(V(4, 0.5, 2.6), V(0, 0.25, -5.2), vary(t, STONE), nil, M.Slate)
	local y = 1.2
	for tier = 1, 3 do
		local width = 7.6 - tier * 1.3
		t.Put(V(width, 3.4, width), V(0, y + 1.7, 0), Build.Plaster, "Solid", M.Plaster)
		for _, x in { -1, 1 } do
			for _, z in { -1, 1 } do
				t.Round(V(0.6, 3.4, 0.6), V(x * width / 2, y + 1.7, z * width / 2), vary(t, RED), nil, M.Wood)
			end
			t.Put(V(0.3, 0.3, width), V(x * width / 2, y + 2.9, 0), RED, nil, M.Wood)
			t.Put(V(0.3, 0.3, width), V(x * width / 2, y + 0.3, 0), RED, nil, M.Wood)
		end
		for side = 0, 3 do
			local wall = A(0, side * PI / 2, 0) * C(0, y + 1.6, -width / 2 - 0.05)
			t.Round(V(1.5, 0.14, 1.5), wall * A(PI / 2, 0, 0), WARM, "Glow")
			for slat = -1, 1 do
				t.Put(V(0.09, 1.5, 0.12), wall * C(slat * 0.4, 0, -0.05), BARK, "Flat", M.Wood)
				t.Put(V(1.5, 0.09, 0.12), wall * C(0, slat * 0.4, -0.05), BARK, "Flat", M.Wood)
			end
			-- Plaster that has come off, and a crack beside it.
			if (side + tier) % 3 == 0 then
				t.Oval(V(1.1, 0.8, 0.1), wall * C(width * 0.3, -0.9, 0), RGB(168, 146, 118), "Flat", M.Brick)
				Brush.crack(t, wall * C(-width * 0.32, 0.4, -0.02), 1.6)
			end
		end
		y = Build.templeRoof(t, y + 3.4, width + 3.4, width + 3.4, RGB(66, 98, 116), tier == 2) - 0.55
	end
	t.Round(V(0.35, 3.4, 0.35), V(0, y + 1.9, 0), GOLD, nil, M.Metal)
	for ring = 0, 3 do
		local wide = 1.25 - ring * 0.2
		t.Round(V(wide, 0.18, wide), V(0, y + 1.1 + ring * 0.5, 0), GOLD, nil, M.Metal)
	end
	t.Oval(V(0.6, 0.9, 0.6), V(0, y + 3.6, 0), GOLD, nil, M.Metal)
	Brush.ivy(t, C(1.6, 7.4, -3.2), 1.6, 5)
	Brush.weeds(t, 5.2, 9, STONE)
end

local function pond(t: Tool)
	t.Oval(V(9.4, 1, 9.4), V(0, -0.1, 0), RGB(70, 86, 78), nil, M.Mud)
	local water = t.Round(V(9, 0.3, 9), V(0, 0.32, 0), RGB(74, 142, 158), "Solid", M.Glass)
	water.Transparency = 0.28
	around(t, 15, function(turn, index)
		local size = t.Random:NextNumber(1.3, 2.3)
		Brush.rock(t, turn * C(0, -0.1, 4.8), V(size * 1.2, size * 0.8, size), vary(t, STONE), if index % 2 == 0 then "Solid" else nil)
	end)
	around(t, 6, function(turn)
		Brush.moss(t, turn * C(0, 0.8, 5) * A(0, PI, 0), 1.2)
	end)
	for step = -3, 3 do -- an arched bridge
		local lift = 1.75 - step * step * 0.14
		t.Put(V(2.5 + t.Random:NextNumber(-0.2, 0.2), 0.35, 1.6), C(0, lift, step * 1.6) * A(step * 0.16, 0, 0), vary(t, RED), "Solid", M.Wood)
	end
	for _, side in { -1.15, 1.15 } do
		local rail: Vector3? = nil
		for step = -3, 3, 1.5 do
			local top = V(side, 1.75 - step * step * 0.14 + 1.15, step * 1.6)
			t.Round(V(0.26, 1.3, 0.26), top - V(0, 0.5, 0), Build.DarkRed, nil, M.Wood)
			if rail then
				bar(t, rail, top, 0.24, Build.DarkRed, nil, M.Wood)
			end
			rail = top
		end
	end
	for index, spot in { V(-3, 0.5, 1.6), V(-2.2, 0.5, 2.8), V(3, 0.5, 1.4), V(2.5, 0.5, -2.4) } do
		t.Round(V(1.6, 0.1, 1.5), C(spot) * spin(t), vary(t, RGB(92, 140, 74)), "Flat", M.Fabric)
		if index % 2 == 1 then
			for petal = 0, 5 do
				t.Oval(V(0.34, 0.24, 0.75), C(spot + V(0, 0.2, 0)) * A(0, petal * PI / 3, 0) * C(0, 0.08, 0.3) * A(0.5, 0, 0), RGB(240, 178, 204), "Flat", M.Fabric)
			end
			t.Oval(V(0.3, 0.3, 0.3), spot + V(0, 0.3, 0), GOLD, "Flat", M.Fabric)
		end
	end
	for _, side in { -3, 3 } do
		local fish = C(side * 0.9, 0.42, -1.3) * spin(t)
		t.Oval(V(0.6, 0.18, 1.6), fish, RGB(226, 118, 58), "Flat", M.SmoothPlastic)
		t.Oval(V(0.8, 0.1, 0.5), fish * C(0, 0, 0.95), RGB(240, 230, 220), "Flat", M.SmoothPlastic)
	end
end

local function swordShrine(t: Tool)
	for step = 1, 3 do
		local width = 10.8 - step * 2.4
		t.Round(V(width, 0.9, width), V(0, step * 0.9 - 0.45, 0), vary(t, STONE), "Solid", if step == 3 then M.Slate else M.Cobblestone)
	end
	Brush.rock(t, C(0, 2.5, 0), V(3.6, 2.2, 3.2), RGB(120, 122, 134), "Solid")
	-- An old blade, notched and stained, that still glows along its edge.
	local sword = C(0, 3.7, 0) * A(0.08, 0.3, 0.1)
	t.Put(V(0.8, 5.6, 0.22), sword * C(0, 2.5, 0), RGB(164, 172, 182), nil, M.Metal)
	t.Put(V(0.34, 3.6, 0.24), sword * C(-0.12, 1.9, 0), RGB(132, 104, 88), "Flat", M.CorrodedMetal)
	local edge = t.Put(V(0.12, 5.6, 0.26), sword * C(0.4, 2.5, 0), RGB(168, 226, 246), "Glow")
	addLight(edge, 14)
	addSparkles(edge, RGB(190, 240, 255), 4, 0.6)
	t.Round(V(2, 0.28, 1.5), sword * C(0, 5.4, 0), GOLD, nil, M.Metal)
	t.Round(V(0.5, 2, 0.5), sword * C(0, 6.5, 0), RGB(98, 44, 54), nil, M.Fabric)
	t.Oval(V(0.75, 0.6, 0.75), sword * C(0, 7.6, 0), GOLD, nil, M.Metal)
	for corner = 0, 3 do
		local at = A(0, corner * PI / 2 + PI / 4, 0) * C(0, 0, 5.1)
		if corner == 2 then -- this one fell over
			bar(t, (at * C(-1.2, 0.5, 0)).Position, (at * C(1.7, 0.4, 0.9)).Position, 0.8, vary(t, STONE), nil, M.Slate)
		else
			t.Round(V(0.85, 3.4, 0.85), at * C(0, 1.7, 0), vary(t, STONE), "Solid", M.Slate)
			t.Round(V(1.3, 0.35, 1.3), at * C(0, 3.5, 0), RED, nil, M.Wood)
			t.Oval(V(0.7, 0.9, 0.7), at * C(0, 4.1, 0), WARM, "Glow")
		end
	end
	Brush.moss(t, C(-1.6, 2.6, -2.6), 2.4)
	Brush.moss(t, C(2.4, 0.9, -4), 2.6)
	Brush.weeds(t, 5.4, 9, STONE)
end

local function trainingYard(t: Tool)
	t.Round(V(10.6, 0.3, 10.6), V(0, 0.1, 0), RGB(196, 172, 128), "Solid", M.Sand)
	for index, x in { -2.8, 2.8 } do
		local dummy = C(x, 0.25, 1.3) * A(0, t.Random:NextNumber(-0.4, 0.4), if index == 1 then 0.09 else 0)
		t.Round(V(2.3, 0.45, 2.3), dummy * C(0, 0.22, 0), BARK, nil, M.Wood)
		t.Round(V(0.7, 3, 0.7), dummy * C(0, 1.8, 0), WOOD, "Solid", M.Wood)
		t.Oval(V(2.1, 2.9, 1.8), dummy * C(0, 3.6, 0), RGB(206, 168, 104), "Solid", M.Fabric)
		bar(t, (dummy * C(-2.5, 4.2, 0)).Position, (dummy * C(2.5, 4.2, 0)).Position, 0.5, WOOD, nil, M.Wood)
		t.Oval(V(1.6, 1.6, 1.6), dummy * C(0, 5.6, 0), RGB(216, 182, 122), nil, M.Fabric)
		t.Round(V(1.68, 0.34, 1.68), dummy * C(0, 5.85, 0), RED, nil, M.Fabric)
		t.Round(V(2.05, 0.35, 1.8), dummy * C(0, 2.9, 0), RED, nil, M.Fabric)
		for straw = -1, 1 do -- stuffing that is coming out
			t.Put(V(0.12, 0.9, 0.12), dummy * C(straw * 0.25, 3.5, -0.95) * A(-0.8, 0, straw * 0.4), RGB(226, 196, 120), "Flat", M.Fabric)
		end
		Brush.crack(t, dummy * C(0.35, 4.1, -0.86), 1)
	end
	-- A rack of practice swords at the back.
	for _, x in { -2.6, 2.6 } do
		t.Round(V(0.5, 3.6, 0.5), C(x, 1.9, 4) * A(0, 0, x * 0.015), BARK, "Solid", M.Wood)
	end
	bar(t, V(-3, 3.2, 4), V(3, 3.1, 4), 0.42, WOOD, nil, M.Wood)
	for index = -2, 2 do
		if index ~= 1 then
			bar(t, V(index * 0.9, 0.3, 3.4), V(index * 0.92, 3.7, 3.85), 0.26, vary(t, RGB(206, 166, 114)), nil, M.Wood)
			t.Round(V(0.75, 0.16, 0.75), C(index * 0.92, 2.9, 3.74) * A(-0.12, 0, 0), DARK, "Flat", M.Leather)
		end
	end
	bar(t, V(2, 0.4, 2.8), V(4.6, 0.4, 3.4), 0.26, RGB(206, 166, 114), nil, M.Wood)
	Build.barrel(t, C(4.4, 0.2, -1.6), 0.8)
	Brush.weeds(t, 5.4, 9)
end

local function pumpkins(t: Tool)
	local function pumpkin(at: CFrame, size: number)
		for index = 1, 8 do
			t.Oval(V(1.7, 2.7, 2.1) * size, at * A(0, index * PI / 4, 0) * C(0, 1.25 * size, 0.85 * size), vary(t, RGB(214, 118, 46)), nil, M.SmoothPlastic)
		end
		local block = t.Round(V(3.2, 2.5, 3.2) * size, at * C(0, 1.25 * size, 0), RGB(214, 118, 46), "Solid")
		block.Transparency = 1
		bar(t, (at * C(0, 2.3 * size, 0)).Position, (at * C(0.35 * size, 3.4 * size, 0.2 * size)).Position, 0.5 * size, RGB(96, 110, 58), nil, M.Wood)
		t.Leaf(V(1.9, 0.5, 1.6) * size, at * C(0.9 * size, 2.5 * size, 0), RGB(98, 132, 56))
	end
	pumpkin(C(0, 0, 1) * spin(t), 1.55)
	pumpkin(C(-3.7, 0, -2) * spin(t), 0.95)
	pumpkin(C(3.4, 0, -2.6) * spin(t), 0.75)
	-- A lit face on the biggest one, looking at the path.
	for _, x in { -0.85, 0.85 } do
		t.Wedge(V(0.3, 0.85, 0.9), C(x, 2.7, -1.75) * A(0, if x < 0 then PI / 2 else -PI / 2, 0), WARM, "Glow")
	end
	for tooth = -2, 2 do
		local part = t.Oval(V(0.62, 0.55, 0.3), V(tooth * 0.5, 1.25 + math.abs(tooth) * 0.16, -1.9 + math.abs(tooth) * 0.06), WARM, "Glow")
		if tooth == 0 then
			addLight(part, 10)
		end
	end
	-- A bale of straw that is falling apart, and a cart wheel.
	t.Round(V(2.3, 3, 2.3), C(4.1, 1.15, 2.6) * A(0, 0.4, 0) * A(0, 0, PI / 2), RGB(214, 178, 96), "Solid", M.Fabric)
	for index = 1, 5 do
		t.Put(V(0.12, 0.1, 1.5), spin(t) * C(4.1, 0.1, 2) * spin(t), RGB(226, 190, 108), "Flat", M.Fabric)
	end
	local wheel = C(-3.9, 1.5, 3) * A(0, 0.6, 0) * A(0.22, 0, 0)
	for index = 0, 9 do
		t.Put(V(1.02, 0.35, 0.4), wheel * A(0, 0, index * PI / 5) * C(0, 1.5, 0), vary(t, BARK), nil, M.Wood)
	end
	for spoke = 0, 2 do
		t.Put(V(0.22, 3, 0.24), wheel * A(0, 0, spoke * PI / 3), WOOD, nil, M.Wood)
	end
	t.Round(V(0.7, 0.6, 0.7), wheel * A(PI / 2, 0, 0), DARK, nil, M.CorrodedMetal)
	Brush.weeds(t, 4.8, 8)
end

local function campfire(t: Tool)
	t.Round(V(5.4, 0.16, 5.4), V(0, 0.06, 0), RGB(70, 62, 60), "Flat", M.Ground)
	around(t, 10, function(turn)
		local size = t.Random:NextNumber(1, 1.5)
		Brush.rock(t, turn * C(0, -0.1, 2.2), V(size * 1.1, size * 0.8, size), vary(t, RGB(128, 122, 124)), "Solid")
	end)
	around(t, 5, function(turn)
		bar(t, (turn * C(0, 0.15, 1.7)).Position, (turn * C(0, 2.2, 0.15)).Position, 0.55, RGB(66, 50, 44), nil, M.Wood)
	end)
	local flame = t.Oval(V(1.3, 1.5, 1.3), V(0, 0.9, 0), RGB(255, 136, 56), "Glow")
	flame.Transparency = 0.35
	addLight(flame, 20, 1.4)
	addFire(flame, 2.2)
	addSparkles(flame, RGB(255, 170, 70), 5, 1.5)
	around(t, 3, function(turn, index)
		local seat = turn * C(0, 0, 4.4)
		bar(t, (seat * C(-2.1, 0.65, 0)).Position, (seat * C(2.1, 0.65, 0)).Position, 1.25, vary(t, BARK), "Solid", M.Wood)
		for _, x in { -2.13, 2.13 } do
			t.Round(V(1.05, 0.06, 1.05), seat * C(x, 0.65, 0) * A(0, 0, PI / 2), RGB(204, 164, 112), "Flat", M.Wood)
		end
		if index == 1 then
			Brush.moss(t, seat * C(0.6, 1.15, 0.3), 1.8)
		end
	end)
	-- A pot that has seen many fires.
	bar(t, V(-2.4, 0, 0), V(0, 4.6, 0), 0.24, BARK, nil, M.Wood)
	bar(t, V(2.4, 0, 0), V(0, 4.6, 0), 0.24, BARK, nil, M.Wood)
	bar(t, V(0, 4.5, 0), V(0, 3.3, 0), 0.08, DARK, "Flat", M.CorrodedMetal)
	t.Oval(V(1.5, 1.3, 1.5), V(0, 2.8, 0), RGB(74, 62, 60), nil, M.CorrodedMetal)
end

local function snowman(t: Tool)
	t.Oval(V(10, 1, 9), V(0, 0, 0), SNOW, "Flat", M.Snow)
	t.Oval(V(4.9, 4.4, 4.9), V(0, 1.8, 0), SNOW, "Solid", M.Snow)
	t.Oval(V(3.6, 3.3, 3.6), V(0, 4.9, 0), SNOW, "Solid", M.Snow)
	t.Oval(V(2.7, 2.6, 2.7), C(0, 7.3, 0) * A(0, 0, 0.08), SNOW, "Solid", M.Snow)
	t.Round(V(2.7, 0.55, 2.7), C(0, 6.2, 0) * A(0.05, 0, 0.04), RED, nil, M.Fabric)
	t.Put(V(0.75, 2.2, 0.25), C(0.9, 5, -1.72) * A(0.1, 0, 0.15), RED, nil, M.Fabric)
	bar(t, V(0, 7.2, -1.1), V(0.1, 7, -2.5), 0.38, RGB(222, 122, 50), nil, M.SmoothPlastic)
	for _, x in { -0.55, 0.55 } do
		t.Oval(V(0.36, 0.42, 0.25), V(x, 7.75, -1.18), DARK, "Flat", M.Slate)
	end
	for index = 0, 2 do
		t.Oval(V(0.42, 0.42, 0.25), V(0, 4.1 + index * 0.75, -1.72 - (1 - math.abs(index - 1)) * 0.08), DARK, "Flat", M.Slate)
	end
	-- A dented old bucket for a hat.
	local hat = C(0.1, 8.5, 0) * A(0.08, 0, 0.14)
	t.Round(V(2.2, 1.9, 2.2), hat * C(0, 0.6, 0), RGB(120, 126, 136), nil, M.CorrodedMetal)
	t.Round(V(2.5, 0.2, 2.5), hat * C(0, -0.3, 0), RGB(140, 146, 156), nil, M.Metal)
	for _, side in { -1, 1 } do
		bar(t, V(side * 1.5, 5, 0), V(side * 4, 6.4, 0.2), 0.26, BARK, nil, M.Wood)
		bar(t, V(side * 3.2, 5.95, 0.1), V(side * 3.6, 7, 0), 0.18, BARK, nil, M.Wood)
	end
	-- A sledge left in the snow.
	for _, x in { -0.8, 0.8 } do
		bar(t, V(3.2 + x, 0.4, -4), V(3.2 + x, 0.4, -1), 0.18, DARK, nil, M.CorrodedMetal)
	end
	for board = -1, 1 do
		t.Put(V(0.55, 0.16, 3), C(3.2 + board * 0.62, 0.8, -2.5) * A(0, 0, board * 0.02), vary(t, WOOD), nil, M.Wood)
	end
end

local function igloo(t: Tool)
	local ice = RGB(206, 228, 244)
	t.Oval(V(12, 1, 12), V(0, 0, 0.6), SNOW, "Flat", M.Snow)
	t.Oval(V(9.6, 11, 9.6), V(0, 0.2, 1), SNOW, "Solid", M.Snow)
	-- Rows of cut blocks, some of them half melted.
	for row = 0, 4 do
		local up = 0.6 + row * 1.12
		local radius = 4.8 * math.sqrt(math.max(0, 1 - (up / 5.6) ^ 2)) + 0.05
		local count = math.max(5, math.floor(radius * 3.3))
		for index = 1, count do
			local turn = (index + row % 2 * 0.5) / count * 2 * PI
			local front = math.abs(math.atan2(math.sin(turn), -math.cos(turn)))
			if row < 3 and front > 2.62 then
				continue
			end
			local tilt = math.asin(math.min(1, up / 5.6)) * 0.8
			local place = C(0, up, 1) * A(0, turn, 0) * C(0, 0, radius) * A(-tilt, 0, 0)
			t.Put(V(2 * PI * radius / count - 0.12, 1.02, 0.5), place, vary(t, ice), nil, M.Snow)
		end
	end
	t.Round(V(3.7, 3.6, 3.7), C(0, 1.15, -3.7) * A(PI / 2, 0, 0), ice, "Solid", M.Snow)
	t.Round(V(2.6, 0.1, 2.6), C(0, 1.1, -5.56) * A(PI / 2, 0, 0), RGB(44, 56, 84), "Flat", M.Slate)
	for index = 0, 6 do
		local turn = (index / 6 - 0.5) * PI * 1.05
		t.Put(V(1, 0.75, 0.6), C(math.sin(turn) * 1.65, 1.1 + math.cos(turn) * 1.65, -5.5) * A(0, 0, -turn), vary(t, ice), nil, M.Snow)
	end
	for index = -1, 1 do -- icicles
		bar(t, V(index * 0.7, 2.6 - math.abs(index) * 0.35, -5.6), V(index * 0.7, 1.7 - math.abs(index) * 0.1, -5.6), 0.16, RGB(210, 236, 250), "Flat", M.Ice)
	end
	t.Round(V(0.26, 2.6, 0.26), C(3, 1.3, -5) * A(0, 0, -0.07), BARK, nil, M.Wood)
	local lamp = t.Oval(V(0.85, 1, 0.85), V(3.1, 2.9, -5), WARM, "Glow")
	addLight(lamp, 10)
end

local function parasol(t: Tool)
	local stripe = ({ RGB(214, 88, 84), RGB(70, 140, 194), RGB(224, 154, 66) })[t.Random:NextInteger(1, 3)]
	local cream = RGB(236, 226, 206)
	local pole = A(0.12, 0, 0.08)
	t.Round(V(0.32, 8.4, 0.32), pole * C(0, 4.2, 0), RGB(196, 164, 122), "Solid", M.Wood)
	-- Eight sun-bleached panels, one of them torn.
	for index = 0, 7 do
		local turn = pole * C(0, 8.5, 0) * A(0, index * PI / 4, 0)
		local color = vary(t, if index % 2 == 0 then stripe else cream)
		t.Put(V(1.9, 0.12, 2.3), turn * A(0.3, 0, 0) * C(0, 0, 1.2), color, nil, M.Fabric)
		if index ~= 5 then
			t.Put(V(3.3, 0.12, 2.6), turn * C(0, -0.72, 2.2) * A(0.52, 0, 0) * C(0, 0, 1.15), color, nil, M.Fabric)
		else
			t.Put(V(1.4, 0.12, 2.2), turn * C(-0.8, -0.72, 2.2) * A(0.66, 0, 0) * C(0, 0, 1), color, nil, M.Fabric)
		end
	end
	t.Oval(V(0.5, 0.8, 0.5), pole * C(0, 8.8, 0), stripe, nil, M.Wood)
	for index, x in { -2.6, 2.6 } do
		local chair = C(x, 0, 0) * A(0, x * 0.03, 0)
		for slat = 0, 6 do
			if index == 1 or slat ~= 3 then
				t.Put(V(2.3, 0.14, 0.62), chair * C(0, 0.75, -2.1 + slat * 0.7), vary(t, RGB(190, 158, 120)), nil, M.Wood)
			end
		end
		for slat = 0, 3 do
			t.Put(V(2.3, 0.14, 0.6), chair * C(0, 1 + slat * 0.48, 2.6 + slat * 0.42) * A(-0.86, 0, 0), vary(t, RGB(190, 158, 120)), nil, M.Wood)
		end
		for _, side in { -1, 1 } do
			bar(t, (chair * C(side * 1.1, 0.6, -2.4)).Position, (chair * C(side * 1.1, 0.6, 2.4)).Position, 0.24, WOOD, "Solid", M.Wood)
			t.Round(V(0.24, 0.7, 0.24), chair * C(side * 1.1, 0.3, -2.1), WOOD, nil, M.Wood)
			t.Round(V(0.24, 0.7, 0.24), chair * C(side * 1.1, 0.3, 2.1), WOOD, nil, M.Wood)
		end
		t.Put(V(1.5, 0.1, 4.4), chair * C(0.1, 0.87, 0.1) * A(0, 0.06, 0), stripe, "Flat", M.Fabric)
	end
	local ball = t.Put(V(1.7, 1.7, 1.7), V(0.4, 0.75, -3.8), stripe, "Ball", M.SmoothPlastic)
	ball.CanCollide = false
	t.Round(V(1.1, 1, 1.1), V(0, 0.5, 1.3), WOOD, nil, M.WoodPlanks)
	t.Round(V(1.6, 0.16, 1.6), V(0, 1.05, 1.3), vary(t, WOOD), nil, M.Wood)
	t.Oval(V(0.55, 0.9, 0.55), V(0.2, 1.5, 1.2), RGB(116, 170, 150), "Flat", M.Glass)
end

local function sandcastle(t: Tool)
	local sand, wall = RGB(230, 202, 142), RGB(214, 182, 122)
	t.Oval(V(11, 1.9, 11), V(0, 0, 0), sand, nil, M.Sand)
	t.Round(V(8.6, 0.9, 8.6), V(0, 0.5, 0), sand, "Solid", M.Sand)
	t.Round(V(4.4, 4.6, 4.4), V(0, 3, 0.6), wall, "Solid", M.Sand)
	t.Round(V(5, 0.5, 5), V(0, 5.4, 0.6), sand, nil, M.Sand)
	for index = 0, 7 do
		if index ~= 2 then -- one has crumbled away
			t.Put(V(0.8, 0.75, 0.7), C(0, 6, 0.6) * A(0, index * PI / 4, 0) * C(0, 0, 2.05), wall, nil, M.Sand)
		end
	end
	for corner = 0, 3 do
		local tower = A(0, corner * PI / 2 + PI / 4, 0) * C(0, 0, 4.4)
		local fallen = corner == 1
		t.Round(V(2.3, if fallen then 2 else 3.6, 2.3), tower * C(0, if fallen then 1.4 else 2.3, 0), sand, "Solid", M.Sand)
		if fallen then
			t.Oval(V(3.4, 1.4, 3.2), tower * C(0.6, 0.7, 1), sand, nil, M.Sand)
		else
			t.Round(V(2.8, 0.45, 2.8), tower * C(0, 4.2, 0), wall, nil, M.Sand)
			for layer = 0, 3 do
				t.Round(V(2.1 - layer * 0.5, 0.42, 2.1 - layer * 0.5), tower * C(0, 4.6 + layer * 0.4, 0), sand, nil, M.Sand)
			end
		end
	end
	for index = 0, 3 do
		if index ~= 2 then
			t.Put(V(4.6, 2, 0.9), A(0, index * PI / 2, 0) * C(0, 1.6, 3.2), wall, "Solid", M.Sand)
		end
	end
	t.Round(V(1.7, 0.2, 1.7), C(0, 2.1, -1.65) * A(PI / 2, 0, 0), RGB(108, 78, 58), "Flat", M.Wood)
	t.Put(V(1.7, 1.2, 0.2), V(0, 1.5, -1.65), RGB(108, 78, 58), "Flat", M.Wood)
	t.Round(V(0.18, 3.2, 0.18), C(0, 7.2, 0.6) * A(0, 0, 0.08), WOOD, nil, M.Wood)
	t.Wedge(V(0.1, 1.1, 1.8), C(0.95, 8.1, 0.6) * A(0, PI / 2, 0), RED, nil, M.Fabric)
	for index = 0, 5 do -- shells pressed into the wall
		t.Oval(V(0.5, 0.4, 0.2), A(0, index * PI / 3 + 0.4, 0) * C(0, 0.95, 4.35), if index % 2 == 0 then RGB(236, 170, 150) else WHITE, "Flat", M.SmoothPlastic)
	end
end

local function crystals(t: Tool)
	local color = ({ RGB(126, 206, 226), RGB(214, 132, 204), RGB(150, 218, 164) })[t.Random:NextInteger(1, 3)]
	around(t, 9, function(turn)
		local size = t.Random:NextNumber(2.2, 3.4)
		Brush.rock(t, turn * C(0, -0.3, 2.9), V(size, size * 0.75, size), RGB(98, 86, 122), "Solid")
	end)
	-- A six-sided crystal: three flat slabs crossed, with a pointed end.
	local function crystal(at: CFrame, wide: number, tall: number, lit: boolean)
		for turn = 0, 2 do
			local slab = t.Put(V(wide, tall, wide * 0.577), at * A(0, turn * PI / 3, 0) * C(0, tall / 2, 0), color:Lerp(WHITE, turn * 0.08), "Flat", M.Glass)
			slab.Transparency = 0.25
			slab.CastShadow = true
			for _, side in { 0, PI } do
				local tip = t.Wedge(V(wide * 0.577, wide * 0.95, wide / 2), at * A(0, turn * PI / 3 + PI / 2 + side, 0) * C(0, tall + wide * 0.475, -wide / 4), color:Lerp(WHITE, 0.1 + turn * 0.08), "Flat", M.Glass)
				tip.Transparency = 0.2
			end
		end
		local core = t.Round(V(wide * 0.36, tall * 0.8, wide * 0.36), at * C(0, tall * 0.45, 0), color, "Glow")
		core.Transparency = 0.2
		if lit then
			addLight(core, 20)
			addSparkles(core, color, 5, 0.8)
		end
	end
	around(t, 6, function(turn, index)
		crystal(turn * C(0, 0.2, 1.8) * A(t.Random:NextNumber(0.3, 0.5), 0, 0), if index % 2 == 0 then 1.3 else 0.95, if index % 2 == 0 then 4.6 else 2.8, false)
	end)
	crystal(C(0, 0.2, 0) * A(0.06, 0.4, 0.05), 2.2, 8, true)
	around(t, 7, function(turn)
		local size = t.Random:NextNumber(0.5, 1)
		t.Oval(V(size, size * 0.6, size), turn * C(0, 0.2, t.Random:NextNumber(4, 5.2)), color, "Flat", M.Glass)
	end)
	Brush.weeds(t, 4.2, 6)
end

local function portal(t: Tool)
	local stone = RGB(104, 94, 128)
	t.Round(V(10, 0.6, 6.4), V(0, 0.3, 0), stone, nil, M.Cobblestone)
	t.Round(V(6.2, 0.7, 6.2), V(0, 0.6, 0), vary(t, stone), "Solid", M.Slate)
	for index = 1, 14 do
		if index ~= 4 then -- one stone has fallen out
			local turn = C(0, 5.4, 0) * A(0, 0, index * PI / 7)
			t.Put(V(1.95, 1.4, 1.7), turn * C(0, 4, t.Random:NextNumber(-0.1, 0.1)) * A(0, 0, t.Random:NextNumber(-0.05, 0.05)), vary(t, stone), nil, M.Slate)
			if index % 3 == 0 then
				t.Oval(V(0.6, 0.6, 0.2), turn * C(0, 4, -0.86), RGB(246, 206, 130), "Glow")
			end
		end
	end
	Brush.rock(t, C(-3.6, 0.3, -2.4), V(2, 1.4, 1.6), stone, "Solid")
	-- The swirl: a dark pool with three bright arms that curl into the middle.
	local middle = C(0, 5.4, 0) * A(PI / 2, 0, 0)
	t.Round(V(6.7, 0.2, 6.7), middle, RGB(52, 30, 104), "Flat", M.Glass)
	for arm = 0, 2 do
		for step = 0, 10 do
			local out = 3.1 * (1 - step / 11)
			local place = middle * A(0, arm * PI * 2 / 3 + step * 0.36, 0) * C(0, 0, out) * A(0, 0.42, 0)
			t.Oval(V(1.35, 0.32, 0.5) * (1 - step * 0.055), place, RGB(150, 96, 230):Lerp(RGB(232, 190, 255), step / 10), "Glow")
		end
	end
	local swirl = t.Oval(V(0.9, 0.5, 0.9), middle, RGB(236, 204, 255), "Glow")
	addLight(swirl, 18)
	addSparkles(swirl, RGB(210, 170, 255), 6, 0.5)
	Brush.ivy(t, C(-3.6, 7.8, -0.8), 1.7, 5.5, RGB(112, 98, 150))
	Brush.moss(t, C(1.4, 10.1, -0.6), 2.2)
	Brush.weeds(t, 4.6, 8, stone)
end

local function well(t: Tool)
	for row = 0, 2 do
		for index = 1, 11 do
			if row < 2 or index ~= 4 then
				local turn = A(0, (index + row % 2 * 0.5) / 11 * 2 * PI, 0)
				t.Oval(V(1.95, 1.05, 1.35), turn * C(0, 0.45 + row * 0.8, 2.75), vary(t, STONE), nil, M.Slate)
			end
		end
	end
	local block = t.Round(V(6.6, 2.5, 6.6), V(0, 1.25, 0), STONE, "Solid")
	block.Transparency = 1
	t.Round(V(4.4, 0.2, 4.4), V(0, 1.7, 0), RGB(62, 118, 142), "Flat", M.Glass)
	t.Round(V(4.6, 0.1, 4.6), V(0, 1.55, 0), RGB(34, 44, 54), "Flat", M.Slate)
	for _, x in { -2.9, 2.9 } do
		t.Round(V(0.62, 6.5, 0.62), C(x, 4.5, 0) * A(0, 0, x * -0.008), WOOD, "Solid", M.Wood)
	end
	bar(t, V(-3.3, 6.2, 0), V(3.3, 6.2, 0), 0.5, BARK, nil, M.Wood)
	t.Round(V(0.95, 1.7, 0.95), C(0, 6.2, 0) * A(0, 0, PI / 2), RGB(206, 182, 136), nil, M.Fabric) -- the rope
	bar(t, V(3.3, 6.2, 0), V(3.6, 5, 0), 0.26, DARK, nil, M.CorrodedMetal)
	Build.gable(t, 7.3, 8, 6.2, 2.3, RGB(146, 74, 58), M.RoofShingles)
	bar(t, V(0, 5.8, 0), V(0.2, 3.9, 0), 0.12, RGB(206, 182, 136), "Flat", M.Fabric)
	t.Round(V(1.25, 1.2, 1.25), C(0.2, 3.4, 0) * A(0, 0, 0.12), WOOD, nil, M.WoodPlanks)
	t.Round(V(1.34, 0.16, 1.34), C(0.2, 3.7, 0) * A(0, 0, 0.12), DARK, "Flat", M.CorrodedMetal)
	Brush.moss(t, C(-1.2, 2.5, -3) * A(0, 0.3, 0), 2.4)
	Brush.ivy(t, C(2.2, 2.6, -2.7) * A(0, -0.6, 0), 1.8, 2.4)
	Brush.weeds(t, 3.6, 9, STONE)
end

local function treeStump(t: Tool)
	t.Round(V(6, 3, 6), V(0, 1.5, 1), BARK, "Solid", M.Wood)
	around(t, 8, function(turn)
		t.Oval(V(1.7, 3.4, 1.4), C(0, 1.3, 1) * turn * C(0, 0, 2.7) * A(0.12, 0, 0), vary(t, BARK), nil, M.Wood)
		t.Oval(V(1.5, 1.2, 4), C(0, 0, 1) * turn * A(0, 0.3, 0) * C(0, 0.25, 3.8) * A(0.2, 0, 0), vary(t, BARK), nil, M.Wood)
	end)
	for ring = 0, 3 do
		t.Round(V(5.7 - ring * 1.35, 0.1, 5.7 - ring * 1.35), V(0.1 * ring, 3.03 + ring * 0.04, 1), if ring % 2 == 0 then RGB(206, 168, 118) else RGB(178, 138, 94), "Flat", M.Wood)
	end
	Brush.crack(t, C(1.4, 3.2, 1.8) * A(PI / 2, 0.5, 0), 2.6, RGB(92, 66, 48))
	local axe = C(0.8, 3.2, 0.2) * A(0, 0.6, -0.5)
	t.Round(V(0.32, 4.2, 0.32), axe * C(0, 2.2, 0), WOOD, nil, M.Wood)
	t.Put(V(1.7, 1.3, 0.26), axe * C(0.45, 0.6, 0), RGB(158, 152, 150), nil, M.CorrodedMetal)
	for index = 0, 5 do -- a pile of logs
		local row = if index < 3 then 0 else (if index < 5 then 1 else 2)
		local column = index - (if row == 0 then 0 elseif row == 1 then 3 else 5)
		local middle = V(-4.6 + column * 1.25 + row * 0.62, 0.62 + row * 1.08, -3.6 + t.Random:NextNumber(-0.3, 0.3))
		bar(t, middle - V(0, 0, 1.7), middle + V(0, 0, 1.7), 1.24, vary(t, BARK), "Solid", M.Wood)
		t.Round(V(1.04, 0.06, 1.04), C(middle - V(0, 0, 1.72)) * A(PI / 2, 0, 0), RGB(204, 166, 116), "Flat", M.Wood)
	end
	Brush.moss(t, C(-1.6, 3, -1.4) * A(0, 0.4, 0), 2.6)
	for index = 1, 3 do -- shelf mushrooms
		t.Round(V(1.3, 0.22, 1), C(2.3, 0.6 + index * 0.6, -1.1 + index * 0.25), RGB(206, 150, 96), nil, M.Fabric)
	end
	Brush.weeds(t, 4.6, 8)
end

local function ruins(t: Tool)
	local stone = RGB(188, 150, 104)
	t.Round(V(11, 0.5, 11), V(0, 0.2, 0), vary(t, stone), "Solid", M.Sandstone)
	local heights = { 8, 8, 3.2, 5.4 }
	for index, place in { V(-3.4, 0, 2.6), V(3.4, 0, 2.6), V(-3.4, 0, -2.8), V(3.4, 0, -2.8) } do
		local height = heights[index]
		t.Round(V(2.5, 0.6, 2.5), place + V(0, 0.75, 0), stone, "Solid", M.Sandstone)
		-- Drums stacked into a column, not quite straight any more.
		local y, count = 1, math.ceil(height / 1.7)
		for drum = 1, count do
			local tall = height / count
			t.Round(V(1.65, tall, 1.65), C(place + V(t.Random:NextNumber(-0.09, 0.09), y + tall / 2, t.Random:NextNumber(-0.09, 0.09))), vary(t, stone), "Solid", M.Sandstone)
			t.Round(V(1.75, 0.1, 1.75), place + V(0, y, 0), stone:Lerp(BLACK, 0.2), "Flat", M.Sandstone)
			y += tall
		end
		if index <= 2 then
			t.Round(V(2.4, 0.6, 2.4), place + V(0, 1.3 + height, 0), stone, nil, M.Sandstone)
		else
			t.Oval(V(1.5, 0.9, 1.4), C(place + V(0.1, 1 + height, 0)) * A(0.3, 0.5, 0.2), stone, nil, M.Sandstone)
		end
	end
	t.Put(V(10, 1.3, 2.2), C(0, 10.2, 2.6) * A(0, 0, -0.02), stone, nil, M.Sandstone)
	t.Put(V(4.4, 0.9, 1.8), C(-1.6, 11.2, 2.6), vary(t, stone), nil, M.Sandstone)
	t.Round(V(1.5, 0.3, 1.5), C(0, 10.2, 1.45) * A(PI / 2, 0, 0), RGB(96, 184, 190), "Glow")
	t.Round(V(1.9, 0.24, 1.9), C(0, 10.2, 1.46) * A(PI / 2, 0, 0), GOLD, nil, M.Metal)
	-- A column that came down.
	bar(t, V(-1.6, 1.2, -4), V(1.4, 1.2, -2.2), 1.6, vary(t, stone), "Solid", M.Sandstone)
	bar(t, V(1.9, 1.2, -1.8), V(3.1, 1, -0.7), 1.6, vary(t, stone), nil, M.Sandstone)
	Brush.crack(t, C(-2.2, 10.1, 1.46), 1.3)
	Brush.crack(t, C(2.8, 10.3, 1.46), 1.1)
	around(t, 5, function(turn) -- sand has blown in
		t.Oval(V(4, 1, 2.6), turn * C(0, 0.3, 4.7), RGB(222, 176, 118), nil, M.Sand)
	end)
	Brush.weeds(t, 5.6, 6, stone)
end

local function dragonBones(t: Tool)
	local bone = RGB(214, 196, 162)
	for index = 0, 4 do
		local z = -0.5 + index * 1.6
		local size = 1 - index * 0.13
		t.Oval(V(1.3, 1.2, 1.8) * (0.6 + size * 0.4), V(0, 5.2 * size, z), vary(t, bone), nil, M.Sandstone)
		bar(t, V(0, 5.4 * size, z), V(0, 6.7 * size, z + 0.4), 0.4, bone, nil, M.Sandstone)
		for _, side in { -1, 1 } do
			-- Each rib is a curve of four pieces. One has snapped.
			local before = V(0, 5.2 * size, z)
			for piece = 1, if index == 2 and side == 1 then 2 else 4 do
				local turn = piece / 4 * PI * 0.62
				local to = V(side * math.sin(turn) * 3.1 * size, 2.5 * size + math.cos(turn) * 2.9 * size, z + piece * 0.08)
				bar(t, before, to, (0.62 - piece * 0.06) * (0.5 + size * 0.5), vary(t, bone), if piece == 3 then "Solid" else nil, M.Sandstone)
				before = to
			end
		end
	end
	local skull = C(0, 1.9, -3.4) * A(0.12, 0.08, 0)
	t.Oval(V(3.5, 3, 3.4), skull, bone, "Solid", M.Sandstone)
	t.Oval(V(2.4, 1.7, 3.6), skull * C(0, -0.3, -1.9), vary(t, bone), "Solid", M.Sandstone)
	t.Oval(V(2.1, 0.7, 3.8), skull * C(0, -1.5, -1.5) * A(0.16, 0, 0), bone, nil, M.Sandstone)
	for _, side in { -1, 1 } do
		t.Oval(V(0.7, 0.9, 1.1), skull * C(side * 1.4, 0.35, -0.9), RGB(48, 38, 36), "Flat", M.Slate)
		t.Oval(V(0.32, 0.4, 0.5), skull * C(side * 1.62, 0.35, -0.95), RGB(236, 110, 70), "Glow")
		bar(t, (skull * C(side * 1, 1.1, 0.5)).Position, (skull * C(side * 1.6, 2.4, 2.2)).Position, 0.62, RGB(178, 152, 120), nil, M.Sandstone)
		bar(t, (skull * C(side * 1.6, 2.4, 2.2)).Position, (skull * C(side * 1.5, 3.5, 3)).Position, 0.4, RGB(158, 132, 104), nil, M.Sandstone)
		for tooth = 0, 2 do
			t.Oval(V(0.26, 0.7, 0.26), skull * C(side * (0.85 - tooth * 0.14), -1.05, -1.7 - tooth * 0.7), WHITE, "Flat", M.Sandstone)
		end
	end
	around(t, 6, function(turn)
		t.Oval(V(3.6, 1.1, 2.6), turn * C(0, 0, t.Random:NextNumber(2.4, 4.2)), RGB(222, 164, 106), nil, M.Sand)
	end)
	Brush.weeds(t, 4.6, 5)
end

-- Small things --------------------------------------------------------------------------

local function mushrooms(cap: Color3, glowing: boolean): Design
	return function(t)
		for index = 1, 4 do
			local spot = A(0, index * 1.7, 0) * C(0, 0, 0.9) * A(0.1, 0, 0.08)
			local size = t.Random:NextNumber(0.6, 1.4)
			t.Round(V(0.42, 1.3, 0.42) * size, spot * C(0, 0.6 * size, 0), RGB(232, 220, 200), "Flat", M.Sandstone)
			local top = t.Oval(V(1.7, 1.15, 1.7) * size, spot * C(0, 1.3 * size, 0), cap, nil, M.SmoothPlastic)
			if glowing and index == 1 then
				addLight(top, 9, 1.6)
			end
			t.Round(V(1.5, 0.16, 1.5) * size, spot * C(0, 1.16 * size, 0), RGB(236, 222, 200), "Flat", M.Fabric)
			for dot = 0, 3 do
				t.Oval(V(0.3, 0.1, 0.3) * size, spot * C(0, 1.76 * size, 0) * A(0, dot * 1.6, 0) * C(0, 0, 0.42 * size) * A(0.4, 0, 0), RGB(240, 232, 220), if glowing then "Glow" else "Flat", M.Fabric)
			end
		end
		t.Leaf(V(2.4, 0.6, 2.2), V(0, 0.1, 0), vary(t, t.Moss))
	end
end

local function leafPile(t: Tool)
	for index = 1, 5 do
		local spot = spin(t) * C(0, 0.15 + index % 3 * 0.2, t.Random:NextNumber(0, 1.3))
		t.Leaf(V(2.2, 0.7, 2), spot * spin(t), vary(t, Trees.Autumn[index % 3 + 1]))
	end
	-- Someone left a rake behind.
	bar(t, V(1, 0.3, -1), V(2.2, 2.9, 1.2), 0.18, WOOD, nil, M.Wood)
end

local function gifts(t: Tool)
	local colors = { RED, RGB(74, 138, 92), RGB(76, 120, 178) }
	for index = 1, 3 do
		local size = 2.3 - index * 0.35
		local spot = A(0, index * 2.1, 0) * C(0, size / 2, 1.1) * spin(t)
		if index == 2 then
			t.Round(V(size, size, size), spot, colors[index], "Solid", M.Fabric)
		else
			t.Put(V(size, size, size), spot, colors[index], "Solid", M.Fabric)
		end
		t.Put(V(size + 0.06, size + 0.06, 0.35), spot, GOLD, "Flat", M.Fabric)
		t.Put(V(0.35, size + 0.06, size + 0.06), spot, GOLD, "Flat", M.Fabric)
		for _, side in { -1, 1 } do
			t.Oval(V(0.8, 0.35, 0.4), spot * C(side * 0.35, size / 2 + 0.2, 0) * A(0, 0, side * 0.4), GOLD, "Flat", M.Fabric)
		end
		t.Oval(V(size * 0.9, 0.3, size * 0.8), spot * C(0, size / 2 + 0.02, 0), SNOW, "Flat", M.Snow)
	end
end

local function starfish(t: Tool)
	local color = ({ RGB(222, 124, 88), RGB(226, 172, 84), RGB(206, 110, 140) })[t.Random:NextInteger(1, 3)]
	for index = 1, 5 do
		t.Oval(V(0.62, 0.36, 1.7), A(0, index * 2 * PI / 5, 0) * C(0, 0.14, 0.65), color, "Flat", M.Sandstone)
	end
	t.Oval(V(0.9, 0.5, 0.9), V(0, 0.18, 0), color:Lerp(WHITE, 0.15), "Flat", M.Sandstone)
	-- A shell and some driftwood beside it.
	t.Oval(V(0.8, 0.5, 0.7), C(1.7, 0.2, 0.9) * spin(t), RGB(238, 212, 196), "Flat", M.Sandstone)
	bar(t, V(-2, 0.2, -0.6), V(-0.4, 0.25, -1.9), 0.36, RGB(170, 152, 130), nil, M.Wood)
end

local function bones(t: Tool)
	local place = C(0, 0.3, 0) * spin(t)
	local bone = RGB(214, 196, 162)
	bar(t, (place * C(0, 0, -1.2)).Position, (place * C(0, 0, 1.2)).Position, 0.42, bone, "Flat", M.Sandstone)
	for _, z in { -1.25, 1.25 } do
		for _, x in { -0.25, 0.25 } do
			t.Oval(V(0.6, 0.55, 0.6), place * C(x, 0, z), bone, "Flat", M.Sandstone)
		end
	end
	t.Oval(V(2.6, 0.5, 2), C(0.4, 0, 0.6) * spin(t), RGB(222, 164, 106), "Flat", M.Sand)
end

local function gardenLantern(t: Tool)
	Build.stoneLantern(t, t.Random:NextNumber() < 0.2)
end

-- Themes --------------------------------------------------------------------------------

export type Theme = {
	Name: string,
	Ground: Color3,
	Land: Enum.Material, -- what the ground is, as terrain. Land.luau has its colour.
	Rock: Color3,
	Path: Color3,
	Fence: Color3,
	Moss: Color3?, -- what grows over everything. Green by default.
	Tree: Design, -- repeated around the island
	Landmarks: { Design }, -- one of each
	Small: { Design }, -- scattered in the gaps
}

-- Keep at least as many as Config.ServerSize, so every island on a server is different.
-- Terrain has one colour for each material in the whole game, set in Land.luau.
Props.Themes = {
	{
		Name = "Blossom Garden",
		Ground = RGB(108, 146, 70), Land = M.Grass, Rock = RGB(135, 118, 112), Path = RGB(196, 188, 180), Fence = RED,
		Tree = Trees.leafy(Trees.Pink, RGB(92, 66, 60), RGB(255, 190, 215)),
		Landmarks = { pagoda, pond },
		Small = { gardenLantern, Trees.flowers({ RGB(255, 178, 208), WHITE }), Trees.bush(RGB(232, 150, 180)) },
	},
	{
		Name = "Bamboo Grove",
		Ground = RGB(84, 124, 62), Land = M.Grass, Rock = RGB(112, 118, 110), Path = RGB(156, 158, 160), Fence = RGB(152, 160, 88),
		Tree = Trees.bamboo,
		Landmarks = { swordShrine, trainingYard },
		Small = { Trees.rocks(RGB(132, 138, 134), RGB(98, 142, 66)), Trees.bush(RGB(72, 122, 60)), Trees.flowers({ RGB(170, 150, 240), WHITE }) },
	},
	{
		Name = "Autumn Woods",
		Ground = RGB(166, 122, 62), Land = M.LeafyGrass, Rock = RGB(122, 98, 84), Path = RGB(138, 108, 84), Fence = RGB(110, 78, 58),
		Moss = RGB(176, 124, 52),
		Tree = Trees.leafy(Trees.Autumn, RGB(84, 62, 50), RGB(240, 156, 76)),
		Landmarks = { pumpkins, campfire },
		Small = { leafPile, mushrooms(RGB(182, 72, 56), false), Trees.bush(RGB(206, 128, 52), RED) },
	},
	{
		Name = "Frozen Peak",
		Ground = RGB(236, 243, 252), Land = M.Snow, Rock = RGB(134, 146, 168), Path = RGB(170, 190, 208), Fence = RGB(98, 82, 78),
		Moss = SNOW,
		Tree = Trees.fir(RGB(56, 98, 84), SNOW),
		Landmarks = { snowman, igloo },
		Small = { gifts, Trees.rocks(RGB(158, 170, 190), SNOW), Trees.bush(RGB(88, 128, 112), RED) },
	},
	{
		Name = "Sunny Beach",
		Ground = RGB(232, 210, 162), Land = M.Sand, Rock = RGB(188, 158, 120), Path = RGB(178, 142, 104), Fence = RGB(222, 214, 200),
		Moss = RGB(150, 160, 84),
		Tree = Trees.palm,
		Landmarks = { parasol, sandcastle },
		Small = { starfish, Trees.rocks(RGB(176, 168, 160)), Trees.flowers({ RGB(240, 110, 116), RGB(246, 186, 88) }) },
	},
	{
		Name = "Mystic Hollow",
		Ground = RGB(104, 92, 140), Land = M.Mud, Rock = RGB(82, 72, 110), Path = RGB(148, 138, 182), Fence = RGB(80, 68, 106),
		Moss = RGB(74, 140, 134),
		Tree = Trees.giantMushroom,
		Landmarks = { crystals, portal },
		Small = { mushrooms(RGB(58, 178, 168), true), Trees.flowers({ RGB(140, 220, 240), RGB(240, 156, 226) }), Trees.rocks(RGB(106, 94, 138)) },
	},
	{
		Name = "Green Forest",
		Ground = RGB(98, 142, 66), Land = M.Grass, Rock = RGB(130, 112, 102), Path = RGB(170, 144, 112), Fence = WOOD,
		Tree = Trees.leafy(Trees.Green),
		Landmarks = { well, treeStump },
		Small = { Trees.flowers({ RGB(240, 110, 110), RGB(246, 214, 110), WHITE }), Trees.bush(RGB(78, 132, 58), RGB(206, 70, 84)), mushrooms(RED, false) },
	},
	{
		Name = "Lost Desert",
		Ground = RGB(220, 164, 108), Land = M.Sandstone, Rock = RGB(172, 110, 78), Path = RGB(226, 198, 154), Fence = RGB(138, 90, 66),
		Moss = RGB(166, 148, 78),
		Tree = Trees.cactus,
		Landmarks = { ruins, dragonBones },
		Small = { bones, Trees.rocks(RGB(196, 132, 96)), Trees.flowers({ RGB(240, 124, 166), RGB(246, 204, 116) }) },
	},
} :: { Theme }

return Props
