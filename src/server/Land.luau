--!strict
-- The ground and the sea, as real terrain: grass, sand, snow, rock and water.
-- Terrain is made of cells of 4 studs. Land.full puts its surface at any height in between.
--
-- A material has one colour in the whole game, which is why the island themes in
-- Decorations/Props each use a different one. Two things can only be set in the place itself,
-- not by a script: Terrain.Decoration (off, because our painted grass needs no blades of grass)
-- and Lighting.LightingStyle (Realistic).

local Lighting = game:GetService("Lighting")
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
	[M.Slate] = RGB(118, 104, 158), -- the moon
	[M.Cobblestone] = RGB(154, 146, 140),
	[M.Pavement] = RGB(166, 158, 150),
	[M.Limestone] = RGB(196, 190, 178),
}
-- Our own painted ground instead of Roblox's: a MaterialVariant in MaterialService, and its tint.
-- White leaves the picture as it was painted. Slot is the terrain's own number for the material, so
-- only the terrain changes, and parts of the same material don't.
local PAINTED: { [Enum.Material]: { Slot: number, Name: string, Tint: Color3 } } = {
	[M.Grass] = { Slot = 2, Name = "PaintedGrass", Tint = RGB(255, 255, 255) },
	[M.LeafyGrass] = { Slot = 19, Name = "PaintedLeafyGrass", Tint = RGB(255, 255, 255) },
	[M.Ground] = { Slot = 14, Name = "PaintedDirt", Tint = RGB(255, 255, 255) },
}

-- Colours, soft shadows and clouds for the whole game. Call this once, before anything is built.
-- Client/WorldSky changes the light and the clouds for each world.
function Land.setup()
	terrain:Clear()
	for material, color in COLORS do
		terrain:SetMaterialColor(material, color)
	end
	for material, painted in PAINTED do
		terrain:SetMaterialSlot(painted.Slot, material, painted.Name, painted.Tint)
	end
	terrain.WaterColor = RGB(44, 112, 142)
	terrain.WaterTransparency = 0.45
	terrain.WaterReflectance = 0.55
	terrain.WaterWaveSize = 0.13
	terrain.WaterWaveSpeed = 9

	Lighting.GlobalShadows = true
	Lighting.ShadowSoftness = 0.15
	Lighting.EnvironmentDiffuseScale = 0.5 -- less light in the shade, so shapes stand out
	Lighting.EnvironmentSpecularScale = 0.6
	Lighting.Brightness = 3
	Lighting.Ambient = RGB(46, 46, 58)
	Lighting.OutdoorAmbient = RGB(70, 73, 88)
	local clouds = terrain:FindFirstChildOfClass("Clouds") or Instance.new("Clouds")
	clouds.Name = "Clouds"
	clouds.Cover, clouds.Density = 0.56, 0.32
	clouds.Color = RGB(255, 252, 248)
	clouds.Parent = terrain
end

-- A square of sea around a point. Its surface is at top.
function Land.sea(middle: Vector3, reach: number, top: number)
	terrain:FillBlock(CFrame.new(middle.X, top - CELL, middle.Z), Vector3.new(reach * 2, CELL * 2, reach * 2), M.Water)
end

-- The nearest place where a box may begin or end.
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

-- Land made of heights, with the sea around it. column says how high the ground is somewhere, and
-- cover what lies on top of it there. slope is how far it drops over one stud. Everything that was
-- in the box before is replaced. Corners have to be at multiples of 4.
-- pool gives water its own height in some places, such as a river. isNew skips the empty air
-- above the land, which is much quicker, for places where nothing was built before.
export type Column = (x: number, z: number) -> number
export type Cover = (x: number, z: number, height: number, slope: number) -> (Enum.Material, Enum.Material)

