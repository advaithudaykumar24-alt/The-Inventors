--!strict
-- Everything that stands on the town's island: the statue, shrine, market, koi pond, hot spring
-- and trees. Ground has the map these places are chosen from. Most pieces are old: paint has
-- faded, stone is cracked, and moss and ivy grow where it is damp.
--
-- Designs are drawn around the point where they stand, with their front facing -Z.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Fighters = require(ReplicatedStorage.Shared.Fighters)
local Brush = require(script.Parent.Parent.Decorations.Brush)
local Build = require(script.Parent.Parent.Decorations.Build)
local FighterModels = require(script.Parent.Parent.FighterModels)
local Props = require(script.Parent.Parent.Decorations.Props)
local Trees = require(script.Parent.Parent.Decorations.Trees)
local WorldVfx = require(script.Parent.Parent.WorldVfx)
local Ground = require(script.Parent.Ground)
local Ruins = require(script.Parent.Ruins)
local addSign = require(script.Parent.addSign)

type Tool = Brush.Tool

local V, C, A, RGB = Vector3.new, CFrame.new, CFrame.Angles, Color3.fromRGB
local WHITE, BLACK = Color3.new(1, 1, 1), Color3.new(0, 0, 0)
local PI = math.pi
local M = Enum.Material
local vary, spin, bar, around = Brush.vary, Brush.spin, Brush.bar, Brush.around

local RED, DARK_RED = Build.Red, Build.DarkRed
local WOOD, DARK_WOOD = Build.Wood, Build.DarkWood
local STONE, PLASTER = Build.Stone, Build.Plaster
local BRASS = Build.Brass
local ROCK = RGB(134, 130, 132)
local CREAM = RGB(238, 226, 200)
local PINK = RGB(240, 162, 190)
local LANTERN_RED = RGB(216, 112, 88)
local WARM = Build.Paper
local WATER = RGB(98, 162, 178)
local FOAM = RGB(226, 240, 246)
local PORTAL_ROOM = 17 -- studs round the race portal without trees and bushes

local THEMES = {}
for _, theme in Props.Themes do
	THEMES[theme.Name] = theme
end
local BLOSSOM = THEMES["Blossom Garden"]
local BAMBOO = THEMES["Bamboo Grove"]
local AUTUMN = THEMES["Autumn Woods"]
local FOREST = THEMES["Green Forest"]

local Scenery = {}

-- Small helpers -------------------------------------------------------------------------

-- Particles from an invisible box.
local function mist(t: Tool, at: Vector3, size: Vector3, look: WorldVfx.Look)
	local box = t.Put(size, at, WHITE, "Flat", M.SmoothPlastic)
	box.Transparency = 1
	WorldVfx.emit(box, look)
end

local function at(t: Tool, place: CFrame, scale: number, draw: (Tool) -> ())
	draw(Brush.inside(t, place, scale))
end

local function stoneLantern(t: Tool)
	Build.stoneLantern(t)
end

local function bench(t: Tool)
	for slat = -1, 1 do
		t.Put(V(6.2, 0.26, 0.6), C(t.Random:NextNumber(-0.1, 0.1), 1.75, slat * 0.68) * A(0, t.Random:NextNumber(-0.02, 0.02), 0), vary(t, WOOD), "Solid", M.Wood)
	end
	for row = 0, 1 do
		t.Put(V(6.1, 0.55, 0.2), C(0, 2.6 + row * 0.75, 1.15 + row * 0.12) * A(0.14, 0, t.Random:NextNumber(-0.015, 0.015)), vary(t, WOOD), nil, M.Wood)
	end
	for _, x in { -2.4, 2.4 } do
		t.Round(V(1.1, 1.7, 1.5), V(x, 0.85, 0), vary(t, STONE), nil, M.Slate)
		t.Round(V(0.3, 2.6, 0.3), C(x, 2.3, 1.25) * A(0.14, 0, 0), DARK_WOOD, nil, M.Wood)
	end
	Brush.weeds(t, 2.6, 3)
end

