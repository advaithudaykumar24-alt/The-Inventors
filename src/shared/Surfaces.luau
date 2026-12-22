--!strict
-- The look of the world: realistic materials, a little cartoony, and never brand new.
-- Every part of the world gets its look here. Colours keep their meaning, so a brown part turns
-- into wood, a grey one into stone and a green one into grass, unless a design asks for something
-- else. Each part also gets its own slightly faded shade, so nothing looks freshly made.

local Models = require(script.Parent.Models)

local M = Enum.Material

local Surfaces = {}

local FACES = { "Top", "Bottom", "Left", "Right", "Front", "Back" }
-- How much light each material gives back, measured against smooth plastic. A colour is made this
-- much stronger first, so that a red cloth is as red as it was meant to be, and not nearly black.
local GIVES: { [Enum.Material]: number } = {
	[M.Wood] = 0.85, [M.WoodPlanks] = 0.77, [M.Slate] = 0.76, [M.Concrete] = 0.79, [M.Cobblestone] = 0.82,
	[M.Rock] = 0.59, [M.Limestone] = 0.94, [M.Sandstone] = 0.66, [M.Sand] = 0.85, [M.Fabric] = 0.45,
	[M.Leather] = 0.87, [M.Brick] = 0.9, [M.Plaster] = 0.84, [M.ClayRoofTiles] = 0.74,
	[M.RoofShingles] = 0.77, [M.Marble] = 0.76, [M.Granite] = 0.44, [M.Pebble] = 0.8, [M.Metal] = 0.73,
	[M.CorrodedMetal] = 0.55, [M.Snow] = 0.85, [M.Grass] = 0.63, [M.LeafyGrass] = 0.5, [M.Ground] = 0.48,
	[M.Mud] = 0.53, [M.Pavement] = 0.56, [M.Basalt] = 0.62,
}
-- What to use for a colour that is too light for a dark material.
local LIGHTER: { [Enum.Material]: Enum.Material } = {
	[M.Fabric] = M.Leather, [M.Sandstone] = M.Limestone, [M.Rock] = M.Slate, [M.Granite] = M.Marble, [M.Pavement] = M.Concrete,
}
local MAKE_UP = 0.85 -- how much of the lost light is given back

local FADE = 0.95 -- how much of a colour's strength is left
local UNEVEN = 0.055 -- how much lighter or darker a part can be than its neighbours

-- The same place always gives the same number from 0 to 1, so a wall looks the same every time.
local function chance(position: Vector3, salt: number): number
	local value = math.sin(position.X * 12.9898 + position.Y * 78.233 + position.Z * 37.719 + salt * 4.581) * 43758.5453
	return value - math.floor(value)
end

-- What something of this colour and size is most likely made of.
function Surfaces.pick(color: Color3, size: Vector3): Enum.Material
	local hue, strength, light = color:ToHSV()
	hue *= 360
	local small = math.min(size.X, size.Y, size.Z)
	local big = math.max(size.X, size.Y, size.Z)
	if strength < 0.17 then
		if light > 0.86 then
			return if big > 3 then M.Plaster else M.SmoothPlastic
		end
		return if light < 0.3 then M.Slate elseif big > 14 and small > 1.5 then M.Rock elseif big > 5 then M.Slate else M.Concrete
	elseif hue < 14 or hue > 338 then
		return if small < 0.28 then M.Fabric elseif light < 0.75 and strength < 0.45 then M.Slate else M.Wood
	elseif hue < 52 then
		if strength > 0.55 and light > 0.8 then
			return if hue > 32 then M.Metal else M.Wood
		elseif light > 0.8 then
			return if strength < 0.28 then M.Plaster else M.Sandstone
		end
		return if small > 0.3 and big > 5 then M.WoodPlanks else M.Wood
	elseif hue < 170 then
		return if strength > 0.25 then M.Grass else M.Slate
	end
	return if strength < 0.42 then M.Slate elseif small < 0.28 then M.Fabric else M.SmoothPlastic
end

-- A slightly faded, uneven shade of a colour.
function Surfaces.tone(color: Color3, position: Vector3): Color3
	local hue, strength, light = color:ToHSV()
	local shift = (chance(position, 1) - 0.5) * 2 * UNEVEN
	return Color3.fromHSV(hue, math.clamp(strength * FADE + shift * 0.4, 0, 1), math.clamp(light * 0.97 + shift, 0, 1))
end

-- Turns a part into something real. Set its size, place and colour first.
function Surfaces.apply(part: BasePart, material: Enum.Material?)
	for _, face in FACES do
		(part :: any)[face .. "Surface"] = Enum.SurfaceType.Smooth
	end
	local choice = material or Surfaces.pick(part.Color, part.Size)
	local color = Surfaces.tone(part.Color, part.Position)
	local brightest = math.max(color.R, color.G, color.B)
	if LIGHTER[choice] and brightest > GIVES[choice] * 1.1 then
		choice = LIGHTER[choice]
	end
	local more = math.min(1 + (1 / (GIVES[choice] or 1) - 1) * MAKE_UP, 1 / math.max(brightest, 0.01))
	part.Material = choice
	part.Color = Color3.new(color.R * more, color.G * more, color.B * more)
end

-- For things that are lit up. Bright colours turn white when they glow, so these are deeper.
function Surfaces.glow(part: BasePart)
	local hue, strength, light = part.Color:ToHSV()
	part.Material = M.Neon
	-- Yellow and orange look the brightest, so lamps and windows are toned down more.
	local dim = if hue > 0.03 and hue < 0.18 then 0.76 else 0.88
	part.Color = Color3.fromHSV(hue, math.min(1, strength * 1.3 + 0.05), light * dim)
end

-- For heroes, relics and signs: smooth and clean, in exactly the colour that was asked for.
function Surfaces.plain(part: BasePart)
	for _, face in FACES do
		(part :: any)[face .. "Surface"] = Enum.SurfaceType.Smooth
	end
	part.Material = Enum.Material.SmoothPlastic
end

local OVAL = 1.2 -- how much longer one side must be than the other

-- Draws a block as a round or oval pillar or plate that stands along its own Y axis. It still
-- counts as a block for anyone who bumps into it, so nothing about walking or jumping changes.
-- Set its size first. Oval ones show their colour, but not the pattern of their material.
function Surfaces.round(part: BasePart)
	if part:FindFirstChildWhichIsA("DataModelMesh") then
		return
	end
	local wide, deep = part.Size.X, part.Size.Z
	if math.max(wide, deep) > math.min(wide, deep) * OVAL then
		Models.dress(part, "Cylinder")
		part.Color = part.Color:Lerp(Color3.new(), 0.2) -- without a pattern, pale colours are too bright
	else
		Instance.new("CylinderMesh").Parent = part
	end
end

-- Draws a block as a smooth pebble or egg shape that fills it.
function Surfaces.oval(part: BasePart)
	local mesh = Instance.new("SpecialMesh")
	mesh.MeshType = Enum.MeshType.Sphere
	mesh.Parent = part
end

return Surfaces
