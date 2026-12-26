--!strict
-- The course of World 5, Shibuya, by Crisp1237: a parkour course like those of Worlds 1 to 3, high above a zebra
-- crossing after a huge fight that left the whole city in ruins. Three routes run next to each other over what floats
-- in the air: pieces of road and floors, broken glass, a billboard, a bus and a train. They go from side to side
-- between torn fronts of houses, on bars, on cables, and down a glass front. All three run right through a broken
-- building in the middle, where players can change to another route. The moves are in Shared/Simulation/Parkour.
-- MapBuilder uses this for World 5.
--
-- The models were made in Blender, and are in ReplicatedStorage.ShibuyaModels (only in the place, not
-- in this repo). Without them isReady() is false, and MapBuilder builds the old parkour instead.
-- Where everything stands is in Shared/ShibuyaData, which is written by a script: don't edit it by hand.
-- Client/ShibuyaCity draws the city around it, on each player's own device.

local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local DuneCourse = require(script.Parent.DuneCourse)
local ShibuyaData = require(ReplicatedStorage.Shared.ShibuyaData)
local VillageData = require(ReplicatedStorage.Shared.VillageData)

local V = Vector3.new

-- The invisible walls keep players near the course, in its own strip between the islands.
local WALL_X = 48 -- from the middle of the course to the middle of the wall
local WALL_LOW, WALL_HIGH = -30, 90 -- from the height of the start
local WALL_BACK = 4 -- how far they reach back beside the start

-- For Simulation/Parkour: the bar between two traffic lights to swing on, and the cables to slide down.
local BAR = V(13, 0.5, 0.5)
local BAR_UP = 7 -- above the way
local ROPE, ROPE_COLOR = 0.35, Color3.fromRGB(26, 28, 36)

-- RAIL is the height of the railing around the roof where players start. That roof is a circle that is cut off
-- straight at the front, exactly like the one of World 2.
local RAIL = 3.4
local ROOF_RADIUS, ROOF_MIDDLE, ROOF_STRIP = 48.4, 38, 4

-- As in DuneCourse, which works out the steps: how many times wider and longer than its model a step may be, and how
-- many times taller a wall is.
local KIT: DuneCourse.Kit = {
	Data = ShibuyaData,
	Grow = {
		SlabA = { 1.25, 1.25 }, SlabB = { 1.4, 1.4 }, SlabC = { 1.25, 1.25 }, Walk = { 1.3, 1.3 }, GlassA = { 1.25, 1.25 }, GlassB = { 1.35, 1.35 }, GlassC = { 1.3, 1.3 },
		Block = { 1.3, 1.3 }, Board = { 1.25, 1.25 }, BoardB = { 1.3, 1.3 }, Train = { 1.65, 1.15 }, Girder = { 1.6, 1 }, Stairs = { 1.2, 1.2 }, Bus = { 1.25, 1 }, Slide = { 1.25, 1 },
	},
	Walls = { RunScreen = 1.35, RunGlass = 1.3, RunLong = 1.45 },
	Short = "RunScreen",
}

-- The steps with a screen or a sign that still works light up what is around them.
local LIT = { RunScreen = 34, BoardB = 18, ColumnA = 20 }

local ShibuyaCourse = {}

ShibuyaCourse.World = 5

function ShibuyaCourse.isReady(): boolean
	local models = ReplicatedStorage:FindFirstChild("ShibuyaModels")
	if not models then
		return false
	end
	for name in ShibuyaData.Models do
		if not models:FindFirstChild(name) then
			warn(`Shibuya has no model called {name}, so it uses the old parkour`)
			return false
		end
	end
	return true
end

-- What players see: a model has one part for each thing it is made of, like concrete, glass or rust. frame is where the
-- model stands and which way it looks. grown is how many times wider, taller and longer it is.
local function show(parent: Instance, model: string, name: string, frame: CFrame, grown: Vector3)
	for ending, look in ShibuyaData.Looks do
		local which = model .. ending
		local info = ShibuyaData.Models[which]
		if not info then
			continue
		end
		local part = (ReplicatedStorage :: any).ShibuyaModels[which]:Clone() :: MeshPart
		local isLight = look.Material == Enum.Material.Neon
		part.Name = name
		part.Anchored = true
		part.TextureID = "" -- or its material doesn't show
		part.Material, part.Color = look.Material, look.Color
		part.Transparency, part.Reflectance = look.Transparency or 0, look.Reflectance or 0
		part.DoubleSided = true -- walls and glass are thin
		part.Size = info.Size * grown
		part.CFrame = frame * CFrame.new(info.Middle * grown) * CFrame.Angles(0, math.pi, 0) -- Roblox turned the models half around when they were uploaded
		part.CanCollide, part.CanQuery, part.CanTouch = false, false, false
		part.CastShadow = not isLight and not look.Transparency and ending ~= "Rust"
		if isLight and LIT[model] and ending ~= "Gold" then
			local light = Instance.new("PointLight")
			light.Color, light.Range, light.Brightness = look.Color, LIT[model], 1.4
			light.Parent = part
		end
		part.Parent = parent
	end
end

