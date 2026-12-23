--!strict
-- Builds the models for relics and the chests they come from. Every design is ours.
-- It is shared so the server can put them in the world and screens can show them.

local Surfaces = require(script.Parent.Surfaces)

local RelicModels = {}

type Piece = {
	Shape: Enum.PartType?, -- a block if left out
	Size: Vector3,
	At: CFrame, -- from the middle of the model
	Color: Color3,
	Material: Enum.Material?, -- studded plastic if left out
}

local BLOCK, BALL, CYLINDER, WEDGE = Enum.PartType.Block, Enum.PartType.Ball, Enum.PartType.Cylinder, Enum.PartType.Wedge
local METAL, NEON, WOOD = Enum.Material.Metal, Enum.Material.Neon, Enum.Material.Wood

local rgb = Color3.fromRGB
local V, C, A = Vector3.new, CFrame.new, CFrame.Angles
local PI = math.pi

local GOLD, SILVER = rgb(255, 200, 60), rgb(214, 222, 238)
local INK, IRON = rgb(38, 32, 44), rgb(92, 96, 112)
local RED, PAPER = rgb(214, 48, 60), rgb(244, 232, 202)
local OAK, WALNUT = rgb(176, 118, 70), rgb(98, 62, 42)
local UPRIGHT = A(0, 0, PI / 2) -- stands a cylinder on its end
local FACING = A(0, PI / 2, 0) -- points a cylinder's flat side forward

local function piece(shape: Enum.PartType, size: Vector3, at: CFrame, color: Color3, material: Enum.Material?): Piece
	return { Shape = shape, Size = size, At = at, Color = color, Material = material }
end

-- A ring of short pieces. at is its middle, and it lies flat.
local function ring(list: { Piece }, at: CFrame, radius: number, thick: Vector2, count: number, color: Color3, material: Enum.Material?)
	local length = 2 * PI * radius / count * 1.12
	for index = 1, count do
		table.insert(list, piece(BLOCK, V(length, thick.Y, thick.X), at * A(0, index / count * 2 * PI, 0) * C(0, 0, radius), color, material))
	end
end

-- A cord with two loose ends, hanging from a place.
local function tassel(list: { Piece }, at: CFrame, color: Color3)
	table.insert(list, piece(BALL, V(0.26, 0.26, 0.26), at, GOLD, METAL))
	table.insert(list, piece(BLOCK, V(0.1, 0.6, 0.1), at * C(-0.07, -0.38, 0) * A(0, 0, -0.12), color))
	table.insert(list, piece(BLOCK, V(0.1, 0.6, 0.1), at * C(0.07, -0.38, 0) * A(0, 0, 0.12), color))
end

-- Common

local function bandana(): { Piece }
	local pieces: { Piece } = {}
	local cloth, dot = rgb(204, 58, 62), rgb(250, 236, 214)
	local tilt = C(0, 0.15, 0) * A(-0.28, 0, 0)
	ring(pieces, tilt, 0.95, Vector2.new(0.14, 0.62), 16, cloth)
	ring(pieces, tilt * C(0, 0.3, 0), 0.97, Vector2.new(0.16, 0.1), 16, rgb(158, 38, 48))
	ring(pieces, tilt * C(0, -0.3, 0), 0.97, Vector2.new(0.16, 0.1), 16, rgb(158, 38, 48))
	for index = -2, 2 do
		table.insert(pieces, piece(CYLINDER, V(0.06, 0.2, 0.2), tilt * A(0, index * 0.42, 0) * C(0, if index % 2 == 0 then 0.06 else -0.08, -1.03) * FACING, dot))
	end
	-- The knot, and its two ends, on the side.
	table.insert(pieces, piece(BALL, V(0.42, 0.46, 0.42), tilt * C(1.02, 0, -0.1), cloth))
	table.insert(pieces, piece(BLOCK, V(0.32, 1.15, 0.08), tilt * C(1.22, -0.62, -0.2) * A(0, 0, 0.3), cloth))
	table.insert(pieces, piece(BLOCK, V(0.3, 0.9, 0.08), tilt * C(1, -0.58, -0.3) * A(0, 0, -0.1), rgb(178, 46, 54)))
	return pieces
