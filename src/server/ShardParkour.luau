--!strict
-- The course of World 3, by Crisp1237: a parkour course like those of Worlds 1 and 2, over the roofs of white
-- dome houses, tree tops and cliffs with blue grass. Three routes run next to each other:
-- from roof to roof, from side to side between walls, along long cliffs, on bars and ropes between trees, and
-- down a grass slope. They meet at the biggest house in the middle, where a fallen tree on each side leads to
-- another route. The moves are in Shared/Simulation/Parkour. MapBuilder uses this for World 3.
--
-- The models were made in Blender, and are in ReplicatedStorage.ShardParkourModels (only in the place, not
-- in this repo). Without them isReady() is false, and MapBuilder builds the old parkour instead.
-- Where everything stands is in Shared/ShardParkourData, which is written by a script: don't edit it by hand.
-- The world around it is a teammate's and stays as it is: CourseWorlds/Shardmoon and Client/ShardPlains.

local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local DuneCourse = require(script.Parent.DuneCourse)
local ShardParkourData = require(ReplicatedStorage.Shared.ShardParkourData)

local V = Vector3.new

-- The invisible walls keep players near the course, in its own strip between the islands.
local WALL_X = 48 -- from the middle of the course to the middle of the wall
local WALL_LOW, WALL_HIGH = -30, 90 -- from the height of the start
local WALL_BACK = 4 -- how far they reach back beside the start

-- For Simulation/Parkour: the bar between two trees to swing on, and the ropes to slide down.
local BAR = V(13, 0.5, 0.5)
local BAR_UP = 7 -- above the way
local ROPE, ROPE_COLOR = 0.35, Color3.fromRGB(244, 246, 242)

-- As in DuneCourse, which works out the steps: how many times wider and longer than its model a step may be, and how
-- many times taller a wall is. Domes and tree tops stay as they are, because a ball can't be wider than it is tall.
local KIT: DuneCourse.Kit = {
	Data = ShardParkourData,
	Grow = {
		Mesa = { 1.25, 1.25 }, MesaB = { 1.4, 1.4 }, MesaTall = { 1.3, 1.3 }, Saucer = { 1.3, 1.3 }, Slab = { 1.25, 1.25 }, SlabB = { 1.3, 1.3 },
		Log = { 1.65, 1.15 }, RockArch = { 1.6, 1 }, RockStairs = { 1.2, 1.2 }, LongHouse = { 1.25, 1 }, GrassSlide = { 1.25, 1 },
	},
	Walls = { RunHull = 1.35, RunCliff = 1.3, RunLong = 1.45 },
	Short = "RunHull",
}

local ShardParkour = {}

ShardParkour.World = 3

function ShardParkour.isReady(): boolean
	local models = ReplicatedStorage:FindFirstChild("ShardParkourModels")
	if not models then
		return false
	end
	for name in ShardParkourData.Models do
		if not models:FindFirstChild(name) then
			warn(`The parkour of Shardmoon has no model called {name}, so it uses the old parkour`)
			return false
		end
	end
	return true
end

-- What players see, with its comic outline. frame is where the model stands and which way it looks. grown is how
-- many times wider, taller and longer it is.
local function show(parent: Instance, model: string, name: string, frame: CFrame, grown: Vector3)
	for _, which in { model, `{model}Ink` } do
		local info = ShardParkourData.Models[which]
		if not info then
			continue
		end
		local part = (ReplicatedStorage :: any).ShardParkourModels[which]:Clone() :: MeshPart
		part.Name = name
		part.Anchored = true
		part.Size = info.Size * grown
		part.CFrame = frame * CFrame.new(info.Middle * grown) * CFrame.Angles(0, math.pi, 0) -- Roblox turned the models half around when they were uploaded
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

local function solids(parent: Instance, model: string, frame: CFrame, scale: number, grown: Vector3)
	for _, solid in ShardParkourData.Solids[model] do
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
function ShardParkour.build(folder: Instance, start: Vector3, stage: number): (number, number)
	local grown = DuneCourse.getGrown(stage, KIT)
	for index, step in DuneCourse.getSteps(stage, KIT) do
		local frame = CFrame.new(start) * DuneCourse.getFrame(step)
		show(folder, step.Model, `Step{index}`, frame, grown[index] * step.Scale)
		solids(folder, step.Model, frame, step.Scale, grown[index])
		if step.Model == "BarTrees" then -- the model shows its bar already
			line(folder, "Bar", "SwingBar", BAR * step.Scale, frame * CFrame.new(0, BAR_UP * step.Scale, 0)).Transparency = 1
		end
	end
	for _, ends in ShardParkourData.Ropes[stage] do
		local from, to = start + ends[1] * V(1, 1, -1), start + ends[2] * V(1, 1, -1)
		local rope = line(folder, "Rope", "Zipline", V(ROPE, ROPE, (to - from).Magnitude), CFrame.lookAt((from + to) / 2, to))
		rope.Color = ROPE_COLOR
		rope.Material = Enum.Material.Fabric
	end
	local hub = CFrame.new(start + V(0, ShardParkourData.Hub.Up, -ShardParkourData.Hub.Along))
	show(folder, "GreatHouse", "GreatHouse", hub, V(1, 1, 1))
	solids(folder, "GreatHouse", hub, 1, V(1, 1, 1))

	local finish = ShardParkourData.Finish
	local length = finish.Along + finish.Length + WALL_BACK
	local middle = start + V(0, (WALL_LOW + WALL_HIGH) / 2, WALL_BACK - length / 2)
	for _, side in { -1, 1 } do
		block(folder, "Barrier", V(2, WALL_HIGH - WALL_LOW, length), CFrame.new(middle + V(side * WALL_X, 0, 0)))
	end
	block(folder, "Barrier", V(WALL_X * 2 + 2, WALL_HIGH - WALL_LOW, 2), CFrame.new(middle + V(0, 0, -length / 2 - 1)))
	return finish.Along, finish.Up
end

return ShardParkour
