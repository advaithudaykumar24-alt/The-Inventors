--!strict
-- Giant rusty chains, for the ruined world around the town. A link is a ring of eight round bars, and
-- every other link is turned a quarter, so they hook into each other.
--
-- Ruins decides where they go. Points are in the same space as the tool that draws them.

local Brush = require(script.Parent.Parent.Decorations.Brush)

type Tool = Brush.Tool
export type Look = {
	Long: number, -- studs, of each link
	Solid: number?, -- how many links at the end players bump into
	IsBroken: boolean?, -- the last link has snapped
	HasCharms: boolean?, -- strips of paper hang from it, to keep something asleep
}

local V, C, A, RGB = Vector3.new, CFrame.new, CFrame.Angles, Color3.fromRGB
local PI = math.pi

-- Shares of a link's length.
local BAR = 0.17 -- how thick it is
local HALF_WIDE, HALF_LONG = 0.25, 0.415 -- from its middle to the middle of its bars
local CORNER = 0.15
local HOLD = HALF_LONG * 2 - BAR -- from one link to the next, when the chain is tight

local M = Enum.Material
local IRON, IRON_LIGHT = RGB(88, 84, 88), RGB(124, 120, 124)
local RUST = RGB(134, 82, 58)
local STONE, STONE_DARK = RGB(158, 154, 150), RGB(116, 112, 112)
local PAPER, INK = RGB(238, 230, 210), RGB(176, 58, 50)
local RUNE = RGB(60, 190, 180)

local Chains = {}

-- One link. Its long side is along Z, and it is flat.
function Chains.link(t: Tool, place: CFrame, long: number, isBroken: boolean?, kind: string?)
	local bar = long * BAR
	local wide, reach, cut = long * HALF_WIDE, long * HALF_LONG, long * CORNER
	local overlap = bar * 0.41 -- closes the outside of the corners
	local color = IRON:Lerp(IRON_LIGHT, t.Random:NextNumber(0, 0.5)):Lerp(RUST, t.Random:NextNumber(0.1, 0.8))
	-- A round bar. at is its middle, and it lies along Z.
	local function rod(at: CFrame, length: number)
		t.Round(V(bar, length, bar), at * A(PI / 2, 0, 0), color, kind, M.CorrodedMetal)
	end
	for _, side in { -1, 1 } do
		local isGone = isBroken and side == 1
		if not isGone then
			rod(place * C(side * wide, 0, 0), (reach - cut) * 2 + overlap)
		end
		rod(place * C(0, 0, side * reach) * A(0, PI / 2, 0), (wide - cut) * 2 + overlap)
		for _, front in { -1, 1 } do
			if not isGone or front == 1 then
				rod(place * C(side * (wide - cut / 2), 0, front * (reach - cut / 2)) * A(0, side * front * -PI / 4, 0), cut * 1.414 + overlap)
			end
		end
	end
	if t.Random:NextNumber() < 0.35 then
		t.Leaf(V(bar * 1.7, bar * 0.8, long * 0.26), place * C(-wide, bar * 0.4, t.Random:NextNumber(-0.12, 0.12) * long), Brush.vary(t, Brush.Moss))
	end
end

-- A link between each point and the next.
function Chains.along(t: Tool, points: { Vector3 }, look: Look)
	local count = #points - 1
	for index = 1, count do
		local from, to = points[index], points[index + 1]
		local middle = (from + to) / 2
		local isUpright = math.abs((to - from).Unit.Y) > 0.97
		-- Counted from the end, so the last link always lies flat.
		local roll = if (count - index) % 2 == 0 then 0 else PI / 2
		local place = CFrame.lookAt(middle, to, if isUpright then Vector3.xAxis else Vector3.yAxis) * A(0, 0, roll + t.Random:NextNumber(-0.1, 0.1))
		local isSolid = index > count - (look.Solid or 0)
		Chains.link(t, place, look.Long, look.IsBroken and index == count, if isSolid then "Solid" else nil)
		if look.HasCharms and index % 2 == 0 then
			local size = look.Long * 0.17
			local face = C(middle - V(0, look.Long * 0.42, 0)) * A(0, math.atan2(from.X - to.X, from.Z - to.Z) + PI / 2, t.Random:NextNumber(-0.12, 0.12))
			t.Put(V(size, size * 2.6, 0.3), face, PAPER, "Flat", M.Fabric)
			t.Put(V(size * 0.42, size * 1.7, 0.5), face, INK, "Flat", M.Fabric)
		end
	end
