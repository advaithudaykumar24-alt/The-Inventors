--!strict
-- The course of World 3, by Crisp1237: a parkour course like those of Worlds 1 and 2, over the roofs of white
-- dome houses, tree tops and cliffs with blue grass, above a green river. Three routes run next to each other:
-- from roof to roof, from side to side between walls, along long cliffs, on bars and ropes between trees, and
-- down a grass slope. They meet at the biggest house in the middle, where a fallen tree on each side leads to
-- another route. The moves are in Shared/Simulation/Parkour. MapBuilder uses this for World 3.
--
-- The models were made in Blender, and are in ReplicatedStorage.DomeGroveModels (only in the place, not
-- in this repo). Without them isReady() is false, and MapBuilder builds the old parkour instead.
-- Where everything stands is in Shared/GroveData, which is written by a script: don't edit it by hand.
-- Client/DomeGrove draws the land around it, on each player's own device.

local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local GroveData = require(ReplicatedStorage.Shared.GroveData)
local VillageData = require(ReplicatedStorage.Shared.VillageData)

local V = Vector3.new

-- The invisible walls keep players near the course, in its own strip between the islands.
local WALL_X = 48 -- from the middle of the course to the middle of the wall
local WALL_LOW, WALL_HIGH = -30, 90 -- from the height of the start
local WALL_BACK = 4 -- how far they reach back beside the start

local RAIL = 3.4 -- the height of the railing around the start
-- The start is a circle that is cut off straight at the front.
local ROOF_RADIUS, ROOF_MIDDLE, ROOF_STRIP = 48.4, 38, 4

-- For Simulation/Parkour: the bar between two trees to swing on, and the ropes to slide down.
local BAR = V(13, 0.5, 0.5)
local BAR_UP = 7 -- above the way
local ROPE, ROPE_COLOR = 0.35, Color3.fromRGB(244, 246, 242)

local GroveCourse = {}

GroveCourse.World = 3

function GroveCourse.isReady(): boolean
	local models = ReplicatedStorage:FindFirstChild("DomeGroveModels")
	if not models then
		return false
	end
	for name in GroveData.Models do
		if not models:FindFirstChild(name) then
			warn(`The dome village has no model called {name}, so it uses the old parkour`)
			return false
		end
	end
	return true
end

-- What players see, with its comic outline. frame is where the model stands and which way it looks.
local function show(parent: Instance, model: string, name: string, frame: CFrame, scale: number)
	for _, which in { model, `{model}Ink` } do
		local info = GroveData.Models[which]
		if not info then
			continue
		end
		local part = (ReplicatedStorage :: any).DomeGroveModels[which]:Clone() :: MeshPart
		part.Name = name
		part.Anchored = true
		part.Size = info.Size * scale
		part.CFrame = frame * CFrame.new(info.Middle * scale) * CFrame.Angles(0, math.pi, 0) -- Roblox turned the models half around when they were uploaded
		part.CanCollide, part.CanQuery, part.CanTouch = false, false, false
		if which ~= model then
			part.CastShadow = false
			part.DoubleSided = false -- an outline only shows its inside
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

local function solids(parent: Instance, model: string, frame: CFrame, scale: number)
	for _, solid in GroveData.Solids[model] do
		local at = solid[3] :: CFrame
		block(parent, "Roof", solid[2] * scale, frame * (at.Rotation + at.Position * scale), solid[1])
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
function GroveCourse.build(folder: Instance, start: Vector3, stage: number): (number, number)
	for index, step in GroveData.Stages[stage] do
		local frame = CFrame.new(start + V(step.X, step.Up, -step.Along)) * CFrame.Angles(0, step.Turn, 0) * CFrame.Angles(step.Pitch or 0, 0, 0) * CFrame.Angles(0, 0, -(step.Roll or 0))
		show(folder, step.Model, `Step{index}`, frame, step.Scale)
		solids(folder, step.Model, frame, step.Scale)
		if step.Model == "BarTrees" then -- the model shows its bar already
			line(folder, "Bar", "SwingBar", BAR * step.Scale, frame * CFrame.new(0, BAR_UP * step.Scale, 0)).Transparency = 1
		end
	end
	for _, ends in GroveData.Ropes[stage] do
		local from, to = start + ends[1] * V(1, 1, -1), start + ends[2] * V(1, 1, -1)
		local rope = line(folder, "Rope", "Zipline", V(ROPE, ROPE, (to - from).Magnitude), CFrame.lookAt((from + to) / 2, to))
		rope.Color = ROPE_COLOR
		rope.Material = Enum.Material.Fabric
	end
	local hub = CFrame.new(start + V(0, GroveData.Hub.Up, -GroveData.Hub.Along))
	show(folder, "GreatHouse", "GreatHouse", hub, 1)
	solids(folder, "GreatHouse", hub, 1)

	local finish = GroveData.Finish
	show(folder, "Finish", "FinishLook", CFrame.new(start + V(0, finish.Up, -finish.Along)), 1)

	local length = finish.Along + finish.Length + WALL_BACK
	local middle = start + V(0, (WALL_LOW + WALL_HIGH) / 2, WALL_BACK - length / 2)
	for _, side in { -1, 1 } do
		block(folder, "Barrier", V(2, WALL_HIGH - WALL_LOW, length), CFrame.new(middle + V(side * WALL_X, 0, 0)))
	end
	block(folder, "Barrier", V(WALL_X * 2 + 2, WALL_HIGH - WALL_LOW, 2), CFrame.new(middle + V(0, 0, -length / 2 - 1)))
	return finish.Along, finish.Up
end

-- The cliff that the island becomes: players start on its grass, which is exactly as high as the island was,
-- and as big as the round house of World 1. start is the same as above.
function GroveCourse.buildHome(start: Vector3): Folder
	local folder = Instance.new("Folder")
	folder.Name = "StartHouse"
	local frame = CFrame.new(start)
	show(folder, "HomeMesa", "HomeMesa", frame, 1)
	show(folder, "HomeRail", "HomeRail", frame, 1)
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

return GroveCourse
