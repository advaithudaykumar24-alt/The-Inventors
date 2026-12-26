--!strict
-- How the things on the routes of the Ninja Village look: bridges, railings, crates, painted walls, bamboo
-- poles, ropes, drums and seal boards. Flat, bright colours with dark wood, like Crisp1237's houses.
--
-- Nothing here is solid. VillageRoofs puts the simple shapes that players touch in the same places. Whatever
-- is only for decoration goes in the folder World, which Client/LowGraphics hides.
--
-- Only things that start a move glow in the colour CHAKRA, so players learn to look for it.

local V, C, A = Vector3.new, CFrame.new, CFrame.Angles
local PI = math.pi
local rgb = Color3.fromRGB

local INK, WOOD, PALE = rgb(52, 38, 40), rgb(140, 92, 60), rgb(186, 134, 86)
local BAMBOO, NODE = rgb(190, 168, 92), rgb(142, 116, 58)
local RED, DEEP = rgb(196, 54, 46), rgb(132, 36, 40)
local CREAM, ROPE = rgb(236, 220, 186), rgb(208, 184, 132)
local INDIGO, TEAL, GOLD = rgb(44, 62, 128), rgb(34, 126, 128), rgb(240, 184, 66)
local LANTERN = rgb(255, 118, 58)
local CHAKRA = rgb(84, 214, 255)

local PAINTS = { { INDIGO, CREAM }, { TEAL, CREAM }, { DEEP, GOLD } } -- a wall, and what is painted on it
local CLOTHS = { RED, CREAM, INDIGO, GOLD }

local TO_STREET = 38 -- studs that posts go down. The street is lower, but nobody can see that

type Kind = "Glow" | "Extra" | "ExtraGlow"
export type Tool = {
	Box: (size: Vector3, at: CFrame, color: Color3, kind: Kind?) -> Part,
	Tube: (thick: number, long: number, at: CFrame, color: Color3, kind: Kind?) -> Part, -- along Y
	Disc: (wide: number, thick: number, at: CFrame, color: Color3, kind: Kind?) -> Part, -- facing X
	Ball: (size: number, at: CFrame, color: Color3, kind: Kind?) -> Part,
}

local Look = {}

-- base is where 0 is. Players come from +Z and go to -Z.
function Look.tool(parent: Instance, extras: Instance, base: CFrame): Tool
	local function make(shape: Enum.PartType, size: Vector3, at: CFrame, color: Color3, kind: Kind?): Part
		local part = Instance.new("Part")
		part.Name = "Look"
		part.Shape = shape
		part.Anchored = true
		part.CanCollide, part.CanQuery, part.CanTouch = false, false, false
		part.Material = if kind == "Glow" or kind == "ExtraGlow" then Enum.Material.Neon else Enum.Material.SmoothPlastic
		part.CastShadow = kind == nil and math.max(size.X, size.Y, size.Z) > 5
		part.Color = color
		part.Size = size
		part.CFrame = base * at
		part.Parent = if kind == "Extra" or kind == "ExtraGlow" then extras else parent
		return part
	end
	return {
		Box = function(size, at, color, kind)
			return make(Enum.PartType.Block, size, at, color, kind)
		end,
		Tube = function(thick, long, at, color, kind)
			return make(Enum.PartType.Cylinder, V(long, thick, thick), at * A(0, 0, PI / 2), color, kind)
		end,
		Disc = function(wide, thick, at, color, kind)
			return make(Enum.PartType.Cylinder, V(thick, wide, wide), at, color, kind)
		end,
		Ball = function(size, at, color, kind)
			return make(Enum.PartType.Ball, Vector3.one * size, at, color, kind)
		end,
	}
end

-- A bamboo post that stands on low and goes up to high.
local function bamboo(t: Tool, x: number, z: number, low: number, high: number, thick: number, kind: Kind?)
	t.Tube(thick, high - low, C(x, (low + high) / 2, z), BAMBOO, kind)
	local count = math.clamp(math.floor((high - low) / 7), 1, 4)
	for node = 1, count do
		t.Tube(thick + 0.12, 0.22, C(x, high - node * 5.5, z), NODE, "Extra")
	end
