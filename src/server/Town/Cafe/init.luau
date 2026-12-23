--!strict
-- The Last Drop Cafe, beside the market street: a street-corner cafe with a curved wooden front,
-- teacup lamps, a hatch to order food at, and a terrace. Town adds the prompt that opens its menu,
-- and CafeService sells the food.
--
-- Drawn around the middle of the building, with the front facing -Z.

local Brush = require(script.Parent.Parent.Decorations.Brush)
local Build = require(script.Parent.Parent.Decorations.Build)
local WorldVfx = require(script.Parent.Parent.WorldVfx)
local addSign = require(script.Parent.addSign)
local addBarista = require(script.Barista)
local addUpperFloor = require(script.UpperFloor)

type Tool = Brush.Tool

local V, C, A, RGB = Vector3.new, CFrame.new, CFrame.Angles, Color3.fromRGB
local PI = math.pi
local M = Enum.Material
local vary, bar = Brush.vary, Brush.bar

local X, FORWARD, TURN = -111, 46, 270 -- where it stands in town, and the way it faces, in degrees
local SEED = 11
-- Small plants and rocks in this part of the plan are taken away, so nothing grows through it.
local CLEAR_FROM, CLEAR_TO, CLEAR_MOST = Vector2.new(-27, -9), Vector2.new(15, 19), 45

local OAK, DARK_OAK = RGB(176, 120, 70), RGB(104, 68, 46)
local BRICK = RGB(208, 202, 190)
local METAL = RGB(52, 54, 62)
local BOARD = RGB(44, 48, 58)
local PORCELAIN = RGB(240, 238, 232)
local COFFEE = RGB(112, 68, 42)
local TERRACOTTA = RGB(188, 112, 84)
local ORANGE = RGB(232, 138, 58)
local GREY = RGB(112, 116, 126)
local WARM = RGB(255, 190, 110)
local ROOM = RGB(214, 150, 96)
local PANE = RGB(255, 216, 156) -- a window with a warm room behind it
local TEA = RGB(246, 178, 62)

local FLOOR = 0.5 -- the top of the terrace
local CEILING, TOP = 11, 17.6 -- of the wooden front
local LEFT, RIGHT, FRONT, BACK = -14.5, 14.5, -9, 9
local ROUND = 9 -- the radius of its round corner

local Cafe = {}

-- Something flat between two points of the plan. Its front looks away from the building when the
-- points go round it from left to right.
local function along(from: Vector2, to: Vector2, y: number): (CFrame, number)
	local way, middle = to - from, (from + to) / 2
	return C(middle.X, y, middle.Y) * A(0, math.atan2(-way.Y, way.X), 0), way.Magnitude
end

-- A brick wall with dark panels along its foot, and a metal post where it starts.
local function wall(t: Tool, from: Vector2, to: Vector2, plain: boolean?): (CFrame, number)
	local place, long = along(from, to, 0)
	t.Put(V(long, CEILING - 3.4, 0.6), place * C(0, (CEILING + 3.4) / 2, 0), vary(t, BRICK), "Solid", M.Brick)
	t.Put(V(long, 3, 0.8), place * C(0, 2, 0), vary(t, DARK_OAK), "Solid", M.WoodPlanks)
	t.Put(V(long, 0.25, 1), place * C(0, 3.55, 0), DARK_OAK, "Flat", M.Wood)
	if not plain then
		t.Put(V(0.7, CEILING, 0.7), C(from.X, CEILING / 2, from.Y) * place.Rotation, METAL, "Solid", M.Metal)
	end
	return place, long
end

-- A cup, 2.5 wide and 1.9 high, with its handle on +X. fill is what's in it. Big ones need more rings.
local function cup(t: Tool, fill: Color3?, rings: number?)
	local count = rings or 5
	for index = 1, count do
		local wide = 1.2 + 1.3 * math.sqrt(1 - (1 - index / count) ^ 2)
		t.Round(V(wide, 1.9 / count + 0.03, wide), V(0, (index - 0.5) / count * 1.9, 0), PORCELAIN, "Flat", M.SmoothPlastic)
	end
	local last: Vector3? = nil
	for step = 0, 5 do
		local angle = -1.5 + step * 0.6
		local point = V(1.1 + math.cos(angle) * 0.75, 1.1 + math.sin(angle) * 0.6, 0)
		if last then
			bar(t, last, point, 0.26, PORCELAIN, "Flat", M.SmoothPlastic)
		end
		last = point
	end
	if fill then
		t.Round(V(2.2, 0.08, 2.2), V(0, 1.96, 0), fill, "Flat", M.SmoothPlastic)
	end