end

local function scroll(): { Piece }
	local pieces: { Piece } = {
		piece(CYLINDER, V(1.9, 0.62, 0.62), C(0, 0.75, 0), PAPER),
		piece(BLOCK, V(1.6, 1.6, 0.06), C(0, -0.1, -0.27) * A(0.06, 0, 0), PAPER),
		piece(CYLINDER, V(1.7, 0.26, 0.26), C(0, -0.92, -0.32), rgb(226, 208, 168)),
	}
	for _, side in { -1, 1 } do
		table.insert(pieces, piece(CYLINDER, V(0.22, 0.42, 0.42), C(side * 1.05, 0.75, 0), WALNUT, WOOD))
		table.insert(pieces, piece(BALL, V(0.34, 0.34, 0.34), C(side * 1.24, 0.75, 0), RED))
	end
	-- Hasty writing: a big sign, and two short lines.
	for index, line in { { -0.1, 0.32, 0.7, 0.1 }, { -0.1, 0.08, 0.95, -0.06 }, { -0.1, -0.2, 0.6, 0.05 } } do
		table.insert(pieces, piece(BLOCK, V(line[3], 0.1, 0.04), C(line[1], line[2], -0.33 + index * 0.012) * A(0, 0, line[4]), INK))
	end
	table.insert(pieces, piece(BLOCK, V(0.1, 0.72, 0.04), C(-0.1, 0.08, -0.33) * A(0, 0, 0.08), INK))
	table.insert(pieces, piece(BLOCK, V(0.3, 0.3, 0.04), C(0.5, -0.55, -0.35), RED))
	return pieces
end

local function tarnishedSteel(): { Piece }
	local steel, rust = rgb(142, 146, 154), rgb(156, 86, 50)
	local lean = A(0, 0, -0.55)
	return {
		piece(BLOCK, V(0.5, 1.35, 0.16), lean * C(0, 0.55, 0), steel, METAL),
		piece(WEDGE, V(0.16, 0.55, 0.5), lean * C(0, 1.5, 0) * A(0, PI / 2, 0), steel, METAL), -- the broken tip
		piece(BLOCK, V(0.1, 1.3, 0.2), lean * C(0.22, 0.55, 0), rgb(196, 200, 208), METAL),
		piece(BLOCK, V(0.34, 0.3, 0.19), lean * C(-0.06, 0.9, 0) * A(0, 0, 0.3), rust, Enum.Material.CorrodedMetal),
		piece(BLOCK, V(0.26, 0.42, 0.19), lean * C(0.08, 0.2, 0) * A(0, 0, -0.4), rust, Enum.Material.CorrodedMetal),
		piece(BLOCK, V(0.98, 0.2, 0.34), lean * C(0, -0.2, 0), IRON, METAL),
		piece(CYLINDER, V(0.95, 0.3, 0.3), lean * C(0, -0.75, 0) * UPRIGHT, rgb(110, 74, 58)),
		piece(CYLINDER, V(0.1, 0.36, 0.36), lean * C(0, -0.5, 0) * UPRIGHT, PAPER),
		piece(CYLINDER, V(0.1, 0.36, 0.36), lean * C(0, -0.75, 0) * UPRIGHT, PAPER),
		piece(CYLINDER, V(0.1, 0.36, 0.36), lean * C(0, -1, 0) * UPRIGHT, PAPER),
		piece(BALL, V(0.42, 0.42, 0.42), lean * C(0, -1.28, 0), IRON, METAL),
	}
end

-- Uncommon