end

local function lantern(t: Tool, at: CFrame)
	t.Tube(1.25, 1.35, at, LANTERN, "ExtraGlow")
	t.Tube(0.8, 1.75, at, INK, "Extra")
end

-- An arrow that lies flat and points along -Z.
local function arrow(t: Tool, at: CFrame, wide: number)
	for side = -1, 1, 2 do
		t.Box(V(wide * 0.15, 0.08, wide * 0.68), at * C(side * wide * 0.22, 0, 0) * A(0, side * 0.82, 0), CHAKRA, "Glow")
	end
end

-- Between two houses of an alley. 0 is the middle of its first edge.
function Look.bridge(t: Tool, wide: number, long: number)
	local count = math.max(4, math.round(long / 1.9))
	local each = long / count
	for index = 1, count do
		t.Box(V(wide - 0.7, 0.44, each - 0.13), C(0, -0.21, -(index - 0.5) * each), if index % 2 == 0 then PALE else PALE:Lerp(WOOD, 0.35))
	end
	for side = -1, 1, 2 do
		t.Box(V(0.6, 0.95, long + 0.5), C(side * (wide / 2 - 0.3), -0.34, -long / 2), INK)
		for _, share in { 0.16, 0.84 } do
			t.Box(V(0.5, 5.4, 0.5), C(side * (wide / 2 - 1.5), -2.4, -long * share) * A(0, 0, side * 0.72), INK, "Extra")
		end
		-- A lantern on a hook in the wall.
		t.Box(V(0.9, 0.22, 0.22), C(side * (wide / 2 - 0.4), 5.6, -long * 0.5), INK, "Extra")
		lantern(t, C(side * (wide / 2 - 0.75), 4.5, -long * 0.5))
	end
end

-- A narrow plank on a bamboo scaffold. 0 is the middle of its first edge.
function Look.plank(t: Tool, wide: number, long: number)
	local each = wide / 3
	for index = -1, 1 do
		t.Box(V(each - 0.08, 0.4, long + (index % 2) * 0.5), C(index * each, -0.2, -long / 2), if index == 0 then PALE else PALE:Lerp(WOOD, 0.4))
	end
	for index, share in { 0.08, 0.36, 0.64, 0.92 } do
		t.Tube(0.42, wide + 1.8, C(0, -0.62, -long * share) * A(0, 0, PI / 2), BAMBOO)
		if index == 2 or index == 3 then
			for side = -1, 1, 2 do
				bamboo(t, side * (wide / 2 + 0.55), -long * share, -TO_STREET, 0.7, 0.55)
			end
		end
	end
	for side = -1, 1, 2 do
		t.Tube(0.34, long * 0.5, C(side * (wide / 2 + 0.55), -7, -long / 2) * A(PI / 2 - 0.9, 0, 0), BAMBOO, "Extra")
	end
end

-- A red railing across a roof. 0 is on the roof, in its middle.
function Look.fence(t: Tool, wide: number, high: number)
	t.Tube(0.62, wide, C(0, high - 0.31, 0) * A(0, 0, PI / 2), RED)
	t.Tube(0.36, wide, C(0, high * 0.42, 0) * A(0, 0, PI / 2), DEEP)
	local count = math.round(wide / 1.9)
	for index = 0, count do
		local isEnd = index == 0 or index == count
		t.Tube(if isEnd then 0.8 else 0.32, high - (if isEnd then -0.15 else 0.4), C((index / count - 0.5) * (wide - 0.5), high / 2, 0), if isEnd then INK else DEEP)
	end
end

