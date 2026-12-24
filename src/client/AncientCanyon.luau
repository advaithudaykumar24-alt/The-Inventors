--!strict
-- The canyon of the Ancient Ninja's cutscene, as real terrain, so that the cliffs, the ground and the ledge
-- he stands on are all the same rock. It only exists on this device, 3,000 studs above the map, and only
-- while the scene runs.
--
-- Writing that much rock takes a moment, so it goes in strips. prepare() starts while his card shakes, and
-- finish() writes whatever is left. Places are measured from his feet, as in RevealStage. He looks at -Z.

local Workspace = game:GetService("Workspace")

local ORIGIN = Vector3.new(0, 3000, 0) -- the same as in RevealStage
local CELL = 4
local M = Enum.Material

local AncientCanyon = {}

AncientCanyon.Floor = -48 -- the ground of the canyon
AncientCanyon.Edge = -6.5 -- where his ledge ends

-- When the sun stands low at the far end of the canyon
AncientCanyon.Sun = { Clock = 10.65, Latitude = -58 }

-- What is written, in studs. Every number is a multiple of CELL.
local LOW, HIGH = Vector3.new(-248, -72, -760), Vector3.new(248, 124, 176)
local STRIP = 16 -- cells for each step

local FLOOR = AncientCanyon.Floor
local RISE = 1.85 -- Roblox draws terrain this much higher than what is written
local noise = math.noise

-- How far inside the rock face each height begins, from the bottom up: slopes of rubble, straight cliffs and
-- ledges. Layers stick out a little more or less, like real canyon rock.
local function getFace(y: number): number
	local high = y - FLOOR
	local into: number
	if high < 14 then
		into = high * 1.1 -- rubble
	elseif high < 52 then
		into = 16 + (high - 14) * 0.12
	elseif high < 60 then
		into = 21 + (high - 52) * 1.6 -- a ledge
	elseif high < 104 then
		into = 34 + (high - 60) * 0.12
	elseif high < 112 then
		into = 40 + (high - 104) * 2.2
	else
		into = 58 + (high - 112) * 0.3
	end
	return into + noise(y * 0.13, 7.7) * 7 + (if math.floor(high / CELL) % 3 == 0 then -1.6 else 0)
end

-- Pillars of rock that stand by themselves: where, how wide, and how high
local BUTTES = {
	{ X = -92, Z = -300, Size = 34, Top = 40 },
	{ X = 104, Z = -240, Size = 30, Top = 26 },
	{ X = 70, Z = -640, Size = 60, Top = 92 },
	{ X = -80, Z = -700, Size = 70, Top = 74 },
	{ X = 0, Z = -752, Size = 60, Top = 40 },
	{ X = -118, Z = -110, Size = 22, Top = 8 },
}

-- How deep inside the rock a place is, and how high the rock goes there.
local function getRock(x: number, z: number): (number, number)
	local rough = noise(x * 0.021, z * 0.021, 3) * 26 + noise(x * 0.06, z * 0.06, 9) * 11 + noise(x * 0.16, z * 0.16, 5) * 4
	local middle = noise(z * 0.004, 1.5) * 40
	local half = 118 + math.max(-z - 200, 0) * 0.06
	local depth = math.abs(x - middle) - half + rough
	local top = 74 + noise(x * 0.012, z * 0.012, 21) * 62
	for _, butte in BUTTES do
		local x1, z1 = x - butte.X, z - butte.Z
		local inside = butte.Size - math.sqrt(x1 * x1 + z1 * z1) + rough * 0.7
		if inside > depth then
			depth, top = inside, butte.Top + noise(x * 0.05, z * 0.05, 2) * 14
		end
	end
	return depth, top
end

local function getFloor(x: number, z: number): number
	return FLOOR + noise(x * 0.03, z * 0.03, 50) * 5 + math.max(noise(x * 0.011, z * 0.011, 51), 0) * 8
end
function AncientCanyon.getGround(x: number, z: number): number
	return getFloor(x, z) + RISE
end
-- Whether someone can stand there, and not in the rock.
function AncientCanyon.isFree(x: number, z: number): boolean
	return (getRock(x, z)) < 1
end

-- His ledge: a nose of rock that sticks out over the canyon and joins the mountain behind him. Its top is flat.
local function getLedge(x: number, z: number): number
	local wide = 11 + math.max(z - 4, 0) * 1.15
	local side = wide - math.abs(x + 2) + noise(x * 0.11, z * 0.11, 40) * 5
	local front = z - AncientCanyon.Edge + noise(x * 0.17, 60) * 3
	return math.min(side, front)