local function silentClog(): { Piece }
	local at = A(-0.75, 0.6, 0)
	local pieces: { Piece } = {
		piece(BLOCK, V(1.05, 0.22, 2.1), at * C(0, 0.2, 0), OAK, WOOD),
		piece(BLOCK, V(1.07, 0.06, 1.7), at * C(0, 0.32, 0), rgb(206, 152, 98), WOOD),
	}
	for _, z in { -0.5, 0.55 } do
		table.insert(pieces, piece(BLOCK, V(1, 0.62, 0.28), at * C(0, -0.2, z), WALNUT, WOOD))
		-- Soft wraps under the teeth, which make it silent.
		table.insert(pieces, piece(BLOCK, V(1.08, 0.26, 0.42), at * C(0, -0.48, z), rgb(196, 204, 214)))
	end
	for _, side in { -1, 1 } do
		table.insert(pieces, piece(BLOCK, V(0.17, 0.17, 1.15), at * C(side * 0.26, 0.55, -0.02) * A(-0.12, side * 0.5, 0), rgb(62, 92, 170)))
	end
	table.insert(pieces, piece(BALL, V(0.3, 0.3, 0.3), at * C(0, 0.52, -0.5), GOLD, METAL))
	return pieces
end

local function amberVial(): { Piece }
	local glass = rgb(255, 226, 170)
	local pieces: { Piece } = {
		piece(BALL, V(1.5, 1.5, 1.5), C(0, -0.35, 0), rgb(255, 160, 40), NEON),
		piece(CYLINDER, V(0.5, 0.52, 0.52), C(0, 0.55, 0) * UPRIGHT, glass),
		piece(CYLINDER, V(0.14, 0.72, 0.72), C(0, 0.8, 0) * UPRIGHT, glass),
		piece(CYLINDER, V(0.4, 0.46, 0.46), C(0, 1.02, 0) * UPRIGHT, rgb(150, 100, 62), WOOD),
		piece(CYLINDER, V(0.18, 0.62, 0.62), C(0, 0.42, 0) * UPRIGHT, RED),
		piece(BLOCK, V(0.66, 0.5, 0.08), C(0, -0.4, -0.75), PAPER),
		piece(BLOCK, V(0.1, 0.3, 0.06), C(-0.12, -0.4, -0.8) * A(0, 0, 0.3), INK),
		piece(BLOCK, V(0.1, 0.3, 0.06), C(0.12, -0.4, -0.8) * A(0, 0, -0.3), INK),
		piece(BALL, V(0.26, 0.26, 0.26), C(-0.42, 0.08, -0.5), rgb(255, 246, 214), NEON), -- the shine
	}
	tassel(pieces, C(0.4, 0.36, -0.2), RED)
	return pieces
end

local function paperTalisman(): { Piece }
	local pieces: { Piece } = {
		piece(BLOCK, V(1.1, 1.3, 0.08), C(0, 0.5, 0) * A(-0.08, 0, 0), PAPER),
		piece(BLOCK, V(1.1, 1.15, 0.08), C(0, -0.65, -0.03) * A(0.12, 0, 0), PAPER),
	}
	for _, side in { -1, 1 } do
		table.insert(pieces, piece(BLOCK, V(0.1, 1.3, 0.1), C(side * 0.46, 0.5, -0.01) * A(-0.08, 0, 0), RED))
		table.insert(pieces, piece(BLOCK, V(0.1, 1.15, 0.1), C(side * 0.46, -0.65, -0.04) * A(0.12, 0, 0), RED))
	end
	table.insert(pieces, piece(BLOCK, V(1.1, 0.1, 0.1), C(0, 1.08, 0.04), RED))
	table.insert(pieces, piece(BLOCK, V(1.1, 0.1, 0.1), C(0, -1.16, -0.1), RED))
	-- Our own sign: a roof, a sun and three drops.
	for _, side in { -1, 1 } do
		table.insert(pieces, piece(BLOCK, V(0.5, 0.1, 0.06), C(side * 0.17, 0.72, -0.06) * A(0, 0, side * -0.5), INK))
	end
	table.insert(pieces, piece(CYLINDER, V(0.06, 0.4, 0.4), C(0, 0.28, -0.06) * FACING, RED))
	for index = 0, 2 do
		table.insert(pieces, piece(BLOCK, V(0.14 + index * 0.1, 0.1, 0.06), C(0, -0.25 - index * 0.26, -0.09), INK))
	end
	table.insert(pieces, piece(BALL, V(0.3, 0.3, 0.3), C(0, 1.24, 0.04), GOLD, METAL))
	return pieces
