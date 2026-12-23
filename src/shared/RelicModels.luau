--!strict
-- The models of the relics, and of the chests they come from. The relics are SenzTenBoi's, made in
-- Blender. The chests are built here from parts. It is shared so the server can put them in the
-- world and screens can show them.

local Surfaces = require(script.Parent.Surfaces)

local RelicModels = {}

local rgb = Color3.fromRGB
local V, C, A = Vector3.new, CFrame.new, CFrame.Angles
local PI = math.pi

-- Relics

-- How a relic stands, in degrees. Roblox already turns a model from Blender to face -Z.
local function turned(roll: number, pitch: number, yaw: number): CFrame
	return A(0, 0, math.rad(roll)) * A(math.rad(pitch), 0, 0) * A(0, math.rad(yaw), 0)
end

type Relic = {
	Texture: number,
	Scale: number, -- so that it fills its picture in the menus
	At: CFrame, -- puts its middle in the middle of the model
	Parts: { { Mesh: number, Size: Vector3, X: number? } }, -- Size is the mesh's own. X is how far it is to the side.
}

-- Uploaded with SenzTenBoi's account. 470 to 3,460 triangles each.
local RELICS: { [string]: Relic } = {
	-- Common
	["Initiate's Bandana"] = { Texture = 134876374532044, Scale = 1.893, At = C(0.031, -0.098, 0.036) * turned(0, -12, 14), Parts = { { Mesh = 116758724638543, Size = V(1.606, 0.732, 1.68) } } },
	["Stray Scroll"] = { Texture = 129021901765308, Scale = 1.015, At = C(-0.008, 0.049, 0) * turned(6, 0, 0), Parts = { { Mesh = 121977717822406, Size = V(2.03, 2.956, 0.582) } } },
	["Tarnished Steel"] = { Texture = 139847537468282, Scale = 1.87, At = C(0.079, -0.038, 0) * turned(35, 0, 12), Parts = { { Mesh = 100314405600515, Size = V(0.903, 2.102, 0.167) } } },

	-- Uncommon
	["Silent Clog"] = { Texture = 113169037043607, Scale = 1.474, At = C(-0.005, 0.058, -0.193) * turned(0, -14, 40), Parts = { { Mesh = 104962164463394, Size = V(0.661, 1.199, 1.35), X = -0.3717 }, { Mesh = 134903843897534, Size = V(0.661, 1.199, 1.35), X = 0.3717 } } },
	["Amber Vial"] = { Texture = 108730236428016, Scale = 1.208, At = C(0.111, -0.036, -0.054) * turned(-14, -10, 18), Parts = { { Mesh = 133829266804254, Size = V(2.619, 0.809, 0.804) } } },
	["Paper Talisman"] = { Texture = 88963607795745, Scale = 1.364, At = C(0.039, 0.045, 0) * turned(-8, 0, 0), Parts = { { Mesh = 100760437193468, Size = V(0.941, 2.421, 0.125) } } },

	-- Rare
	["Woven Vest"] = { Texture = 135209568281831, Scale = 0.942, At = C(-0.009, 0, 0.005) * turned(0, 0, 12), Parts = { { Mesh = 88106816883852, Size = V(2.13, 3.017, 1.498) } } },
	["Crimson Fan"] = { Texture = 107995885563565, Scale = 0.903, At = C(-0.157, 0, 0) * turned(32, 0, 0), Parts = { { Mesh = 74460847373090, Size = V(1.99, 4.2, 0.287) } } },
	["Silver Flute"] = { Texture = 90698385682353, Scale = 1.347, At = C(0.117, -0.084, 0) * turned(28, 0, 0), Parts = { { Mesh = 138507671872526, Size = V(2.6, 0.602, 0.24) } } },

	-- Fabled
	["The Hungry Blade"] = { Texture = 128990257053812, Scale = 0.866, At = C(-0.239, -0.128, 0.058) * turned(38, 0, 12), Parts = { { Mesh = 116727728143097, Size = V(1.705, 4.6, 0.755) } } },
	["Amber Gourd"] = { Texture = 126979807657844, Scale = 1.157, At = C(-0.111, -0.005, 0) * turned(8, 0, 0), Parts = { { Mesh = 85539626518102, Size = V(1.448, 2.6, 1.479) } } },
	["The Ninth Seal"] = { Texture = 115536104020575, Scale = 1.156, At = C(0, 0, 0) * turned(0, 0, 0), Parts = { { Mesh = 131675074045851, Size = V(2.58, 2.6, 0.449) } } },

	-- Divine
	["The Sage's Eye"] = { Texture = 104307153261586, Scale = 1.355, At = C(0, 0, 0) * turned(0, 0, 0), Parts = { { Mesh = 113210553799512, Size = V(2.3, 2.3, 0.382) } } },
	["Twin Dawn Rings"] = { Texture = 94676763070010, Scale = 1.356, At = C(0, 0, 0) * turned(0, 0, 0), Parts = { { Mesh = 120098729713049, Size = V(2.3, 2.3, 0.378) } } },
	["The First Fruit"] = { Texture = 103322202455379, Scale = 1.897, At = C(-0.231, 0.048, 0.006) * turned(6, 0, 14), Parts = { { Mesh = 109537790054407, Size = V(1.619, 1.7, 1.261) } } },
}