end

-- An upside-down cup on a cord, with a bulb in it.
local function cupLamp(t: Tool, x: number, z: number, isLit: boolean)
	bar(t, V(x, CEILING - 0.2, z), V(x, 9.9, z), 0.1, METAL, "Flat", M.Metal)
	local lamp = Brush.inside(t, C(x, 9.9, z), 1)
	for index, wide in { 0.8, 1.25, 1.55, 1.72, 1.8 } do
		lamp.Round(V(wide, 0.24, wide), V(0, 0.1 - index * 0.215, 0), PORCELAIN, "Flat", M.SmoothPlastic)
	end
	bar(lamp, V(0.8, -0.35, 0), V(1.3, -0.4, 0), 0.18, PORCELAIN, "Flat", M.SmoothPlastic)
	bar(lamp, V(1.3, -0.4, 0), V(1.25, -0.85, 0), 0.18, PORCELAIN, "Flat", M.SmoothPlastic)
	bar(lamp, V(1.25, -0.85, 0), V(0.85, -0.9, 0), 0.18, PORCELAIN, "Flat", M.SmoothPlastic)
	local bulb = lamp.Oval(V(0.9, 0.7, 0.9), V(0, -1.15, 0), WARM, "Glow")
	if isLit then
		Brush.light(bulb, 15, 0.8)
	end
end

-- Writing without a board of its own, for something that is already there.
local function letters(t: Tool, size: Vector3, at: CFrame, text: string)
	local plate = t.Put(size, at, BOARD, "Flat", M.SmoothPlastic)
	addSign(plate, text)
	plate.Transparency = 1
end

-- Two boards that lean against each other.
local function standingSign(t: Tool, at: CFrame, wide: number, high: number, color: Color3, frame: Color3, text: string)
	for _, side in { 0, PI } do
		local board = at * A(0, side, 0) * C(0, high / 2, -high * 0.2) * A(0.2, 0, 0)
		t.Put(V(wide, high * 0.86, 0.16), board * C(0, high * 0.05, 0), color, "Flat", M.Slate)
		if side == 0 then
			letters(t, V(wide * 0.8, high * 0.76, 0.1), board * C(0, high * 0.05, -0.05), text)
		end
		for _, x in { -1, 1 } do
			t.Put(V(0.26, high, 0.26), board * C(x * wide / 2, 0, 0), frame, nil, M.Wood)
		end
		t.Put(V(wide, 0.26, 0.26), board * C(0, high * 0.48, 0), frame, "Flat", M.Wood)
	end
end

local function roundTable(t: Tool)
	t.Round(V(4.2, 0.26, 4.2), V(0, 2.7, 0), vary(t, OAK), "Solid", M.Wood)
	t.Round(V(0.45, 2.5, 0.45), V(0, 1.35, 0), METAL, nil, M.Metal)
	t.Round(V(2, 0.2, 2), V(0, 0.1, 0), METAL, "Flat", M.Metal)
end

-- Faces -Z.
local function chair(t: Tool)
	t.Put(V(1.9, 0.24, 1.9), V(0, 1.7, 0), vary(t, OAK), "Solid", M.Wood)
	for _, x in { -0.8, 0.8 } do
		t.Put(V(0.2, 1.6, 0.2), V(x, 0.8, -0.8), DARK_OAK, "Flat", M.Wood)
		t.Put(V(0.2, 4, 0.2), V(x, 2, 0.8), DARK_OAK, "Flat", M.Wood)
	end
	t.Put(V(1.8, 0.45, 0.16), V(0, 3.75, 0.8), DARK_OAK, "Flat", M.Wood)
	t.Put(V(0.7, 1.6, 0.14), V(0, 2.8, 0.8), DARK_OAK, "Flat", M.Wood)