end

-- Rare

local function wovenVest(): { Piece }
	local cloth, dark, cord = rgb(72, 104, 92), rgb(48, 72, 66), rgb(228, 190, 112)
	local pieces: { Piece } = {
		piece(BLOCK, V(1.7, 1.75, 0.7), C(0, -0.15, 0), cloth),
		piece(BLOCK, V(0.34, 1.76, 0.74), C(0, -0.15, 0), dark),
		piece(BLOCK, V(1.78, 0.28, 0.78), C(0, -0.62, 0), WALNUT),
		piece(BLOCK, V(0.4, 0.36, 0.1), C(0, -0.62, -0.42), GOLD, METAL),
	}
	for _, side in { -1, 1 } do
		table.insert(pieces, piece(BLOCK, V(0.5, 0.5, 0.76), C(side * 0.55, 0.92, 0), cloth))
		for step = 0, 2 do -- shoulder plates, one over the other
			table.insert(pieces, piece(BLOCK, V(0.62, 0.16, 0.9), C(side * (0.95 + step * 0.13), 0.95 - step * 0.2, 0) * A(0, 0, side * -0.45), if step % 2 == 0 then rgb(170, 58, 58) else cord))
		end
		for row = 0, 3 do -- the weave
			table.insert(pieces, piece(BLOCK, V(0.5, 0.09, 0.05), C(side * 0.5, 0.5 - row * 0.26, -0.37) * A(0, 0, side * (if row % 2 == 0 then 0.35 else -0.35)), cord))
		end
	end
	return pieces
end

local function crimsonFan(): { Piece }
	local pieces: { Piece } = {
		piece(CYLINDER, V(0.4, 0.46, 0.46), C(0, -0.95, 0) * FACING, GOLD, METAL),
	}
	for index = -4, 4 do
		local turn = C(0, -0.95, index * 0.02) * A(0, 0, -index * 0.27)
		table.insert(pieces, piece(BLOCK, V(0.54, 1.45, 0.08), turn * C(0, 1.15, 0), if index % 2 == 0 then rgb(206, 34, 52) else rgb(238, 74, 78)))
		table.insert(pieces, piece(BLOCK, V(0.58, 0.14, 0.12), turn * C(0, 1.85, 0), GOLD, METAL))
		table.insert(pieces, piece(BLOCK, V(0.12, 0.9, 0.12), turn * C(0, 0.4, 0), INK))
	end
	table.insert(pieces, piece(CYLINDER, V(0.2, 0.62, 0.62), C(0, 0.28, -0.1) * FACING, rgb(255, 214, 120), NEON)) -- a low sun
	tassel(pieces, C(0, -1.2, -0.1), RED)
	return pieces
end

