--!strict
-- The ground and the sea, as real terrain: grass that moves, sand, snow, rock and water.
-- Terrain is made of cells of 4 studs. Land.full puts its surface at any height in between.
--
-- A material has one colour in the whole game, which is why the island themes in
-- Decorations/Props each use a different one. Two things can only be set in the place itself,
-- not by a script: Terrain.Decoration (blades of grass, with a GrassLength of 0.1) and
-- Lighting.LightingStyle (Realistic).

local Workspace = game:GetService("Workspace")

local terrain = Workspace.Terrain

local CELL = 4
local CHUNK = 64 -- cells written at once
local SKIN = 0.08 -- how far the terrain stays below the block that players stand on
local DEPTH = 48 -- how far the rock under an island reaches
local HOUSE_DROP = -3 -- the ground behind an island is this much lower, below the house's floor

-- What the land is like at one spot. Both numbers are from 0 (empty) to 1 (full).
export type Sample = (x: number, y: number, z: number) -> (Enum.Material, number, number)

local Land = {}

local M = Enum.Material
local RGB = Color3.fromRGB

local COLORS: { [Enum.Material]: Color3 } = {
	[M.Grass] = RGB(100, 138, 66),
	[M.LeafyGrass] = RGB(150, 138, 70),
	[M.Snow] = RGB(212, 222, 236),
	[M.Sand] = RGB(230, 208, 162),
	[M.Mud] = RGB(74, 66, 96),
	[M.Sandstone] = RGB(216, 160, 106),
	[M.Ground] = RGB(140, 112, 84),
	[M.Rock] = RGB(124, 118, 120),
	[M.Slate] = RGB(118, 116, 126),
	[M.Cobblestone] = RGB(154, 146, 140),
	[M.Pavement] = RGB(166, 158, 150),
	[M.Limestone] = RGB(196, 190, 178),
	[M.Basalt] = RGB(74, 68, 88),
}

-- Colours for the whole game. Call this once, before anything is built.
function Land.setup()
	terrain:Clear()
	for material, color in COLORS do
		terrain:SetMaterialColor(material, color)
	end
	terrain.WaterColor = RGB(44, 112, 142)
	terrain.WaterTransparency = 0.45
	terrain.WaterReflectance = 0.55
	terrain.WaterWaveSize = 0.13
	terrain.WaterWaveSpeed = 9
end

-- A square of sea around a point. Its surface is at top.
function Land.sea(middle: Vector3, reach: number, top: number)
	terrain:FillBlock(CFrame.new(middle.X, top - CELL, middle.Z), Vector3.new(reach * 2, CELL * 2, reach * 2), M.Water)
end

local function snap(at: number): number
	return math.round(at / CELL) * CELL
end

-- Asks sample about the middle of every cell in a box, and writes what it says. The corners
-- have to be at multiples of 4.
function Land.write(low: Vector3, high: Vector3, sample: Sample)
	local sizeY = math.round((high.Y - low.Y) / CELL)
	local function grid<T>(sizeX: number, sizeZ: number, empty: T): { { { T } } }
		local all: { { { T } } } = {}
		for x = 1, sizeX do
			local plane: { { T } } = {}
			for y = 1, sizeY do
				plane[y] = table.create(sizeZ, empty)
			end
			all[x] = plane
		end
		return all
	end
	for startX = low.X, high.X - CELL, CHUNK * CELL do
		for startZ = low.Z, high.Z - CELL, CHUNK * CELL do
			local sizeX = math.min(CHUNK, math.round((high.X - startX) / CELL))
			local sizeZ = math.min(CHUNK, math.round((high.Z - startZ) / CELL))
			local materials = grid(sizeX, sizeZ, M.Air)
			local solid = grid(sizeX, sizeZ, 0)
			local liquid = grid(sizeX, sizeZ, 0)
			for x = 1, sizeX do
				for z = 1, sizeZ do
					for y = 1, sizeY do
						local material, full, wet = sample(startX + (x - 0.5) * CELL, low.Y + (y - 0.5) * CELL, startZ + (z - 0.5) * CELL)
						if full > 0 then
							materials[x][y][z] = material
							solid[x][y][z] = full
						end
						liquid[x][y][z] = wet
					end
				end
			end
			local region = Region3.new(Vector3.new(startX, low.Y, startZ), Vector3.new(startX + sizeX * CELL, high.Y, startZ + sizeZ * CELL))
			terrain:WriteVoxelChannels(region, CELL, { SolidMaterial = materials, SolidOccupancy = solid, LiquidOccupancy = liquid })
		end
	end
end

-- How full a cell has to be, for the ground to end this far past its middle. Measured: the
-- surface then comes out within 0.2 studs of where it should be, also on slopes.
function Land.full(past: number): number
	return math.clamp(past / CELL, 0, 1)
end

-- A player's island: flat on top, with a soft uneven edge, and rock that narrows underneath.
-- middle is the middle of its surface, half is half its width and length, and back is how far
-- behind it the ground reaches, a little lower, for the house to stand on.
-- Where isBare says so, there is worn earth instead, because blades of grass would hide paths.
function Land.island(middle: Vector3, half: Vector2, back: number, material: Enum.Material, seed: number, isBare: ((x: number, z: number) -> boolean)?)
	local reach = 12
	local low = Vector3.new(snap(middle.X - half.X - reach), middle.Y - DEPTH, snap(middle.Z - half.Y - reach))
	local high = Vector3.new(snap(middle.X + half.X + reach), middle.Y, snap(middle.Z + half.Y + back + reach))
	Land.write(low, high, function(x, y, z)
		local across, along = math.abs(x - middle.X) - half.X, z - middle.Z
		local behind = along > half.Y - 1
		local past = math.max(across, if behind then along - half.Y - back else -along - half.Y)
		local down = y - middle.Y
		-- The lower it is, the narrower: gentle at first, then quickly, in a few hanging points.
		local inset = if down > -5 then (-down - 2) * -0.5 else 1.5 + (-down - 5) * 0.62
		local noise = math.noise(x * 0.09, z * 0.09, seed) * 3
		local points = math.noise(x * 0.055, z * 0.055, seed + 9) * math.clamp((-down - 10) * 0.7, 0, 22)
		local height = if behind then HOUSE_DROP else -SKIN
		local inside = Land.full(-past - inset + points + noise * (if down > -3 then 0.15 else 1))
		local full = math.min(inside, Land.full(height - down), Land.full(down + DEPTH))
		local top = if isBare and isBare(x - middle.X, z - middle.Z) then M.Ground else material
		return if down > (if behind then -7 else -5) then top elseif down > -11 then M.Ground else M.Rock, full, 0
	end)
end

return Land
