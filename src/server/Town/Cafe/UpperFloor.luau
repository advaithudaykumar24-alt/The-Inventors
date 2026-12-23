--!strict
-- The cafe's upper floor: pale bricks that follow the same round corner as the wooden front below,
-- tall windows with dark frames, and a flat roof with an edge, plants and a chimney.

local Brush = require(script.Parent.Parent.Parent.Decorations.Brush)
local WorldVfx = require(script.Parent.Parent.Parent.WorldVfx)

local V, C, A, RGB = Vector3.new, CFrame.new, CFrame.Angles, Color3.fromRGB
local PI = math.pi
local M = Enum.Material
local vary = Brush.vary

local LEFT, RIGHT, FRONT, BACK, ROUND = -14.5, 14.5, -9, 9, 9 -- the same as in Cafe
local WALL_IN = 0.55 -- how far the bricks stand back from the wood
local HIGH = 7
local ARC = 10 -- pieces in the round corner

local BRICK, CONCRETE, METAL, WARM = RGB(208, 202, 190), RGB(172, 168, 162), RGB(52, 54, 62), RGB(255, 190, 110)
local PANE, DUSK = RGB(255, 216, 156), RGB(120, 128, 156)

-- A strip all the way round the building, inset from the edge of the wood.
local function strip(t: Brush.Tool, inset: number, y: number, high: number, thick: number, color: Color3, kind: string, material: Enum.Material)
	local left, right, front, back, radius = LEFT + inset, RIGHT - inset, FRONT + inset, BACK - inset, ROUND - inset
	local corner = V(RIGHT - ROUND, y, FRONT + ROUND)
	t.Put(V(corner.X - left, high, thick), V((corner.X + left) / 2, y, front), color, kind, material)
	local wide = 2 * radius * math.tan(PI / 4 / ARC) + thick * 0.16
	for index = 1, ARC do
		t.Put(V(wide, high, thick), C(corner) * A(0, -(index - 0.5) / ARC * PI / 2, 0) * C(0, 0, -radius), color, kind, material)
	end
	t.Put(V(thick, high, back - corner.Z), V(right, y, (back + corner.Z) / 2), color, kind, material)
	t.Put(V(thick, high, back - front), V(left, y, (back + front) / 2), color, kind, material)
	t.Put(V(right - left, high, thick), V((left + right) / 2, y, back), color, kind, material)
end

-- at is on the wall, facing out along -Z.
local function window(t: Brush.Tool, at: CFrame, isLit: boolean)
	t.Put(V(3, 4.4, 0.3), at * C(0, 0, -0.35), METAL, "Flat", M.Metal)
	for _, x in { -1, 1 } do
		t.Put(V(1.26, 1, 0.16), at * C(x * 0.69, 1.55, -0.48), if isLit then PANE else DUSK, "Flat", M.SmoothPlastic)
		t.Put(V(1.26, 2.8, 0.16), at * C(x * 0.69, -0.5, -0.48), if isLit then PANE else DUSK, "Flat", M.SmoothPlastic)
	end
	t.Put(V(3.6, 0.35, 0.9), at * C(0, -2.35, -0.5), CONCRETE, "Flat", M.Concrete)
	t.Put(V(3.6, 0.5, 0.6), at * C(0, 2.4, -0.4), CONCRETE, "Flat", M.Concrete)
end

-- bottom is the top of the wooden front.
return function(t: Brush.Tool, bottom: number)
	local roof = bottom + HIGH
	strip(t, 0.05, bottom + 0.12, 0.4, 0.9, METAL, "Flat", M.Metal)
	strip(t, WALL_IN, bottom + HIGH / 2, HIGH, 0.6, BRICK, "Solid", M.Brick)
	strip(t, 0.3, roof - 0.3, 0.6, 1.1, CONCRETE, "Flat", M.Concrete)
	strip(t, 0, roof + 0.25, 0.55, 1.3, CONCRETE, "Flat", M.Concrete)
	strip(t, -0.05, roof + 0.62, 0.22, 1.5, METAL, "Flat", M.Metal)

	-- The roof itself.
	local corner = V(RIGHT - ROUND, roof, FRONT + ROUND)
	local inner = ROUND - WALL_IN
	t.Put(V(corner.X - LEFT - WALL_IN, 0.4, BACK - FRONT - WALL_IN * 2), V((corner.X + LEFT + WALL_IN) / 2, roof - 0.1, 0), METAL, "Solid", M.Slate)
	t.Put(V(inner, 0.4, inner), V(corner.X + inner / 2, roof - 0.11, inner / 2), METAL, "Solid", M.Slate)
	t.Round(V(inner * 2, 0.4, inner * 2), V(corner.X, roof - 0.12, corner.Z), METAL, "Solid", M.Slate)

	local y = bottom + 3.5
	for index, x in { -11.6, -7.4, -3.2, 1 } do
		window(t, C(x, y, FRONT + WALL_IN), index ~= 2)
	end
	for index, turn in { 27, 63 } do
		window(t, C(corner.X, y, corner.Z) * A(0, -math.rad(turn), 0) * C(0, 0, -inner + 0.08), index == 1)
	end
	window(t, C(RIGHT - WALL_IN, y, 4.4) * A(0, -PI / 2, 0), true)
	for index, z in { -5, 0, 5 } do
		window(t, C(LEFT + WALL_IN, y, z) * A(0, PI / 2, 0), index ~= 3)
	end
	for index, x in { -9, -3, 3, 9 } do
		window(t, C(x, y, BACK - WALL_IN) * A(0, PI, 0), index % 2 == 0)
	end

	-- Lamps along the edge, above the sign and round the corner.
	for index = 0, 5 do
		t.Oval(V(0.42, 0.42, 0.42), V(LEFT + 1 + index * 3.6, roof - 0.85, FRONT - 0.15), WARM, "Glow")
	end
	for index = 1, 4 do
		local at = C(corner.X, roof - 0.85, corner.Z) * A(0, -index / 4 * PI / 2 + 0.15, 0) * C(0, 0, -ROUND - 0.15)
		t.Oval(V(0.42, 0.42, 0.42), at, WARM, "Glow")
	end

	-- Plants that hang over the edge, and a chimney.
	for _, x in { -12.5, -11.4, -10.2, -1.2, 0, 1.2 } do
		local size = t.Random:NextNumber(1.3, 1.9)
		t.Leaf(V(size * 1.2, size, size), C(x, roof + 1.1, FRONT + 0.5) * Brush.spin(t), vary(t, RGB(82, 134, 70)))
	end
	t.Round(V(1.5, 3.4, 1.5), V(-7, roof + 1.7, 4), METAL, nil, M.Metal)
	t.Round(V(2.1, 0.35, 2.1), V(-7, roof + 3.6, 4), METAL, nil, M.Metal)
	local smoke = t.Put(V(0.6, 0.3, 0.6), V(-7, roof + 4, 4), METAL, "Flat", M.SmoothPlastic)
	smoke.Transparency = 1
	WorldVfx.emit(smoke, { Texture = WorldVfx.Smoke, Color = Color3.new(1, 1, 1), Size = 1.1, Grow = 2.4, Rate = 2, Life = 3.5, Speed = 2, Fade = 0.75 })
end