-- Crates, or a water tank. 0 is on the roof, in its middle.
function Look.block(t: Tool, size: Vector3, index: number)
	local x, high, z = size.X, size.Y, size.Z
	if index % 3 == 0 then
		t.Box(V(x - 0.3, high - 0.4, z - 0.3), C(0, (high - 0.4) / 2, 0), rgb(98, 120, 136))
		t.Box(V(x, 0.4, z), C(0, high - 0.2, 0), INK)
		t.Box(V(x - 0.1, 0.35, z - 0.1), C(0, high * 0.35, 0), INK)
		t.Tube(1.1, 0.5, C(x * 0.22, high + 0.15, 0), RED, "Extra")
		return
	end
	local color = if index % 2 == 0 then PALE else rgb(170, 108, 72)
	t.Box(V(x - 0.25, high - 0.25, z - 0.25), C(0, high / 2, 0), color)
	for sideX = -1, 1, 2 do
		for sideZ = -1, 1, 2 do
			t.Box(V(0.5, high, 0.5), C(sideX * (x / 2 - 0.25), high / 2, sideZ * (z / 2 - 0.25)), INK)
		end
		t.Box(V(0.5, 0.5, z), C(sideX * (x / 2 - 0.25), high - 0.25, 0), INK)
		t.Box(V(x, 0.5, 0.5), C(0, high - 0.25, sideX * (z / 2 - 0.25)), INK)
	end
	t.Box(V(0.1, high * 1.35, 0.4), C(0, high / 2, z / 2 - 0.05) * A(0, PI / 2, 0) * A(0.9, 0, 0), INK, "Extra")
	t.Disc(1.7, 0.1, C(0, high / 2, z / 2 - 0.04) * A(0, PI / 2, 0), RED, "Extra")
end

-- A red beam across a roof, to slide under. 0 is on the roof. above is how high it is, and thick how thick.
function Look.beam(t: Tool, wide: number, above: number, thick: number)
	t.Box(V(wide, thick - 0.25, 1), C(0, above + (thick - 0.25) / 2, 0), RED)
	t.Box(V(wide + 1, 0.25, 1.5), C(0, above + thick - 0.125, 0), INK)
	for side = -1, 1, 2 do
		t.Tube(0.85, above, C(side * (wide / 2 - 0.6), above / 2, 0), DEEP)
		t.Tube(1.15, 0.5, C(side * (wide / 2 - 0.6), 0.25, 0), INK)
	end
	-- Short curtains, like at the door of a shop.
	local count = 6
	local each = (wide - 2.6) / count
	for index = 1, count do
		t.Box(V(each - 0.14, 1, 0.08), C((index - 0.5 - count / 2) * each, above - 0.5, 0.2), if index % 2 == 0 then INDIGO else CREAM, "Extra")
	end
end

