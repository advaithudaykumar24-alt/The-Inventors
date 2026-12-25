--!strict
-- What the looks of the rooftop worlds share. Everything here is drawn around parts that Pieces made, and
-- never blocks anyone.

local Brush = require(script.Parent.Parent.Decorations.Brush)

type Tool = Brush.Tool

-- How a world looks. Every function draws around a solid part that already stands there. The middle of its top is
-- at 0, players come from +Z and go to -Z, and size is the part's.
export type Look = {
	Walls: { Color3 }, -- the sides of the houses, which take turns
	WallMaterial: Enum.Material,
	Tall: number, -- how far down the houses are solid. Players who are lower have fallen
	Sign: Color3, -- on everything that starts a move, and on nothing else: bars, lines, pads and arrows
	-- kind is Roof, Hub or Plank
	Roof: (t: Tool, size: Vector3, index: number, kind: string) -> (),
	Slope: (t: Tool, size: Vector3, index: number) -> (), -- 0 is the middle of it, at the height of its lower end
	Fence: (t: Tool, size: Vector3, index: number) -> (),
	Block: (t: Tool, size: Vector3, index: number) -> (),
	Beam: (t: Tool, size: Vector3, index: number, above: number) -> (), -- above: how high it is over the roof
	Panel: (t: Tool, size: Vector3, index: number, side: number, roof: number) -> (), -- players run on the side that faces -X * side. roof is how high the roofs beside it are, from its top
	Bar: (t: Tool, long: number, index: number, down: number) -> (), -- down: how far it is to the ground
	Line: (t: Tool, way: Vector3, index: number, above: number) -> (), -- it starts at 0. above: over both roofs
	Pad: (t: Tool, size: Vector3, index: number, down: number?) -> (), -- down: to the ground, for one in the air
}

local V, C, A = Vector3.new, CFrame.new, CFrame.Angles
local PI = math.pi
local M = Enum.Material

local Draw = {}

-- A light edge around the top, so players see from far away where a roof ends.
function Draw.rim(t: Tool, size: Vector3, color: Color3, material: Enum.Material?, thick: number?)
	local wide = thick or 0.5
	local kind = if material then "Flat" else "Glow"
	for side = -1, 1, 2 do
		t.Put(V(wide, wide, size.Z + wide), V(side * size.X / 2, 0.05 - wide / 2, 0), color, kind, material)
		t.Put(V(size.X + wide, wide, wide), V(0, 0.05 - wide / 2, side * size.Z / 2), color, kind, material)
	end
end

-- Strips across a roof, such as boards or rows of tiles. They are paper thin.
function Draw.rows(t: Tool, size: Vector3, long: number, color: Color3, material: Enum.Material, gap: number?)
	local count = math.clamp(math.round(size.Z / long), 1, 9)
	local each = size.Z / count
	for row = 1, count do
		t.Put(V(size.X - 0.3, 0.06, each - (gap or 0.14)), V(0, 0.02, (row - 0.5) * each - size.Z / 2), Brush.vary(t, color), "Flat", material)
	end
end

-- A frame round a house, at this height.
function Draw.belt(t: Tool, size: Vector3, y: number, high: number, out: number, color: Color3, material: Enum.Material, tilt: number?): Part
	return t.Put(V(size.X + out * 2, high, size.Z + out * 2), C(0, y, 0) * A(0, 0, tilt or 0), color, nil, material)
end

-- A window that goes right through a house, so one piece shows on both sides. at is its middle, and deep is how
-- deep the house is there, along Z.
function Draw.window(t: Tool, at: CFrame, wide: number, high: number, deep: number, light: Color3, frame: Color3, hasCross: boolean?)
	t.Put(V(wide, high, deep + 0.14), at, light, "Glow")
	t.Put(V(wide + 0.8, 0.36, deep + 0.9), at * C(0, -high / 2 - 0.12, 0), frame, "Flat", M.Wood)
	if hasCross then
		t.Put(V(0.2, high, deep + 0.3), at, frame, "Flat", M.Wood)
	end
end

-- An arrow that lies flat and points along -Z.
function Draw.arrow(t: Tool, at: CFrame, wide: number, color: Color3, kind: string?)
	for side = -1, 1, 2 do
		t.Put(V(wide * 0.13, 0.1, wide * 0.66), at * C(side * wide * 0.23, 0, 0) * A(0, side * 0.85, 0), color, kind or "Glow")
	end
end

-- Arrows along a wall, on the side where players run. x is where that side is, and y how high they run.
function Draw.runway(t: Tool, x: number, y: number, long: number, side: number, wide: number, color: Color3)
	local count = math.max(2, math.round(long / 5.5))
	for index = 1, count do
		local z = long / 2 - (index - 0.5) * long / count
		Draw.arrow(t, C(x - side * 0.08, y, z) * A(0, 0, side * PI / 2), wide, color)
	end
end

-- A thin round post that stands on y and goes up to top.
function Draw.post(t: Tool, x: number, z: number, y: number, top: number, thick: number, color: Color3, material: Enum.Material): Part
	return t.Round(V(thick, top - y, thick), C(x, (y + top) / 2, z), color, nil, material)
end

-- The gates at both ends of a line. The one at its end is higher, because players let go upwards there.
function Draw.gates(t: Tool, way: Vector3, above: number, post: (x: number, z: number, low: number, high: number) -> (), beam: (at: CFrame) -> (), rope: Color3, sign: Color3)
	for finish = 0, 1 do
		local z = if finish == 0 then 1.4 else way.Z - 0.6
		local y, over = way.Y * finish, 1.2 + finish * 6
		for side = -1, 1, 2 do
			post(side * 3.6, z, y - above - finish * 0.5, y + over + 0.4)
			Brush.bar(t, V(side * 2.6 * finish, y + over, z), V(0, y, z), 0.24, rope, "Flat", M.Fabric)
		end
		beam(C(0, y + over, z))
		t.Oval(V(1, 1, 0.5), V(0, y + 0.1, z), sign, "Glow")
	end
end

-- Points along a slope, from its top (0) to its foot (1). size is the slope's, and at is on its surface.
function Draw.onSlope(size: Vector3): (CFrame, number)
	return C(0, size.Y / 2, 0) * A(-math.atan(size.Y / size.Z), 0, 0), math.sqrt(size.Y * size.Y + size.Z * size.Z)
end

return Draw
