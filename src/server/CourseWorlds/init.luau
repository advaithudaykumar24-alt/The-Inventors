--!strict
-- The world of each parkour course: Iwagao Village, Bellfall Dunes, Shardmoon, Oddwick and
-- Tidewall. Each has its own script in here. Village, Lanternwood and DaytimeDunes are spare. MapBuilder
-- builds the plain platforms, and this turns them into part of the world, with land below, arches
-- overhead and scenery on both sides. Every piece is walk-through, so it can't block the course
-- or be used to skip it. Anything wider than its platform has to stay well below the top, so that
-- it never looks like a place to land.

local CollectionService = game:GetService("CollectionService")

local Iwagao = require(script.Iwagao)
local Kit = require(script.Kit)
local MidnightDunes = require(script.MidnightDunes)
local Land = require(script.Parent.Land)
local Oddwick = require(script.Oddwick)
local Props = require(script.Parent.Decorations.Props)
local Shardmoon = require(script.Shardmoon)
local Tidewall = require(script.Tidewall)
local WorldVfx = require(script.Parent.WorldVfx)

type Tool = Kit.Tool
type World = Kit.World

local V, C, A = Vector3.new, CFrame.new, CFrame.Angles
local PI = math.pi
local WHITE = Color3.new(1, 1, 1)

local SPACING = 21 -- studs between pieces of scenery on each side
local NEAREST, FARTHEST = 23, 29 -- from the middle of the course
-- The same for the rooftops, which are much wider than the old courses.
local WIDE = { Spacing = 27, Nearest = 41, Farthest = 47, Side = 1.1, Arch = 2.1, Air = 72 }

-- One for each level, in order.
local WORLDS: { World } = { Iwagao, MidnightDunes, Shardmoon, Oddwick, Tidewall }

local CourseWorlds = { List = WORLDS }

-- Turns a plain platform into part of the world. kind is "Slide", "Vanish", "Spinner" or nil.
function CourseWorlds.dress(parent: Instance, level: number, platform: BasePart, index: number, kind: string?)
	local folder = Instance.new("Folder")
	folder.Name = `{platform.Name}Look`
	local size = platform.Size
	local random = Random.new(level * 100 + index)
	WORLDS[level].Platform(Props.tool(folder, platform.CFrame * C(0, size.Y / 2, 0), 1, random, false), size, index, kind)
	if kind == "Slide" or kind == "Vanish" then
		-- Held on by welds, so it goes wherever the platform goes.
		for _, piece in folder:GetChildren() do
			if piece:IsA("BasePart") then
				local weld = Instance.new("WeldConstraint")
				weld.Part0 = platform
				weld.Part1 = piece
				weld.Parent = piece
				piece.Massless = true
				piece.Anchored = false
			end
		end
	end
	folder.Parent = parent
end

local HALF = 68 -- how far the land reaches to each side. The next island's begins right after it.
local BEGIN, FINISH = 16, 160 -- where it rises out of the sea, and how far behind the course it ends
local LOW, HIGH, REACH = -72, 24, 560 -- of the box it is written in, the same for every level
CourseWorlds.Reach = REACH

-- The land under a course, which rises out of the sea on all sides.
local function buildLand(folder: Instance, world: World, middle: Vector3, length: number, random: Random)
	local seed = random:NextNumber(0, 100)
	local function heightAt(x: number, along: number): number
		local past = along - length
		local share = (1 - Land.ease(HALF - 13, HALF - 1, math.abs(x) + math.noise(along * 0.05, seed) * 7))
			* Land.ease(BEGIN, BEGIN + 20, along + math.noise(x * 0.06, seed + 4) * 7)
			* (1 - Land.ease(FINISH - 30, FINISH, past + math.noise(x * 0.05, seed + 8) * 12))
		return -70 + (if world.Ground then (world.Ground(x, along, past) + 70) * share else 0)
	end
	local low = V(Land.snap(middle.X - HALF), middle.Y + LOW, Land.snap(middle.Z - REACH))
	local high = V(Land.snap(middle.X + HALF), middle.Y + HIGH, Land.snap(middle.Z - BEGIN))
	local getWater = world.Water
	local function getPool(x: number, z: number): number?
		local along = middle.Z - z
		local level = if getWater then getWater(x - middle.X, along, along - length) else nil
		return if level then middle.Y + level else nil
	end
	Land.heights(low, high, middle.Y - 60, function(x, z)
		return middle.Y + heightAt(x - middle.X, middle.Z - z)
	end, function(x, z, height, slope)
		if world.Cover then
			return world.Cover(x - middle.X, middle.Z - z, height - middle.Y, slope)
		end
		return Enum.Material.Sand, Enum.Material.Rock
	end, getPool)
	if world.Plants then
		world.Plants(Props.tool(folder, C(middle), 1, random, false), heightAt, length)
	end
