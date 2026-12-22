--!strict
-- What everything in the world is drawn with: blocks, round shapes, leaves, rocks and the wear
-- and tear on them. Decorations, the course worlds and the town all use it.
--
-- Kinds: Solid can be walked into, Flat casts no shadow, Glow is lit up, Ball is round.
-- Without a material, Shared/Surfaces picks one from the colour.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Models = require(ReplicatedStorage.Shared.Models)
local Surfaces = require(ReplicatedStorage.Shared.Surfaces)

type Place = Vector3 | CFrame
type Put = (size: Vector3, at: Place, color: Color3, kind: string?, material: Enum.Material?) -> Part

export type Tool = {
	Put: Put, -- a block. Slim square posts are drawn round.
	Round: Put, -- a pillar, plate or disc that stands along Y
	Oval: Put, -- a pebble, dome or cushion
	Wedge: Put, -- a slope that is tall at its +Z end
	Corner: Put, -- the corner between two slopes, tall where +X meets +Z
	-- A clump of leaves, about as big as size. It never blocks anyone.
	Leaf: (size: Vector3, at: Place, color: Color3) -> Part,
	-- One of Shared/Models, stretched to fill size.
	Model: (name: string, size: Vector3, at: Place, color: Color3?, kind: string?, material: Enum.Material?) -> Part,
	Moss: Color3, -- what grows over things here: green, dry, or a cover of snow
	Random: Random,
}
export type Design = (Tool) -> ()

local V, C, A, RGB = Vector3.new, CFrame.new, CFrame.Angles, Color3.fromRGB
local WHITE, BLACK = Color3.new(1, 1, 1), Color3.new(0, 0, 0)
local PI = math.pi
local M = Enum.Material

local MOSS = RGB(96, 128, 58)

local Brush = {}

Brush.Moss = MOSS

-- solidParts = false makes everything walk-through, for scenery out of reach.
function Brush.tool(parent: Instance, base: CFrame, scale: number, random: Random, solidParts: boolean, moss: Color3?): Tool
	local function make(size: Vector3, at: Place, color: Color3, kind: string?, class: string?): Part
		local offset = if typeof(at) == "CFrame" then at else C(at)
		local part = Instance.new(class or "Part") :: Part
		part.Name = "Decoration"
		part.Anchored = true
		part.Size = size * scale
		part.CFrame = base * (offset.Rotation + offset.Position * scale)
		part.Color = color
		part.CanTouch = false
		part.CanCollide = solidParts and kind == "Solid"
		part.CanQuery = part.CanCollide
		part.CastShadow = kind ~= "Flat" and kind ~= "Glow"
		return part
	end
	local function finish(part: Part, kind: string?, material: Enum.Material?)
		if kind == "Glow" then
			Surfaces.glow(part)
		else
			Surfaces.apply(part, material)
		end
		if kind == "Ball" then
			part.Shape = Enum.PartType.Ball
		end
		part.Parent = parent
	end

	local function put(size: Vector3, at: Place, color: Color3, kind: string?, material: Enum.Material?): Part
		local part = make(size, at, color, kind)
		if (kind == nil or kind == "Solid") and math.abs(size.X - size.Z) < 0.02 and size.Y > size.X * 1.8 then
			Surfaces.round(part)
		end
		finish(part, kind, material)
		return part
	end
	local function round(size: Vector3, at: Place, color: Color3, kind: string?, material: Enum.Material?): Part
		if kind == "Solid" and math.abs(size.X - size.Z) < 0.02 then
			-- A real cylinder, so nobody bumps into corners that they can't see.
			local offset = if typeof(at) == "CFrame" then at else C(at)
			local part = make(V(size.Y, size.X, size.X), offset * A(0, 0, PI / 2), color, kind)
			part.Shape = Enum.PartType.Cylinder
			finish(part, kind, material or Surfaces.pick(color, size))
			return part
		end
		local part = make(size, at, color, kind)
		Surfaces.round(part)
		finish(part, kind, material)
		return part
	end
	local function oval(size: Vector3, at: Place, color: Color3, kind: string?, material: Enum.Material?): Part
		local part = make(size, at, color, kind)
		Surfaces.oval(part)
		finish(part, kind, material)
		return part
	end
	local function wedge(size: Vector3, at: Place, color: Color3, kind: string?, material: Enum.Material?): Part
		local part = make(size, at, color, kind, "WedgePart")
		finish(part, kind, material)
		return part
	end
	local function corner(size: Vector3, at: Place, color: Color3, kind: string?, material: Enum.Material?): Part
		-- Roblox's own shape is tall where +X meets -Z.
		local offset = if typeof(at) == "CFrame" then at else C(at)
		local part = make(V(size.Z, size.Y, size.X), offset * A(0, -PI / 2, 0), color, kind, "CornerWedgePart")
		finish(part, kind, material)
		return part
	end
	local function model(name: string, size: Vector3, at: Place, color: Color3?, kind: string?, material: Enum.Material?): Part
		local part = make(size, at, color or WHITE, kind)
		Surfaces.apply(part, material)
		Models.dress(part, name, if color then Surfaces.tone(color, part.Position) else nil)
		part.Parent = parent
		return part
	end
	local function leaf(size: Vector3, at: Place, color: Color3): Part
		return model("Leaves", size, at, color, nil, M.Fabric)
	end
	return { Put = put, Round = round, Oval = oval, Wedge = wedge, Corner = corner, Leaf = leaf, Model = model, Moss = moss or MOSS, Random = random }