local function silverFlute(): { Piece }
	local lean = A(0, 0, 0.6)
	local pieces: { Piece } = {
		piece(CYLINDER, V(2.9, 0.4, 0.4), lean, SILVER, METAL),
		piece(CYLINDER, V(0.3, 0.52, 0.52), lean * C(-1.45, 0, 0), GOLD, METAL),
		piece(CYLINDER, V(0.3, 0.52, 0.52), lean * C(1.45, 0, 0), GOLD, METAL),
		piece(CYLINDER, V(0.14, 0.48, 0.48), lean * C(0.72, 0, 0), rgb(96, 150, 220)),
		piece(BLOCK, V(0.3, 0.2, 0.1), lean * C(1.05, 0, -0.18), INK),
	}
	for index = 0, 4 do
		table.insert(pieces, piece(CYLINDER, V(0.08, 0.2, 0.2), lean * C(0.42 - index * 0.34, 0, -0.19) * FACING, INK))
	end
	tassel(pieces, lean * C(-1.4, -0.36, 0) * A(0, 0, -0.6), rgb(96, 150, 220))
	-- Two notes of light
	table.insert(pieces, piece(BALL, V(0.26, 0.26, 0.26), C(-0.55, 0.85, -0.1), rgb(190, 230, 255), NEON))
	table.insert(pieces, piece(BALL, V(0.18, 0.18, 0.18), C(-0.95, 0.5, -0.1), rgb(190, 230, 255), NEON))
	return pieces
end

-- Fabled

local function hungryBlade(): { Piece }
	local lean = A(0, 0, -0.42)
	local steel, glow = rgb(66, 56, 82), rgb(255, 66, 84)
	local pieces: { Piece } = {
		piece(BLOCK, V(0.95, 1.9, 0.2), lean * C(0, 0.55, 0), steel, METAL),
		piece(WEDGE, V(0.2, 0.6, 0.95), lean * C(0, 1.8, 0) * A(0, PI / 2, 0), steel, METAL),
		piece(BLOCK, V(0.14, 1.8, 0.26), lean * C(-0.42, 0.55, 0), rgb(116, 98, 140), METAL),
		piece(BLOCK, V(0.2, 1.4, 0.24), lean * C(0.24, 0.5, 0), glow, NEON), -- its mouth
		piece(BLOCK, V(1.3, 0.24, 0.42), lean * C(0, -0.5, 0), INK, METAL),
		piece(CYLINDER, V(0.85, 0.3, 0.3), lean * C(0, -1, 0) * UPRIGHT, rgb(112, 34, 52)),
		piece(BALL, V(0.44, 0.44, 0.44), lean * C(0, -1.48, 0), glow, NEON),
		piece(CYLINDER, V(0.26, 0.46, 0.46), lean * C(-0.12, 1.42, 0) * FACING, rgb(255, 224, 120), NEON), -- its eye
		piece(BLOCK, V(0.1, 0.38, 0.3), lean * C(-0.12, 1.42, 0), INK),
	}
	for index = 0, 4 do -- teeth
		table.insert(pieces, piece(WEDGE, V(0.16, 0.3, 0.34), lean * C(0.6, -0.14 + index * 0.33, 0) * A(0, -PI / 2, 0), rgb(246, 238, 220)))
	end
	return pieces
end

local function amberGourd(): { Piece }
	local amber = rgb(240, 146, 36)
	local pieces: { Piece } = {
		piece(BALL, V(1.75, 1.75, 1.75), C(0, -0.5, 0), amber),
		piece(BALL, V(1.15, 1.15, 1.15), C(0, 0.62, 0), rgb(250, 172, 60)),
		piece(CYLINDER, V(0.16, 0.92, 0.92), C(0, 0.14, 0) * UPRIGHT, RED),
		piece(CYLINDER, V(0.4, 0.34, 0.34), C(0, 1.28, 0) * UPRIGHT, WALNUT, WOOD),
		piece(BLOCK, V(0.7, 0.08, 0.36), C(0.38, 1.3, 0) * A(0, 0, 0.35), rgb(88, 172, 84)),
		piece(BLOCK, V(0.5, 0.08, 0.3), C(-0.3, 1.26, -0.1) * A(0, 0.4, -0.3), rgb(66, 146, 76)),
		-- Something old, caught inside
		piece(CYLINDER, V(0.2, 0.66, 0.66), C(0, -0.5, -0.8) * FACING, rgb(255, 226, 130), NEON),
		piece(BLOCK, V(0.26, 0.26, 0.1), C(0, -0.5, -0.92) * A(0, 0, PI / 4), rgb(150, 70, 20)),
		piece(BALL, V(0.24, 0.24, 0.24), C(-0.3, 0.84, -0.42), rgb(255, 244, 206), NEON),
	}
	tassel(pieces, C(0.5, 0.1, -0.3), RED)
	return pieces
