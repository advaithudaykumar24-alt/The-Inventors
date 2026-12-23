--!strict
-- What everything in the world is drawn with: blocks, round shapes, leaves, rocks and the wear
-- and tear on them. Decorations, the course worlds and the town all use it.
--
-- Kinds: Solid always blocks players, Flat never does and casts no shadow, Glow is lit up, Ball is
-- round. Without a kind, a piece is solid if it is big enough to bump into.
-- Without a material, Shared/Surfaces picks one from the colour.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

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
	-- A soft dark spot on the ground, as wide as this, for the shade under a tree or a roof.
	Shade: (at: Place, wide: number, strength: number?) -> Part,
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

-- What shows its material's bumps when it is drawn as a real model. The rest looks the same as a
-- simple mesh, which is lighter.
local SMOOTH = { [M.SmoothPlastic] = true, [M.Glass] = true, [M.Neon] = true, [M.Fabric] = true }
local ROUND = 1.02 -- how much wider than deep something may be to count as round
local OVAL = 1.2 -- from here on, a round pillar has to be drawn as an oval one
local SMALLEST_SOLID, SHORTEST_SOLID = 0.3, 1.5 -- studs. Anything smaller doesn't block anyone.

-- solidParts = true makes everything solid that is big enough to bump into. Only Flat and Glow
-- pieces and leaves stay walk-through. With false nothing is solid, for scenery out of reach.
function Brush.tool(parent: Instance, base: CFrame, scale: number, random: Random, solidParts: boolean, moss: Color3?): Tool
	local function isSolid(size: Vector3, kind: string?): boolean
		if not solidParts or kind == "Flat" or kind == "Glow" then
			return false
		end
		local small = math.min(size.X, size.Y, size.Z) * scale
		local big = math.max(size.X, size.Y, size.Z) * scale
		return kind == "Solid" or (small >= SMALLEST_SOLID and big >= SHORTEST_SOLID)
	end
	-- Sets everything but the look. new is what to use instead of a plain block.
	local function make(size: Vector3, at: Place, color: Color3, kind: string?, new: BasePart?): Part
		local offset = if typeof(at) == "CFrame" then at else C(at)
		local part = (new or Instance.new("Part")) :: Part
		part.Name = "Decoration"
		part.Anchored = true
		part.Size = size * scale
		part.CFrame = base * (offset.Rotation + offset.Position * scale)
		part.Color = color
		part.CanTouch = false
		part.CanCollide = isSolid(size, kind)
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
	-- One of the models as a real MeshPart, or nil if it isn't loaded.
	local function real(name: string, size: Vector3, at: Place, color: Color3, kind: string?, material: Enum.Material?): Part?
		local new = Models.create(name)
		if not new then
			return nil
		end
		local part = make(size, at, color, kind, new)
		if Models.List[name].Thin then
			part.CanCollide, part.CanQuery = false, false
		end
		finish(part, kind, material)
		return part
	end

	local function put(size: Vector3, at: Place, color: Color3, kind: string?, material: Enum.Material?): Part
		local part = make(size, at, color, kind)
		if (kind == nil or kind == "Solid") and math.abs(size.X - size.Z) < 0.02 and size.Y > size.X * 1.8 then
			Surfaces.round(part)
		end
		finish(part, kind, material)
		if kind ~= "Flat" and kind ~= "Glow" then
			Brush.gloom(part)
		end
		return part
	end
	local function round(size: Vector3, at: Place, color: Color3, kind: string?, material: Enum.Material?): Part
		local ratio = math.max(size.X, size.Z) / math.min(size.X, size.Z)
		if ratio < ROUND and isSolid(size, kind) then
			-- A real cylinder, so nobody bumps into corners that they can't see.
			local offset = if typeof(at) == "CFrame" then at else C(at)
			local part = make(V(size.Y, size.X, size.X), offset * A(0, 0, PI / 2), color, kind)
			part.Shape = Enum.PartType.Cylinder
			finish(part, kind, material or Surfaces.pick(color, size))
			return part
		end
		local choice = material or Surfaces.pick(color, size)
		if kind ~= "Glow" and (ratio > OVAL and not SMOOTH[choice] or ratio >= ROUND and isSolid(size, kind)) then
			local oval = real("Cylinder", size, at, color, kind, choice)
			if oval then
				return oval
			end
		end
		local part = make(size, at, color, kind)
		Surfaces.round(part)
		finish(part, kind, material)
		return part
	end
	local function oval(size: Vector3, at: Place, color: Color3, kind: string?, material: Enum.Material?): Part
		local choice = material or Surfaces.pick(color, size)
		local big = math.max(size.X, size.Y, size.Z) * scale
		if kind ~= "Glow" and big > 1.3 and (not SMOOTH[choice] or isSolid(size, kind)) then
			local ball = real("Ball", size, at, color, kind, choice)
			if ball then
				return ball
			end
		end
		local part = make(size, at, color, kind)
		Surfaces.oval(part)
		finish(part, kind, material)
		return part
	end
	local function wedge(size: Vector3, at: Place, color: Color3, kind: string?, material: Enum.Material?): Part
		local part = make(size, at, color, kind, Instance.new("WedgePart"))
		finish(part, kind, material)
		return part
	end
	local function corner(size: Vector3, at: Place, color: Color3, kind: string?, material: Enum.Material?): Part
		-- Roblox's own shape is tall where +X meets -Z.
		local offset = if typeof(at) == "CFrame" then at else C(at)
		local part = make(V(size.Z, size.Y, size.X), offset * A(0, -PI / 2, 0), color, kind, Instance.new("CornerWedgePart"))
		finish(part, kind, material)
		return part
	end
	local function model(name: string, size: Vector3, at: Place, color: Color3?, kind: string?, material: Enum.Material?): Part
		if not Models.List[name].SeeThrough then
			local part = real(name, size, at, color or WHITE, kind, material or (if Models.List[name].Texture then M.Rock else nil))
			if part then
				return part
			end
		end
		local part = make(size, at, color or WHITE, kind)
		part.CanCollide = kind == "Solid" and part.CanCollide
		part.CanQuery = part.CanCollide
		Surfaces.apply(part, material)
		Models.dress(part, name, if color then Surfaces.tone(color, part.Position) else nil)
		part.Parent = parent
		return part
	end
	local function leaf(size: Vector3, at: Place, color: Color3): Part
		return model("Leaves", size, at, color, nil, M.Fabric)
	end
	local function shade(at: Place, wide: number, strength: number?): Part
		local offset = if typeof(at) == "CFrame" then at else C(at)
		return Brush.spot(parent, base * (offset.Rotation + offset.Position * scale), wide * scale, wide * scale, strength)
	end
	return { Shade = shade, Put = put, Round = round, Oval = oval, Wedge = wedge, Corner = corner, Leaf = leaf, Model = model, Moss = moss or MOSS, Random = random }
