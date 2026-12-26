--!strict
-- The course of World 2, by Crisp1237: a parkour course like the one in the Ninja Village, but of bones and
-- broken pillars that stand in white sand. Three routes run next to each other: from bone to bone, from side
-- to side between walls, along long walls, on bars and ropes, and down a backbone. In the middle one there is
-- a skull with its ribs behind it, and beams on both sides of it to change to another route. Some steps
-- crumble or slip away. The moves are in Shared/Simulation/Parkour. MapBuilder uses this for World 2.
--
-- The models were made in Blender, and are in ReplicatedStorage.BoneDunesModels (only in the place, not
-- in this repo). Without them isReady() is false, and MapBuilder builds the old parkour instead.
-- Where everything stands is in Shared/DuneData, which is written by a script: don't edit it by hand.
-- Client/BoneDunes draws the desert around it, on each player's own device.

local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local DuneData = require(ReplicatedStorage.Shared.DuneData)
local VillageData = require(ReplicatedStorage.Shared.VillageData)

local V = Vector3.new

-- The invisible walls keep players near the course, in its own strip between the islands.
local WALL_X = 48 -- from the middle of the course to the middle of the wall
local WALL_LOW, WALL_HIGH = -30, 90 -- from the height of the start
local WALL_BACK = 4 -- how far they reach back beside the start

local RAIL = 3.4 -- the height of the railing around the roof of the hall
-- That roof is a circle that is cut off straight at the front.
local ROOF_RADIUS, ROOF_MIDDLE, ROOF_STRIP = 48.4, 38, 4

-- What Simulation/Crumble needs, in the first and in the last stage.
local WAIT_FIRST, WAIT_LAST = 1.5, 0.8 -- seconds that a cracked bone holds a player
local LONG_WAIT = 1.4 -- those that a player runs along hold this many times longer
local YELLOWED = { OldDrums = true, OldFemur = true } -- the others fall apart into grey stones
local LONG = { OldToppled = true, OldFemur = true }
local SLIDE_FIRST, SLIDE_LAST = 1.3, 2.8 -- studs per second that a round stone slips down

-- For Simulation/Parkour: the bar between two ribs to swing on, and the ropes to slide down.
local BAR = V(12.4, 0.5, 0.5)
local BAR_UP = 7 -- above the way
local ROPE, ROPE_COLOR = 0.35, Color3.fromRGB(150, 34, 38)

-- Everything to stand on is wider and longer than its model, so there is room to run. How many times wider, and longer.
-- Round ones have the same number twice. Walls, pegs and gates stay as they are, because the moves need their distances.
local GROW: { [string]: { number } } = {
	Capital = { 1.3, 1.3 }, Drums = { 1.3, 1.3 }, StumpA = { 1.3, 1.3 }, OldStump = { 1.4, 1.4 }, OldDrums = { 1.4, 1.4 },
	Vertebra = { 1.4, 1.4 }, Pillar = { 1.25, 1.25 }, Broken = { 1.3, 1.3 }, BrokenRed = { 1.3, 1.3 }, Hand = { 1.4, 1.4 },
	Blade = { 1.25, 1.25 }, Slab = { 1.25, 1.25 }, Hip = { 1.15, 1.15 },
	Toppled = { 1.65, 1.15 }, OldToppled = { 1.65, 1.15 }, Femur = { 1.75, 1.1 }, OldFemur = { 1.75, 1.1 },
	StepDrums = { 1.2, 1.2 }, Spine = { 1.65, 1.15 }, Beam = { 1.6, 1 }, Hump = { 1.25, 1 }, SpineSlide = { 1.25, 1 },
}
local LATE, LATE_GROW = 8, 1.15 -- from this stage on they are even bigger, because the giants shoot at the players there
-- The walls to run along, and how many times taller than their models they are. A double jump gets players 17 studs up,
-- and they shouldn't end up on top of a wall by accident.
local WALLS: { [string]: number } = { RunPillar = 1.35, RunBlade = 1.3, RunLong = 1.45 }
local LEAST_GAP, LEAST_WALL_GAP, LEAST_END_GAP = 3.5, 2, 1 -- studs that stay open to jump over, unless there were fewer already
-- Two long walls instead of a row of short ones: see getSteps. All in studs.
local FACING = 13 -- both walls run next to each other for this long
local AWAY, LEAST_HALF = 3, 6.2 -- how much farther from its wall the platform after it stands, and half its least width
-- The platform after a single long wall stood beside its end, and whoever ran to the end flew past it. So the wall ends
-- earlier, and the platform stands farther on: together this much, and the platform at most that much of it.
local SOONER, FARTHER = 7, 3
local CLIMB = 4.5 -- with this much between their heights, two of them are a climb and no gap