end

local function ninthSeal(): { Piece }
	local stone = rgb(74, 78, 100)
	local pieces: { Piece } = {
		piece(CYLINDER, V(0.4, 2.35, 2.35), FACING, stone, Enum.Material.Slate),
		piece(CYLINDER, V(0.46, 1.95, 1.95), FACING, rgb(50, 50, 70), Enum.Material.Slate),
		piece(CYLINDER, V(0.54, 1, 1), FACING, GOLD, METAL),
	}
	for index = 1, 9 do -- eight are dark, and the ninth is awake
		local awake = index == 9
		local at = A(0, 0, -index / 9 * 2 * PI) * C(0, 0.76, -0.24)
		table.insert(pieces, piece(BALL, V(0.32, 0.32, 0.32) * (if awake then 1.35 else 1), at, if awake then rgb(214, 110, 255) else rgb(120, 92, 160), if awake then NEON else nil))
	end
	-- A knot of two squares in the middle
	for _, turn in { 0, PI / 4 } do
		table.insert(pieces, piece(BLOCK, V(0.5, 0.5, 0.1), C(0, 0, -0.28) * A(0, 0, turn), rgb(86, 44, 120)))
	end
	table.insert(pieces, piece(BALL, V(0.3, 0.3, 0.3), C(0, 0, -0.32), rgb(214, 110, 255), NEON))
	return pieces
end

-- Divine

local function sagesEye(): { Piece }
	local pieces: { Piece } = {
		piece(BALL, V(1.45, 1.45, 1.45), C(0, 0.35, 0), rgb(240, 250, 246)),
		piece(CYLINDER, V(0.3, 0.92, 0.92), C(0, 0.35, -0.6) * FACING, rgb(36, 168, 150), NEON),
		piece(BLOCK, V(0.36, 0.36, 0.1), C(0, 0.35, -0.76) * A(0, 0, PI / 4), GOLD, NEON), -- a star for a pupil
		piece(BLOCK, V(0.14, 0.66, 0.1), C(0, 0.35, -0.75), GOLD, NEON),
		-- The stand it rests on
		piece(CYLINDER, V(0.3, 1.1, 1.1), C(0, -1.15, 0) * UPRIGHT, GOLD, METAL),
		piece(CYLINDER, V(0.5, 0.4, 0.4), C(0, -0.8, 0) * UPRIGHT, GOLD, METAL),
	}
	for index = -2, 2 do -- lashes of light
		table.insert(pieces, piece(BLOCK, V(0.14, if index == 0 then 0.6 else 0.42, 0.14), C(0, 0.35, 0) * A(0, 0, -index * 0.5) * C(0, 1.06, 0), rgb(255, 226, 130), NEON))
	end
	for _, side in { -1, 1 } do -- and two hands that hold it
		table.insert(pieces, piece(BLOCK, V(0.2, 0.9, 0.3), C(side * 0.62, -0.48, 0) * A(0, 0, side * -0.55), GOLD, METAL))
		table.insert(pieces, piece(BALL, V(0.3, 0.3, 0.3), C(side * 0.86, -0.08, 0), rgb(36, 168, 150), NEON))
	end
	return pieces
end