function Land.heights(low: Vector3, high: Vector3, water: number, column: Column, cover: Cover, pool: ((x: number, z: number) -> number?)?, isNew: boolean?)
	local getPool = pool or function(): number?
		return nil
	end
	local function writeChunk(startX: number, startZ: number, sizeX: number, sizeZ: number)
		-- One more on every side, to work out the slopes.
		local tops: { { number } } = {}
		local highest = water
		for x = 0, sizeX + 1 do
			local row = table.create(sizeZ + 2, 0)
			for z = 0, sizeZ + 1 do
				local top = column(startX + (x - 0.5) * CELL, startZ + (z - 0.5) * CELL)
				row[z + 1] = top
				highest = math.max(highest, top)
			end
			tops[x + 1] = row
		end
		local ceiling = if isNew then math.min(high.Y, math.ceil(highest / CELL + 1) * CELL) else high.Y
		local sizeY = math.round((ceiling - low.Y) / CELL)
		local materials: { { { Enum.Material } } }, solid: { { { number } } }, liquid: { { { number } } } = {}, {}, {}
		for x = 1, sizeX do
			local kinds, fulls, wets = {}, {}, {}
			for y = 1, sizeY do
				kinds[y] = table.create(sizeZ, M.Air)
				fulls[y] = table.create(sizeZ, 0)
				local wet = math.clamp((water - (low.Y + (y - 1) * CELL)) / CELL, 0, 1)
				wets[y] = table.create(sizeZ, wet)
			end
			for z = 1, sizeZ do
				local top = tops[x + 1][z + 1]
				local across = tops[x + 2][z + 1] - tops[x][z + 1]
				local along = tops[x + 1][z + 2] - tops[x + 1][z]
				local slope = math.sqrt(across * across + along * along) / (CELL * 2)
				local worldX, worldZ = startX + (x - 0.5) * CELL, startZ + (z - 0.5) * CELL
				local surface, below = cover(worldX, worldZ, top, slope)
				local level = getPool(worldX, worldZ)
				for y = 1, sizeY do
					local middle = low.Y + (y - 0.5) * CELL
					if level then
						wets[y][z] = math.clamp((level - middle) / CELL + 0.5, 0, 1)
					end
					local full = math.clamp((top - middle) / CELL, 0, 1)
					if full > 0 then
						kinds[y][z] = if top - middle < 7 then surface else below
						fulls[y][z] = full
						if full >= 1 then
							wets[y][z] = 0
						end
					elseif not level then
						break
					end
				end
			end
			materials[x], solid[x], liquid[x] = kinds, fulls, wets
		end
		local region = Region3.new(Vector3.new(startX, low.Y, startZ), Vector3.new(startX + sizeX * CELL, ceiling, startZ + sizeZ * CELL))
		terrain:WriteVoxelChannels(region, CELL, { SolidMaterial = materials, SolidOccupancy = solid, LiquidOccupancy = liquid })
	end
	for startX = low.X, high.X - CELL, CHUNK * CELL do
		for startZ = low.Z, high.Z - CELL, CHUNK * CELL do
			writeChunk(startX, startZ, math.min(CHUNK, math.round((high.X - startX) / CELL)), math.min(CHUNK, math.round((high.Z - startZ) / CELL)))
		end
	end
end

-- From 0 to 1, slowly at both ends, while value goes from low to high.
function Land.ease(low: number, high: number, value: number): number
	local share = math.clamp((value - low) / (high - low), 0, 1)
	return share * share * (3 - 2 * share)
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

-- Roblox draws terrain up to 4 seconds after it has loaded, and no script can see when it does. Until
-- then people could see right through the ground. These blocks lie just under it, look the same, and
-- show at once. They are only a picture.
function Land.backup(parent: Instance, top: CFrame, wide: number, long: number, material: Enum.Material)
	local block = Instance.new("Part")
	block.Name = "GroundBackup"
	block.Anchored = true
	block.CanCollide, block.CanTouch, block.CanQuery = false, false, false
	block.CastShadow = false
	block.Size = Vector3.new(wide, 1, long)
	block.CFrame = top * CFrame.new(0, -0.5, 0)
	block.Material = material
	local painted = PAINTED[material]
	if painted then
		block.MaterialVariant = painted.Name
		block.Color = painted.Tint
	else
		block.Color = COLORS[material] or RGB(120, 110, 90)
	end
	block.Parent = parent
end

-- The same for a whole island made with Land.island, with the same middle, half and back.
function Land.backupIsland(parent: Instance, middle: Vector3, half: Vector2, back: number, material: Enum.Material)
	local under, edge, behind = 1.2, 5, 9 -- studs below the surface, and in from the uneven edge
	Land.backup(parent, CFrame.new(middle - Vector3.new(0, under, 0)), (half.X - edge) * 2, (half.Y - edge / 2) * 2, material)
	Land.backup(parent, CFrame.new(middle + Vector3.new(0, HOUSE_DROP - under, half.Y + (back - behind) / 2)), (half.X - behind) * 2, back - behind, material)
end

Land.snap = snap

return Land
