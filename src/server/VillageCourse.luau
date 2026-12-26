--!strict
-- The rooftop courses of Ninja Village, by Crisp1237: three routes over the houses that meet on the
-- big market roof in the middle, with water towers to change routes. MapBuilder uses it for World 1.
--
-- The houses are models made in Blender, in ReplicatedStorage.NinjaVillageModels (only in the place,
-- not in this repo). Without them isReady() is false, and MapBuilder builds the old parkour instead.
-- Where everything stands is in Shared/VillageData, which is written by a script: don't edit it by hand.
-- Client/NinjaVillage draws the streets, houses and cliff around it, on each player's own device.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local VillageData = require(ReplicatedStorage.Shared.VillageData)

local V = Vector3.new

-- The invisible walls keep players near the course, in its own strip between the islands.
local WALL_X = 48 -- from the middle of the course to the middle of the wall. See Size below too
local WALL_LOW, WALL_HIGH = -30, 90 -- from the height of the start
local WALL_BACK = 4 -- how far they reach back beside the island

local RAIL = 3.4 -- the height of the railing around the roof of the round house

-- From this stage the village is turned around: players run away from the cliff, to the round house.
local TURNED_BACK = 92 -- how far the course goes on behind the start of the finish then

-- The flat roofs, for the wet spots, are simple blocks. Trap doors need nothing here: they lie on the
-- normal roofs, Client/VillageHazards draws them, and Simulation/Trips catches the player.
local FLAT, THICK = 14, 1.3

local VillageCourse = {}

VillageCourse.World = 1
VillageCourse.TurnedFrom = 8 -- the first stage that is turned around. The same as in Client/NinjaVillage

function VillageCourse.isReady(): boolean
	local models = ReplicatedStorage:FindFirstChild("NinjaVillageModels")
	if not models then
		return false
	end
	for name in VillageData.Models do
		if not models:FindFirstChild(name) then
			warn(`Ninja Village has no model called {name}, so it uses the old parkour`)
			return false
		end
	end
	return true
end

-- frame is where the model stands and which way it looks.
local function place(parent: Instance, model: string, name: string, frame: CFrame, scale: Vector3, isSolid: boolean)
	local info = VillageData.Models[model]
	local part = (ReplicatedStorage :: any).NinjaVillageModels[model]:Clone() :: MeshPart
	part.Name = name
	part.Anchored = true
	part.Size = info.Size * scale
	part.CFrame = frame * CFrame.new(info.Middle * scale) * CFrame.Angles(0, math.pi, 0) -- Roblox turned the models half around when they were uploaded
	part.CanCollide = isSolid
	part.CanQuery = isSolid
	part.CanTouch = false
	part.CastShadow = not isSolid
	part.Transparency = if isSolid then 1 else 0
	part.Parent = parent
end

local function wall(parent: Instance, size: Vector3, position: Vector3)
	local part = Instance.new("Part")
	part.Name = "Barrier"
	part.Anchored = true
	part.Transparency = 1
	part.CastShadow = false
	part.CanQuery = false -- the camera sees through it
	part.CanTouch = false
	part.Size = size
	part.Position = position
	part.Parent = parent
end

-- An invisible block that players stand on or bump into.
local function block(parent: Instance, name: string, size: Vector3, at: CFrame)
	local part = Instance.new("Part")
	part.Name = name
	part.Anchored = true
	part.Transparency = 1
	part.CastShadow = false
	part.CanQuery, part.CanTouch = name == "Roof", false
	part.Size = size
	part.CFrame = at
	part.Parent = parent
end

-- The round house. frame is the middle of the front edge of its roof, looking away from the house.
local function buildRoundHouse(folder: Instance, frame: CFrame)
	for _, name in { "HomeHouse", "HomeTower", "HomeRoof" } do
		place(folder, name, name, frame, Vector3.one, false)
	end
	place(folder, "Solid_Home", "Roof", frame, Vector3.one, true)
	for _, rail in VillageData.Home.Rails do
		local from, to = frame * V(rail[1], RAIL / 2, -rail[2]), frame * V(rail[3], RAIL / 2, -rail[4])
		block(folder, "Barrier", V(1, RAIL, (to - from).Magnitude + 0.5), CFrame.lookAt(from:Lerp(to, 0.5), to))
	end
	for _, thing in VillageData.Home.Things do
		block(folder, "Barrier", V(thing[3], thing[5], thing[4]), frame * CFrame.new(thing[1], thing[5] / 2, -thing[2]))
	end
end

-- For a village of another size, with only the start of these roofs: AsianPo's longer and wider routes. See Shared/VillageSize.
export type Size = { Finish: { Along: number, Up: number, Length: number }, Wall: number }

-- start is the middle of the island's front edge. Returns how far away the finish begins, and how
-- much higher it is. MapBuilder adds the end platform and the safe zone there.
function VillageCourse.build(folder: Instance, start: Vector3, stage: number, size: Size?): (number, number)
	for index, roof in VillageData.Stages[stage] do
		if size and roof.Model ~= "Start" then
			continue
		end
		-- What players see, and the simple invisible shapes they stand on.
		local at = start + V(roof.X, roof.Up, -roof.Along)
		local scale = V(roof.Wide, 1, roof.Long)
		local frame = CFrame.new(at)
		place(folder, roof.Model, `Step{index}`, frame, scale, false)
		if roof.Model == "Deck" then
			block(folder, "Roof", V(FLAT * scale.X, THICK, FLAT * scale.Z), CFrame.new(at + V(0, -THICK / 2, 0)))
			continue
		end
		for _, solid in VillageData.Solids[roof.Model] do
			place(folder, solid, "Roof", frame, scale, true)
		end
	end
	local finish = if size then size.Finish else VillageData.Finish
	local wallX = if size then size.Wall else WALL_X
	local isTurned = stage >= VillageCourse.TurnedFrom
	local edge = CFrame.new(start + V(0, finish.Up, -finish.Along))
	if isTurned then
		buildRoundHouse(folder, edge * CFrame.Angles(0, math.pi, 0))
	else
		place(folder, "Finish", "FinishLook", edge, Vector3.one, false)
	end

	local length = finish.Along + (if isTurned then TURNED_BACK else finish.Length) + WALL_BACK
	local middle = start + V(0, (WALL_LOW + WALL_HIGH) / 2, WALL_BACK - length / 2)
	for _, side in { -1, 1 } do
		wall(folder, V(2, WALL_HIGH - WALL_LOW, length), middle + V(side * wallX, 0, 0))
	end
	wall(folder, V(wallX * 2 + 2, WALL_HIGH - WALL_LOW, 2), middle + V(0, 0, -length / 2 - 1))
	return finish.Along, finish.Up
end

-- The round house that the island becomes: players start on its roof, which is exactly as high as the
-- island was. start is the same as above.
function VillageCourse.buildHome(start: Vector3): Folder
	local folder = Instance.new("Folder")
	folder.Name = "StartHouse"
	buildRoundHouse(folder, CFrame.new(start))
	return folder
end

return VillageCourse