end

-- Small helpers -------------------------------------------------------------------------

-- A brush that draws around a place on another one's drawing, at another size.
function Brush.inside(t: Tool, place: CFrame, scale: number): Tool
	local function shift(at: Place): CFrame
		local inner = if typeof(at) == "CFrame" then at else C(at)
		return place * (inner.Rotation + inner.Position * scale)
	end
	local function wrap(draw: Put): Put
		return function(size, at, color, kind, material)
			return draw(size * scale, shift(at), color, kind, material)
		end
	end
	return {
		Put = wrap(t.Put),
		Round = wrap(t.Round),
		Oval = wrap(t.Oval),
		Wedge = wrap(t.Wedge),
		Corner = wrap(t.Corner),
		Leaf = function(size, at, color)
			return t.Leaf(size * scale, shift(at), color)
		end,
		Model = function(name, size, at, color, kind, material)
			return t.Model(name, size * scale, shift(at), color, kind, material)
		end,
		Moss = t.Moss,
		Random = t.Random,
	}
end

function Brush.vary(t: Tool, color: Color3): Color3
	local amount = t.Random:NextNumber(-0.1, 0.12)
	return color:Lerp(if amount > 0 then WHITE else BLACK, math.abs(amount))
end

function Brush.around(t: Tool, count: number, draw: (turn: CFrame, index: number) -> ())
	local start = t.Random:NextNumber(0, 2 * PI)
	for index = 1, count do
		draw(A(0, start + index / count * 2 * PI, 0), index)
	end
end

function Brush.spin(t: Tool): CFrame
	return A(0, t.Random:NextNumber(0, 2 * PI), 0)
end

local vary, around, spin = Brush.vary, Brush.around, Brush.spin

-- A round bar from one point to another.
function Brush.bar(t: Tool, from: Vector3, to: Vector3, thick: number, color: Color3, kind: string?, material: Enum.Material?): Part
	local place = CFrame.lookAt((from + to) / 2, to, if math.abs((to - from).Unit.Y) > 0.99 then Vector3.xAxis else Vector3.yAxis)
	return t.Round(V(thick, (to - from).Magnitude, thick), place * A(PI / 2, 0, 0), color, kind, material)
end

function Brush.light(part: BasePart, range: number, brightness: number?)
	local light = Instance.new("PointLight")
	light.Color = part.Color
	light.Range = range
	light.Brightness = brightness or 1
	light.Shadows = false
	light.Parent = part
end

