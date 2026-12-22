--!strict
-- Everything that decorates the town: the statue, shrine, market, koi pond, hot spring, trees
-- and the view around the island. Ground.luau has the map these places are chosen from.
--
-- Designs are drawn around the point where they stand, with their front facing -Z.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Fighters = require(ReplicatedStorage.Shared.Fighters)
local FighterModels = require(script.Parent.Parent.FighterModels)
local Props = require(script.Parent.Parent.Decorations.Props)
local WorldVfx = require(script.Parent.Parent.WorldVfx)
local Ground = require(script.Parent.Ground)
local addSign = require(script.Parent.addSign)

type Tool = Props.Tool

local V, C, A, RGB = Vector3.new, CFrame.new, CFrame.Angles, Color3.fromRGB
local PI = math.pi

local RED = RGB(205, 55, 50)
local DARK_RED = RGB(150, 38, 42)
local ROOF = RGB(58, 78, 122)
local ROOF_LIGHT = RGB(82, 106, 156)
local WOOD = RGB(158, 104, 64)
local BARK = RGB(108, 72, 52)
local CREAM = RGB(232, 218, 192)
local STONE = RGB(142, 146, 160)
local ROCK = RGB(118, 112, 122)
local GOLD = RGB(255, 196, 56)
local WARM = RGB(232, 112, 34)
local WHITE = RGB(242, 242, 246)
local PINK = RGB(255, 178, 206)
local LEAF = RGB(78, 160, 76)
local WATER = RGB(74, 172, 240)
local FOAM = RGB(206, 236, 252)
local SEA = RGB(60, 150, 215)
local SEA_DEPTH = -60 -- the same height as the sea at home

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
	local box = t.Put(size, at, WHITE, "Flat")
	box.Transparency = 1
	WorldVfx.emit(box, look)
end

-- A curved roof: wide at the bottom, with its corners turned up. Returns its top.
local function roof(t: Tool, y: number, width: number, depth: number): number
	t.Put(V(width, 0.8, depth), V(0, y, 0), ROOF)
	t.Put(V(width * 0.84, 0.9, depth * 0.8), V(0, y + 0.8, 0), ROOF_LIGHT)
	t.Put(V(width * 0.68, 1.1, depth * 0.58), V(0, y + 1.7, 0), ROOF)
	t.Put(V(width * 0.6, 1.2, depth * 0.3), V(0, y + 2.7, 0), ROOF_LIGHT)
	t.Put(V(width * 0.64, 0.7, 1.4), V(0, y + 3.5, 0), DARK_RED)
	for _, x in { -1, 1 } do
		t.Put(V(1, 1.8, 1.6), V(x * width * 0.32, y + 4, 0), GOLD)
		for _, z in { -1, 1 } do
			local corner = C(x * width / 2, y + 0.5, z * depth / 2) * A(0, x * z * PI / 4, 0)
			t.Put(V(2.6, 0.7, 2.6), corner, ROOF_LIGHT)
			t.Put(V(1, 0.9, 1), corner * C(0, 0.7, 0), GOLD, "Flat")
		end
	end
	return y + 4
end

-- A hanging paper lantern, by its top.
local function paperLantern(t: Tool, at: CFrame, size: number, color: Color3): { BasePart }
	return {
		t.Put(V(1, 0.3, 1) * size, at * C(0, -0.15 * size, 0), BARK, "Flat"),
		t.Put(V(1.6, 1.7, 1.6) * size, at * C(0, -1.15 * size, 0), color, "Glow"),
		t.Put(V(1, 0.3, 1) * size, at * C(0, -2.15 * size, 0), BARK, "Flat"),
	}
end

local function torii(t: Tool, width: number, height: number)
	for _, side in { -1, 1 } do
		local x = side * width / 2
		t.Put(V(2.6, 1.4, 2.6), V(x, 0.7, 0), RGB(62, 58, 70), "Solid")
		t.Put(V(1.7, height, 1.7), V(x, height / 2, 0), RED, "Solid")
		t.Put(V(3, 0.7, 2.2), C(side * (width / 2 + 3), height + 1.2, 0) * A(0, 0, side * 0.28), DARK_RED)
	end
	t.Put(V(width + 3.5, 1.2, 1.2), V(0, height * 0.76, 0), RED)
	t.Put(V(width + 5, 1.2, 1.9), V(0, height, 0), RED)
	t.Put(V(width + 5.5, 0.8, 2.4), V(0, height + 0.95, 0), DARK_RED)
	t.Put(V(2.6, height * 0.2, 0.7), V(0, height * 0.88, 0), GOLD)
end

