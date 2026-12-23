--!strict
-- What the course worlds share: the shape of a world, and pieces to build it from.

local Props = require(script.Parent.Parent.Decorations.Props)
local WorldVfx = require(script.Parent.Parent.WorldVfx)

export type Tool = Props.Tool
export type World = {
	Name: string,
	Step: Color3, -- the platforms
	-- Dresses one platform. The middle of its top is at 0, and size is the platform's.
	Platform: (t: Tool, size: Vector3, index: number, kind: string?) -> (),
	-- Stands over the course. The platforms' height is 0, and the way through is along Z.
	Arch: (t: Tool, index: number) -> (),
	Side: (t: Tool, index: number) -> (), -- scenery, facing the course along -Z
	Finale: (t: Tool) -> (), -- the landmark behind the safe zone, facing it along +Z
	OwnOnly: boolean?, -- only the island's own player sees the landmark, because it is so big
	Glow: Color3, -- of the safe zone's swirl
	-- The land far below. x is from the middle of the course, along is how far down the course,
	-- and past how far behind its end. Heights are from the first platform, and the sea is at -60.
	-- Within 36 studs of the middle keep it below -31, so that falling still counts as a fall.
	Ground: ((x: number, along: number, past: number) -> number)?, -- without it there is only sea
	Cover: ((x: number, along: number, height: number, slope: number) -> (Enum.Material, Enum.Material))?,
	-- How high the water of a canal or pond is, or nil where there is none.
	Water: ((x: number, along: number, past: number) -> number?)?,
	-- What stands or lies on the land. heightAt is the finished land, and forward is -Z.
	Plants: ((t: Tool, heightAt: (x: number, along: number) -> number, length: number) -> ())?,
	Air: { WorldVfx.Look }, -- drifts through the whole course
}

local V, C, A = Vector3.new, CFrame.new, CFrame.Angles
local PI = math.pi
local WHITE = Color3.new(1, 1, 1)
local M = Enum.Material

local Kit = {}

-- A round pillar or plate. at is its middle, and it stands along +Y.
function Kit.drum(t: Tool, diameter: number, height: number, at: CFrame, color: Color3, kind: string?, material: Enum.Material?): Part
	return t.Round(V(diameter, height, diameter), at, color, kind, material)
end

function Kit.ball(t: Tool, diameter: number, at: CFrame, color: Color3, kind: string?, material: Enum.Material?): Part
	return t.Oval(V(diameter, diameter, diameter), at, color, kind, material)
end

-- A slope that is tall at its +Z end.
function Kit.wedge(t: Tool, size: Vector3, at: CFrame, color: Color3, material: Enum.Material?): BasePart
	return t.Wedge(size, at, color, nil, material)
end

-- See-through and six-sided, with a glowing middle and a pointed top. It grows along +Y. Thin
-- ones are simpler, because there are many of them.
function Kit.crystal(t: Tool, width: number, height: number, at: CFrame, color: Color3): { BasePart }
	local parts: { BasePart } = {}
	local tip = math.min(width * 1.1, height * 0.3)
	local tall = height - tip
	local sides = if width >= 2.4 then 3 else 1
	for turn = 0, sides - 1 do
		local slab = at * A(0, turn * PI / 3, 0)
		local deep = if sides == 3 then width * 0.577 else width * 0.8
		local shade = color:Lerp(WHITE, turn * 0.1)
		table.insert(parts, t.Put(V(width, tall, deep), slab * C(0, tall / 2, 0), shade, "Flat", M.Glass))
		for _, side in { 0, PI } do
			table.insert(parts, t.Wedge(V(deep, tip, width / 2), slab * A(0, PI / 2 + side, 0) * C(0, tall + tip / 2, -width / 4), shade:Lerp(WHITE, 0.12), "Flat", M.Glass))
		end
	end
	for _, part in parts do
		part.Transparency = 0.22
	end
	if sides == 3 then
		local heart = t.Round(V(width * 0.34, height * 0.72, width * 0.34), at * C(0, height * 0.4, 0), color, "Glow")
		heart.Transparency = 0.25
		table.insert(parts, 1, heart)
	end
	return parts
end

-- Something round and hollow-looking, such as a bell: rings from the top down. Each point is how
-- wide it is and how high. count rings are drawn between every two points, so it looks smooth.
function Kit.lathe(t: Tool, at: CFrame, points: { { number } }, count: number, draw: (ring: number, share: number) -> (Color3, Enum.Material))
	local total = (#points - 1) * count
	local ring = 0
	for index = 1, #points - 1 do
		local from, to = points[index], points[index + 1]
		for step = 0, count - 1 do
			local share = (step + 0.5) / count
			local smooth = share + math.sin(share * 2 * PI) * -0.03
			local tall = math.abs(from[2] - to[2]) / count
			local color, material = draw(ring, ring / total)
			local part = t.Round(V(1, 0, 1) * (from[1] + (to[1] - from[1]) * smooth) + V(0, tall + 0.05, 0), at * C(0, from[2] + (to[2] - from[2]) * share, 0), color, nil, material)
			if material == M.SmoothPlastic then
				part.Color = color -- exactly, because uneven rings would look like stripes
			end
			ring += 1
		end
	end
end

-- The top of a hanging part, in the world, for it to swing from.
function Kit.topOf(part: BasePart): Vector3
	return part.CFrame:PointToWorldSpace(V(0, part.Size.Y / 2, 0))
end

function Kit.ring(t: Tool, at: CFrame, radius: number, count: number, size: Vector3, color: Color3, kind: string?)
	for index = 1, count do
		t.Put(size, at * A(0, 0, index / count * 2 * PI) * C(0, radius, 0), color, kind)
	end
end

Kit.ARCH_SIDE = 15 -- arches stand this far from the middle, clear of sliding platforms
Kit.ARCH_TOP = 21 -- and are high enough for a full stack

function Kit.isBeam(size: Vector3): boolean
	return size.X <= 4 and size.Z >= 12
end

function Kit.eachCorner(size: Vector3, inset: number, draw: (x: number, z: number, index: number) -> ())
	for index, corner in { V(-1, 0, -1), V(1, 0, 1), V(1, 0, -1), V(-1, 0, 1) } do
		draw(corner.X * (size.X / 2 - inset), corner.Z * (size.Z / 2 - inset), index)
	end
end

return Kit