-- An invisible block that players stand on or bump into.
local function block(parent: Instance, name: string, size: Vector3, at: CFrame, shape: string?): Part
	local part = Instance.new("Part")
	part.Name = name
	part.Anchored = true
	part.Transparency = 1
	part.CastShadow = false
	part.CanQuery, part.CanTouch = name == "Roof", false -- the camera sees through a wall
	if shape == "Cylinder" then
		part.Shape = Enum.PartType.Cylinder
		part.Size = V(size.Y, size.X, size.Z)
		part.CFrame = at * CFrame.Angles(0, 0, math.pi / 2) -- a cylinder of Roblox lies on its side
	else
		part.Shape = if shape == "Ball" then Enum.PartType.Ball else Enum.PartType.Block
		part.Size = size
		part.CFrame = at
	end
	part.Parent = parent
	return part
end

local function solids(parent: Instance, model: string, frame: CFrame, scale: number, grown: Vector3)
	for _, solid in ShibuyaData.Solids[model] do
		local size, at = DuneCourse.fit(solid, frame, scale, grown)
		block(parent, "Roof", size, at, solid[1])
	end
end

-- A bar or a rope. Its tag is what makes players hold on to it.
local function line(parent: Instance, name: string, tag: string, size: Vector3, at: CFrame): Part
	local part = Instance.new("Part")
	part.Name = name
	part.Anchored = true
	part.CanCollide, part.CanQuery, part.CanTouch = false, false, false
	part.Size = size
	part.CFrame = at
	CollectionService:AddTag(part, tag)
	part.Parent = parent
	return part
end

-- start is the middle of the front edge of the start. Returns how far away the finish begins, and how
-- much higher it is. MapBuilder adds the end platform and the safe zone there.
function ShibuyaCourse.build(folder: Instance, start: Vector3, stage: number): (number, number)
	local grown = DuneCourse.getGrown(stage, KIT)
	for index, step in DuneCourse.getSteps(stage, KIT) do
		local frame = CFrame.new(start) * DuneCourse.getFrame(step)
		show(folder, step.Model, `Step{index}`, frame, grown[index] * step.Scale)
		solids(folder, step.Model, frame, step.Scale, grown[index])
		if step.Model == "Lights" then -- the model shows its bar already
			line(folder, "Bar", "SwingBar", BAR * step.Scale, frame * CFrame.new(0, BAR_UP * step.Scale, 0)).Transparency = 1
		end
	end
	for _, ends in ShibuyaData.Ropes[stage] do
		local from, to = start + ends[1] * V(1, 1, -1), start + ends[2] * V(1, 1, -1)
		local rope = line(folder, "Rope", "Zipline", V(ROPE, ROPE, (to - from).Magnitude), CFrame.lookAt((from + to) / 2, to))
		rope.Color = ROPE_COLOR
		rope.Material = Enum.Material.SmoothPlastic
	end
	local hub = CFrame.new(start + V(0, ShibuyaData.Hub.Up, -ShibuyaData.Hub.Along))
	show(folder, "Hub", "BrokenHouse", hub, V(1, 1, 1))
	solids(folder, "Hub", hub, 1, V(1, 1, 1))

	local finish = ShibuyaData.Finish
	show(folder, "Plaza", "FinishLook", CFrame.new(start + V(0, finish.Up, -finish.Along)), V(1, 1, 1))
	local length = finish.Along + finish.Length + WALL_BACK
	local middle = start + V(0, (WALL_LOW + WALL_HIGH) / 2, WALL_BACK - length / 2)
	for _, side in { -1, 1 } do
		block(folder, "Barrier", V(2, WALL_HIGH - WALL_LOW, length), CFrame.new(middle + V(side * WALL_X, 0, 0)))
	end
	block(folder, "Barrier", V(WALL_X * 2 + 2, WALL_HIGH - WALL_LOW, 2), CFrame.new(middle + V(0, 0, -length / 2 - 1)))
	return finish.Along, finish.Up
end

-- The department store that the island becomes: players start on its roof, which is exactly as high as the
-- island was, and as big as the round house of World 1. start is the same as above.
function ShibuyaCourse.buildHome(start: Vector3): Folder
	local folder = Instance.new("Folder")
	folder.Name = "StartHouse"
	local frame = CFrame.new(start)
	show(folder, "Home", "Home", frame, V(1, 1, 1))
	show(folder, "HomeRail", "HomeRail", frame, V(1, 1, 1))
	for along = 0, ROOF_MIDDLE + ROOF_RADIUS - ROOF_STRIP, ROOF_STRIP do
		local away = math.max(math.abs(along - ROOF_MIDDLE), math.abs(along + ROOF_STRIP - ROOF_MIDDLE))
		local wide = 2 * math.sqrt(math.max(1, ROOF_RADIUS ^ 2 - away ^ 2))
		block(folder, "Roof", V(wide, 3, ROOF_STRIP), frame * CFrame.new(0, -1.5, along + ROOF_STRIP / 2))
	end
	for _, rail in VillageData.Home.Rails do
		local from, to = frame * V(rail[1], RAIL / 2, -rail[2]), frame * V(rail[3], RAIL / 2, -rail[4])
		block(folder, "Barrier", V(1, RAIL, (to - from).Magnitude + 0.5), CFrame.lookAt(from:Lerp(to, 0.5), to))
	end
	return folder
end

return ShibuyaCourse