end
-- Behind him the rock is flat and then falls away, so there is sky behind him. Peaks stand to both sides.
local function getBack(x: number, z: number): number
	local side = math.abs(x) - 30 - (z - 40) * 0.3 + noise(x * 0.05, z * 0.05, 80) * 14
	local peak = if side > 0 then math.min(side * 1.4, 84) + noise(x * 0.06, z * 0.06, 81) * 20 else 0
	return -RISE + math.max(peak, 0) - math.max(z - 72, 0) * 1.3
end

local function getMaterial(y: number, x: number, z: number): Enum.Material
	local layer = noise((y + noise(x * 0.02, z * 0.02) * 14) * 0.09, 33)
	return if layer > 0.06 then M.Sandstone else M.Rock
end

-- Writes one strip. first is its first cell along Z.
local function write(first: number, count: number)
	local wide, tall = (HIGH.X - LOW.X) / CELL, (HIGH.Y - LOW.Y) / CELL
	local materials: { { { Enum.Material } } }, filled: { { { number } } } = {}, {}
	local faces: { number } = {}
	for iy = 1, tall do
		faces[iy] = getFace(LOW.Y + (iy - 0.5) * CELL)
	end
	for ix = 1, wide do
		local x = LOW.X + (ix - 0.5) * CELL
		local columns: { { Enum.Material } }, amounts: { { number } } = {}, {}
		for iy = 1, tall do
			columns[iy], amounts[iy] = table.create(count, M.Air), table.create(count, 0)
		end
		for iz = 1, count do
			local z = LOW.Z + (first + iz - 0.5) * CELL
			local depth, top = getRock(x, z)
			local ledge = if z > -24 then getLedge(x, z) else -100
			local back = if z > 40 then getBack(x, z) else -RISE
			local ground = getFloor(x, z)
			for iy = 1, tall do
				local bottom = LOW.Y + (iy - 1) * CELL
				local y = bottom + CELL / 2
				local solid = (ground - bottom) / CELL
				local material = M.Ground
				local rock = math.min((depth - faces[iy]) / CELL + 0.5, (top - bottom) / CELL)
				if rock > solid then
					solid, material = rock, getMaterial(y, x, z)
				end
				if ledge > -20 then
					-- Under the ledge the rock falls back, and then comes out again.
					local under = -y * 0.1 + noise(y * 0.12, 90) * 5
					local own = math.min((ledge - math.max(under, 0)) / CELL + 0.5, (back - bottom) / CELL)
					if own > solid then
						solid, material = own, if y > -5 and y < 1 then M.Rock else getMaterial(y, x, z)
					end
				end
				if solid > 0 then
					columns[iy][iz], amounts[iy][iz] = material, math.min(solid, 1)
				end
			end
		end
		materials[ix], filled[ix] = columns, amounts
	end
	local from = ORIGIN + Vector3.new(LOW.X, LOW.Y, LOW.Z + first * CELL)
	local size = Vector3.new(HIGH.X - LOW.X, HIGH.Y - LOW.Y, count * CELL)
	Workspace.Terrain:WriteVoxels(Region3.new(from, from + size), CELL, materials, filled)
end

local STRIPS = math.ceil((HIGH.Z - LOW.Z) / CELL / STRIP)
local isWanted = false
local done = 0

local function step()
	-- The nearest strips first
	local index = STRIPS - done - 1
	local first = index * STRIP
	write(first, math.min(STRIP, (HIGH.Z - LOW.Z) / CELL - first))
	done += 1
end

function AncientCanyon.prepare()
	if isWanted then
		return
	end
	isWanted, done = true, 0
	task.spawn(function()
		while isWanted and done < STRIPS do
			step()
			task.wait()
		end
	end)
end

-- Everything has to be there when this returns.
function AncientCanyon.finish()
	if not isWanted then
		isWanted, done = true, 0
	end
	while done < STRIPS do
		step()
	end
end

function AncientCanyon.remove()
	if not isWanted then
		return
	end
	isWanted = false
	Workspace.Terrain:FillBlock(CFrame.new(ORIGIN + (LOW + HIGH) / 2), HIGH - LOW, M.Air)
end

return AncientCanyon
