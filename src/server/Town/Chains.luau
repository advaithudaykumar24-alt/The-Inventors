--!strict
-- Giant iron chains, for the ruined world around the town. A link is a ring of eight bars, and
-- every other link is turned a quarter, so they hook into each other.
--
-- Ruins decides where they go. Points are in the same space as the tool that draws them.

local Props = require(script.Parent.Parent.Decorations.Props)

type Tool = Props.Tool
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

local IRON, IRON_LIGHT = RGB(58, 60, 84), RGB(98, 102, 134)
local RUST = RGB(132, 86, 80)
local MOSS = RGB(104, 160, 84)
local STONE, STONE_DARK = RGB(150, 152, 172), RGB(108, 108, 134)
local PAPER, INK = RGB(250, 246, 236), RGB(206, 60, 60)
local RUNE = RGB(60, 214, 206)

local Chains = {}

-- One link. Its long side is along Z, and it is flat.
function Chains.link(t: Tool, place: CFrame, long: number, isBroken: boolean?, kind: string?)
	local bar = long * BAR
	local wide, reach, cut = long * HALF_WIDE, long * HALF_LONG, long * CORNER
	local overlap = bar * 0.41 -- closes the outside of the corners
	local color = IRON:Lerp(IRON_LIGHT, t.Random:NextNumber(0, 0.5)):Lerp(RUST, t.Random:NextNumber(0, 0.35))
	for _, side in { -1, 1 } do
		local isGone = isBroken and side == 1
		if not isGone then
			t.Put(V(bar, bar, (reach - cut) * 2 + overlap), place * C(side * wide, 0, 0), color, kind)
		end
		t.Put(V((wide - cut) * 2 + overlap, bar, bar), place * C(0, 0, side * reach), color, kind)
		for _, front in { -1, 1 } do
			if not isGone or front == 1 then
				local corner = C(side * (wide - cut / 2), 0, front * (reach - cut / 2)) * A(0, side * front * -PI / 4, 0)
				t.Put(V(bar * 0.96, bar * 0.96, cut * 1.414 + overlap), place * corner, color, kind)
			end
		end
	end
	if t.Random:NextNumber() < 0.35 then
		t.Put(V(bar * 1.1, bar * 1.1, long * 0.26), place * C(-wide, 0, t.Random:NextNumber(-0.12, 0.12) * long), MOSS, "Flat")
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
			t.Put(V(size, size * 2.6, 0.3), face, PAPER, "Flat")
			t.Put(V(size * 0.42, size * 1.7, 0.5), face, INK, "Flat")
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
	t.Put(V(long * 0.52, long * 0.52, long * 0.5), place, IRON_LIGHT)
	t.Put(V(long * 0.38, long * 0.38, long * 0.58), place * A(0, 0, PI / 4), IRON)
end

-- The post on the town's island that a chain is looped over.
Chains.PostHeight = 5.4 -- where the chain is
Chains.PostWidth = 4.6
function Chains.post(t: Tool)
	local width = Chains.PostWidth
	t.Put(V(14, 1.6, 14), V(0, 0.6, 0), STONE_DARK, "Solid")
	t.Put(V(11, 1.4, 11), C(0, 2, 0) * A(0, 0.06, 0), STONE, "Solid")
	t.Put(V(width, 11, width), V(0, 7, 0), STONE, "Solid")
	t.Put(V(width + 0.5, 0.7, width + 0.5), V(0, 9.6, 0), RUNE, "Glow")
	t.Put(V(7.6, 2, 7.6), V(0, 12.6, 0), STONE_DARK, "Solid")
	t.Put(V(6, 1, 6), V(0, 13.9, 0), STONE, "Solid")
	t.Put(V(7.8, 0.6, 4), V(0.1, 13.5, -1.6), MOSS, "Flat")
	t.Put(V(5, 0.6, 6), C(4, 1.5, 4.4) * A(0, 0.2, 0), MOSS, "Flat")
end

return Chains