-- A painted wall to run along. 0 is at its first end, as high as the roofs. The wall reaches from low to high,
-- and players run on the side that faces -X * side. Without isOnHouse it stands on bamboo poles.
function Look.panel(t: Tool, long: number, low: number, high: number, thick: number, side: number, index: number, isOnHouse: boolean)
	local paint = PAINTS[index % #PAINTS + 1]
	local tall, middle = high - low, (high + low) / 2
	local face = -side * thick / 2
	t.Box(V(0.4, tall, long), C(face + side * 0.2, middle, -long / 2), paint[1])
	for _, y in { low + 0.35, high - 0.35 } do
		t.Box(V(0.9, 0.8, long + 0.5), C(face + side * 0.36, y, -long / 2), INK)
	end
	for finish = 0, 1 do
		t.Box(V(0.9, tall, 0.8), C(face + side * 0.36, middle, -long * finish), INK)
	end
	-- Waves along the foot, wind above them, and a sun.
	local function disc(wide: number, y: number, z: number, layer: number, color: Color3)
		t.Disc(wide, 0.1, C(face - side * (0.01 * layer - 0.02), y, z), color, "Extra")
	end
	local waves = math.max(3, math.round(long / 6))
	for wave = 1, waves do
		local z = -(wave - 0.5) * long / waves
		for ring = 0, 3 do
			disc(8 - ring * 2, low + 4.6, z, ring + 1, paint[ring % 2 == 0 and 2 or 1])
		end
	end
	disc(7, high - 5, -long * 0.78, 1, if paint[1] == DEEP then CREAM else RED)
	for line = 1, 3 do
		t.Box(V(0.08, 0.4, long * 0.3), C(face - side * 0.02, high - 1.8 - line * 1.5, -long * (0.2 + line * 0.06)), paint[2], "Extra")
	end
	-- Arrows where players run: up, and down again.
	local count = math.max(2, math.round(long / 7))
	for index2 = 1, count do
		local share = (index2 - 0.5) / count
		arrow(t, C(face - side * 0.06, 4 + 5 * math.sin(share * PI), -share * long) * A(0, 0, side * PI / 2), 2.6)
	end
	if not isOnHouse then
		for _, share in { 0.1, 0.5, 0.9 } do
			bamboo(t, side * 0.35, -long * share, -TO_STREET, high + 1, 0.8)
		end
		for _, y in { low - 2, low + 10 } do
			t.Tube(0.5, long + 2, C(side * 0.9, y, -long / 2) * A(PI / 2, 0, 0), BAMBOO, "Extra")
		end
	end
end

-- A bamboo pole to swing on. 0 is its middle. In an alley it sits in the walls.
function Look.bar(t: Tool, wide: number, isInAlley: boolean)
	t.Tube(0.5, if isInAlley then wide + 1.2 else wide + 1.6, C() * A(0, 0, PI / 2), BAMBOO)
	for side = -1, 1, 2 do
		t.Tube(0.74, 0.3, C(side * 1.7, 0, 0) * A(0, 0, PI / 2), CHAKRA, "Glow")
		t.Tube(0.66, 1.1, C(side * (wide / 2 - 0.8), 0, 0) * A(0, 0, PI / 2), RED)
		t.Box(V(0.5, 1.5, 0.08), C(side * (wide / 2 - 0.8), -0.9, 0) * A(0.15, 0, side * 0.12), RED, "Extra")
		if not isInAlley then
			bamboo(t, side * (wide / 2 + 0.25), 0, -TO_STREET, 1.6, 0.75)
		end
	end
end

-- A rope to slide down, from 0 to way. above is how high it is over both roofs.
function Look.line(t: Tool, way: Vector3, above: number)
	local along = CFrame.lookAt(Vector3.zero, way)
	local long = way.Magnitude
	for ring = 1, 5 do
		t.Tube(0.62, 0.35, along * C(0, 0, -long * ring / 6) * A(PI / 2, 0, 0), CHAKRA, "Glow")
	end
	local flags = math.round(long / 3)
	for flag = 1, flags do
		t.Box(V(0.07, 1.05, 1.05), along * C(0, -0.62, -long * (flag - 0.5) / flags) * A(PI / 4, 0, 0), CLOTHS[flag % #CLOTHS + 1], "Extra")
	end
	-- A gate at both ends. The one at the end is higher, because players let go upwards there.
	for finish = 0, 1 do
		local y, z = way.Y * finish, if finish == 0 then 1.2 else way.Z - 0.7
		local over = 1.3 + finish * 6
		for side = -1, 1, 2 do
			t.Tube(0.8, above + over, C(side * 3.7, y + (over - above) / 2, z), RED)
		end
		t.Box(V(9.4, 0.6, 0.9), C(0, y + over, z), RED)
		t.Box(V(10.2, 0.35, 1.2), C(0, y + over + 0.45, z), INK)
		t.Box(V(0.2, over, 0.2), C(0, y + over / 2, z), ROPE, "Extra")
	end
end

-- A drum. 0 is the middle of its skin. With floats it stands on its own legs, and otherwise on a roof.
function Look.pad(t: Tool, wide: number, thick: number, floats: boolean)
	local high = if floats then 3.4 else thick
	t.Tube(wide, high, C(0, -high / 2 - 0.06, 0), DEEP)
	t.Tube(wide - 0.5, 0.12, C(0, -0.05, 0), CREAM)
	t.Tube(wide * 0.72, 0.12, C(0, -0.03, 0), CHAKRA, "Glow")
	t.Tube(wide * 0.6, 0.12, C(0, -0.01, 0), CREAM)
	t.Tube(wide * 0.24, 0.12, C(0, 0.01, 0), RED)
	if floats then
		t.Tube(wide + 0.5, 1.5, C(0, -1.8, 0), RED)
		for _, y in { -0.4, -3.2 } do
			t.Tube(wide + 0.25, 0.4, C(0, y, 0), INK)
		end
		for index = 1, 3 do
			local turn = A(0, index * PI * 2 / 3 + PI / 6, 0)
			t.Tube(0.7, TO_STREET, turn * C(0, -TO_STREET / 2 - 3, wide * 0.4) * A(-0.05, 0, 0), BAMBOO)
		end
	end
	for index = 1, 10 do
		t.Ball(0.42, A(0, index * PI / 5, 0) * C(0, -0.45, wide / 2 + 0.05), GOLD, "Extra")
	end
end

-- The round boards for the quick time event. 0 is on the first roof. rim is how high the houses beside it are.
function Look.seals(t: Tool, spots: { Vector3 }, rim: number)
	for index, spot in spots do
		local side = math.sign(spot.X)
		local at = C(spot.X + side * 1.2, spot.Y - 0.8, -spot.Z)
		t.Box(V(0.3, 5.4, 4.8), at * C(side * 0.3, 0, 0), WOOD)
		t.Disc(4.7, 0.3, at * C(side * 0.05, 0, 0), CHAKRA, "Glow")
		t.Disc(4, 0.3, at, CREAM)
		t.Disc(3.1, 0.3, at * C(-side * 0.02, 0, 0), INK)
		t.Disc(2.6, 0.3, at * C(-side * 0.04, 0, 0), if index % 2 == 0 then GOLD else CREAM)
		for stroke = 1, 3 do
			t.Box(V(0.3, 0.32, 1.7 - stroke * 0.28), at * C(-side * 0.06, 0.62 * (2 - stroke), 0) * A((index + stroke) % 3 * 0.5 - 0.5, 0, 0), INK, "Extra")
		end
		if spot.Y + 1.6 > rim then
			bamboo(t, spot.X + side * 1.9, -spot.Z, rim - 14, spot.Y + 2.6, 0.7)
		end
	end
end

-- Arrows on a roof that point at the next move. 0 is their middle.
-- A shrine gate at the edge of a gorge. The ring in it is what shoots players across.
function Look.gate(t: Tool, wide: number)
	local half, high = wide / 2 - 1, 15
	for side = -1, 1, 2 do
		t.Tube(1.7, high + 1, C(side * half, (high - 1) / 2, 0) * A(0, 0, side * 0.045), RED)
		t.Tube(2.5, 1.6, C(side * (half + 0.3), 0.7, 0), INK)
		t.Box(V(1.1, 0.9, 5), C(side * (half + 0.2), 3.2, 0), DEEP, "Extra")
		-- The ends of the top beam bend up.
		t.Box(V(5, 1.5, 2.6), C(side * (half + 1), high + 0.75, 0) * A(0, 0, side * 0.2), INK)
		lantern(t, C(side * (half - 2.2), high - 4.6, 0))
	end
	t.Box(V(wide - 2, 1.5, 2.6), C(0, high + 0.4, 0), INK)
	t.Box(V(wide - 1, 1, 1.8), C(0, high - 0.8, 0), RED)
	t.Box(V(wide + 0.5, 1.1, 1.4), C(0, high - 3.4, 0), RED)
	t.Box(V(3, 3.2, 0.5), C(0, high - 2.2, 0.9), INK)
	t.Box(V(2.3, 2.5, 0.5), C(0, high - 2.2, 1.05), GOLD)
	for index = -2, 2 do -- strips of paper on a rope
		t.Box(V(0.9, 1.8, 0.12), C(index * 2.3, high - 4.9, 0.4) * A(0, 0, index * 0.07), CREAM, "Extra")
	end
	-- A long glowing board that points over the drop.
	t.Box(V(wide * 0.62, 0.35, 5.6), C(0, 0.12, 0.4), WOOD)
	for side = -1, 1, 2 do
		t.Box(V(0.45, 0.4, 5.6), C(side * wide * 0.31, 0.18, 0.4), CHAKRA, "Glow")
	end
	for index = 0, 2 do
		arrow(t, C(0, 0.34, 2.2 - index * 1.8), wide * 0.4)
	end
end

-- Where players land.
function Look.target(t: Tool)
	for index, look in { { 9, CHAKRA, "Glow" }, { 8.2, CREAM, nil }, { 6, INDIGO, nil }, { 3.4, CREAM, nil }, { 2.2, RED, nil } } :: { { any } } do
		t.Tube(look[1], 0.1, C(0, index * 0.02, 0), look[2], look[3])
	end
end

function Look.mark(t: Tool, wide: number, long: number)
	for index = -1, 1 do
		arrow(t, C(0, 0.05, -index * long * 0.34), wide * 0.62)
	end
end

-- A steep tiled roof. 0 is the middle of its upper edge.
function Look.slope(t: Tool, wide: number, long: number, fall: number, index: number)
	local slanted = math.sqrt(long * long + fall * fall)
	local at = A(-math.atan2(fall, long), 0, 0)
	local rows = 9
	local color = if index % 2 == 0 then rgb(58, 92, 170) else rgb(196, 76, 52)
	for row = 1, rows do
		t.Box(V(wide + 0.4, 0.5, slanted / rows - 0.14), at * C(0, -0.2, -(row - 0.5) * slanted / rows), if row % 2 == 0 then color else color:Lerp(INK, 0.18))
	end
	for side = -1, 1, 2 do
		t.Box(V(0.7, 1.1, slanted + 0.8), at * C(side * (wide / 2 + 0.1), -0.32, -slanted / 2), INK)
	end
end

-- A lantern on a post, beside the way between two routes. 0 is on the roof.
function Look.lamp(t: Tool)
	t.Tube(0.5, 6, C(0, 3, 0), INK)
	t.Box(V(2.6, 0.35, 0.35), C(0, 5.8, 0), INK, "Extra")
	for side = -1, 1, 2 do
		lantern(t, C(side * 1.1, 4.7, 0))
	end
end

-- Small things at the edge of a flat roof. 0 is on the roof.
function Look.thing(t: Tool, index: number)
	local kind = index % 4
	if kind == 0 then -- a small tree in a pot
		t.Tube(1.5, 1, C(0, 0.5, 0), rgb(168, 84, 58), "Extra")
		t.Tube(0.3, 1.4, C(0, 1.5, 0), WOOD, "Extra")
		t.Ball(1.9, C(0, 2.6, 0), rgb(92, 150, 74), "Extra")
	elseif kind == 1 then -- a flag
		t.Tube(0.3, 7, C(0, 3.5, 0), BAMBOO, "Extra")
		t.Box(V(0.08, 4.4, 1.5), C(0, 4.5, -0.85), CLOTHS[index % #CLOTHS + 1], "Extra")
		t.Disc(0.9, 0.12, C(0, 5.4, -0.85), CREAM, "Extra")
	elseif kind == 2 then -- a bucket and a small box
		t.Tube(1.1, 1, C(0, 0.5, 0.5), PALE, "Extra")
		t.Box(V(1.2, 0.8, 1.2), C(0, 0.4, -0.9), WOOD, "Extra")
	else
		lantern(t, C(0, 0.75, 0))
	end
end

return Look