-- What getSteps and getGrown need to know of a course. Server/ShardParkour (World 3) has its own.
export type Kit = { Data: any, Grow: { [string]: { number } }, Walls: { [string]: number }, Short: string }
local KIT: Kit = { Data = DuneData, Grow = GROW, Walls = WALLS, Short = "RunPillar" } -- Short becomes a RunLong when it gets longer

local DuneCourse = {}

DuneCourse.World = 2

function DuneCourse.isReady(): boolean
	local models = ReplicatedStorage:FindFirstChild("BoneDunesModels")
	if not models then
		return false
	end
	for name in DuneData.Models do
		if not models:FindFirstChild(name) then
			warn(`The bone desert has no model called {name}, so it uses the old parkour`)
			return false
		end
	end
	return true
end

-- What players see, with its comic outline. frame is where the model stands and which way it looks.
-- grown makes it wider (X) and longer (Z).
local function show(parent: Instance, model: string, name: string, frame: CFrame, scale: number, grown: Vector3?): { BasePart }
	local sizes = (grown or Vector3.one) * scale
	local parts: { BasePart } = {}
	for _, which in { model, `{model}Ink` } do
		local info = DuneData.Models[which]
		if not info then
			continue
		end
		local part = (ReplicatedStorage :: any).BoneDunesModels[which]:Clone() :: MeshPart
		part.Name = name
		part.Anchored = true
		part.Size = info.Size * sizes
		part.CFrame = frame * CFrame.new(info.Middle * sizes) * CFrame.Angles(0, math.pi, 0) -- Roblox turned the models half around when they were uploaded
		part.CanCollide, part.CanQuery, part.CanTouch = false, false, false
		if which ~= model then
			part.CastShadow = false
			part.DoubleSided = false -- an outline only shows its inside
		end
		part.Parent = parent
		table.insert(parts, part)
	end
	return parts
end

-- An invisible block that players stand on or bump into.
local function block(parent: Instance, name: string, size: Vector3, at: CFrame, shape: string?): Part
	local part = Instance.new("Part")
	part.Name = name
	part.Anchored = true
	part.Transparency = 1
	part.CastShadow = false
	part.CanQuery, part.CanTouch = name == "Bone", false -- the camera sees through a wall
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

-- The size and the place of one solid of a model.
local function fit(solid: any, frame: CFrame, scale: number, grown: Vector3): (Vector3, CFrame)
	local at = solid[3] :: CFrame
	local longer = V((at.XVector * grown).Magnitude, (at.YVector * grown).Magnitude, (at.ZVector * grown).Magnitude)
	return solid[2] * scale * longer, frame * (at.Rotation + at.Position * scale * grown)
end

local function solids(parent: Instance, model: string, frame: CFrame, scale: number, grown: Vector3?): { Part }
	local parts: { Part } = {}
	for _, solid in DuneData.Solids[model] do
		local size, at = fit(solid, frame, scale, grown or Vector3.one)
		table.insert(parts, block(parent, "Bone", size, at, solid[1]))
	end
	return parts
end

-- Where a step stands, seen from the start.
local function getFrame(step: any): CFrame
	return CFrame.new(step.X, step.Up, -step.Along) * CFrame.Angles(0, step.Turn, 0) * CFrame.Angles(step.Pitch or 0, 0, 0) * CFrame.Angles(0, 0, -(step.Roll or 0))
end

-- The ground that a step takes up, from above: its smallest and its biggest X and Z.
type Area = { number }
local function getArea(step: any, grown: Vector3, data: any): Area
	local area = { math.huge, math.huge, -math.huge, -math.huge }
	for _, solid in data.Solids[step.Model] do
		local size, at = fit(solid, getFrame(step), step.Scale, grown)
		local x, z = at.XVector * size.X / 2, at.ZVector * size.Z / 2
		local wide = if solid[1] == "Block" then math.abs(x.X) + math.abs(z.X) else size.X / 2
		local long = if solid[1] == "Block" then math.abs(x.Z) + math.abs(z.Z) else size.Z / 2
		area[1], area[2] = math.min(area[1], at.X - wide), math.min(area[2], at.Z - long)
		area[3], area[4] = math.max(area[3], at.X + wide), math.max(area[4], at.Z + long)
	end
	return area
end

local function getGap(a: Area, b: Area): number
	local x, z = math.max(a[1] - b[3], b[1] - a[3]), math.max(a[2] - b[4], b[2] - a[4])
	return if x > 0 and z > 0 then math.sqrt(x * x + z * z) else math.max(x, z)
end

local function getLong(model: string, data: any): number
	return data.Solids[model][1][2].Z
end