end

-- Mochi, a sleepy cat who is always here. Sits on a chair, and faces -Z.
local function mochi(t: Tool)
	local fur, patch, ink = RGB(244, 232, 212), RGB(222, 150, 88), RGB(44, 38, 44)
	t.Oval(V(2.1, 2.3, 1.9), V(0, 1, 0), fur, "Flat", M.SmoothPlastic)
	t.Oval(V(2.3, 1.9, 2), V(0, 2.6, -0.1), fur, "Flat", M.SmoothPlastic)
	t.Oval(V(1.3, 0.8, 1.3), V(0.5, 3.2, 0.05), patch, "Flat", M.SmoothPlastic)
	t.Round(V(1.9, 0.35, 1.8), V(0, 1.85, -0.05), RGB(206, 66, 58), "Flat", M.Fabric)
	for _, x in { -1, 1 } do
		t.Oval(V(0.7, 1, 0.4), C(x * 0.75, 3.4, 0) * A(0, 0, x * -0.35), if x > 0 then patch else fur, "Flat", M.SmoothPlastic)
		t.Oval(V(0.5, 0.12, 0.1), C(x * 0.5, 2.7, -1.05) * A(0, 0, x * -0.2), ink, "Flat", M.SmoothPlastic)
		t.Oval(V(0.4, 0.24, 0.1), V(x * 0.8, 2.35, -0.95), RGB(240, 160, 160), "Flat", M.SmoothPlastic)
		t.Oval(V(0.65, 0.6, 1.5), C(x * 0.7, 1.35, -1.1), fur, "Flat", M.SmoothPlastic)
		t.Oval(V(0.8, 0.7, 1.2), V(x * 0.6, 0.25, -0.8), fur, "Flat", M.SmoothPlastic)
	end
	t.Oval(V(0.24, 0.16, 0.12), V(0, 2.5, -1.12), RGB(220, 110, 110), "Flat", M.SmoothPlastic)
	t.Oval(V(0.5, 0.5, 1.8), C(0.8, 0.4, 1.2) * A(0.5, 0.4, 0), patch, "Flat", M.SmoothPlastic)
end

local function bowl(t: Tool, color: Color3, soup: Color3)
	t.Round(V(0.9, 0.2, 0.9), V(0, 0.1, 0), color, "Flat", M.SmoothPlastic)
	t.Oval(V(1.8, 1.3, 1.8), V(0, 0.65, 0), color, "Flat", M.SmoothPlastic)
	t.Round(V(1.8, 0.3, 1.8), V(0, 0.9, 0), color, "Flat", M.SmoothPlastic)
	t.Round(V(1.56, 0.08, 1.56), V(0, 1.05, 0), soup, "Flat", M.SmoothPlastic)
	t.Oval(V(0.7, 0.3, 0.55), V(0.3, 1.12, 0.2), RGB(250, 236, 206), "Flat", M.SmoothPlastic)
	t.Oval(V(0.4, 0.2, 0.4), V(0.3, 1.24, 0.2), RGB(240, 170, 60), "Flat", M.SmoothPlastic)
	t.Leaf(V(0.6, 0.3, 0.6), V(-0.35, 1.15, -0.15), RGB(96, 150, 70))
	for stick = 0, 1 do
		t.Round(V(0.09, 2.2, 0.09), C(0.4 + stick * 0.2, 1.2, -0.2) * A(1.35, 0.3 + stick * 0.1, 0), DARK_OAK, "Flat", M.Wood)
	end
end

-- What is sold, in the same order as Shared/Food.
local function food(t: Tool)
	local y = 4.45
	bowl(Brush.inside(t, C(-12, y, -6.4), 0.72), RGB(196, 58, 46), RGB(222, 96, 44))
	local basket = Brush.inside(t, C(-10.8, y, -6.9), 0.62)
	basket.Round(V(2, 0.7, 2), V(0, 0.35, 0), RGB(206, 168, 108), "Flat", M.Wood)
	for index = 0, 3 do
		basket.Oval(V(0.75, 0.65, 0.75), A(0, index * PI / 2, 0) * C(0, 0.8, 0.5), RGB(246, 236, 214), "Flat", M.SmoothPlastic)
	end
	bowl(Brush.inside(t, C(-7.1, y, -6.7), 0.72), RGB(58, 92, 142), RGB(226, 176, 96))
	local tea = Brush.inside(t, C(-5.9, y, -6.6), 0.4)
	cup(tea, RGB(238, 184, 66))