-- An arched bridge along Z.
local function bridge(t: Tool, length: number, width: number, rise: number)
	local count = math.round(length / 2)
	local function getPoint(share: number): CFrame -- share goes from -1 to 1
		return C(0, rise * (1 - share * share), share * length / 2) * A(math.atan(4 * rise * share / length), 0, 0)
	end
	for index = 1, count do
		local place = getPoint((index - 0.5) / count * 2 - 1)
		t.Put(V(width, 0.6, length / count + 0.5), place, if index % 2 == 0 then WOOD else WOOD:Lerp(BARK, 0.25), "Solid")
	end
	local posts = math.round(length / 5)
	for _, side in { -1, 1 } do
		local x = side * (width / 2 - 0.4)
		for index = 0, posts do
			local place = C(x, 0, 0) * C(getPoint(index / posts * 2 - 1).Position)
			t.Put(V(0.8, 3.4, 0.8), place * C(0, 1.4, 0), RED, "Solid")
			t.Put(V(1.1, 0.5, 1.1), place * C(0, 3.3, 0), GOLD, "Flat")
			if index > 0 then
				local middle = getPoint((index - 0.5) / posts * 2 - 1)
				t.Put(V(0.5, 0.5, length / posts + 0.5), C(x, 0, 0) * middle * C(0, 2.6, 0), DARK_RED)
			end
		end
	end
end

local function bench(t: Tool)
	t.Put(V(6, 0.5, 2), V(0, 1.7, 0), WOOD, "Solid")
	t.Put(V(6, 1.4, 0.4), C(0, 3, 1) * A(0.12, 0, 0), WOOD)
	for _, x in { -2.3, 2.3 } do
		t.Put(V(0.6, 1.6, 1.7), V(x, 0.8, 0), BARK)
	end
end