end

-- Shading -------------------------------------------------------------------------------
-- Most phones and many computers draw no shadows at all, and then everything looks flat and seems
-- to hover. So the darkest places are painted on: under and around things, and on walls below
-- their roof and near the ground. It costs very little, and looks right together with real shadows.

local GLOOM = "rbxasset://textures/gradient.png" -- clear at its edges, and solid along the middle
local SPOT = "rbxasset://textures/glow.png" -- solid in the middle, and clear at its edge
local SHADE = RGB(22, 20, 38)
local GLOOM_STRENGTH, SPOT_STRENGTH = 0.42, 0.62
local SIDES = { Enum.NormalId.Front, Enum.NormalId.Back, Enum.NormalId.Left, Enum.NormalId.Right }

-- Darkens a wall at its top and its foot.
function Brush.gloom(part: BasePart, strength: number?)
	local size = part.Size
	if size.Y < 3.5 or math.max(size.X, size.Z) < 3 or part.CFrame.UpVector.Y < 0.9 or part.Material == M.Glass then
		return
	end
	for _, face in SIDES do
		local wide = if face == Enum.NormalId.Front or face == Enum.NormalId.Back then size.X else size.Z
		if wide > 1.4 then
			local shade = Instance.new("Texture")
			shade.Name = "Gloom"
			shade.Face = face
			shade.Texture = GLOOM
			shade.Color3 = SHADE
			shade.Transparency = 1 - (strength or GLOOM_STRENGTH)
			-- Half a picture lower, so its dark middle is at the edges of the wall.
			shade.StudsPerTileU, shade.StudsPerTileV = 40, size.Y
			shade.OffsetStudsV = size.Y / 2
			shade.Parent = part
		end
	end
end

-- A soft dark spot on the ground. at is on the ground, with up along +Y.
function Brush.spot(parent: Instance, at: CFrame, wide: number, deep: number, strength: number?): Part
	local part = Instance.new("Part")
	part.Name = "Shade"
	part.Anchored = true
	part.CanCollide, part.CanTouch, part.CanQuery = false, false, false
	part.CastShadow = false
	part.Transparency = 1
	part.Size = V(wide, 0.05, deep)
	part.CFrame = at
	local shade = Instance.new("Decal")
	shade.Face = Enum.NormalId.Top
	shade.Texture = SPOT
	shade.Color3 = SHADE
	shade.Transparency = 1 - (strength or SPOT_STRENGTH)
	shade.Parent = part
	part.Parent = parent
	return part
end

