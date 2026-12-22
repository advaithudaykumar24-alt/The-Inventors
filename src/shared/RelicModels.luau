--!strict
-- Builds the models for relics and the crates they come from. Every design is ours.
-- It is shared so the server can put them in the world and screens can show them.

local RelicModels = {}

type Piece = {
	Shape: Enum.PartType?, -- a block if left out
	Size: Vector3,
	At: CFrame, -- from the middle of the model
	Color: Color3,
	Material: Enum.Material?, -- smooth plastic if left out
}

local BLOCK, BALL, CYLINDER = Enum.PartType.Block, Enum.PartType.Ball, Enum.PartType.Cylinder
local METAL, NEON, WOOD = Enum.Material.Metal, Enum.Material.Neon, Enum.Material.WoodPlanks

local GOLD = Color3.fromRGB(255, 200, 60)
local DARK = Color3.fromRGB(60, 45, 70)
local RED = Color3.fromRGB(225, 60, 70)
local UPRIGHT = CFrame.Angles(0, 0, math.pi / 2) -- stands a cylinder on its end

local function piece(shape: Enum.PartType, size: Vector3, at: CFrame, color: Color3, material: Enum.Material?): Piece
	return { Shape = shape, Size = size, At = at, Color = color, Material = material }
end

local function crackedCharm(): { Piece }
	local paper = Color3.fromRGB(240, 225, 190)
	return {
		piece(BLOCK, Vector3.new(1.2, 1.8, 0.25), CFrame.new(0, -0.1, 0), paper),
		piece(BLOCK, Vector3.new(1.3, 0.3, 0.3), CFrame.new(0, 0.75, 0), RED),
		piece(BALL, Vector3.new(0.4, 0.4, 0.4), CFrame.new(0, 1.1, 0), GOLD, METAL),
		-- The crack, as a zigzag on the front.
		piece(BLOCK, Vector3.new(0.1, 0.6, 0.3), CFrame.new(0.1, 0.2, 0) * CFrame.Angles(0, 0, 0.5), DARK),
		piece(BLOCK, Vector3.new(0.1, 0.6, 0.3), CFrame.new(0.1, -0.25, 0) * CFrame.Angles(0, 0, -0.5), DARK),
		piece(BLOCK, Vector3.new(0.1, 0.5, 0.3), CFrame.new(0.1, -0.7, 0) * CFrame.Angles(0, 0, 0.5), DARK),
	}
end

local function jadeFan(): { Piece }
	local pieces = {
		piece(CYLINDER, Vector3.new(0.35, 0.5, 0.5), CFrame.new(0, -0.9, 0) * CFrame.Angles(0, math.pi / 2, 0), GOLD, METAL),
	}
	for index = -3, 3 do
		local turn = CFrame.new(0, -0.9, index * 0.02) * CFrame.Angles(0, 0, -index * 0.32)
		local green = if index % 2 == 0 then Color3.fromRGB(60, 200, 130) else Color3.fromRGB(130, 235, 180)
		table.insert(pieces, piece(BLOCK, Vector3.new(0.6, 1.8, 0.1), turn * CFrame.new(0, 1.05, 0), green))
		table.insert(pieces, piece(BLOCK, Vector3.new(0.64, 0.15, 0.14), turn * CFrame.new(0, 1.9, 0), GOLD, METAL))
	end
	return pieces
end

local function dragonBell(): { Piece }
	local horn = Color3.fromRGB(250, 240, 215)
	return {
		piece(CYLINDER, Vector3.new(0.4, 1, 1), CFrame.new(0, 0.7, 0) * UPRIGHT, GOLD, METAL),
		piece(CYLINDER, Vector3.new(0.9, 1.4, 1.4), CFrame.new(0, 0.1, 0) * UPRIGHT, GOLD, METAL),
		piece(CYLINDER, Vector3.new(0.3, 1.9, 1.9), CFrame.new(0, -0.45, 0) * UPRIGHT, RED),
		piece(BALL, Vector3.new(0.6, 0.6, 0.6), CFrame.new(0, -0.7, 0), DARK, METAL),
		piece(BLOCK, Vector3.new(0.2, 0.8, 0.2), CFrame.new(-0.5, 1.15, 0) * CFrame.Angles(0, 0, 0.5), horn),
		piece(BLOCK, Vector3.new(0.2, 0.8, 0.2), CFrame.new(0.5, 1.15, 0) * CFrame.Angles(0, 0, -0.5), horn),
		piece(BALL, Vector3.new(0.3, 0.3, 0.3), CFrame.new(-0.3, 0.2, -0.65), RED, NEON),
		piece(BALL, Vector3.new(0.3, 0.3, 0.3), CFrame.new(0.3, 0.2, -0.65), RED, NEON),
	}
end