local function dawnRings(): { Piece }
	local pieces: { Piece } = {}
	local first, second = C(-0.45, -0.2, 0) * A(PI / 2, 0, 0) * A(0.35, 0, 0), C(0.45, -0.2, 0) * A(PI / 2, 0, 0) * A(-0.35, 0, 0)
	ring(pieces, first, 0.82, Vector2.new(0.24, 0.3), 18, GOLD, METAL)
	ring(pieces, second, 0.82, Vector2.new(0.24, 0.3), 18, rgb(255, 156, 130), METAL)
	for index, x in { -0.45, 0.45 } do
		local glow = if index == 1 then rgb(255, 176, 56) else rgb(255, 112, 150)
		table.insert(pieces, piece(BALL, V(0.56, 0.56, 0.56), C(x, 0.78, 0), glow, NEON))
		for ray = -1, 1 do
			table.insert(pieces, piece(BLOCK, V(0.1, 0.32, 0.1), C(x, 0.78, 0) * A(0, 0, -ray * 0.6) * C(0, 0.5, 0), glow, NEON))
		end
	end
	return pieces
end

local function firstFruit(): { Piece }
	local pieces: { Piece } = {
		piece(BALL, V(1.35, 1.35, 1.35), C(-0.18, 0.05, 0), rgb(255, 132, 120)),
		piece(BALL, V(1.35, 1.35, 1.35), C(0.18, 0.05, 0), rgb(255, 164, 112)),
		piece(BALL, V(0.7, 0.7, 0.7), C(0, 0.62, -0.05), rgb(255, 196, 120)),
		piece(BALL, V(0.34, 0.34, 0.34), C(-0.4, 0.4, -0.48), rgb(255, 248, 220), NEON),
		piece(CYLINDER, V(0.42, 0.14, 0.14), C(0.03, 1.02, 0) * A(0, 0, PI / 2 - 0.25), WALNUT, WOOD),
		piece(BLOCK, V(0.72, 0.08, 0.38), C(0.46, 1.08, 0) * A(0, 0.2, 0.3), rgb(112, 214, 120)),
		piece(BLOCK, V(0.56, 0.08, 0.32), C(-0.36, 1.05, 0) * A(0, -0.3, -0.35), rgb(80, 184, 108)),
		-- A golden dish on a foot
		piece(CYLINDER, V(0.16, 1.7, 1.7), C(0, -0.7, 0) * UPRIGHT, GOLD, METAL),
		piece(CYLINDER, V(0.3, 0.5, 0.5), C(0, -0.92, 0) * UPRIGHT, GOLD, METAL),
		piece(CYLINDER, V(0.16, 1, 1), C(0, -1.14, 0) * UPRIGHT, GOLD, METAL),
	}
	-- Seeds of light, circling it
	for index = 0, 5 do
		local turn = index / 6 * 2 * PI + 0.3
		table.insert(pieces, piece(BALL, V(0.17, 0.17, 0.17), C(math.cos(turn) * 1.2, 0.1 + math.sin(turn * 2) * 0.35, math.sin(turn) * 1.2), rgb(255, 226, 120), NEON))
	end
	return pieces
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

local DESIGNS: { [string]: () -> { Piece } } = {
	["Initiate's Bandana"] = bandana,
	["Stray Scroll"] = scroll,
	["Tarnished Steel"] = tarnishedSteel,
	["Silent Clog"] = silentClog,
	["Amber Vial"] = amberVial,
	["Paper Talisman"] = paperTalisman,
	["Woven Vest"] = wovenVest,
	["Crimson Fan"] = crimsonFan,
	["Silver Flute"] = silverFlute,
	["The Hungry Blade"] = hungryBlade,
	["Amber Gourd"] = amberGourd,
	["The Ninth Seal"] = ninthSeal,
	["The Sage's Eye"] = sagesEye,
	["Twin Dawn Rings"] = dawnRings,
	["The First Fruit"] = firstFruit,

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

-- Builds a relic (without stars) or chest by name, facing -Z. Relics are about 2.5 studs tall.
function RelicModels.create(name: string): Model
	local design = DESIGNS[name]
	assert(design, `There is no relic or chest called {name}`)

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
		Surfaces.plain(part)
		if info.Material then
			part.Material = info.Material
		end
		part.Anchored = true
		part.CanCollide = false
		part.CanQuery = false
		part.CanTouch = false
		part.Parent = model
	end
	return model
end

return RelicModels