end

-- middle is the middle of the course where it starts, far is the Z of the end platform's back
-- edge, and rise is how much higher the end is than the start. isWide is for the rooftops.
function CourseWorlds.build(parent: Instance, level: number, middle: Vector3, far: number, rise: number, isWide: boolean?)
	local world = WORLDS[level]
	local folder = Instance.new("Folder")
	folder.Name = "World"
	local random = Random.new()

	local length = middle.Z - far
	buildLand(folder, world, middle, length, random)
	local spacing = if isWide then WIDE.Spacing else SPACING
	local nearest, farthest = if isWide then WIDE.Nearest else NEAREST, if isWide then WIDE.Farthest else FARTHEST
	local count = math.floor((length - 14) / spacing)
	for _, side in { -1, 1 } do
		local first = random:NextInteger(0, 5)
		for index = 1, count do
			local along = 8 + (index - 0.5) * spacing + random:NextNumber(-2, 2)
			local place = middle + V(side * random:NextNumber(nearest, farthest), rise * along / length, -along)
			-- Facing -Z, turned so that it looks at the course.
			local at = C(place) * A(0, side * PI / 2 + random:NextNumber(-0.12, 0.12), 0)
			world.Side(Props.tool(folder, at, if isWide then WIDE.Side else 0.8, random, false), first + index)
		end
	end
	-- One arch is the way in, and the others are spread along the course.
	local arches = 4
	for index = 0, arches - 1 do
		local along = 2 + index * (length - 44) / arches
		world.Arch(Props.tool(folder, C(middle + V(0, rise * along / length, -along)), if isWide then WIDE.Arch else 1, random, false), index)
	end
	-- What drifts in the air, in three stretches along the course.
	for stretch = 0, 2 do
		local along = (stretch + 0.5) * length / 3
		local area = WorldVfx.area(folder, C(middle + V(0, 14 + rise * along / length, -along)), V(if isWide then WIDE.Air else 46, 26, length / 3))
		for _, look in world.Air do
			WorldVfx.emit(area, look)
		end
	end
	-- A swirl of light over the safe zone.
	local swirl = Instance.new("Attachment")
	swirl.Name = "SafeZoneSwirl"
	local pad = WorldVfx.area(folder, C(middle.X, middle.Y + rise + 0.4, far + 23), V(30, 0.4, 20))
	swirl.Parent = pad
	WorldVfx.emit(swirl, { Texture = WorldVfx.Circle, Color = world.Glow, Color2 = WHITE, Size = 22, Grow = 1.15, Rate = 0.7, Life = 4, Turn = 50, Light = 1, Fade = 0.25, Flat = true })
	WorldVfx.emit(swirl, { Texture = WorldVfx.Wave, Color = world.Glow, Size = 4, Grow = 7, Rate = 0.6, Life = 2.2, Light = 1, Fade = 0.3, Flat = true })
	WorldVfx.emit(pad, { Texture = WorldVfx.Star, Color = world.Glow, Color2 = WHITE, Size = 1.3, Grow = 0, Rate = 14, Life = 2.2, Speed = 9, Light = 1 })
	local landmark = Instance.new("Folder")
	landmark.Name = "Landmark"
	if world.OwnOnly then
		CollectionService:AddTag(landmark, "OwnLandmark") -- Client/WorldSky hides the others
	end
	landmark.Parent = folder
	world.Finale(Props.tool(landmark, C(middle.X, middle.Y + rise, far - 9), 1, random, false))
	folder.Parent = parent
end

return CourseWorlds