end

-- The building -----------------------------------------------------------------------------

local function walls(t: Tool): BasePart
	-- The side with the hatch. Its middle is open, so the barista can be seen.
	local left, right = -13.9, -4
	for _, x in { left + 0.7, right - 0.7 } do
		t.Put(V(1.4, CEILING - 0.5, 0.6), V(x, (CEILING + 0.5) / 2, -6), vary(t, BRICK), "Solid", M.Brick)
	end
	t.Put(V(right - left, 2, 0.6), V((left + right) / 2, CEILING - 1, -6), vary(t, BRICK), "Solid", M.Brick)
	local counter = t.Put(V(right - left, 3.6, 0.9), V((left + right) / 2, 2.3, -6), DARK_OAK, "Solid", M.WoodPlanks)
	counter.Name = "Counter"
	t.Put(V(right - left - 1, 0.35, 2.4), V((left + right) / 2, 4.27, -6.4), vary(t, OAK), "Solid", M.Wood)
	for _, x in { left, left + 1.4, right - 1.4 } do
		t.Put(V(0.6, CEILING, 0.7), V(x, CEILING / 2, -6), METAL, "Solid", M.Metal)
	end
	t.Put(V(right - left - 2, 0.4, 0.8), V((left + right) / 2, 9, -6), METAL, "Flat", M.Metal)
	-- An invisible pane, so nobody jumps in.
	t.Put(V(right - left - 2, 4.6, 0.2), V((left + right) / 2, 6.7, -5.4), PORCELAIN, "Solid", M.SmoothPlastic).Transparency = 1

	-- The kitchen behind it.
	t.Put(V(13, CEILING, 0.4), V(-7.5, CEILING / 2, 1.6), ROOM, nil, M.WoodPlanks)
	for _, y in { 5.6, 7.9 } do
		t.Put(V(9, 0.22, 1.1), V(-9, y, 0.9), DARK_OAK, "Flat", M.Wood)
		for index = -3, 3 do
			local tall = 0.7 + index % 3 * 0.25
			t.Round(V(0.75, tall, 0.75), V(-9 + index * 1.25, y + 0.12 + tall / 2, 0.8), ({ PORCELAIN, ORANGE, RGB(108, 140, 130) })[index % 3 + 1], "Flat", M.SmoothPlastic)
		end
	end
	local lamp = t.Round(V(3, 0.2, 3), V(-9, CEILING - 0.4, -2.2), WARM, "Glow")
	Brush.light(lamp, 16, 1);
	(lamp:FindFirstChildOfClass("PointLight") :: PointLight).Color = RGB(255, 240, 228) -- whiter, so her hair keeps its colour

	-- The slanted corner, with the menu under a lamp.
	local menu = wall(t, Vector2.new(-4, -6), Vector2.new(0, -2))
	t.Put(V(3.3, 5, 0.2), menu * C(0, 6.6, -0.38), OAK, "Flat", M.Wood)
	addSign(t.Put(V(2.9, 4.6, 0.2), menu * C(0, 6.6, -0.46), BOARD, "Flat", M.Slate), "MENU\nNOODLES\nDUMPLINGS\nRAMEN\nTEA")
	bar(t, (menu * C(0, 10.1, -0.3)).Position, (menu * C(0, 9.9, -1.1)).Position, 0.16, METAL, "Flat", M.Metal)
	t.Round(V(1.5, 0.35, 1.5), menu * C(0, 9.7, -1.1), METAL, "Flat", M.Metal)
	t.Oval(V(0.8, 0.5, 0.8), menu * C(0, 9.45, -1.1), WARM, "Glow")

	-- The door.
	local door = wall(t, Vector2.new(0, -2), Vector2.new(5, -2))
	t.Put(V(4.2, 8.4, 0.3), door * C(0, 4.7, -0.32), METAL, "Flat", M.Metal)
	for _, x in { -0.98, 0.98 } do
		t.Put(V(1.75, 7.7, 0.2), door * C(x, 4.6, -0.42), PANE, "Flat", M.SmoothPlastic)
		t.Round(V(0.16, 1.8, 0.16), door * C(x * 0.25, 4.4, -0.62), Build.Brass, "Flat", M.Metal)
	end
	t.Round(V(3, 0.12, 3), door * C(0, 6.6, -0.54) * A(PI / 2, 0, 0), PORCELAIN, "Flat", M.SmoothPlastic)
	t.Round(V(2.6, 0.14, 2.6), door * C(0, 6.6, -0.57) * A(PI / 2, 0, 0), RGB(176, 58, 48), "Flat", M.SmoothPlastic)
	letters(t, V(2.4, 1, 0.06), door * C(0, 6.6, -0.66), "WELCOME")
	t.Put(V(4.6, 0.5, 1.4), door * C(0, 9.3, -0.6), GREY, "Flat", M.Concrete)

	-- The sheltered corner, with posters.
	wall(t, Vector2.new(5, -2), Vector2.new(5, 3))
	local back = wall(t, Vector2.new(5, 3), Vector2.new(14, 3))
	for index, text in { "SLURP\nLOUDLY", "DON'T\nDROP IT!", "ONE\nMORE CUP" } do
		local at = back * C((index - 2) * 2.8, 6.9, -0.36)
		t.Put(V(2.3, 3.2, 0.14), at, METAL, "Flat", M.Wood)
		addSign(t.Put(V(2, 2.9, 0.14), at * C(0, 0, -0.05), ORANGE, "Flat", M.SmoothPlastic), text)
	end
	Brush.light(t.Put(V(7.6, 0.14, 0.3), back * C(0, 9, -0.6), WARM, "Glow"), 12, 0.9)

	wall(t, Vector2.new(14, 3), Vector2.new(14, 8.6))
	wall(t, Vector2.new(14, 8.6), Vector2.new(-13.9, 8.6))
	local side = wall(t, Vector2.new(-13.9, 8.6), Vector2.new(-13.9, -6))
	for _, x in { -3.6, 2.4 } do
		t.Put(V(4.4, 4.6, 0.3), side * C(x, 6.7, -0.3), METAL, "Flat", M.Metal)
		for _, pane in { -1, 1 } do
			t.Put(V(1.85, 4, 0.2), side * C(x + pane * 1, 6.7, -0.4), PANE, "Flat", M.SmoothPlastic)
		end
	end
	return counter