-- What something covers on the ground: its middle, half its width and depth, its lowest and its
-- highest point.
local function getFoot(part: BasePart): (CFrame, number, number, number, number)
	local place, half = part.CFrame, part.Size / 2
	local x, y, z = place.RightVector, place.UpVector, place.LookVector
	local tall = math.abs(x.Y) * half.X + math.abs(y.Y) * half.Y + math.abs(z.Y) * half.Z
	local low, high = part.Position.Y - tall, part.Position.Y + tall
	local middle = C(part.Position)
	if math.abs(y.Y) > 0.9 then
		return middle * A(0, math.atan2(-z.X, -z.Z), 0), half.X, half.Z, low, high
	elseif math.abs(x.Y) > 0.9 then -- a standing cylinder
		return middle, half.Y, half.Z, low, high
	end
	return middle, math.abs(x.X) * half.X + math.abs(y.X) * half.Y + math.abs(z.X) * half.Z, math.abs(x.Z) * half.X + math.abs(y.Z) * half.Y + math.abs(z.Z) * half.Z, low, high
end

type Foot = { At: CFrame, X: number, Z: number, Ground: number, Strength: number }

local CELL = 4 -- of the terrain
local LIFT = 0.12 -- how far shades lie above the ground

-- Makes everything in root stand on the ground, once it is all in place: soft shade around the
-- foot of things and under trees, and worn earth instead of blades of grass where something flat
-- lies, because the blades would stick through it. heightAt gives the height of the ground, or nil
-- where there is none. most is how many shades to draw, the biggest first.
function Brush.settle(root: Instance, heightAt: (x: number, z: number) -> number?, most: number)
	local shades: { Foot } = {}
	local bare: { [Vector3]: boolean } = {}
	for _, part in root:GetDescendants() do
		if not part:IsA("BasePart") or part.Transparency > 0.9 or part.Material == M.Neon or part.Material == M.Fabric or part.Material == M.Glass then
			continue
		end
		local at, x, z, low, high = getFoot(part)
		local ground = heightAt(at.X, at.Z)
		if not ground or low > ground + 0.9 or high < ground + 0.02 then
			continue
		end
		if math.min(x, z) >= 0.45 and math.max(x, z) <= 22 and high > ground + 0.55 then
			table.insert(shades, { At = at, X = x, Z = z, Ground = ground, Strength = math.clamp((high - ground) / 4, 0.55, 1) })
		end
		if math.min(x, z) >= 0.6 and high < ground + 2.2 then
			local reach = V(math.abs(at.RightVector.X) * x + math.abs(at.LookVector.X) * z, 0, math.abs(at.RightVector.Z) * x + math.abs(at.LookVector.Z) * z) 
			for cellX = math.floor((at.X - reach.X) / CELL), math.floor((at.X + reach.X) / CELL) do
				for cellZ = math.floor((at.Z - reach.Z) / CELL), math.floor((at.Z + reach.Z) / CELL) do
					-- Small things only need the cell they are mostly in, so the lawn stays green.
					local offX = math.max(math.abs((cellX + 0.5) * CELL - at.X) - reach.X, 0)
					local offZ = math.max(math.abs((cellZ + 0.5) * CELL - at.Z) - reach.Z, 0)
					if offX < 1.5 and offZ < 1.5 then
						bare[V(cellX, math.floor(ground / CELL), cellZ)] = true
					end
				end
			end
		end
	end
	for cell in bare do
		local low = V(cell.X, cell.Y - 1, cell.Z) * CELL
		Workspace.Terrain:ReplaceMaterial(Region3.new(low, low + V(CELL, CELL * 3, CELL)), CELL, M.Grass, M.Ground)
	end

	-- Things that stand together share the shade of the biggest.
	table.sort(shades, function(a: Foot, b: Foot)
		return a.X * a.Z > b.X * b.Z
	end)
	local drawn: { { X: number, Z: number, Reach: number } } = {}
	for _, shade in shades do
		if #drawn >= most then
			break
		end
		local reach = math.min(shade.X, shade.Z)
		local isCovered = false
		for _, other in drawn do
			if math.abs(shade.At.X - other.X) < other.Reach * 0.75 and math.abs(shade.At.Z - other.Z) < other.Reach * 0.75 then
				isCovered = true
				break
			end
		end
		if isCovered then
			continue
		end
		table.insert(drawn, { X = shade.At.X, Z = shade.At.Z, Reach = reach })
		-- Along the slope, if there is one.
		local x, z, ground = shade.At.X, shade.At.Z, shade.Ground
		local east, south = heightAt(x + 1, z) or ground, heightAt(x, z + 1) or ground
		local slope = if math.abs(east - ground) + math.abs(south - ground) < 1.5 then A(math.atan(south - ground) * -1, 0, 0) * A(0, 0, math.atan(east - ground)) else C()
		Brush.spot(root, C(x, ground + LIFT, z) * slope * shade.At.Rotation, shade.X * 3 + 1.6, shade.Z * 3 + 1.6, SPOT_STRENGTH * shade.Strength)
	end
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
		Shade = function(at, wide, strength)
			return t.Shade(shift(at), wide * scale, strength)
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