-- The steps of a stage. DuneData has rows of three or four short walls, left and right in turn. They looked like loose
-- pieces, so each row becomes two long walls that face each other: players run along one, and jump across to the
-- other. The platform after a wall stands farther from it, so a jump off the wall goes well to the side.
-- Long is how many times longer a wall is than its model.
function DuneCourse.getSteps(stage: number, other: Kit?): { any }
	local kit = other or KIT
	local data, walls = kit.Data, kit.Walls
	local all: { any }, steps: { any } = data.Stages[stage], {}
	local index = 1
	while index <= #all do
		local first = all[index]
		if not walls[first.Model] then
			table.insert(steps, first)
			index += 1
			continue
		end
		local last = index
		while all[last + 1] and walls[all[last + 1].Model] do
			last += 1
		end
		local after, behind = all[last + 1], all[last + 2]
		-- Not if it leads straight to the next wall or to pegs, because they need their distance.
		local canMove = after ~= nil and not (behind and (walls[behind.Model] or string.find(behind.Model, "^Peg")))
		local farther = if canMove and not (behind and behind.Up - after.Up > CLIMB) then FARTHER else 0
		local wall = first
		if last > index then
			farther = 0
			local from = first.Along - getLong(first.Model, data) / 2
			local to = all[last].Along + getLong(all[last].Model, data) / 2
			local long = (to - from + FACING) / 2
			for number = 0, 1 do
				wall = table.clone(all[index + number])
				wall.Model = if wall.Model == kit.Short then "RunLong" else wall.Model -- it has more pillars, for its length
				wall.Along = if number == 0 then from + long / 2 else to - long / 2
				wall.Up = if number == 0 then first.Up else all[last].Up
				wall.Long = long / getLong(wall.Model, data)
				table.insert(steps, wall)
			end
		else
			wall = table.clone(first)
			wall.Along -= (SOONER - farther) / 2
			wall.Long = 1 - (SOONER - farther) / getLong(wall.Model, data)
			table.insert(steps, wall)
		end
		index = last + 1
		if canMove then
			after = table.clone(after)
			after.Along += farther
			after.X -= AWAY * math.cos(wall.Turn) -- a wall that isn't turned has players on its left
			after.Scale = math.max(after.Scale, LEAST_HALF * 2 / data.Solids[after.Model][1][2].X)
			table.insert(steps, after)
			index += 1
		end
	end
	return steps
end

-- How much wider and longer each step of a stage gets. All of them grow as far as the gaps between them allow.
function DuneCourse.getGrown(stage: number, own: Kit?): { Vector3 }
	local kit = own or KIT
	local walls = kit.Walls
	local steps = DuneCourse.getSteps(stage, kit)
	local more = if stage >= LATE then LATE_GROW else 1
	local shares: { number }, before: { Area } = {}, {}
	for index, step in steps do
		shares[index], before[index] = 1, getArea(step, V(1, 1, step.Long or 1), kit.Data)
	end
	local function get(index: number): Vector3
		local grow = kit.Grow[steps[index].Model]
		if not grow then
			return V(1, walls[steps[index].Model] or 1, steps[index].Long or 1)
		end
		local isRound = grow[1] == grow[2]
		local wide = grow[1] * more - 1
		local long = if grow[2] == 1 then 0 else grow[2] * more - 1
		return V(1 + wide * (if isRound then shares[index] else 1), 1, 1 + long * shares[index])
	end
	local finish = kit.Data.Finish
	local ends: { Area } = { { -WALL_X, 0, WALL_X, 100 }, { -WALL_X, -finish.Along - 100, WALL_X, -finish.Along } }
	for _ = 1, 20 do
		local now: { Area }, tooClose: { [number]: boolean } = {}, {}
		for index, step in steps do
			now[index] = getArea(step, get(index), kit.Data)
		end
		for index, step in steps do
			for _, area in ends do
				if getGap(now[index], area) < math.min(getGap(before[index], area), LEAST_END_GAP) - 0.01 then
					tooClose[index] = true
				end
			end
			for other = index + 1, #steps do
				local least = if walls[step.Model] or walls[steps[other].Model] then LEAST_WALL_GAP else LEAST_GAP
				local was = getGap(before[index], before[other])
				local isBeside = least == LEAST_WALL_GAP and was < 1 -- players run along the wall onto it
				if not isBeside and math.abs(step.Up - steps[other].Up) < CLIMB and getGap(now[index], now[other]) < math.min(was, least) - 0.01 then
					tooClose[index], tooClose[other] = true, true
				end
			end
		end
		if next(tooClose) == nil then
			break
		end
		for index in tooClose do
			shares[index] = math.max(shares[index] - 0.1, 0)
		end
	end
	local grown: { Vector3 } = {}
	for index in steps do
		grown[index] = get(index)
	end
	return grown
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