end

-- The curved wooden front that hangs over the terrace, the ceiling under it, and the floor above.
local function top(t: Tool)
	local high, y = TOP - CEILING + 0.4, (TOP + CEILING) / 2 - 0.2
	local function plank(at: CFrame, wide: number)
		t.Put(V(wide + 0.04, high, 0.5), at, vary(t, OAK), "Solid", M.Wood)
		t.Put(V(wide + 0.06, 0.35, 0.66), at * C(0, -high / 2, 0), DARK_OAK, "Flat", M.Wood)
	end
	local corner = V(RIGHT - ROUND, 0, FRONT + ROUND)
	local straight = corner.X - LEFT
	for index = 1, 14 do
		plank(C(LEFT + (index - 0.5) / 14 * straight, y, FRONT), straight / 14)
	end
	for index = 1, 11 do
		plank(C(corner) * A(0, -(index - 0.5) / 11 * PI / 2, 0) * C(0, y, -ROUND), ROUND * PI / 2 / 11)
	end
	for index = 1, 3 do
		plank(C(RIGHT, y, corner.Z + (index - 0.5) * 3) * A(0, -PI / 2, 0), 3)
	end
	for index = 1, 6 do
		plank(C(LEFT, y, FRONT + (index - 0.5) * 3) * A(0, PI / 2, 0), 3)
	end
	t.Put(V(RIGHT - LEFT, high, 0.4), V(0, y, BACK), vary(t, OAK), "Solid", M.WoodPlanks)

	for _, layer in { { CEILING, OAK, M.WoodPlanks }, { TOP - 0.3, METAL, M.Slate } } :: { any } do
		t.Put(V(straight, 0.4, BACK - FRONT), V((LEFT + corner.X) / 2, layer[1], 0), layer[2], "Solid", layer[3])
		t.Put(V(ROUND, 0.4, BACK - corner.Z), V(RIGHT - ROUND / 2, layer[1] + 0.01, (BACK + corner.Z) / 2), layer[2], "Solid", layer[3])
		t.Round(V(ROUND * 2, 0.4, ROUND * 2), V(corner.X, layer[1] + 0.02, corner.Z), layer[2], "Solid", layer[3])
	end

	addUpperFloor(t, TOP)
