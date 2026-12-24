--!strict
-- The models of the relics, and of the chests they come from. All are SenzTenBoi's, made in Blender.
-- It is shared so the server can put them in the world and screens can show them.

local RelicModels = {}

local rgb = Color3.fromRGB
local V, C, A = Vector3.new, CFrame.new, CFrame.Angles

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

type Chest = {
	Glow: Color3, -- of its signs and gems
	Pieces: { { Name: string, Mesh: number, Texture: number?, Size: Vector3, Middle: Vector3 } }, -- without a Texture it glows
}

local CHEST_SCALE = 0.62
local CHEST_BOTTOM = -1.32 -- below the middle of the model

-- The lid is a model of its own, and turns around RelicModels.Hinge. Uploaded with SenzTenBoi's
-- account. 11,500 triangles each, and 18,000 for the golden one.
local CHESTS: { [string]: Chest } = {
	["Ninja Wooden Chest"] = {
		Glow = rgb(86, 239, 150),
		Pieces = {
			{ Name = "Base", Mesh = 133233943849031, Texture = 79126808422177, Size = V(4.074, 2.3086, 3.0968), Middle = V(0.0025, 1.1543, 0.0364) },
			{ Name = "BaseGlow", Mesh = 95760244705779, Size = V(3.6932, 1.2641, 2.7132), Middle = V(0, 1.5186, 0) },
			{ Name = "Lid", Mesh = 136673984091205, Texture = 140509049468909, Size = V(3.9452, 4.0383, 3.3418), Middle = V(0, 3.0349, -0.0861) },
			{ Name = "LidGlow", Mesh = 92270333791499, Size = V(3.6932, 3.247, 3.1556), Middle = V(0, 2.8075, -0.2142) },
		},
	},
	["Ninja Silver Chest"] = {
		Glow = rgb(70, 235, 221),
		Pieces = {
			{ Name = "Base", Mesh = 133233943849031, Texture = 133524407866214, Size = V(4.074, 2.3086, 3.0968), Middle = V(0.0025, 1.1543, 0.0364) },
			{ Name = "BaseGlow", Mesh = 95760244705779, Size = V(3.6932, 1.2641, 2.7132), Middle = V(0, 1.5186, 0) },
			{ Name = "Lid", Mesh = 136673984091205, Texture = 132605236528553, Size = V(3.9452, 4.0383, 3.3418), Middle = V(0, 3.0349, -0.0861) },
			{ Name = "LidGlow", Mesh = 92270333791499, Size = V(3.6932, 3.247, 3.1556), Middle = V(0, 2.8075, -0.2142) },
		},
	},
	["Ninja Golden Chest"] = {
		Glow = rgb(255, 226, 120),
		Pieces = {
			{ Name = "Base", Mesh = 111382272349263, Texture = 96457284742092, Size = V(4.3624, 2.3086, 3.0772), Middle = V(0, 1.1543, 0.0462) },
			{ Name = "BaseGlow", Mesh = 86588771330501, Size = V(2.45, 0.686, 0.0308), Middle = V(0, 0.868, 1.2754) },
			{ Name = "Lid", Mesh = 75853742628974, Texture = 87413611832893, Size = V(3.9452, 4.1363, 3.3418), Middle = V(0, 3.0839, -0.0861) },
			{ Name = "LidGlow", Mesh = 72928147380452, Size = V(1.1879, 3.492, 2.142), Middle = V(0, 2.93, -0.721) },
		},
	},
}

-- Where the lid of a chest turns, from the middle of its model.
RelicModels.Hinge = V(0, 2.226 * CHEST_SCALE + CHEST_BOTTOM, 1.498 * CHEST_SCALE)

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

	local function addMesh(size: Vector3, at: CFrame, id: number, texture: number?, scale: number): Part
		local part = addPart(model, size * scale, at)
		part.Material = if texture then Enum.Material.SmoothPlastic else Enum.Material.Neon
		local mesh = Instance.new("SpecialMesh")
		mesh.MeshType = Enum.MeshType.FileMesh
		mesh.MeshId = `rbxassetid://{id}`
		if texture then
			mesh.TextureId = `rbxassetid://{texture}`
		end
		mesh.Scale = Vector3.one * scale
		mesh.Parent = part
		return part
	end

	if relic then
		for _, info in relic.Parts do
			addMesh(info.Size, relic.At * C((info.X or 0) * relic.Scale, 0, 0), info.Mesh, relic.Texture, relic.Scale)
		end
	else
		for _, info in chest.Pieces do
			local at = C(info.Middle * CHEST_SCALE + V(0, CHEST_BOTTOM, 0))
			local part = addMesh(info.Size, at, info.Mesh, info.Texture, CHEST_SCALE)
			part.Name = info.Name
			if not info.Texture then
				part.Color = chest.Glow
			end
		end
	end
	return model
end

return RelicModels