local function signpost(texts: { string }): Props.Design
	return function(t)
		t.Put(V(0.8, 3 + #texts * 1.9, 0.8), V(0, 1.5 + #texts * 0.95, 0), BARK, "Solid")
		for index, text in texts do
			addSign(t.Put(V(7, 1.7, 0.5), V(0, 2.4 + (#texts - index + 0.5) * 1.9, -0.6), WOOD), text)
		end
	end
end

-- Carp streamers on a pole.
local function carpFlags(t: Tool)
	t.Put(V(0.9, 21, 0.9), V(0, 10.5, 0), WHITE, "Solid")
	t.Put(V(1.6, 1.6, 1.6), V(0, 21.5, 0), GOLD, "Ball")
	for index, color in { RGB(60, 72, 110), RED, RGB(60, 150, 220) } do
		local size = 1.15 - index * 0.13
		local at = C(0.7, 21.6 - index * 4, 0)
		local fish: { BasePart } = {
			t.Put(V(0.4, 2.6, 2.4) * size, at * C(0.2, 0, 0), WHITE, "Flat"),
			t.Put(V(5, 2.4, 2.2) * size, at * C(2.8 * size, 0, 0), color),
			t.Put(V(2.6, 1.8, 1.7) * size, at * C(6.4 * size, 0, 0), color:Lerp(WHITE, 0.25)),
			t.Put(V(1.4, 2.6, 0.5) * size, at * C(8.2 * size, 0, 0), color),
			t.Put(V(0.8, 0.8, 2.5) * size, at * C(1.4 * size, 0.4, 0), WHITE, "Flat"),
			t.Put(V(0.4, 0.4, 2.7) * size, at * C(1.4 * size, 0.4, 0), RGB(30, 30, 40), "Flat"),
		}
		WorldVfx.float(fish, 0.35, index * 1.4)
	end
end

-- Landmarks -----------------------------------------------------------------------------

-- A hero carrying a wobbly stack of heroes, over a fountain.
local function statue(t: Tool, parent: Instance, place: CFrame)
	for index = 1, 16 do
		local turn = A(0, index * PI / 8, 0)
		t.Put(V(4.6, 1.8, 1.6), turn * C(0, 0.9, 10.5), STONE, "Solid")
		t.Put(V(4.8, 0.4, 2), turn * C(0, 1.9, 10.5), WHITE, "Flat")
	end
	for index = 0, 3 do
		t.Put(V(20.6, 1.1 + index * 0.02, 8.4), C(0, 0.55, 0) * A(0, index * PI / 4, 0), WATER, "Solid")
	end
	for index, width in { 9, 7, 5.4 } do
		t.Put(V(width, 1.6, width), V(0, index * 1.6, 0), if index == 2 then STONE else WHITE, "Solid")
	end
	addSign(t.Put(V(6.6, 1.5, 0.3), V(0, 3.2, -3.6), DARK_RED), "DON'T DROP THEM!")
	for index = 1, 4 do -- water jets
		local turn = A(0, index * PI / 2 + PI / 4, 0)
		t.Put(V(0.7, 3.4, 0.7), turn * C(0, 2.4, 7.4) * A(-0.35, 0, 0), FOAM, "Flat")
		t.Put(V(1.6, 0.3, 1.6), turn * C(0, 1.25, 8.2), WHITE, "Flat")
	end

	local y = 5.6
	for index, hero in { Fighters.RookieNinja, Fighters.GearGuardian, Fighters.InkWitch } do
		local model = FighterModels.create(hero, true)
		model.Name = "StatueHero"
		for _, item in model:GetDescendants() do
			if item:IsA("ParticleEmitter") or item:IsA("Light") then
				item:Destroy()
			elseif item:IsA("BasePart") then
				item.CanCollide = false
			end
		end
		local scale = if index == 1 then 2.6 else 1.7
		local side = if index % 2 == 0 then 1 else -1
		model:ScaleTo(scale)
		model:PivotTo(place * C((index - 1) * 0.5 * side, y + 3 * scale, 0) * A(0, (index - 1) * 0.2 * side, (index - 1) * -0.05 * side))
		model.Parent = parent
		y += 5.4 * scale
	end
	mist(t, V(0, 16, 0), V(6, 14, 6), { Texture = WorldVfx.Star, Color = GOLD, Size = 0.6, Grow = 0.2, Rate = 5, Life = 3, Speed = 1, Spread = 180, Light = 0.6 })
end

local function shrine(t: Tool)
	t.Put(V(38, 1, 26), V(0, 0.5, 0), STONE, "Solid")
	t.Put(V(34, 1, 22), V(0, 1.5, 0), WOOD, "Solid")
	for step = 1, 2 do
		t.Put(V(12, step * 0.7, 2), V(0, step * 0.35, -15.4 + step * 1.4), STONE, "Solid")
	end
	t.Put(V(22, 11, 11), V(0, 7.5, 4), CREAM, "Solid")
	for _, x in { -15, -9, -4.4, 4.4, 9, 15 } do
		t.Put(V(1.4, 11, 1.4), V(x, 7.5, -9), RED, "Solid")
		t.Put(V(1.5, 0.7, 1.5), V(x, 3, -9), GOLD, "Flat")
	end
	for _, x in { -15, 15 } do
		t.Put(V(1.4, 11, 1.4), V(x, 7.5, 9), RED, "Solid")
		t.Put(V(0.5, 0.5, 18), V(x, 5, 0), DARK_RED)
	end
	t.Put(V(31.4, 1.2, 1.2), V(0, 12.4, -9), RED)
	t.Put(V(8, 8, 0.6), V(0, 6, -1.7), BARK) -- the doors
	for _, x in { -2, 2 } do
		t.Put(V(3.4, 6.4, 0.4), V(x, 6, -2), WARM, "Glow")
		t.Put(V(0.3, 6.4, 0.5), V(x, 6, -2.05), BARK, "Flat")
		t.Put(V(3.4, 0.3, 0.5), V(x, 6.8, -2.05), BARK, "Flat")
	end
	for _, x in { -8, 8 } do
		t.Put(V(3.6, 4, 0.4), V(x, 7.6, -1.7), WARM, "Glow")
		t.Put(V(0.3, 4, 0.5), V(x, 7.6, -1.75), BARK, "Flat")
		t.Put(V(3.6, 0.3, 0.5), V(x, 7.6, -1.75), BARK, "Flat")
	end
	local top = roof(t, 13.4, 42, 30)
	t.Put(V(17, 5, 9), V(0, top + 1.6, 0), CREAM)
	for _, x in { -8, 0, 8 } do
		t.Put(V(1.1, 5, 1.1), V(x, top + 1.6, -4.4), RED)
	end
	for _, x in { -4, 4 } do
		t.Put(V(3.4, 2.6, 0.3), V(x, top + 1.9, -4.6), WARM, "Glow")
	end
	roof(t, top + 4.4, 26, 17)
	-- The big rope and its paper streamers.
	for index = -3, 3 do
		t.Put(V(2.4, 1.3 + (3 - math.abs(index)) * 0.25, 1.4), V(index * 1.9, 11.2 - (3 - math.abs(index)) * 0.25, -10), GOLD:Lerp(CREAM, 0.5))
	end
	for _, x in { -3.8, 0, 3.8 } do
		t.Put(V(0.9, 1.8, 0.2), V(x, 9.4, -10), WHITE, "Flat")
	end
	t.Put(V(5, 1.8, 2.4), V(0, 2.9, -5.6), DARK_RED, "Solid") -- the offering box
	for index = -2, 2 do
		t.Put(V(0.4, 0.2, 2.3), V(index * 0.9, 3.85, -5.6), GOLD, "Flat")
	end
	for _, x in { -12, 12 } do
		WorldVfx.swing(paperLantern(t, C(x, 11.7, -9.2), 1.7, RGB(235, 72, 58)), t.Put(V(0.3, 0.3, 0.3), V(x, 11.8, -9.2), BARK, "Flat").Position, 0.09, x)
	end
end

-- A stone fox that guards the shrine.
local function foxGuard(t: Tool)
	t.Put(V(4, 2.6, 4.6), V(0, 1.3, 0), STONE, "Solid")
	t.Put(V(4.6, 0.5, 5.2), V(0, 2.8, 0), RGB(118, 122, 136), "Solid")
	t.Put(V(2, 2.6, 2), C(0, 4.4, 0.5) * A(-0.25, 0, 0), WHITE)
	t.Put(V(2.6, 1.6, 2.2), V(0, 3.8, 1.2), WHITE)
	t.Put(V(2.1, 1.8, 1.9), V(0, 6.4, -0.2), WHITE)
	t.Put(V(0.9, 0.8, 1.2), V(0, 6, -1.5), WHITE)
	t.Put(V(0.4, 0.4, 0.3), V(0, 6.3, -2.1), RGB(40, 36, 48), "Flat")
	t.Put(V(2.3, 0.6, 2.2), V(0, 5.4, -0.1), RED, "Flat")
	for _, x in { -0.65, 0.65 } do
		t.Put(V(0.7, 1.4, 0.5), V(x, 7.8, 0), WHITE)
		t.Put(V(0.35, 0.8, 0.2), V(x, 7.7, -0.3), RED, "Flat")
		t.Put(V(0.6, 0.2, 0.1), C(x, 6.6, -1.2) * A(0, 0, x * 0.4), RGB(40, 36, 48), "Flat")
		t.Put(V(0.7, 2.2, 0.8), V(x, 4, -1), WHITE)
	end
	t.Put(V(1.2, 3, 1.2), C(0, 5.2, 2.4) * A(0.3, 0, 0), WHITE)
	t.Put(V(1, 1.2, 1), C(0, 7, 2.9) * A(0.3, 0, 0), RED)
end

local function marketStall(color: Color3, text: string, food: (Tool) -> ()): Props.Design
	return function(t)
		t.Put(V(12, 0.5, 9), V(0, 0.25, 0), BARK, "Solid")
		t.Put(V(11, 3, 2), V(0, 2, -2.8), WOOD, "Solid")
		t.Put(V(11.6, 0.4, 2.8), V(0, 3.7, -2.8), CREAM)
		t.Put(V(11, 8, 0.6), V(0, 4.5, 4), color:Lerp(BARK, 0.35), "Solid")
		for _, x in { -5.5, 5.5 } do
			t.Put(V(0.7, 9, 0.7), V(x, 4.7, -3.9), BARK, "Solid")
			paperLantern(t, C(x, 8.2, -4.9), 0.85, WARM)
		end
		for stripe = 0, 5 do
			local shade = if stripe % 2 == 0 then color else WHITE
			local x = stripe * 2.2 - 5.5
			t.Put(V(2.2, 0.4, 10), C(x, 9.5, -0.6) * A(-0.14, 0, 0), shade)
			t.Put(V(2.2, 1.2, 0.3), V(x, 8.3, -5.5), shade, "Flat")
		end
		addSign(t.Put(V(9, 2.2, 0.4), V(0, 11.1, -4.6), color), text)
		food(t)
	end
end

local function dumplings(t: Tool)
	for index = -1, 1 do
		t.Put(V(2.4, 0.9, 2), V(index * 3.2, 4.35, -2.8), WOOD)
		for _, x in { -0.6, 0.6 } do
			t.Put(V(0.9, 0.8, 0.9), V(index * 3.2 + x, 5.1, -2.8), CREAM, "Ball")
		end
	end
	mist(t, V(0, 4.6, -2.8), V(8, 0.4, 1), { Texture = WorldVfx.Smoke, Color = WHITE, Size = 1, Grow = 2, Rate = 3, Life = 2.4, Speed = 1.5, Fade = 0.75 })
end

local function sweets(t: Tool)
	for index = -3, 3 do
		local stick = C(index * 1.4, 4.6, -2.8) * A(0.25, 0, 0)
		t.Put(V(0.15, 2.4, 0.15), stick, WOOD, "Flat")
		for ball, color in { RGB(140, 200, 110), WHITE, PINK } do
			t.Put(V(0.75, 0.75, 0.75), stick * C(0, ball * 0.65 - 0.2, 0), color, "Ball")
		end
	end
end

local function noodles(t: Tool)
	for index = -1, 1 do
		local bowl = C(index * 3.2, 4.2, -2.8)
		t.Put(V(2, 0.9, 2), bowl, RED)
		t.Put(V(1.7, 0.2, 1.7), bowl * C(0, 0.5, 0), RGB(238, 190, 96), "Flat")
		t.Put(V(0.7, 0.2, 0.7), bowl * C(0.3, 0.65, 0.2), WHITE, "Flat")
		t.Put(V(0.1, 0.1, 2.6), bowl * C(0.6, 0.8, -0.2) * A(0.2, 0.3, 0), BARK, "Flat")
	end
	for _, x in { -3, 0, 3 } do
		t.Put(V(1.8, 0.4, 1.8), V(x, 2, -6.4), RED)
		t.Put(V(0.6, 1.8, 0.6), V(x, 0.9, -6.4), BARK)
	end
end

local function masks(t: Tool)
	for index = 0, 5 do
		local at = C((index % 3 - 1) * 3, 5.3 + math.floor(index / 3) * 2, 3.5)
		local color = ({ WHITE, RED, RGB(90, 160, 230) })[(index * 2) % 3 + 1]
		t.Put(V(1.6, 1.5, 0.4), at, color, "Flat")
		for _, x in { -0.5, 0.5 } do
			t.Put(V(0.5, 0.7, 0.3), at * C(x, 1, 0), color, "Flat")
			t.Put(V(0.4, 0.2, 0.2), at * C(x * 0.8, 0.1, -0.25) * A(0, 0, x * 0.5), RGB(40, 36, 48), "Flat")
		end
	end
	for index = -1, 1 do
		t.Put(V(1.4, 1.4, 1.4), V(index * 3, 4.6, -2.8), ({ GOLD, PINK, LEAF })[index + 2], "Ball")
	end
end

local function lanternShop(t: Tool)
	for index = -2, 2 do
		paperLantern(t, C(index * 2, 8.4, -1), 0.8, ({ RED, WARM, PINK, RGB(110, 210, 250), RGB(160, 220, 110) })[index + 3])
		t.Put(V(1, 1.2 + index % 2 * 0.5, 1), V(index * 2, 4.6, -2.8), WARM, "Glow")
	end
end

-- Water ---------------------------------------------------------------------------------

local function koi(t: Tool, at: CFrame, color: Color3): { BasePart }
	return {
		t.Put(V(0.9, 0.5, 2.6), at, WHITE, "Flat"),
		t.Put(V(0.95, 0.55, 1), at * C(0, 0.02, -0.4), color, "Flat"),
		t.Put(V(1.3, 0.3, 0.8), at * C(0, 0, 1.6), color, "Flat"),
	}
end

-- Koi swim in circles around the middle.
local function koiPond(t: Tool)
	local pivot = t.Put(V(0.2, 0.2, 0.2), V(0, -2, 0), WATER, "Flat").Position
	for index, color in { RGB(255, 120, 40), RED, GOLD, RGB(255, 120, 40), RGB(50, 50, 64), RED } do
		local far = 9 + index % 3 * 3.4
		WorldVfx.spin(koi(t, A(0, index * PI / 3, 0) * C(far, -0.85, 0), color), pivot, Vector3.yAxis, 0.14 + index % 3 * 0.05)
	end
	for index = 1, 14 do
		local pad = A(0, index * 2.4, 0) * C(0, -0.7, 8 + index % 4 * 3.4)
		t.Put(V(2.2, 0.25, 2.2), pad * A(0, index, 0), if index % 2 == 0 then LEAF else RGB(98, 180, 88), "Flat")
		if index % 3 == 0 then
			for petal = 1, 3 do
				t.Put(V(1.4, 0.5, 0.5), pad * C(0, 0.4, 0) * A(0, petal * PI / 3, 0), PINK, "Flat")
			end
			t.Put(V(0.5, 0.6, 0.5), pad * C(0, 0.6, 0), GOLD, "Flat")
		end
	end
end

-- A sheet of falling water facing -Z, from the top.
local function waterfall(t: Tool, width: number, drop: number, scale: number)
	local strips = math.round(width / 2)
	for index = 1, strips do
		local x = (index - 0.5) / strips * width - width / 2
		local color = if index % 3 == 0 then FOAM else WATER:Lerp(FOAM, 0.25 + index % 2 * 0.2)
		t.Put(V(width / strips, drop, 0.9), V(x, -drop / 2, (index % 2) * -0.35), color, "Flat")
	end
	t.Put(V(width, 0.4, 1.4), V(0, 0, 0), FOAM, "Flat")
	mist(t, V(0, -drop, -1), V(width, 1, 3), { Texture = WorldVfx.Smoke, Color = WHITE, Size = 3 * scale, Grow = 2, Rate = 6, Life = 2, Speed = 3, Spread = 40, Fade = 0.6 })
end

local function cliff(t: Tool)
	local blocks: { { number } } = { -- x, z, width, height, depth
		{ 0, 6, 26, 15, 14 }, { -13, 7, 12, 10, 14 }, { 13, 7, 13, 11, 15 }, { 0, 9, 18, 22, 12 }, { -6, 11, 12, 27, 9 },
		{ -20, 8, 8, 5, 10 }, { 21, 6, 8, 6, 10 },
	}
	for index, block in blocks do
		local x, z, width, height, depth = block[1], block[2], block[3], block[4], block[5]
		t.Put(V(width, height, depth), V(x, height / 2, z), ROCK:Lerp(WHITE, index % 3 * 0.06), "Solid")
		t.Put(V(width + 0.6, 0.8, depth + 0.6), V(x, height + 0.3, z), LEAF, "Solid")
	end
	t.Put(V(8, 0.9, 7), V(3, 22.8, 6), WATER, "Flat")
	t.Put(V(8, 0.9, 5), V(3, 15.5, 1), WATER, "Flat")
end

local function hotSpring(t: Tool)
	for index = 0, 2 do
		t.Put(V(22, 1 + index * 0.02, 11), C(0, 0.5, 0) * A(0, index * PI / 3, 0), RGB(110, 206, 214), "Flat")
	end
	for index = 1, 20 do
		local size = t.Random:NextNumber(2, 3.4)
		t.Put(V(size + 1, size * 0.8, size), A(0, index * PI / 10, 0) * C(0, size * 0.3, 12.4) * A(0, t.Random:NextNumber(-0.4, 0.4), 0), ROCK:Lerp(WHITE, t.Random:NextNumber(0, 0.2)), "Solid")
	end
	mist(t, V(0, 1, 0), V(17, 1, 17), { Texture = WorldVfx.Smoke, Color = WHITE, Size = 4, Grow = 2, Rate = 7, Life = 5, Speed = 1.6, Fade = 0.75, Turn = 15 })
end

local function changingHut(t: Tool)
	t.Put(V(20, 1, 9), V(0, 0.5, 0), WOOD, "Solid")
	t.Put(V(16, 8, 6), V(0, 5, 1), CREAM, "Solid")
	for index, color in { RGB(70, 110, 200), RED } do
		local x = index * 7 - 10.5
		t.Put(V(4, 6.6, 0.3), V(x, 4.3, -2.1), BARK, "Flat")
		for _, side in { -1, 1 } do
			t.Put(V(1.9, 3, 0.25), V(x + side, 6, -2.4), color, "Flat")
		end
	end
	roof(t, 9.4, 22, 12)
end

local function pavilion(t: Tool)
	for index = 0, 3 do
		t.Put(V(20, 1 + index * 0.02, 8.3), C(0, 0.5, 0) * A(0, index * PI / 4, 0), WOOD, "Solid")
	end
	for index = 1, 8 do
		local turn = A(0, (index - 0.5) * PI / 4, 0)
		t.Put(V(0.9, 9, 0.9), turn * C(0, 5.5, 9), RED, "Solid")
		if index ~= 4 and index ~= 5 and index ~= 8 then
			t.Put(V(6.4, 0.5, 0.5), turn * A(0, PI / 8, 0) * C(0, 3.6, 8.4), DARK_RED)
		end
	end
	for layer = 0, 3 do
		local width = 23 - layer * 5
		for turn = 0, 1 do
			t.Put(V(width, 1.1, width) * V(0.92, 1, 0.92), C(0, 10.4 + layer * 1.1 + turn * 0.03, 0) * A(0, turn * PI / 4, 0), if layer % 2 == 0 then ROOF else ROOF_LIGHT)
		end
	end
	t.Put(V(1.4, 2.4, 1.4), V(0, 15.4, 0), GOLD)
	paperLantern(t, C(0, 10, 0), 1.6, WARM)
end

-- The view ------------------------------------------------------------------------------

local function mountain(t: Tool)
	local layers = 15
	for index = 0, layers do
		local share = index / layers
		local width = 330 * (1 - share) ^ 1.45 + 34
		local color = if index > 10 then WHITE elseif index == 10 then RGB(176, 192, 222) else RGB(76, 98, 150):Lerp(RGB(128, 148, 196), share)
		for turn = 0, 1 do
			t.Put(V(width, 13, width), C(0, index * 12 + 6, 0) * A(0, turn * PI / 4, 0), color, "Flat")
		end
	end
end

local function cloud(t: Tool)
	for index = 1, 5 do
		local size = t.Random:NextNumber(0.6, 1.2)
		t.Put(V(34, 9, 20) * size, C(t.Random:NextNumber(-22, 22), t.Random:NextNumber(-3, 5), t.Random:NextNumber(-9, 9)), WHITE, "Flat")
	end
end

local function islet(t: Tool)
	t.Put(V(20, 3, 18), V(0, -1.5, 0), LEAF)
	t.Put(V(15, 5, 13), V(1, -5.4, 0), ROCK)
	t.Put(V(8, 6, 7), V(-1, -10.4, 1), ROCK:Lerp(Color3.new(), 0.1))
	t.Put(V(4, 3.4, 0.8), V(4, -1, -9.3), WATER)
	t.Put(V(4, 26, 0.6), V(4, -13, -9.6), FOAM, "Flat")
end

-- Placing it all ------------------------------------------------------------------------

function Scenery.build(parent: Instance, center: CFrame, random: Random)
	-- Draws a design somewhere on the island, standing on the ground. turn is in degrees, and
	-- 0 faces away from someone who has just arrived.
	local function put(x: number, forward: number, turn: number, draw: Props.Design, scale: number?, height: number?)
		local model = Instance.new("Model")
		model.Name = "Scenery"
		local place = center * C(x, height or Ground.getHeight(x, forward), -forward) * A(0, math.rad(turn), 0)
		draw(Props.tool(model, place, scale or 1, random, true))
		model.Parent = parent
		return place
	end

	-- Plaza.
	put(0, 20, 180, function(t)
		statue(t, parent, center * C(0, 0.4, -20) * A(0, PI, 0))
	end)
	for _, side in { -1, 1 } do
		put(side * 38, -20, side * 90, bench)
		put(side * 32, -29, side * 122, bench)
		put(side * 17, 39, 0, carpFlags)
		put(side * 21, -42, 0, carpFlags)
	end
	-- Strings of lanterns around the edge, with gaps over the paths.
	put(0, 0, 0, function(t)
		local poles = 20
		local function getTop(index: number): Vector3
			return (A(0, (index + 0.5) * 2 * PI / poles, 0) * C(0, 11, 43.5)).Position
		end
		for index = 1, poles - 2 do -- the portal stands in the gap
			local from, to = getTop(index), getTop(index + 1)
			t.Put(V(0.9, 11.4, 0.9), from - V(0, 5.5, 0), BARK, "Solid")
			t.Put(V(1.5, 0.6, 1.5), from + V(0, 0.3, 0), GOLD, "Flat")
			local last = from
			for step = 1, if index == poles - 2 then 0 else 4 do
				local share = step / 4
				local point = from:Lerp(to, share) - V(0, 6 * share * (1 - share) * 1.2, 0)
				t.Put(V(0.2, 0.2, (point - last).Magnitude + 0.1), CFrame.lookAt(last:Lerp(point, 0.5), point), BARK, "Flat")
				if step < 4 then
					paperLantern(t, C(point), 0.8, if (index + step) % 2 == 0 then RGB(235, 72, 58) else WARM)
				end
				last = point
			end
		end
	end, 1, 0.4)

	-- The way up to the shrine.
	put(0, 54, 0, function(t)
		bridge(t, 21, 15, 2.6)
	end, 1, 0)
	put(0, 64, 0, function(t)
		for step = 1, 12 do
			t.Put(V(17, step, 30 - step * 2), V(0, step / 2, -(step * 2 - 2) - (30 - step * 2) / 2), STONE:Lerp(WHITE, step % 2 * 0.12), "Solid")
		end
	end, 1, 0)
	for index, forward in { 65, 73, 81, 90 } do
		put(0, forward, 180, function(t)
			torii(t, 20, 14 + index)
		end, 1, math.clamp((forward - 64) / 2, 0, 12))
	end
	put(0, 114, 180, shrine)
	for _, side in { -1, 1 } do
		put(side * 13, 95, 180, foxGuard)
		put(side * 13, 68, 180, BLOSSOM.Small[1], 1.3)
		put(side * 11, 41, 180, BLOSSOM.Small[1], 1.2)
	end

	-- The pagoda, and the waterfall opposite.
	put(-72, 94, 160, BLOSSOM.Landmarks[1], 1.9)
	put(54, 72, 180, cliff, 1, 0)
	put(51, 74.6, 180, function(t)
		waterfall(t, 8, 7.4, 0.6)
	end, 1, 23)
	put(51, 70.6, 180, function(t)
		waterfall(t, 8, 16.6, 1)
	end, 1, 15.8)

	-- The market street.
	put(-71, -4, 90, function(t)
		bridge(t, 22, 10, 2.4)
	end, 1, 0)
	put(-51, 9, 180, marketStall(RGB(225, 110, 50), "DUMPLINGS", dumplings))
	put(-51, -17, 0, marketStall(RGB(225, 90, 140), "SWEETS", sweets))
	put(-88, 15, 270, marketStall(RGB(60, 140, 210), "MASKS", masks))
	put(-89, 32, 270, marketStall(RED, "NOODLES", noodles))
	put(-114, 22, 90, marketStall(RGB(120, 80, 200), "LANTERNS", lanternShop))
	put(-93, 57, 165, FOREST.Landmarks[1])

	-- The koi pond and bamboo garden.
	put(84, 10, 0, koiPond, 1, 0)
	put(84, 9.5, 90, function(t)
		bridge(t, 48, 9, 4)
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
		torii(t, 13, 12)
	end)
	put(-32, -46, 150, signpost({ "CAMPFIRE", "MARKET" }))
	put(32, -46, 210, signpost({ "HOT SPRING", "KOI POND" }))
	put(12, -78, 180, signpost({ "LOOKOUT" }))

	-- Trees and small things wherever there is open grass, away from the landmarks.
	local taken: { { number } } = {
		{ 0, 0, 52 }, { 54, 78, 26 }, { -72, 94, 24 }, { -51, 9, 11 }, { -51, -17, 11 }, { -88, 15, 11 }, { -89, 32, 11 }, { -114, 22, 11 },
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
				put(x, forward, random:NextNumber(0, 360), design, scale)
				table.insert(taken, { x, forward, gap })
				count -= 1
			end
		end
	end
	scatter(30, 6.5, 5, 132, function(x, forward)
		local design = if x < -70 and forward < 0 then AUTUMN.Tree elseif x > 80 and forward < -20 then FOREST.Tree else BLOSSOM.Tree
		return design, random:NextNumber(1.05, 1.5)
	end)
	scatter(75, 2, 2.5, 134, function()
		local designs = { BLOSSOM.Small[2], BLOSSOM.Small[3], FOREST.Small[1], FOREST.Small[2], BAMBOO.Small[1] }
		return designs[random:NextInteger(1, #designs)], random:NextNumber(1, 1.4)
	end)

	-- Petals drifting over the plaza.
	WorldVfx.emit(WorldVfx.area(parent, center * C(0, 26, 0), V(100, 2, 100)), {
		Texture = WorldVfx.Square, Color = PINK, Color2 = WHITE, Size = 0.4, Rate = 14, Life = 11, Speed = 0.5, Pull = V(0.25, -0.35, 0.15), Turn = 90,
	})

	-- Rivers pour off the edge.
	for _, side in { -1, 1 } do
		local forward = if side < 0 then -46 else -28
		local edge = 100
		while Ground.getKind(side * edge, forward) do
			edge += 1
		end
		put(side * (edge + 1), forward, side * -90, function(t)
			waterfall(t, if side < 0 then 14 else 12, 58, 2)
		end, 1, -1)
	end

	-- Out of reach: the sea, mountain, clouds, floating islets and lanterns.
	local function putView(x: number, y: number, forward: number, turn: number, draw: Props.Design, scale: number?)
		local model = Instance.new("Model")
		model.Name = "View"
		draw(Props.tool(model, center * C(x, y, -forward) * A(0, math.rad(turn), 0), scale or 1, random, false))
		model.Parent = parent
	end
	putView(0, SEA_DEPTH - 1, 0, 0, function(t)
		t.Put(V(2048, 2, 2048), V(0, 0, 0), SEA, "Flat")
	end)
	putView(60, SEA_DEPTH, 640, 0, mountain)
	putView(-420, SEA_DEPTH, 560, 30, mountain, 0.5)
	putView(500, SEA_DEPTH, 420, 70, mountain, 0.42)
	for index = 1, 22 do
		local angle = index * 2 * PI / 22
		local far = random:NextNumber(290, 560)
		putView(math.sin(angle) * far, random:NextNumber(20, 130), math.cos(angle) * far, random:NextNumber(0, 360), cloud, random:NextNumber(0.8, 1.7))
	end
	for index, spot in { V(-185, 14, 70), V(186, 24, 96), V(-178, 30, -70), V(182, 10, -92), V(70, 34, 205), V(-80, 26, 212) } do
		putView(spot.X, spot.Y, spot.Z, index * 60, islet, random:NextNumber(1.1, 1.7))
		putView(spot.X, spot.Y, spot.Z, index * 60, BLOSSOM.Tree, 1.5)
	end
	for index = 1, 12 do
		local angle = index * 2.4
		local far = 62 + index % 4 * 22
		local model = Instance.new("Model")
		model.Name = "View"
		local place = center * C(math.sin(angle) * far, 34 + index % 5 * 5, -math.cos(angle) * far)
		WorldVfx.float(paperLantern(Props.tool(model, place, 1, random, false), C(), 1.5, if index % 2 == 0 then WARM else RGB(255, 130, 90)), 2, index)
		model.Parent = parent
	end
end

return Scenery