end

local function sign(t: Tool)
	local z = FRONT - 0.65
	t.Put(V(16, 6.2, 0.6), V(-5, 14.4, z), BOARD, "Flat", M.Metal)
	t.Put(V(16.4, 0.3, 0.8), V(-5, 11.3, z), OAK, "Flat", M.Wood)
	t.Round(V(8.6, 0.6, 8.6), C(4.6, 15.4, z - 0.03) * A(PI / 2, 0, 0), BOARD, "Flat", M.Metal)
	letters(t, V(13, 5, 0.1), C(-6.2, 15.2, z - 0.3), "LAST DROP")
	letters(t, V(12, 1.9, 0.1), C(-6.2, 12.6, z - 0.3), "NOODLES & TEA CAFE")
	-- A cup that tips over, and its last drop.
	local big = Brush.inside(t, C(3.4, 14, z - 2.2) * A(0, 0, -0.6) * A(0, PI, 0), 1.8)
	cup(big, TEA, 14)
	local drop = { t.Oval(V(1, 1.2, 1), V(7.6, 13.6, z - 2), TEA, "Flat", M.SmoothPlastic), t.Oval(V(0.5, 1.3, 0.5), V(7.6, 14.2, z - 2), TEA, "Flat", M.SmoothPlastic) }
	WorldVfx.float(drop, 0.25, 0)
end

local function terrace(t: Tool)
	t.Put(V(19.5, 2, 21), V(-5.25, FLOOR - 1, -1.5), TERRACOTTA, "Solid", M.Brick)
	t.Put(V(10.5, 2, 10), V(9.75, FLOOR - 1.01, 4), TERRACOTTA, "Solid", M.Brick)
	t.Round(V(21, 2, 21), V(4.5, FLOOR - 1.02, -1.5), TERRACOTTA, "Solid", M.Brick)
	t.Round(V(12.5, 2, 12.5), V(-19, FLOOR - 1.03, -3), TERRACOTTA, "Solid", M.Brick)

	for index, spot in { Vector2.new(-3.5, -7.4), Vector2.new(1.5, -7.2), Vector2.new(6.4, -6), Vector2.new(10.4, -2.8) } do
		cupLamp(t, spot.X, spot.Y, index % 2 == 0)
	end
	local shade = Brush.inside(t, C(-8.95, 0, 0), 1)
	Build.awning(shade, 9.4, 10.4, 3.4, GREY, -9.9)

	-- Planters, at both ends of the hatch and beside the terrace.
	for _, spot in { C(-13.1, FLOOR, -8), C(-4.9, FLOOR, -8), C(13, FLOOR, 1.6), C(-12.6, FLOOR, -11.2) } do
		local pot = Brush.inside(t, spot, 1)
		pot.Put(V(1.9, 1.3, 1.5), V(0, 0.65, 0), vary(t, OAK), "Solid", M.WoodPlanks)
		for index = 1, 4 do
			pot.Leaf(V(1.4, 1.5, 1.2), C(t.Random:NextNumber(-0.5, 0.5), 1.6 + index % 2 * 0.5, t.Random:NextNumber(-0.3, 0.3)) * Brush.spin(t), vary(t, RGB(76, 130, 66)))
		end
	end

	-- The sheltered table, with a customer.
	local corner = Brush.inside(t, C(9.4, FLOOR, -0.4), 1)
	roundTable(corner)
	chair(Brush.inside(corner, C(-3, 0, 0) * A(0, -PI / 2, 0), 1))
	chair(Brush.inside(corner, C(3, 0, 0) * A(0, PI / 2, 0), 1))
	mochi(Brush.inside(corner, C(-2.9, 1.8, 0) * A(0, -PI / 2, 0), 1))
	bowl(Brush.inside(corner, C(-0.9, 2.83, 0), 0.85), RGB(196, 58, 46), RGB(226, 176, 96))

	-- The table under the parasol.
	local out = Brush.inside(t, C(-19, FLOOR, -3), 1)
	roundTable(out)
	chair(Brush.inside(out, A(0, 0.5, 0) * C(0, 0, 3), 1))
	chair(Brush.inside(out, A(0, 0.5 + PI, 0) * C(0, 0, 3), 1))
	cup(Brush.inside(out, C(0.9, 2.83, 0.5), 0.36), COFFEE)
	out.Round(V(0.3, 10, 0.3), V(0, 5, 0), METAL, "Solid", M.Metal)
	Build.cone(out, C(0, 8.7, 0), 11.4, 2.6, GREY)
	out.Round(V(11, 0.16, 11), V(0, 8.72, 0), ORANGE, "Flat", M.SmoothPlastic)
	for index = 1, 20 do
		out.Round(V(1.8, 0.14, 1.8), A(0, index / 20 * 2 * PI, 0) * C(0, 8.55, -5.6) * A(PI / 2, 0, 0), if index % 2 == 0 then PORCELAIN else GREY, "Flat", M.Fabric)
	end

	standingSign(t, C(2.6, FLOOR, -9.4) * A(0, 0.25, 0), 2.6, 4.3, BOARD, OAK, "TODAY\nLUCKY\nRAMEN")
	standingSign(t, C(-1.4, FLOOR, -5.6) * A(0, -0.5, 0), 1.3, 2.6, RGB(240, 196, 60), RGB(240, 196, 60), "SPILLS!")
