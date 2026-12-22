--!strict
-- What the course worlds share: the shape of a world, and pieces to build it from.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Props = require(script.Parent.Parent.Decorations.Props)
local Studs = require(ReplicatedStorage.Shared.Studs)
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
	Air: { WorldVfx.Look }, -- drifts through the whole course
}

local V, C, A = Vector3.new, CFrame.new, CFrame.Angles
local PI = math.pi
local BLACK = Color3.new(0, 0, 0)

local Kit = {}

-- A round pillar or plate. at is its middle, and it stands along +Y.
function Kit.drum(t: Tool, diameter: number, height: number, at: CFrame, color: Color3, kind: string?): Part
	local part = t.Put(V(height, diameter, diameter), at * A(0, 0, PI / 2), color, kind)
	part.Shape = Enum.PartType.Cylinder
	return part
end

function Kit.ball(t: Tool, diameter: number, at: CFrame, color: Color3, kind: string?): Part
	local part = t.Put(V(diameter, diameter, diameter), at, color, kind)
	part.Shape = Enum.PartType.Ball
	return part
end

-- A slope that is tall at its +Z end.
function Kit.wedge(t: Tool, size: Vector3, at: CFrame, color: Color3): BasePart
	local model = t.Put(size, at, color)
	local part = Instance.new("WedgePart")
	part.Name = model.Name
	part.Anchored = true
	part.Size, part.CFrame, part.Color = model.Size, model.CFrame, color
	part.CanCollide, part.CanTouch, part.CanQuery = false, false, false
	Studs.apply(part)
	part.Parent = model.Parent
	model:Destroy()
	return part
end

-- See-through on the outside, with a glowing middle and a pointed top. It grows along +Y.
function Kit.crystal(t: Tool, width: number, height: number, at: CFrame, color: Color3): { BasePart }
	local parts: { BasePart } = {}
	for layer = 0, 2 do
		local wide = width * (1 - layer * 0.3)
		local tall = if layer == 0 then height * 0.74 else height * 0.13
		local y = if layer == 0 then height * 0.37 else height * (0.675 + layer * 0.13)
		local glass = t.Put(V(wide, tall, wide), at * C(0, y, 0) * A(0, layer * 0.25, 0), color, "Flat")
		glass.Material = Enum.Material.Glass
		glass.Transparency = 0.3
		table.insert(parts, glass)
	end
	table.insert(parts, t.Put(V(width * 0.4, height * 0.7, width * 0.4), at * C(0, height * 0.36, 0) * A(0, PI / 4, 0), color:Lerp(BLACK, 0.25), "Glow"))
	return parts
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