-- Chests

type Piece = {
	Shape: Enum.PartType?, -- a block if left out
	Size: Vector3,
	At: CFrame, -- from the middle of the model
	Color: Color3,
	Material: Enum.Material?, -- studded plastic if left out
}

local BLOCK, BALL, CYLINDER = Enum.PartType.Block, Enum.PartType.Ball, Enum.PartType.Cylinder
local METAL, NEON, WOOD = Enum.Material.Metal, Enum.Material.Neon, Enum.Material.Wood

local GOLD, SILVER = rgb(255, 200, 60), rgb(214, 222, 238)
local INK, IRON = rgb(38, 32, 44), rgb(92, 96, 112)
local OAK, WALNUT = rgb(176, 118, 70), rgb(98, 62, 42)
local FACING = A(0, PI / 2, 0) -- points a cylinder's flat side forward

local function piece(shape: Enum.PartType, size: Vector3, at: CFrame, color: Color3, material: Enum.Material?): Piece
	return { Shape = shape, Size = size, At = at, Color = color, Material = material }
end

-- A ninja's chest: a round lid, metal bands, and a throwing star for a lock. CrateOpening cuts it
-- at a height of 0.5, so nothing that is turned may cross that line, apart from the lock.
type ChestLook = { Body: Color3, Lid: Color3, Trim: Color3, Metal: Enum.Material, Star: Color3, StarMaterial: Enum.Material, Cloth: Color3 }
local function ninjaChest(look: ChestLook): { Piece }
	local pieces: { Piece } = {
		piece(BLOCK, V(3, 1.75, 2.2), C(0, -0.4, 0), look.Body, WOOD),
		piece(BLOCK, V(3.16, 0.24, 2.36), C(0, -1.2, 0), look.Trim, look.Metal),
		piece(BLOCK, V(3.12, 0.16, 2.32), C(0, 0.4, 0), look.Trim, look.Metal),
		-- The lid, rounder towards the top
		piece(BLOCK, V(3.12, 0.34, 2.32), C(0, 0.7, 0), look.Lid, WOOD),
		piece(BLOCK, V(3.02, 0.3, 1.96), C(0, 1, 0), look.Lid, WOOD),
		piece(BLOCK, V(2.92, 0.22, 1.3), C(0, 1.24, 0), look.Lid, WOOD),
		-- A cloth tied around it, with its knot on the lid
		piece(BLOCK, V(0.5, 1.7, 2.26), C(0, -0.42, 0), look.Cloth),
		piece(BALL, V(0.5, 0.36, 0.5), C(0, 1.42, 0), look.Cloth),
		piece(BLOCK, V(0.7, 0.16, 0.34), C(0.42, 1.44, 0) * A(0, 0.3, 0.3), look.Cloth),
		piece(BLOCK, V(0.7, 0.16, 0.34), C(-0.42, 1.44, 0) * A(0, -0.3, -0.3), look.Cloth),
		piece(BLOCK, V(0.5, 0.36, 2.38), C(0, 0.7, 0), look.Cloth),
		piece(BLOCK, V(0.5, 0.32, 2.02), C(0, 1.01, 0), look.Cloth),
		piece(BLOCK, V(0.5, 0.26, 1.36), C(0, 1.25, 0), look.Cloth),
	}
	for _, x in { -1.2, 1.2 } do
		table.insert(pieces, piece(BLOCK, V(0.32, 1.7, 2.3), C(x, -0.42, 0), look.Trim, look.Metal))
		table.insert(pieces, piece(BLOCK, V(0.32, 0.38, 2.4), C(x, 0.7, 0), look.Trim, look.Metal))
		table.insert(pieces, piece(BLOCK, V(0.32, 0.36, 2.04), C(x, 1, 0), look.Trim, look.Metal))
		table.insert(pieces, piece(BLOCK, V(0.32, 0.28, 1.38), C(x, 1.25, 0), look.Trim, look.Metal))
	end
	-- The throwing star
	for _, turn in { PI / 4, -PI / 4 } do
		table.insert(pieces, piece(BLOCK, V(0.26, 1.05, 0.12), C(0, 0.1, -1.24) * A(0, 0, turn), look.Star, look.StarMaterial))
	end
	table.insert(pieces, piece(BLOCK, V(0.5, 0.5, 0.16), C(0, 0.1, -1.25), look.Star, look.StarMaterial))
	table.insert(pieces, piece(CYLINDER, V(0.2, 0.26, 0.26), C(0, 0.1, -1.27) * FACING, INK))
	return pieces