end

-- The old well stood right in front of the counter and hid it. It moves to the grass beside the cafe.
local WELL_FROM, WELL_TO = V(-10.8, 0, -17.9), V(-32, 0, -7)

local function moveWell(town: Instance, place: CFrame)
	for _, item in town:GetChildren() do
		if item:IsA("Model") and item.Name == "Scenery" and #item:GetDescendants() > CLEAR_MOST then
			local spot = place:PointToObjectSpace(item:GetBoundingBox().Position)
			if (V(spot.X, 0, spot.Z) - WELL_FROM).Magnitude < 3 then
				item:PivotTo(item:GetPivot() + place:VectorToWorldSpace(WELL_TO - WELL_FROM))
				return
			end
		end
	end
end

-- Returns the counter.
function Cafe.build(town: Instance, center: CFrame): BasePart
	local place = center * C(X, 0, -FORWARD) * A(0, math.rad(TURN), 0)
	for _, item in town:GetChildren() do
		if item:IsA("Model") and item.Name == "Scenery" and #item:GetDescendants() <= CLEAR_MOST then
			local spot = place:PointToObjectSpace(item:GetBoundingBox().Position)
			if spot.X > CLEAR_FROM.X and spot.X < CLEAR_TO.X and spot.Z > CLEAR_FROM.Y and spot.Z < CLEAR_TO.Y then
				item:Destroy()
			end
		end
	end

	moveWell(town, place)

	local model = Instance.new("Model")
	model.Name = "Cafe"
	local t = Brush.tool(model, place, 1, Random.new(SEED), true)
	terrace(t)
	local counter = walls(t)
	top(t)
	sign(t)
	food(t)

	addBarista(model, place * C(-9, 5.05, -3.9))
	t.Put(V(3.4, 1.55, 2.4), V(-9, 1.275, -3.7), DARK_OAK, "Solid", M.Wood)

	local steam = t.Put(V(6, 0.4, 0.8), V(-9, 5.7, -6.6), PORCELAIN, "Flat", M.SmoothPlastic)
	steam.Transparency = 1
	WorldVfx.emit(steam, { Texture = WorldVfx.Smoke, Color = Color3.new(1, 1, 1), Size = 0.7, Grow = 2, Rate = 3, Life = 2.2, Speed = 1.3, Fade = 0.78 })
	model.Parent = town
	return counter
end

return Cafe