local function signpost(texts: { string }): Props.Design
	return function(t)
		local tall = 3.2 + #texts * 1.9
		t.Round(V(0.7, tall, 0.7), V(0, tall / 2, 0), DARK_WOOD, "Solid", M.Wood)
		t.Oval(V(1, 0.7, 1), V(0, tall, 0), DARK_WOOD, nil, M.Wood)
		for index, text in texts do
			local board = t.Put(V(7, 1.6, 0.4), C(0, 2.4 + (#texts - index + 0.5) * 1.9, -0.5) * A(0, 0, t.Random:NextNumber(-0.05, 0.05)), WOOD, nil, M.Wood)
			addSign(board, text)
		end
		Brush.weeds(t, 0.7, 5, STONE)
	end
end

-- Carp streamers on a pole.
local function carpFlags(t: Tool)
	t.Round(V(1.6, 0.8, 1.6), V(0, 0.4, 0), STONE, "Solid", M.Slate)
	t.Round(V(0.55, 21, 0.55), V(0, 10.5, 0), RGB(206, 190, 160), "Solid", M.Wood)
	t.Oval(V(1.3, 1.3, 1.3), V(0, 21.4, 0), BRASS, nil, M.Metal)
	for index, color in { RGB(66, 80, 116), RGB(196, 70, 60), RGB(76, 146, 190) } do
		local size = 1.2 - index * 0.13
		local mouth = C(0.5, 21.2 - index * 4, 0)
		local fish: { BasePart } = {
			t.Round(V(2.4, 0.35, 2.4) * size, mouth * A(0, 0, PI / 2), CREAM, "Flat", M.Fabric),
		}
		-- The body gets narrower and droops, like cloth that the wind fills.
		local from = V(0, 0, 0)
		for piece = 1, 5 do
			local to = V(piece * 1.55, -0.1 * piece * piece * 0.35, math.sin(piece * 1.1) * 0.22) * size
			local thick = ({ 2.3, 2.35, 2.05, 1.6, 1.1 })[piece] * size
			local place = mouth * CFrame.lookAt((from + to) / 2, to, Vector3.yAxis) * A(PI / 2, 0, 0)
			table.insert(fish, t.Round(V(thick * 0.86, (to - from).Magnitude + 0.25, thick), place, color:Lerp(WHITE, (piece % 2) * 0.12), nil, M.Fabric))
			from = to
		end
		for _, up in { -1, 1 } do
			table.insert(fish, t.Put(V(1.7, 0.7, 0.12) * size, mouth * C(from) * C(0.7 * size, up * 0.4 * size, 0) * A(0, 0, up * 0.5), color, "Flat", M.Fabric))
		end
		for _, side in { -1, 1 } do
			table.insert(fish, t.Oval(V(0.9, 0.9, 0.16) * size, mouth * C(1.3 * size, 0.35 * size, side * 1.1 * size), CREAM, "Flat", M.Fabric))
			table.insert(fish, t.Oval(V(0.45, 0.45, 0.2) * size, mouth * C(1.3 * size, 0.35 * size, side * 1.14 * size), RGB(36, 34, 44), "Flat", M.Fabric))
		end
		WorldVfx.float(fish, 0.35, index * 1.4)
	end
	Brush.weeds(t, 1, 4)
end

local function spray(t: Tool, at: Vector3, wide: number, size: number)
	mist(t, at, V(wide, 1, 3), { Texture = WorldVfx.Smoke, Color = WHITE, Size = size, Grow = 2.2, Rate = 7, Life = 2.2, Speed = 3, Spread = 40, Fade = 0.66 })
	for index = 1, 6 do
		local foam = t.Oval(V(t.Random:NextNumber(1.6, 3) * size / 2, 0.7, 2 * size / 2), C(at) * C((index - 3.5) / 6 * wide, 0.1, t.Random:NextNumber(-1, 1)), FOAM, "Flat", M.SmoothPlastic)
		foam.Transparency = 0.45
	end
end

-- Landmarks -----------------------------------------------------------------------------

-- A hero carrying a wobbly stack of heroes, in old bronze, over a fountain.
local function statue(t: Tool, parent: Instance, place: CFrame)
	local bronze, green = RGB(190, 138, 84), RGB(114, 170, 144)
	-- The basin: a round wall of stones with a smooth rim.
	t.Round(V(23.4, 0.6, 23.4), V(0, 0.3, 0), vary(t, STONE), "Solid", M.Slate)
	for index = 1, 22 do
		t.Put(V(3.2, 1.7, 1.5), A(0, index / 22 * 2 * PI, 0) * C(0, 0.95, 10.7), vary(t, STONE), "Solid", M.Slate)
	end
	for index = 1, 22 do
		t.Round(V(3.3, 0.4, 2.2), A(0, (index + 0.5) / 22 * 2 * PI, 0) * C(0, 1.95, 10.6), vary(t, STONE:Lerp(WHITE, 0.2)), nil, M.Marble)
	end
	local pool = t.Round(V(20.2, 0.9, 20.2), V(0, 1, 0), WATER, "Flat", M.Glass)
	pool.Transparency = 0.25
	-- The foot of the statue, which gets narrower.
	for index, look in { { 9.4, 1.8 }, { 8.2, 0.5 }, { 7, 2.6 }, { 8, 0.6 } } do
		local below = ({ 0, 1.8, 2.3, 4.9 })[index]
		t.Round(V(look[1], look[2], look[1]), V(0, below + look[2] / 2, 0), vary(t, if index % 2 == 0 then STONE:Lerp(WHITE, 0.22) else STONE), "Solid", if index % 2 == 0 then M.Marble else M.Slate)
	end
	addSign(t.Put(V(6, 1.5, 0.4), V(0, 3.5, -3.55), DARK_RED), "DON'T DROP THEM!")
	for index = 1, 4 do -- water jets, in an arc
		local turn = A(0, index * PI / 2 + PI / 4, 0)
		local last = V(0, 1.4, 5)
		for step = 1, 5 do
			local share = step / 5
			local point = V(0, 1.4 + 9 * share * (1 - share), 5 + share * 4)
			local jet = bar(t, (turn * C(last)).Position, (turn * C(point)).Position, 0.42 - share * 0.12, FOAM, "Flat", M.SmoothPlastic)
			jet.Transparency = 0.25
			last = point
		end
		t.Oval(V(1.8, 0.24, 1.8), turn * C(0, 1.5, 9), FOAM, "Flat", M.SmoothPlastic)
	end
	around(t, 7, function(turn)
		local size = t.Random:NextNumber(1.2, 2.4)
		t.Leaf(V(size * 1.5, size * 0.5, size), turn * C(0, 1.9, 10.9), vary(t, Brush.Moss))
	end)

	local y = 5.5
	for index, hero in { Fighters.RookieNinja, Fighters.GearGuardian, Fighters.InkWitch } do
		local model = FighterModels.create(hero, true)
		model.Name = "StatueHero"
		for _, item in model:GetDescendants() do
			if item:IsA("ParticleEmitter") or item:IsA("Light") or item:IsA("Decal") then
				item:Destroy()
			elseif item:IsA("BasePart") then
				item.CanCollide = false
				-- The same shape in bronze, green where rain has run over it.
				local light = (item.Color.R + item.Color.G + item.Color.B) / 3
				item.Color = bronze:Lerp(green, t.Random:NextNumber(0.15, 0.5)):Lerp(BLACK, math.clamp(0.24 - light * 0.4, 0, 0.24))
				item.Material = M.SmoothPlastic
				item.Reflectance = 0.06
				-- Heroes with a painted mesh lose their picture. Only the face still shows a little.
				FighterModels.addCoat(item, item.Material, item.Color, if item.Name == "Head" then 0.12 else 0)
			end
		end
		local scale = if index == 1 then 2.6 else 1.7
		local side = if index % 2 == 0 then 1 else -1
		model:ScaleTo(scale)
		model:PivotTo(place * C((index - 1) * 0.5 * side, y + 3 * scale, 0) * A(0, (index - 1) * 0.2 * side, (index - 1) * -0.05 * side))
		model.Parent = parent
		y += 5.4 * scale
	end
	mist(t, V(0, 16, 0), V(6, 14, 6), { Texture = WorldVfx.Star, Color = RGB(255, 210, 120), Size = 0.6, Grow = 0.2, Rate = 4, Life = 3, Speed = 1, Spread = 180, Light = 0.6 })
end

local function shrine(t: Tool)
	-- A stone base with rounded steps, and a floor of dark boards.
	t.Put(V(38, 1, 26), V(0, 0.5, 0), STONE, "Solid", M.Slate)
	t.Put(V(34, 1, 22), V(0, 1.5, 0), DARK_WOOD, "Solid", M.WoodPlanks)
	for step = 1, 2 do
		t.Put(V(12, step * 0.7, 2), V(0, step * 0.35, -15.4 + step * 1.4), vary(t, STONE), "Solid", M.Slate)
	end
	for _, side in { -1, 1 } do
		for index = 1, 6 do
			Brush.rock(t, C(side * 19.2, -0.2, index * 4 - 14), V(3.4, 2, 2.6), vary(t, STONE))
		end
	end
	-- The hall, with a wooden frame and paper doors.
	t.Put(V(22, 11, 11), V(0, 7.5, 4), PLASTER, "Solid", M.Plaster)
	for _, x in { -11, -5.4, 5.4, 11 } do
		t.Round(V(1.1, 11, 1.1), V(x, 7.5, -1.6), vary(t, DARK_WOOD), nil, M.Wood)
	end
	for _, y in { 2.4, 9.8, 12.6 } do
		t.Put(V(22.4, 0.7, 0.7), V(0, y, -1.65), vary(t, DARK_WOOD), nil, M.Wood)
	end
	for _, x in { -2.55, 2.55 } do
		Build.window(t, C(x, 6, -1.65), 4.2, 6.6, WARM, true)
	end
	for _, x in { -8.2, 8.2 } do
		Build.window(t, C(x, 7, -1.65), 3.6, 4, WARM, true)
	end
	Brush.bricks(t, C(-8.8, 4, -1.54), 2.2)
	Brush.ivy(t, C(11.1, 12, 3) * A(0, -PI / 2, 0), 6, 9)
	-- Round lacquered pillars that carry the roof.
	for _, x in { -15, -9, -4.4, 4.4, 9, 15 } do
		t.Round(V(1.9, 0.6, 1.9), V(x, 2.2, -9), STONE, nil, M.Slate)
		t.Round(V(1.4, 11, 1.4), V(x, 7.5, -9), vary(t, RED), "Solid", M.Wood)
		t.Round(V(1.46, 0.9, 1.46), V(x, 3, -9), BRASS, "Flat", M.Metal)
		t.Round(V(1.44, 1.4, 1.44), V(x, 4.2, -9), WOOD, "Flat", M.Wood) -- the paint has gone here
	end
	for _, x in { -15, 15 } do
		t.Round(V(1.4, 11, 1.4), V(x, 7.5, 9), vary(t, RED), "Solid", M.Wood)
		bar(t, V(x, 4.6, -9), V(x, 4.6, 9), 0.45, DARK_RED, nil, M.Wood)
		bar(t, V(x, 3.2, -9), V(x, 3.2, 9), 0.35, DARK_RED, nil, M.Wood)
	end
	t.Put(V(32, 1.2, 1.1), V(0, 12.3, -9), RED, nil, M.Wood)
	t.Put(V(34, 0.7, 1.5), V(0, 13.1, -9), DARK_RED, nil, M.Wood)
	local top = Build.templeRoof(t, 13.6, 42, 30, nil, true)
	-- A smaller hall on top of it.
	t.Put(V(16, 6.4, 8), V(0, top - 0.6, 0), PLASTER, nil, M.Plaster)
	for _, x in { -8, -2.7, 2.7, 8 } do
		t.Round(V(0.9, 6.4, 0.9), V(x, top - 0.6, -4.1), RED, nil, M.Wood)
	end
	for _, x in { -5.35, 0, 5.35 } do
		Build.window(t, C(x, top + 0.4, -4.1), 3.2, 2.6, WARM, true)
	end
	Build.templeRoof(t, top + 2.8, 25, 17)
	-- The big straw rope and its paper streamers.
	local rope = Build.hang(V(-7, 11.9, -9.9), V(7, 11.9, -9.9), 1.5, 10)
	for index = 1, #rope - 1 do
		local middle = 1 - math.abs(index - 5.5) / 5.5
		bar(t, rope[index], rope[index + 1], 0.8 + middle * 1.1, vary(t, RGB(206, 176, 112)), nil, M.Fabric)
	end
	for _, x in { -4, 0, 4 } do
		for fold = 0, 2 do
			t.Put(V(0.8, 0.9, 0.08), C(x + fold % 2 * 0.35, 9 - fold * 0.75, -10) * A(0, 0, (fold % 2 - 0.5) * 0.7), CREAM, "Flat", M.Fabric)
		end
	end
	-- The offering box.
	t.Put(V(5, 1.8, 2.4), V(0, 2.9, -5.6), DARK_WOOD, "Solid", M.Wood)
	for index = -3, 3 do
		bar(t, V(index * 0.68, 3.85, -6.7), V(index * 0.68, 3.85, -4.5), 0.24, WOOD, "Flat", M.Wood)
	end
	for _, x in { -12, 12 } do
		WorldVfx.swing(Build.paperLantern(t, C(x, 12, -9.2), 1.7, LANTERN_RED), t.Put(V(0.3, 0.3, 0.3), V(x, 12, -9.2), DARK_WOOD, "Flat", M.Wood).Position, 0.09, x)
	end
	for _, x in { -16, 16 } do
		at(t, C(x, 0, -15.5), 1.2, stoneLantern)
	end
end

-- A stone fox that guards the shrine. One ear is chipped.
local function foxGuard(t: Tool)
	local fox = RGB(196, 194, 190)
	t.Round(V(5.4, 0.7, 5.4), V(0, 0.35, 0), vary(t, STONE), "Solid", M.Slate)
	t.Round(V(4.4, 2, 4.4), V(0, 1.6, 0), vary(t, STONE), "Solid", M.Slate)
	t.Round(V(5, 0.5, 5), V(0, 2.8, 0), vary(t, STONE:Lerp(WHITE, 0.15)), "Solid", M.Slate)
	t.Oval(V(2.8, 2.6, 3.4), C(0, 4.1, 0.9), fox, nil, M.Limestone) -- haunches
	t.Oval(V(2.2, 3.8, 2.3), C(0, 5, -0.1) * A(-0.22, 0, 0), fox, nil, M.Limestone)
	t.Oval(V(2.3, 2, 2.2), V(0, 7.2, -0.6), fox, nil, M.Limestone)
	t.Oval(V(1.1, 0.9, 2), C(0, 6.95, -1.7) * A(0.12, 0, 0), fox, nil, M.Limestone)
	t.Oval(V(0.4, 0.36, 0.3), V(0, 7.05, -2.66), RGB(52, 48, 52), "Flat", M.Slate)
	t.Round(V(2.2, 0.7, 2.1), C(0, 6.2, -0.4) * A(-0.15, 0, 0), RED, nil, M.Fabric) -- a red bib
	t.Oval(V(1.7, 1.5, 0.4), C(0, 5.6, -1.35) * A(-0.2, 0, 0), RED, "Flat", M.Fabric)
	for _, x in { -0.7, 0.7 } do
		t.Oval(V(0.8, if x > 0 then 1.2 else 1.9, 0.45), C(x, if x > 0 then 8.1 else 8.4, -0.35) * A(0, 0, x * -0.25), fox, nil, M.Limestone)
		t.Oval(V(0.75, 0.2, 0.1), C(x * 0.85, 7.45, -1.5) * A(0, x * 0.5, x * -0.5), RGB(52, 48, 52), "Flat", M.Slate)
		t.Oval(V(0.8, 2.8, 0.9), V(x, 4.2, -1.1), fox, nil, M.Limestone)
		t.Oval(V(0.9, 0.5, 1.3), V(x, 3.2, -1.5), fox, nil, M.Limestone)
	end
	-- A thick tail that curls up behind it.
	for index, piece in { V(0, 3.8, 2.5), V(0, 5, 3.1), V(0, 6.4, 3.1), V(0, 7.6, 2.5) } do
		local size = ({ 1.4, 1.8, 1.7, 1.1 })[index]
		t.Oval(V(size, size * 1.25, size), piece, fox, nil, M.Limestone)
	end
	Brush.moss(t, C(0, 3, -2.3), 2.8)
	Brush.moss(t, C(-0.6, 8.05, -0.6), 0.9)
	Brush.crack(t, C(0.6, 1.7, -2.22), 1.6)
	Brush.weeds(t, 2.8, 6, STONE)
end

-- The market ----------------------------------------------------------------------------

local function marketStall(color: Color3, text: string, food: (Tool) -> ()): Props.Design
	return function(t)
		t.Put(V(12, 0.5, 9), V(0, 0.25, 0), DARK_WOOD, "Solid", M.WoodPlanks)
		-- The counter: a dark box with boards on the front, and a worn top.
		t.Put(V(11, 3, 2), V(0, 2, -2.8), WOOD, "Solid", M.WoodPlanks)
		for plank = -5, 5 do
			t.Put(V(0.92, 2.7, 0.12), C(plank, 2, -3.84) * A(0, 0, t.Random:NextNumber(-0.02, 0.02)), vary(t, WOOD), "Flat", M.Wood)
		end
		t.Put(V(11.8, 0.32, 2.9), V(0, 3.65, -2.8), vary(t, RGB(176, 132, 90)), nil, M.Wood)
		t.Put(V(11, 8, 0.6), V(0, 4.5, 4), vary(t, WOOD:Lerp(DARK_WOOD, 0.4)), "Solid", M.WoodPlanks)
		for shelf = 0, 1 do
			t.Put(V(10, 0.25, 1.2), V(0, 4.4 + shelf * 2.1, 3.2), WOOD, nil, M.Wood)
			for index = -2, 2 do
				if t.Random:NextNumber() < 0.75 then
					local size = t.Random:NextNumber(0.7, 1.2)
					t.Round(V(size, size * 1.3, size), C(index * 2 + t.Random:NextNumber(-0.4, 0.4), 4.55 + shelf * 2.1 + size * 0.62, 3.1), ({ RGB(170, 110, 76), RGB(108, 136, 150), CREAM, RGB(136, 82, 66) })[t.Random:NextInteger(1, 4)], nil, M.SmoothPlastic)
				end
			end
		end
		for _, x in { -5.5, 5.5 } do
			t.Round(V(0.6, 9, 0.6), C(x, 4.7, -3.9) * A(0, 0, t.Random:NextNumber(-0.02, 0.02)), DARK_WOOD, "Solid", M.Wood)
			t.Round(V(0.6, 10, 0.6), V(x, 5.2, 4), DARK_WOOD, nil, M.Wood)
			Build.paperLantern(t, C(x, 8.1, -4.9), 0.85, WARM)
		end
		Build.awning(t, 8.7, 12.4, 9.6, color, -5.3)
		addSign(t.Put(V(9, 2.2, 0.4), V(0, 11.3, -4.4), color:Lerp(BLACK, 0.12)), text)
		for _, x in { -3.6, 3.6 } do
			bar(t, V(x, 9.4, -4.2), V(x, 12, -4.2), 0.3, DARK_WOOD, nil, M.Wood)
		end
		-- Goods beside it.
		local side = if t.Random:NextInteger(0, 1) == 0 then -1 else 1
		Build.barrel(t, C(side * 7.4, 0, -2), 1.1)
		Build.crate(t, C(side * 7.6, 0, 1.2) * A(0, 0.3, 0), 1.1)
		Build.crate(t, C(side * 7.5, 2.2, 1) * A(0, -0.4, 0), 0.7)
		for _ = 1, 2 do -- sacks
			t.Oval(V(1.7, 2.1, 1.6), C(-side * t.Random:NextNumber(6.8, 7.6), 0.9, t.Random:NextNumber(-3, 2)) * spin(t), RGB(190, 164, 120), nil, M.Fabric)
		end
		Brush.weeds(t, 6.8, 7, STONE)
		food(t)
	end
end

local function dumplings(t: Tool)
	for index = -1, 1 do
		-- Bamboo steamers, one of them open.
		t.Round(V(2.3, 0.7, 2.3), V(index * 3.2, 4.15, -2.8), RGB(202, 166, 108), nil, M.Wood)
		t.Round(V(2.4, 0.16, 2.4), V(index * 3.2, 4.4, -2.8), WOOD, "Flat", M.Wood)
		if index == 0 then
			t.Round(V(2.3, 0.7, 2.3), V(0, 4.85, -2.8), RGB(202, 166, 108), nil, M.Wood)
			t.Oval(V(2.3, 0.9, 2.3), V(0, 5.25, -2.8), WOOD, nil, M.Wood)
		else
			around(t, 5, function(turn)
				t.Oval(V(0.72, 0.62, 0.72), C(index * 3.2, 4.72, -2.8) * turn * C(0, 0, 0.66), CREAM, nil, M.SmoothPlastic)
			end)
		end
	end
	mist(t, V(0, 4.6, -2.8), V(8, 0.4, 1), { Texture = WorldVfx.Smoke, Color = WHITE, Size = 1, Grow = 2, Rate = 3, Life = 2.4, Speed = 1.5, Fade = 0.75 })
end

local function sweets(t: Tool)
	t.Put(V(9.8, 0.5, 1), V(0, 4, -2.8), WOOD, nil, M.Wood)
	for index = -3, 3 do
		local stick = C(index * 1.35, 4.9, -2.8) * A(0.2, 0, t.Random:NextNumber(-0.08, 0.08))
		t.Round(V(0.12, 2.6, 0.12), stick, RGB(214, 186, 140), "Flat", M.Wood)
		for ball, color in { RGB(150, 186, 108), CREAM, PINK } do
			t.Oval(V(0.8, 0.74, 0.8), stick * C(0, ball * 0.68 - 0.3, 0), color, nil, M.SmoothPlastic)
		end
	end
end

local function noodles(t: Tool)
	for index = -1, 1 do
		local bowl = C(index * 3.2, 3.8, -2.8)
		t.Round(V(1, 0.3, 1), bowl * C(0, 0.12, 0), RGB(150, 48, 42), nil, M.SmoothPlastic)
		t.Oval(V(2.1, 1.5, 2.1), bowl * C(0, 0.75, 0), RGB(176, 58, 48), nil, M.SmoothPlastic)
		t.Round(V(2.05, 0.3, 2.05), bowl * C(0, 1, 0), RGB(176, 58, 48), nil, M.SmoothPlastic)
		t.Round(V(1.8, 0.1, 1.8), bowl * C(0, 1.13, 0), RGB(214, 160, 86), "Flat", M.SmoothPlastic)
		t.Oval(V(0.7, 0.34, 0.5), bowl * C(0.35, 1.2, 0.2), CREAM, "Flat", M.SmoothPlastic)
		t.Leaf(V(0.7, 0.3, 0.7), bowl * C(-0.4, 1.2, -0.1), RGB(104, 152, 74))
		for stick = 0, 1 do
			t.Round(V(0.1, 2.6, 0.1), bowl * C(0.5 + stick * 0.2, 1.3, -0.2) * A(1.35, 0.3 + stick * 0.1, 0), DARK_WOOD, "Flat", M.Wood)
		end
	end
	for _, x in { -3, 0, 3 } do -- stools
		t.Round(V(1.7, 0.35, 1.7), V(x, 2, -6.4), vary(t, RED), nil, M.Leather)
		t.Round(V(0.4, 1.9, 0.4), V(x, 1, -6.4), DARK_WOOD, nil, M.Wood)
		t.Round(V(1.1, 0.2, 1.1), V(x, 0.1, -6.4), DARK_WOOD, nil, M.Wood)
	end
	mist(t, V(0, 5, -2.8), V(8, 0.4, 1), { Texture = WorldVfx.Smoke, Color = WHITE, Size = 0.8, Grow = 2, Rate = 2, Life = 2.2, Speed = 1.4, Fade = 0.78 })
end

local function masks(t: Tool)
	for index = 0, 5 do
		local face = C((index % 3 - 1) * 3, 5.1 + math.floor(index / 3) * 2.2, 2.4)
		local color = ({ CREAM, RGB(196, 70, 60), RGB(94, 146, 186) })[(index * 2) % 3 + 1]
		t.Oval(V(1.7, 1.9, 0.6), face, color, nil, M.SmoothPlastic)
		for _, x in { -0.5, 0.5 } do
			t.Oval(V(0.5, 0.95, 0.3), face * C(x * 1.1, 0.95, 0) * A(0, 0, x * -0.5), color, nil, M.SmoothPlastic)
			t.Oval(V(0.46, 0.16, 0.1), face * C(x * 0.78, 0.15, -0.27) * A(0, 0, x * 0.7), RGB(40, 36, 42), "Flat", M.SmoothPlastic)
			t.Oval(V(0.42, 0.42, 0.1), face * C(x * 1.1, -0.25, -0.24), RGB(214, 110, 100), "Flat", M.SmoothPlastic)
		end
		t.Oval(V(0.5, 0.14, 0.1), face * C(0, -0.45, -0.25), RGB(120, 40, 40), "Flat", M.SmoothPlastic)
	end
	for index = -1, 1 do -- lucky dolls
		local doll = C(index * 3, 3.8, -2.8)
		t.Oval(V(1.5, 1.6, 1.4), doll * C(0, 0.75, 0), ({ RED, PINK, RGB(120, 150, 90) })[index + 2], nil, M.SmoothPlastic)
		t.Oval(V(1, 0.8, 0.4), doll * C(0, 0.95, -0.55), CREAM, "Flat", M.SmoothPlastic)
		for _, x in { -0.22, 0.22 } do
			t.Oval(V(0.2, 0.2, 0.1), doll * C(x, 1, -0.74), RGB(40, 36, 42), "Flat", M.SmoothPlastic)
		end
	end
end

local function lanternShop(t: Tool)
	for index = -2, 2 do
		Build.paperLantern(t, C(index * 2, 8.4 - index % 2 * 0.6, -1), 0.8, ({ LANTERN_RED, WARM, RGB(228, 130, 150), RGB(120, 170, 190), RGB(170, 180, 100) })[index + 3])
		local tall = 1.2 + index % 2 * 0.5
		t.Round(V(0.9, tall, 0.9), V(index * 2, 3.95 + tall / 2, -2.8), WARM, "Glow")
		t.Round(V(1.05, 0.16, 1.05), V(index * 2, 3.95 + tall, -2.8), DARK_WOOD, "Flat", M.Wood)
	end
end

-- Water ---------------------------------------------------------------------------------

local function koi(t: Tool, at: CFrame, color: Color3): { BasePart }
	return {
		t.Oval(V(0.85, 0.6, 2.7), at, CREAM, "Flat", M.SmoothPlastic),
		t.Oval(V(0.88, 0.62, 1.1), at * C(0, 0.03, -0.55), color, "Flat", M.SmoothPlastic),
		t.Oval(V(0.6, 0.5, 0.9), at * C(0.04, 0.07, 0.6), color, "Flat", M.SmoothPlastic),
		t.Oval(V(0.14, 0.75, 1.2), at * C(0, 0, 1.6) * A(0, 0.2, 0), color:Lerp(WHITE, 0.25), "Flat", M.SmoothPlastic),
		t.Oval(V(1.6, 0.1, 0.6), at * C(0, -0.05, -0.4), color:Lerp(WHITE, 0.4), "Flat", M.SmoothPlastic),
	}
end

-- Koi swim in circles around the middle, just under the surface.
local function koiPond(t: Tool)
	local pivot = t.Put(V(0.2, 0.2, 0.2), V(0, -2, 0), WATER, "Flat", M.SmoothPlastic).Position
	for index, color in { RGB(232, 112, 52), RGB(196, 62, 52), RGB(228, 172, 72), RGB(232, 112, 52), RGB(62, 60, 72), RGB(196, 62, 52) } do
		local far = 9 + index % 3 * 3.4
		WorldVfx.spin(koi(t, A(0, index * PI / 3, 0) * C(far, -1.15, 0), color), pivot, Vector3.yAxis, 0.14 + index % 3 * 0.05)
	end
	for index = 1, 18 do
		local pad = A(0, index * 2.4, 0) * C(0, -0.82, 8 + index % 5 * 2.8)
		local wide = t.Random:NextNumber(1.7, 2.8)
		t.Round(V(wide, 0.12, wide * 0.92), pad, vary(t, RGB(92, 138, 72)), "Flat", M.SmoothPlastic)
		if index % 3 == 0 then -- a lotus
			for petal = 1, 7 do
				t.Oval(V(0.42, 0.18, 1.05), pad * C(0, 0.3, 0) * A(0, petal * 2 * PI / 7, 0) * A(0.55, 0, 0) * C(0, 0, 0.5), if petal % 2 == 0 then PINK else PINK:Lerp(WHITE, 0.35), "Flat", M.SmoothPlastic)
			end
			t.Oval(V(0.45, 0.5, 0.45), pad * C(0, 0.4, 0), RGB(230, 186, 84), "Flat", M.SmoothPlastic)
		end
	end
end

-- Rocks that stick out of the waterfall's cliff, and its water.
local function cliff(t: Tool)
	for index, spot in { V(-17, 0, 3), V(16, 0, 4), V(-11, 0, -0.5), V(11.5, 0, 0), V(-7.5, 9, 2.5), V(9.5, 8, 2.5), V(-20, 0, 10), V(21, 0, 11), V(-9, 17, 4.5), V(11, 14.5, 9) } do
		local size = 11 - spot.Y * 0.28 + index % 3
		t.Model(if index == 5 then "Rock3" else "Boulder", V(size * 1.15, size * 1.1, size), C(spot + V(0, size * 0.34, 0)) * A(0, index * 1.7, 0), vary(t, ROCK), if spot.Y == 0 then "Solid" else nil)
		if index % 2 == 0 then
			t.Leaf(V(size * 0.5, 1.4, size * 0.45), C(spot + V(0, size * 0.8, 0)) * spin(t), vary(t, Brush.Moss))
		end
	end
	-- The stream on top, and three falls down to the pool.
	local stream = t.Round(V(9, 0.5, 16), V(3, 22.15, 13), WATER, "Flat", M.Glass)
	stream.Transparency = 0.25
	Build.cascade(t, { V(3, 22.4, 6), V(3, 21.4, 2.6), V(3, 12, 0.6) }, 8)
	t.Model("Rock5", V(12, 4, 6), V(3, 10.4, 1.6), vary(t, ROCK))
	Build.cascade(t, { V(3, 12.4, 0), V(3, 11.4, -2.4), V(3, -1, -3.6) }, 9.4)
	spray(t, V(3, -0.8, -5), 9, 2.4)
	spray(t, V(3, 12.6, -0.6), 7, 1.2)
	at(t, C(-13, 21.8, 12), 1, Trees.oldPine())
end

local function hotSpring(t: Tool)
	local water = t.Round(V(22.6, 0.9, 22.6), V(0, 0.45, 0), RGB(126, 196, 196), "Flat", M.Glass)
	water.Transparency = 0.18
	t.Round(V(22, 0.3, 22), V(0, 0.1, 0), RGB(150, 160, 146), "Flat", M.Pebble)
	for index = 1, 24 do
		local size = t.Random:NextNumber(2.4, 4)
		local place = A(0, index * PI / 12, 0) * C(0, 0, 12.2 + index % 2 * 0.5)
		Brush.rock(t, place, V(size * 1.25, size * 0.85, size), vary(t, ROCK), "Solid")
		if index % 3 == 0 then
			t.Leaf(V(size, 0.6, size * 0.8), place * C(0, size * 0.72, 0), vary(t, Brush.Moss))
		end
	end
	-- A bamboo spout, and a bucket on the edge.
	bar(t, V(-13.6, 3.4, 0), V(-9.4, 2.6, 0), 0.7, RGB(142, 158, 88), nil, M.SmoothPlastic)
	local drip = t.Round(V(0.45, 2.1, 0.45), V(-9.2, 1.6, 0), FOAM, "Flat", M.SmoothPlastic)
	drip.Transparency = 0.3
	t.Round(V(0.6, 3.4, 0.6), V(-12.6, 1.7, 0), DARK_WOOD, nil, M.Wood)
	Build.barrel(t, C(11, 1.6, 7.4), 0.6)
	mist(t, V(0, 1, 0), V(17, 1, 17), { Texture = WorldVfx.Smoke, Color = WHITE, Size = 4, Grow = 2, Rate = 7, Life = 5, Speed = 1.6, Fade = 0.78, Turn = 15 })
end

local function changingHut(t: Tool)
	t.Put(V(20, 1, 9), V(0, 0.5, 0), DARK_WOOD, "Solid", M.WoodPlanks)
	t.Put(V(16, 8, 6), V(0, 5, 1), PLASTER, "Solid", M.Plaster)
	for _, x in { -8, 0, 8 } do
		t.Round(V(0.9, 8, 0.9), V(x, 5, -2), vary(t, DARK_WOOD), nil, M.Wood)
	end
	t.Put(V(16.6, 0.7, 0.7), V(0, 8.7, -2), DARK_WOOD, nil, M.Wood)
	for index, color in { RGB(74, 104, 150), RGB(176, 66, 58) } do
		local x = index * 8 - 12
		t.Put(V(4.6, 6.8, 0.3), V(x, 4.4, -2), RGB(52, 44, 42), "Flat", M.Wood)
		for strip = -1, 1 do -- cloth in the doorway
			t.Put(V(1.4, 3, 0.1), C(x + strip * 1.45, 6.2, -2.35) * A(t.Random:NextNumber(-0.06, 0.06), 0, 0), vary(t, color), "Flat", M.Fabric)
		end
		bar(t, V(x - 2.6, 7.7, -2.35), V(x + 2.6, 7.7, -2.35), 0.2, WOOD, "Flat", M.Wood)
	end
	Brush.bricks(t, C(-5.4, 3, -2.02), 1.6)
	Brush.ivy(t, C(8.05, 9, 1) * A(0, -PI / 2, 0), 5, 7)
	Build.templeRoof(t, 9.2, 22, 13, nil, true)
	at(t, C(-9, 1, -3), 0.7, function(f)
		Build.barrel(f, C(), 1.2)
	end)
	Brush.weeds(t, 9.6, 8, STONE)
end

local function pavilion(t: Tool)
	t.Round(V(21, 0.8, 21), V(0, 0.4, 0), vary(t, STONE), "Solid", M.Slate)
	t.Round(V(19.4, 0.4, 19.4), V(0, 0.95, 0), WOOD, "Solid", M.WoodPlanks)
	for index = 1, 8 do
		local turn = A(0, (index - 0.5) * PI / 4, 0)
		t.Round(V(1.4, 0.5, 1.4), turn * C(0, 1.3, 8.6), STONE, nil, M.Slate)
		t.Round(V(0.85, 9.4, 0.85), turn * C(0, 5.7, 8.6), vary(t, RED), "Solid", M.Wood)
		if index ~= 4 and index ~= 5 and index ~= 8 then
			local from, to = (turn * C(0, 0, 8.6)).Position, (turn * A(0, PI / 4, 0) * C(0, 0, 8.6)).Position
			for _, y in { 2.3, 3.7 } do
				bar(t, from + V(0, y, 0), to + V(0, y, 0), 0.36, DARK_RED, nil, M.Wood)
			end
		end
	end
	Build.templeRoof(t, 10, 23, 23)
	for _, x in { -6.2, 6.2 } do -- to the sides, out of the view
		Build.paperLantern(t, C(x, 9.8, 0), 0.9, WARM)
	end
	Brush.weeds(t, 10.8, 12, STONE)
end

-- Placing it all ------------------------------------------------------------------------

function Scenery.build(parent: Instance, center: CFrame, random: Random)
	-- Draws a design somewhere on the island, standing on the ground. turn is in degrees, and
	-- 0 faces away from someone who has just arrived.
	local function put(x: number, forward: number, turn: number, draw: Props.Design, scale: number?, height: number?): (CFrame, Model)
		local model = Instance.new("Model")
		model.Name = "Scenery"
		local place = center * C(x, height or Ground.getHeight(x, forward), -forward) * A(0, math.rad(turn), 0)
		draw(Brush.tool(model, place, scale or 1, random, true))
		model.Parent = parent
		return place, model
	end

	-- Plaza.
	put(0, 20, 180, function(t)
		statue(t, parent, center * C(0, 0.4, -20) * A(0, PI, 0))
	end)
	for _, side in { -1, 1 } do
		put(side * 38, -20, side * 90, bench)
		put(side * 32, -29, side * 122, bench)
		put(side * 17, 39, 0, carpFlags)
		-- The one on the left makes room for the race portal.
		put(if side > 0 then 21 else -49, if side > 0 then -42 else -33, 0, carpFlags)
	end
	-- Strings of lanterns around the edge, with gaps over the paths.
	put(0, 0, 0, function(t)
		local poles = 20
		local function getTop(index: number): Vector3
			return (A(0, (index + 0.5) * 2 * PI / poles, 0) * C(0, 11, 43.5)).Position
		end
		local last = poles - 3
		for index = 1, last do -- both portals stand in the gap
			local from, to = getTop(index), getTop(index + 1)
			t.Round(V(1.5, 0.7, 1.5), from - V(0, 11.1, 0), STONE, nil, M.Slate)
			t.Round(V(0.6, 11.4, 0.6), from - V(0, 5.5, 0), vary(t, DARK_WOOD), "Solid", M.Wood)
			t.Oval(V(0.95, 0.95, 0.95), from + V(0, 0.4, 0), BRASS, "Flat", M.Metal)
			if index < last then
				local points = Build.hang(from, to, 1.8, 8)
				for step = 1, 8 do
					bar(t, points[step], points[step + 1], 0.14, RGB(70, 58, 50), "Flat", M.Fabric)
					if step % 2 == 0 and step < 8 then
						Build.paperLantern(t, C(points[step + 1]), 0.8, if (index + step / 2) % 2 == 0 then LANTERN_RED else WARM)
					end
				end
			end
		end
		t.Random:NextNumber() -- for a pole that made room for the race portal, so the trees below stay where they were
	end, 1, 0.4)

	-- The way up to the shrine: a bridge, then worn stairs between low walls.
	put(0, 54, 0, function(t)
		Build.bridge(t, 21, 15, 2.6)
	end, 1, 0)
	put(0, 64, 0, function(t)
		for step = 1, 12 do
			t.Put(V(17, step, 30 - step * 2), V(0, step / 2, -(step * 2 - 2) - (30 - step * 2) / 2), vary(t, STONE:Lerp(WHITE, step % 2 * 0.1)), "Solid", M.Slate)
			if step % 3 == 1 then
				Brush.moss(t, C(t.Random:NextNumber(-7, 7), step + 0.05, -(step * 2 - 2)), 3)
			end
		end
		for _, side in { -1, 1 } do
			for step = 0, 6 do
				local size = t.Random:NextNumber(2.8, 3.8)
				Brush.rock(t, C(side * 9.6, step * 1.85 - 0.4, -step * 3.7 - 1), V(size, size, size), vary(t, STONE))
			end
		end
	end, 1, 0)
	for index, forward in { 65, 73, 81, 90 } do
		put(0, forward, 180, function(t)
			Build.torii(t, 20, 14 + index)
		end, 1, math.clamp((forward - 64) / 2, 0, 12))
	end
	put(0, 114, 180, shrine)
	for _, side in { -1, 1 } do
		put(side * 13, 95, 180, foxGuard)
		put(side * 14, 69, 180, BLOSSOM.Small[1], 1.3)
		put(side * 11, 41, 180, BLOSSOM.Small[1], 1.2)
	end

	-- The pagoda, and the waterfall opposite.
	put(-72, 94, 160, BLOSSOM.Landmarks[1], 1.9)
	put(54, 71, 180, cliff, 1, 0)

	-- The market street.
	put(-71, -4, 90, function(t)
		Build.bridge(t, 22, 10, 2.4)
	end, 1, 0)
	put(-51, 9, 180, marketStall(RGB(206, 112, 62), "DUMPLINGS", dumplings))
	put(-51, -17, 0, marketStall(RGB(204, 98, 130), "SWEETS", sweets))
	put(-88, 15, 270, marketStall(RGB(78, 128, 170), "MASKS", masks))
	put(-89, 32, 270, marketStall(RGB(182, 66, 54), "NOODLES", noodles))
	put(-114, 22, 90, marketStall(RGB(122, 94, 168), "LANTERNS", lanternShop))
	put(-93, 57, 165, FOREST.Landmarks[1])

	-- The koi pond and bamboo garden.
	put(84, 10, 0, koiPond, 1, 0)
	put(84, 9.5, 90, function(t)
		Build.bridge(t, 48, 9, 4)
	end, 1, 0)
	put(117, 49, 180, BAMBOO.Landmarks[1])
	for _, place in { { 104, 28 }, { 104, 42 }, { 105, 56 }, { 118, 64 }, { 129, 22 }, { 130, 36 }, { 98, 66 }, { 131, 50 } } do
		put(place[1], place[2], random:NextNumber(0, 360), BAMBOO.Tree, 1.15)
	end

	-- The hot spring, the campfire and the lookout.
	put(68, -66, 0, hotSpring)
	put(68, -88, 0, changingHut)
	put(-66, -68, 0, AUTUMN.Landmarks[2], 1.4)
	put(0, -114, 180, pavilion)
	put(0, -84, 0, function(t)
		Build.torii(t, 13, 12)
	end)
	put(-29, -64, 150, signpost({ "CAMPFIRE", "MARKET" }))
	put(32, -46, 210, signpost({ "HOT SPRING", "KOI POND" }))
	put(12, -78, 180, signpost({ "LOOKOUT" }))

	-- Trees and small things wherever there is open grass, away from the landmarks.
	local taken: { { number } } = {
		{ 0, 0, 52 }, { 54, 82, 26 }, { -72, 94, 24 }, { -51, 9, 11 }, { -51, -17, 11 }, { -88, 15, 11 }, { -89, 32, 11 }, { -114, 22, 11 },
		{ -93, 57, 9 }, { 117, 46, 22 }, { 68, -72, 30 }, { -66, -68, 20 }, { 0, -114, 15 }, { 0, -40, 20 }, { 0, 70, 18 },
	}
	local function scatter(count: number, gap: number, open: number, reach: number, getDesign: (x: number, forward: number) -> (Props.Design, number))
		for _ = 1, count * 25 do
			if count <= 0 then
				break
			end
			local x, forward = random:NextNumber(-reach, reach), random:NextNumber(-reach, reach + 14)
			local clear = Ground.isOpen(x, forward, open)
			for _, spot in taken do
				clear = clear and Vector2.new(x - spot[1], forward - spot[2]).Magnitude > spot[3] + gap
			end
			if clear then
				local design, scale = getDesign(x, forward)
				local _, model = put(x, forward, random:NextNumber(0, 360), design, scale)
				if (Vector2.new(x, forward) - Ground.RacePortal).Magnitude < PORTAL_ROOM then
					model:Destroy() -- instead of looking for another place, which would move every tree after it
				end
				table.insert(taken, { x, forward, gap })
				count -= 1
			end
		end
	end
	local pine = Trees.oldPine()
	scatter(34, 6.5, 5, 132, function(x, forward)
		local design = if x < -70 and forward < 0 then AUTUMN.Tree elseif x > 80 and forward < -20 then FOREST.Tree elseif random:NextNumber() < 0.18 then pine else BLOSSOM.Tree
		return design, random:NextNumber(1.05, 1.55)
	end)
	scatter(85, 2, 2.5, 134, function()
		local designs = { BLOSSOM.Small[2], BLOSSOM.Small[3], FOREST.Small[1], FOREST.Small[2], BAMBOO.Small[1], BAMBOO.Small[2] }
		return designs[random:NextInteger(1, #designs)], random:NextNumber(1, 1.4)
	end)

	-- Ruins along the edge, older than the festival. The first ones are where the stone road to
	-- the mountains began, at the end of the market street.
	local old = Ruins.Designs
	put(-130, 8, 90, old.Pillars({ 10, 6 }))
	put(-124, -4, 90, stoneLantern, 1.3)
	put(-76, -90, 144, old.Gate(14, 15, 1))
	put(-90, -60, 70, old.Pillars({ 7, 12 }))
	put(91, -84, 222, old.MoonGate)
	put(68, -110, 0, old.Pillars({ 5 }), 1.2)
	put(110, -8, 80, old.Pillars({ 12 }), 1.1)
	put(68, 106, 200, old.Pillars({ 13, 6, 9 }))
	put(-34, 144, 190, old.Pillars({ 6, 13 }))
	put(-88, 72, 120, old.Pillars({ 8 }))
	put(61, -36, 270, old.Links)

	-- Petals drifting over the plaza.
	WorldVfx.emit(WorldVfx.area(parent, center * C(0, 26, 0), V(100, 2, 100)), {
		Texture = WorldVfx.Square, Flutter = true, Color = PINK, Color2 = WHITE, Size = 0.3, Rate = 18, Life = 11, Speed = 0.5, Pull = V(0.25, -0.35, 0.15), Turn = 90,
	})

	-- The rivers pour down the cliffs, over whatever shape those have.
	for _, mouth in Ground.getMouths() do
		local model = Instance.new("Model")
		model.Name = "Waterfall"
		local t = Brush.tool(model, center, 1, random, false)
		local points: { Vector3 } = {}
		local last = -0.6
		for out = -2, 30, 2 do
			local spot = mouth.Edge + mouth.Flow * out
			local height = if out <= 0 then -0.7 else math.min(last, Ground.landAt(spot.X, spot.Y) + 0.9)
			if #points == 0 or last - height > 7 or height < -58 or out == 0 then
				table.insert(points, V(spot.X, math.max(height, -61), -spot.Y))
				last = height
			end
			if height < -58 then
				break
			end
		end
		Build.cascade(t, points, mouth.Width + 1)
		local foot = points[#points]
		spray(t, V(foot.X, -59.6, foot.Z), mouth.Width, 7)
		model.Parent = parent
	end

	-- Lanterns that float over the town, out of reach.
	for index = 1, 12 do
		local angle = index * 2.4
		local far = 62 + index % 4 * 22
		local model = Instance.new("Model")
		model.Name = "View"
		local place = center * C(math.sin(angle) * far, 34 + index % 5 * 5, -math.cos(angle) * far)
		WorldVfx.float(Build.paperLantern(Brush.tool(model, place, 1, random, false), C(), 1.5, if index % 2 == 0 then WARM else RGB(236, 128, 86)), 2, index)
		model.Parent = parent
	end
end

return Scenery