end

-- A chain that hangs between two points. sag is how far its middle is below a straight line.
function Chains.between(t: Tool, from: Vector3, to: Vector3, sag: number, look: Look)
	local steps = 60
	local function curve(share: number): Vector3
		return from:Lerp(to, share) - V(0, 4 * sag * share * (1 - share), 0)
	end
	local travelled = { [0] = 0 }
	for step = 1, steps do
		travelled[step] = travelled[step - 1] + (curve(step / steps) - curve((step - 1) / steps)).Magnitude
	end

	local count = math.max(1, math.ceil(travelled[steps] / (look.Long * HOLD) - 0.05))
	local points, step = { from }, 1
	for index = 1, count - 1 do
		local goal = travelled[steps] * index / count
		while travelled[step] < goal do
			step += 1
		end
		local part = (goal - travelled[step - 1]) / (travelled[step] - travelled[step - 1])
		table.insert(points, curve((step - 1 + part) / steps))
	end
	table.insert(points, to)
	Chains.along(t, points, look)
end

-- What is left of a chain that snapped: some links that hang down from a point.
function Chains.hanging(t: Tool, from: Vector3, count: number, long: number)
	local fall = V(t.Random:NextNumber(-2, 2), -count * long * HOLD, t.Random:NextNumber(-2, 2))
	Chains.between(t, from, from + fall, 0, { Long = long, IsBroken = true })
end

-- A chain round something, in the shape of a tilted circle.
function Chains.belt(t: Tool, place: CFrame, radius: number, look: Look)
	local count = math.floor(2 * PI * radius / (look.Long * HOLD) / 2 + 0.5) * 2 -- even, so the ends hook too
	local points = {}
	for index = 0, count do
		points[index + 1] = (place * A(0, index / count * 2 * PI, 0) * C(0, 0, radius)).Position
	end
	Chains.along(t, points, look)
end

-- An iron block where a chain goes into rock. The chain comes out along Z.
function Chains.socket(t: Tool, place: CFrame, long: number)
	local out = place * A(PI / 2, 0, 0)
	t.Round(V(long * 0.62, long * 0.36, long * 0.62), out, IRON, nil, M.CorrodedMetal)
	t.Round(V(long * 0.42, long * 0.58, long * 0.42), out, RUST, nil, M.CorrodedMetal)
end

-- The post on the town's island that a chain is looped over.
Chains.PostHeight = 5.4 -- where the chain is
Chains.PostWidth = 4.6
function Chains.post(t: Tool)
	local width = Chains.PostWidth
	t.Round(V(14, 1.6, 14), V(0, 0.6, 0), STONE_DARK, "Solid", M.Slate)
	t.Round(V(11, 1.4, 11), C(0, 2, 0) * A(0, 0.06, 0), STONE, "Solid", M.Slate)
	t.Round(V(width, 11, width), V(0, 7, 0), STONE, "Solid", M.Slate)
	for _, y in { 3.4, 11 } do
		t.Round(V(width + 0.9, 0.8, width + 0.9), V(0, y, 0), STONE_DARK, nil, M.Slate)
	end
	t.Round(V(width + 0.3, 0.5, width + 0.3), V(0, 9.6, 0), RUNE, "Glow")
	t.Round(V(7.6, 1.4, 7.6), V(0, 12.4, 0), STONE_DARK, "Solid", M.Slate)
	t.Oval(V(6.4, 3.4, 6.4), V(0, 13.2, 0), STONE, nil, M.Slate)
	Brush.moss(t, C(0, 13.1, -3.4), 5)
	Brush.moss(t, C(0, 1.5, -6.6), 7)
	Brush.ivy(t, C(-width / 2 - 0.1, 11, 0.6) * A(0, PI / 2, 0), 3, 8)
	Brush.crack(t, C(0.8, 6.6, -width / 2 - 0.02), 4)
	Brush.weeds(t, 7.2, 12, STONE)
end

return Chains