end

local CHESTS: { [string]: () -> { Piece } } = {
	["Ninja Wooden Chest"] = function()
		return ninjaChest({ Body = OAK, Lid = rgb(160, 104, 62), Trim = WALNUT, Metal = WOOD, Star = IRON, StarMaterial = METAL, Cloth = rgb(62, 108, 92) })
	end,
	["Ninja Silver Chest"] = function()
		return ninjaChest({ Body = rgb(64, 82, 128), Lid = rgb(76, 98, 150), Trim = SILVER, Metal = METAL, Star = rgb(150, 226, 255), StarMaterial = NEON, Cloth = rgb(236, 240, 250) })
	end,
	["Ninja Golden Chest"] = function()
		return ninjaChest({ Body = rgb(126, 28, 48), Lid = rgb(158, 36, 56), Trim = GOLD, Metal = METAL, Star = rgb(255, 232, 130), StarMaterial = NEON, Cloth = rgb(52, 34, 70) })
	end,
}

local function addPart(model: Model, size: Vector3, at: CFrame): Part
	local part = Instance.new("Part")
	part.Size = size
	part.CFrame = at
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.Parent = model
	return part
end

-- Builds a relic (without stars) or chest by name, facing -Z. Relics are 2 to 4 studs across.
function RelicModels.create(name: string): Model
	local relic, chest = RELICS[name], CHESTS[name]
	assert(relic or chest, `There is no relic or chest called {name}`)

	local model = Instance.new("Model")
	model.Name = name

	-- An invisible middle, so every model turns around the same point.
	local center = addPart(model, Vector3.one * 0.2, CFrame.identity)
	center.Name = "Center"
	center.Transparency = 1
	model.PrimaryPart = center

	if relic then
		for _, info in relic.Parts do
			local part = addPart(model, info.Size * relic.Scale, relic.At * C((info.X or 0) * relic.Scale, 0, 0))
			part.Material = Enum.Material.SmoothPlastic
			local mesh = Instance.new("SpecialMesh")
			mesh.MeshType = Enum.MeshType.FileMesh
			mesh.MeshId = `rbxassetid://{info.Mesh}`
			mesh.TextureId = `rbxassetid://{relic.Texture}`
			mesh.Scale = Vector3.one * relic.Scale
			mesh.Parent = part
		end
	else
		for _, info in chest() do
			local part = addPart(model, info.Size, info.At)
			part.Shape = info.Shape or BLOCK
			part.Color = info.Color
			Surfaces.plain(part)
			if info.Material then
				part.Material = info.Material
			end
		end
	end
	return model
end

return RelicModels