DuneCourse.fit, DuneCourse.getFrame = fit, getFrame -- also for Server/ShardParkour

-- start is the middle of the front edge of the start. Returns how far away the finish begins, and how
-- much higher it is. MapBuilder adds the end platform and the safe zone there.
function DuneCourse.build(folder: Instance, start: Vector3, stage: number): (number, number)
	local share = (stage - 1) / (#DuneData.Stages - 1)
	local grown = DuneCourse.getGrown(stage)
	for index, step in DuneCourse.getSteps(stage) do
		local frame = CFrame.new(start) * getFrame(step)
		local falls = DuneData.Falls[step.Model]
		for _, look in show(folder, step.Model, `Step{index}`, frame, step.Scale, grown[index]) do
			look:SetAttribute("LookOf", if falls then index else nil) -- Client/BoneDunes moves what players see
		end
		for _, bone in solids(folder, step.Model, frame, step.Scale, grown[index]) do
			if falls then
				bone:SetAttribute("Step", index)
				bone:SetAttribute("Falls", falls)
				bone:SetAttribute("IsGrey", not YELLOWED[step.Model]) -- the colour of its pieces
				bone:SetAttribute("Home", bone.CFrame)
				bone:SetAttribute("Wait", (WAIT_FIRST + (WAIT_LAST - WAIT_FIRST) * share) * (if LONG[step.Model] then LONG_WAIT else 1))
				bone:SetAttribute("Speed", SLIDE_FIRST + (SLIDE_LAST - SLIDE_FIRST) * share)
				CollectionService:AddTag(bone, "CrumbleStep")
			end
		end
		if step.Model == "BarGate" then -- the model shows its bar already
			line(folder, "Bar", "SwingBar", BAR * step.Scale, frame * CFrame.new(0, BAR_UP * step.Scale, 0)).Transparency = 1
		end
	end
	for _, ends in DuneData.Ropes[stage] do
		local from, to = start + ends[1] * V(1, 1, -1), start + ends[2] * V(1, 1, -1)
		local rope = line(folder, "Rope", "Zipline", V(ROPE, ROPE, (to - from).Magnitude), CFrame.lookAt((from + to) / 2, to))
		rope.Color = ROPE_COLOR
		rope.Material = Enum.Material.Fabric
	end
	local hub = CFrame.new(start + V(0, DuneData.Hub.Up, -DuneData.Hub.Along))
	show(folder, "Beast", "Beast", hub, 1)
	solids(folder, "Beast", hub, 1)

	local finish = DuneData.Finish
	show(folder, "Court", "FinishLook", CFrame.new(start + V(0, finish.Up, -finish.Along)), 1)

	local length = finish.Along + finish.Length + WALL_BACK
	local middle = start + V(0, (WALL_LOW + WALL_HIGH) / 2, WALL_BACK - length / 2)
	for _, side in { -1, 1 } do
		block(folder, "Barrier", V(2, WALL_HIGH - WALL_LOW, length), CFrame.new(middle + V(side * WALL_X, 0, 0)))
	end
	block(folder, "Barrier", V(WALL_X * 2 + 2, WALL_HIGH - WALL_LOW, 2), CFrame.new(middle + V(0, 0, -length / 2 - 1)))
	return finish.Along, finish.Up
end

-- The white hall that the island becomes: players start on its roof, which is exactly as high as the
-- island was, and as big as the round house of World 1. start is the same as above.
function DuneCourse.buildHome(start: Vector3): Folder
	local folder = Instance.new("Folder")
	folder.Name = "StartHouse"
	local frame = CFrame.new(start)
	show(folder, "Hall", "Hall", frame, 1)
	show(folder, "Railing", "Railing", frame, 1)
	for along = 0, ROOF_MIDDLE + ROOF_RADIUS - ROOF_STRIP, ROOF_STRIP do
		local away = math.max(math.abs(along - ROOF_MIDDLE), math.abs(along + ROOF_STRIP - ROOF_MIDDLE))
		local wide = 2 * math.sqrt(math.max(1, ROOF_RADIUS ^ 2 - away ^ 2))
		block(folder, "Bone", V(wide, 3, ROOF_STRIP), frame * CFrame.new(0, -1.5, along + ROOF_STRIP / 2))
	end
	for _, rail in VillageData.Home.Rails do
		local from, to = frame * V(rail[1], RAIL / 2, -rail[2]), frame * V(rail[3], RAIL / 2, -rail[4])
		block(folder, "Barrier", V(1, RAIL, (to - from).Magnitude + 0.5), CFrame.lookAt(from:Lerp(to, 0.5), to))
	end
	return folder
end

return DuneCourse