local function moonMirror(): { Piece }
	local silver = Color3.fromRGB(200, 210, 235)
	local facing = CFrame.Angles(0, math.pi / 2, 0) -- points a cylinder's flat side forward
	return {
		piece(CYLINDER, Vector3.new(0.25, 1.9, 1.9), CFrame.new(0, 0.4, 0) * facing, silver, METAL),
		piece(CYLINDER, Vector3.new(0.32, 1.5, 1.5), CFrame.new(0, 0.4, 0) * facing, Color3.fromRGB(70, 80, 170)),
		-- A pale disc with a darker one in front leaves a crescent.
		piece(CYLINDER, Vector3.new(0.38, 1.1, 1.1), CFrame.new(0, 0.4, 0) * facing, Color3.fromRGB(255, 245, 190), NEON),
		piece(CYLINDER, Vector3.new(0.44, 0.9, 0.9), CFrame.new(0.2, 0.5, 0) * facing, Color3.fromRGB(70, 80, 170)),
		piece(BLOCK, Vector3.new(0.3, 1, 0.25), CFrame.new(0, -1, 0), silver, METAL),
	}
end

local function phoenixCrown(): { Piece }
	local pieces = {
		piece(CYLINDER, Vector3.new(0.5, 1.8, 1.8), CFrame.new(0, -0.6, 0) * UPRIGHT, GOLD, METAL),
		piece(CYLINDER, Vector3.new(0.52, 1.5, 1.5), CFrame.new(0, -0.59, 0) * UPRIGHT, RED),
	}
	for index = 0, 6 do
		local turn = CFrame.Angles(0, index / 7 * 2 * math.pi, 0)
		local front = index == 0
		local height = if front then 1.6 else 1
		local flame = if front then Color3.fromRGB(255, 170, 40) else Color3.fromRGB(255, 100, 40)
		table.insert(pieces, piece(BLOCK, Vector3.new(0.4, height, 0.2), turn * CFrame.new(0, height / 2 - 0.4, -0.8) * CFrame.Angles(0.15, 0, 0), flame, NEON))
	end
	table.insert(pieces, piece(BALL, Vector3.new(0.45, 0.45, 0.45), CFrame.new(0, -0.55, -0.9), Color3.fromRGB(90, 225, 255), NEON))
	return pieces
end

local function crate(body: Color3, trim: Color3, material: Enum.Material, trimMaterial: Enum.Material, gem: Color3?): { Piece }
	local pieces = {
		piece(BLOCK, Vector3.new(3, 1.8, 2.2), CFrame.new(0, -0.4, 0), body, material),
		piece(BLOCK, Vector3.new(3.1, 0.7, 2.3), CFrame.new(0, 0.9, 0), body, material),
		piece(BLOCK, Vector3.new(3.2, 0.2, 2.4), CFrame.new(0, 0.5, 0), trim, trimMaterial),
		piece(BLOCK, Vector3.new(0.7, 0.8, 0.3), CFrame.new(0, 0.4, -1.2), gem or trim, if gem then NEON else trimMaterial),
	}
	for _, x in { -1.2, 1.2 } do
		table.insert(pieces, piece(BLOCK, Vector3.new(0.35, 2.7, 2.45), CFrame.new(x, 0, 0), trim, trimMaterial))
	end
	return pieces
end

local DESIGNS: { [string]: () -> { Piece } } = {
	["Cracked Charm"] = crackedCharm,
	["Jade Fan"] = jadeFan,
	["Dragon Bell"] = dragonBell,
	["Moon Mirror"] = moonMirror,
	["Phoenix Crown"] = phoenixCrown,

	["Wooden Crate"] = function()
		return crate(Color3.fromRGB(180, 120, 70), Color3.fromRGB(110, 70, 45), WOOD, Enum.Material.SmoothPlastic)
	end,
	["Silver Crate"] = function()
		return crate(Color3.fromRGB(95, 115, 175), Color3.fromRGB(215, 225, 240), Enum.Material.SmoothPlastic, METAL, Color3.fromRGB(120, 220, 255))
	end,
	["Golden Crate"] = function()
		return crate(Color3.fromRGB(150, 45, 75), GOLD, Enum.Material.SmoothPlastic, METAL, Color3.fromRGB(255, 120, 220))
	end,
}

-- Builds a relic or crate by name, facing -Z. Relics are about 2.5 studs tall.
function RelicModels.create(name: string): Model
	local design = DESIGNS[name]
	assert(design, `There is no relic or crate called {name}`)

	local model = Instance.new("Model")
	model.Name = name

	-- An invisible middle, so every model turns around the same point.
	local center = Instance.new("Part")
	center.Name = "Center"
	center.Size = Vector3.one * 0.2
	center.Transparency = 1
	center.Anchored = true
	center.CanCollide = false
	center.CanQuery = false
	center.CanTouch = false
	center.Parent = model
	model.PrimaryPart = center

	for _, info in design() do
		local part = Instance.new("Part")
		part.Shape = info.Shape or BLOCK
		part.Size = info.Size
		part.CFrame = info.At
		part.Color = info.Color
		part.Material = info.Material or Enum.Material.SmoothPlastic
		part.TopSurface = Enum.SurfaceType.Smooth
		part.BottomSurface = Enum.SurfaceType.Smooth
		part.Anchored = true
		part.CanCollide = false
		part.CanQuery = false
		part.CanTouch = false
		part.Parent = model
	end
	return model
end

return RelicModels