-- One of the free rocks, sunk a little into the ground.
function Brush.rock(t: Tool, at: CFrame, size: Vector3, color: Color3, kind: string?)
	local name = Models.Rocks[t.Random:NextInteger(1, #Models.Rocks)]
	t.Model(name, size, at * C(0, size.Y * 0.38, 0) * spin(t), color, kind)
end

-- The underside of a floating island: a point of rock with rounder ones around its edge. top is the
-- middle of the ground's surface. The flat ends of the rocks stay hidden inside.
function Brush.hanging(t: Tool, top: CFrame, radius: number, depth: number, color: Color3)
	t.Model("Rock1", V(radius * 1.32, depth, radius * 1.32), top * C(0, -depth / 2 - radius * 0.1, 0) * A(PI, t.Random:NextNumber(0, 6), 0), vary(t, color))
	t.Model("Rock2", V(radius * 0.8, depth * 0.95, radius * 0.8), top * C(radius * 0.24, -depth * 0.68, radius * 0.16) * A(PI, t.Random:NextNumber(0, 6), 0.1), vary(t, color:Lerp(BLACK, 0.12)))
	around(t, math.clamp(math.round(radius * 0.9), 6, 13), function(turn, index)
		local size = radius * t.Random:NextNumber(0.5, 0.74)
		local place = turn * C(0, -radius * (0.2 + index % 2 * 0.12), radius * 0.68)
		t.Model("Boulder", V(size, size * t.Random:NextNumber(0.8, 1.25), size), top * place * spin(t), vary(t, color:Lerp(BLACK, index % 3 * 0.06)))
	end)
end

-- Wear and tear -------------------------------------------------------------------------

-- Moss that grows over the edge of something. at is a point on the edge, facing out along -Z.
function Brush.moss(t: Tool, at: CFrame, wide: number, color: Color3?)
	local green = color or t.Moss
	for index = 1, math.max(1, math.round(wide / 1.3)) do
		local size = t.Random:NextNumber(0.7, 1.4)
		local place = at * C(t.Random:NextNumber(-wide / 2, wide / 2), t.Random:NextNumber(-0.25, 0.05), 0)
		t.Leaf(V(size * 1.5, size * (0.4 + index % 2 * 0.3), size), place, vary(t, green))
	end
end

-- Ivy that climbs down a wall. at is the top of it, on the wall, facing out along -Z.
function Brush.ivy(t: Tool, at: CFrame, wide: number, drop: number, color: Color3?)
	local green = color or RGB(74, 118, 56)
	local strands = math.max(1, math.round(wide / 1.6))
	for strand = 1, strands do
		local x = (strand - (strands + 1) / 2) * 1.6 + t.Random:NextNumber(-0.4, 0.4)
		local length = drop * t.Random:NextNumber(0.35, 1)
		local y, index = 0, 0
		while y < length do
			local size = 1.7 * (1 - y / drop * 0.5) * t.Random:NextNumber(0.75, 1.15)
			t.Leaf(V(size * 1.15, size * 1.2, 0.8), at * C(x + math.sin(y * 1.3 + strand) * 0.35, -y, -0.1), vary(t, green))
			y += size * 0.75
			index += 1
		end
	end
end

-- Weeds and small stones where something meets the ground.
function Brush.weeds(t: Tool, radius: number, count: number, stone: Color3?)
	around(t, count, function(turn, index)
		local place = turn * C(0, 0, radius + t.Random:NextNumber(-0.2, 0.5))
		if stone and index % 3 == 0 then
			local size = t.Random:NextNumber(0.6, 1.3)
			Brush.rock(t, place, V(size * 1.2, size * 0.8, size), stone)
		else
			local size = t.Random:NextNumber(0.6, 1.2)
			t.Leaf(V(size * 1.4, size, size * 1.2), place * C(0, size * 0.25, 0), vary(t, t.Moss))
		end
	end)
end

-- Bricks that show where plaster has come off. at is on the wall, facing out along -Z.
function Brush.bricks(t: Tool, at: CFrame, size: number)
	for _ = 1, 4 do
		local wide = size * t.Random:NextNumber(0.45, 0.8)
		local spot = at * C(t.Random:NextNumber(-0.4, 0.4) * size, t.Random:NextNumber(-0.25, 0.25) * size, t.Random:NextNumber(0, 0.03))
		t.Oval(V(wide, wide * t.Random:NextNumber(0.55, 0.85), 0.12), spot * A(0, 0, t.Random:NextNumber(-0.5, 0.5)), RGB(150, 104, 82), "Flat", M.Brick)
	end
end

-- A crack on a flat side. at is its middle, facing out along -Z.
function Brush.crack(t: Tool, at: CFrame, length: number, color: Color3?)
	local x, y = 0, length / 2
	local lean = if t.Random:NextInteger(0, 1) == 0 then 1 else -1
	for index = 1, 4 do
		local toX, toY = x + lean * t.Random:NextNumber(0.1, 0.35) * length / 3, y - length / 4
		local size = V(0.16 * (1.1 - index * 0.2), math.sqrt((toX - x) ^ 2 + (toY - y) ^ 2) + 0.05, 0.06)
		t.Put(size, at * C((x + toX) / 2, (y + toY) / 2, 0) * A(0, 0, math.atan2(x - toX, y - toY) * -1), color or RGB(48, 44, 46), "Flat", M.Slate)
		x, y = toX, toY
		lean = -lean
	end
end

return Brush
