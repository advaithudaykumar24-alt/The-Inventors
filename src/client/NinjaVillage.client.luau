--!strict
-- The village around the rooftop course of World 1, by Crisp1237: stone streets, houses, forest and
-- the cliff with the five faces. For show only, and only on the device of the player who is there,
-- so nothing here can be stood on. The course itself is in Server/VillageCourse.
--
-- The models are in ReplicatedStorage.NinjaVillageModels, only in the place and not in this repo.
-- Where everything stands is in Shared/VillageData, which is written by a script. Shared/VillageSize makes the
-- village longer and wider than that.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Settings = require(script.Parent:WaitForChild("Settings"))
local VillageData = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("VillageData"))
local VillageSize = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("VillageSize"))
local VillageDrama = require(script.Parent:WaitForChild("VillageDrama"))
local Toad = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Simulation"):WaitForChild("Toad"))

local WORLD = 1
local HOME_DISTANCE = 2000 -- studs. The town is much farther away.
local BATCH = 25 -- pieces to place before waiting for the next frame
local COURSE_END = 335 + VillageSize.Longer -- how far the course reaches
local SHADOWS = 110 + VillageSize.Wider -- studs to the side of the course. Farther houses and trees have no shadow.
-- In low graphics only some of these are drawn: one in so many.
local LOW = { Tree = 3, House = 2 }

-- The higher the stage, the worse the village looks. Which houses are ruined and which burn is always
-- the same, and a house that is ruined stays so in the stages after it.
local RUINED: { [number]: number } = { [5] = 0.55, [6] = 0.66, [7] = 0.76, [8] = 0.84, [9] = 0.92, [10] = 1 } -- share of the houses
local BURNING: { [number]: number } = { [5] = 0.16, [6] = 0.22, [7] = 0.3, [8] = 0.36, [9] = 0.46, [10] = 0.6 } -- share of the ruins near the course
local FIRE_REACH = 150 + VillageSize.Wider -- studs to the side of the course
local FIRE_END = 420 + VillageSize.Longer
local MOST_FIRES, LOW_FIRES, LIGHTS = 60, 12, 10
local NINJA_FROM, NINJA_TO = 5, 7
-- From this stage everything is turned around: the start is under the cliff, and players run away from
-- it to the round house. The same as TurnedFrom in Server/VillageCourse.
local TURNED_FROM = 8
local TURNED = VillageSize.Finish.Along

local TOAD_FROM, TOAD_TO = 78, 158 -- studs from the middle of the course where a toad sits

local player = Players.LocalPlayer
local map = Workspace:WaitForChild("Map")
local models = ReplicatedStorage:WaitForChild("NinjaVillageModels", 600)
if not models then
	return -- a place without them has the old parkour and its own scenery
end

local village: Folder? = nil
local builtFor = "" -- the island, the stage and the graphics it was built for
local run = 0 -- goes up with every change, so an older one stops

-- Everyone is alone in their own village: the islands and courses of the other players would stand
-- in the middle of its houses, so on this device they are taken off the map while it is there.
local away: { Instance } = {}

-- isVillage: whether this player is in the village. In the other worlds only the villages next door are taken off,
-- because they are as big as those worlds.
local function hideOthers(mine: Instance, isVillage: boolean)
	for index = #away, 1, -1 do
		local island = away[index]
		if island == mine or (not isVillage and island:GetAttribute("Village") ~= true) then
			island.Parent = map
			table.remove(away, index)
		end
	end
	for _, island in map:GetChildren() do
		if island ~= mine and island:GetAttribute("Middle") and (isVillage or island:GetAttribute("Village") == true) then
			table.insert(away, island)
			island.Parent = nil
		end
	end
end

-- The start house is made by the server. When the village is turned around, a rock ledge is drawn there.
local function showStartHouse(island: Instance, isShown: boolean)
	local house = island:FindFirstChild("StartHouse")
	for _, part in if house then house:GetChildren() else {} do
		if part:IsA("BasePart") and (part.Name == "HomeHouse" or part.Name == "HomeTower" or part.Name == "HomeRoof") then
			local wanted = if isShown then 0 else 1
			if part.Transparency ~= wanted then
				part.Transparency = wanted
				part.CastShadow = isShown
			end
		end
	end
end

-- A part can't be longer than 2,048 studs, and the ground of the long village is. A SpecialMesh in a part has no
-- such limit, and draws the same model with the same picture.
local LONGEST = 2048
-- A LocalScript isn't allowed to read the picture of a SurfaceAppearance, so the one of the ground is here again.
local PICTURES: { [string]: string } = { Ground = "rbxassetid://106512924228506" }
local TINT = Vector3.new(0.64, 0.635, 0.647) -- and its colour
local function stretch(template: MeshPart, size: Vector3): BasePart
	local part = Instance.new("Part")
	part.Name = template.Name
	part.Material = template.Material
	part.Color = template.Color
	part.TopSurface, part.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	part.Size = size:Min(Vector3.one * LONGEST)
	local mesh = Instance.new("SpecialMesh")
	mesh.MeshType = Enum.MeshType.FileMesh
	mesh.MeshId = template.MeshId
	mesh.Scale = size / template.MeshSize
	mesh.TextureId = PICTURES[template.Name] or template.TextureID
	mesh.VertexColor = if PICTURES[template.Name] then TINT else Vector3.one
	mesh.Parent = part
	return part
end

-- Whether a house or tree would stand where a giant toad sits (Simulation/Toad). x and along are on the course.
local function isAtToad(stage: number, x: number, along: number, size: Vector3): boolean
	local reach = math.max(size.X, size.Z) * 0.42 -- it can be turned any way
	for _, spot in Toad.getSpots(stage) do
		if x * spot.Side + reach > TOAD_FROM and x * spot.Side - reach < TOAD_TO and math.abs(along - spot.Along) < Toad.LOT + reach then
			return true
		end
	end
	return false
end

local function build(island: Instance, stage: number, isLow: boolean)
	run += 1
	local mine = run
	if village then
		village:Destroy()
	end
	local folder = Instance.new("Folder")
	folder.Name = "NinjaVillage"
	folder.Parent = Workspace
	village = folder
	VillageDrama.clear()

	local start = Vector3.new(island:GetAttribute("Middle") :: number, VillageData.Start.Y, VillageData.Start.Z)
	local isTurned = stage >= TURNED_FROM
	-- Where a spot of the scenery is, turned towards the start.
	local function place(x: number, along: number, up: number): CFrame
		if isTurned then
			return CFrame.new(start + Vector3.new(-x, up, along - TURNED)) * CFrame.Angles(0, math.pi, 0)
		end
		return CFrame.new(start + Vector3.new(x, up, -along))
	end
	local ruined, burning = RUINED[stage] or 0, BURNING[stage] or 0
	local fires, mostFires = 0, if isLow then LOW_FIRES else MOST_FIRES
	if isTurned then
		local ledge = models:WaitForChild("Ledge", 30) :: MeshPart?
		if run ~= mine then
			return
		elseif ledge then
			local info = VillageData.Models.Ledge
			local part = ledge:Clone()
			part.Anchored = true
			part.CanCollide, part.CanQuery, part.CanTouch = false, false, false
			part.CFrame = CFrame.new(start + info.Middle) * CFrame.Angles(0, math.pi, 0)
			part.Size = info.Size
			part.Parent = folder
		end
		VillageDrama.addShadows(folder, function(x, along, up)
			return place(x, along + VillageSize.Longer, up) -- on the cliff
		end)
	elseif stage >= NINJA_FROM and stage <= NINJA_TO then
		VillageDrama.addNinja(folder, CFrame.new(start))
	end

	local groundTimes, groundMoves = VillageSize.getGround()
	local count, line_ = 0, 0
	local skipped = { Tree = 0, House = 0 }
	for line in string.gmatch(VillageData.Scenery, "[^\n]+") do
		line_ += 1
		if isTurned and VillageData.InTheWay[line_] then
			continue
		end
		local piece = string.split(line, ",")
		local name, kind = piece[1], piece[2]
		local up = tonumber(piece[5]) :: number
		local x, places = VillageSize.spread(name, kind, tonumber(piece[3]) :: number, tonumber(piece[4]) :: number)
		local turn, scale = tonumber(piece[6]) :: number, tonumber(piece[7]) :: number
		if kind == "House" or kind == "Tree" then
			if isLow then
				skipped[kind] += 1
				if skipped[kind] % LOW[kind] ~= 0 then
					continue
				end
			end
		end
		-- Spread evenly over the houses, without anything random.
		local fireSpots = VillageData.Fires[name]
		local isRuin = fireSpots ~= nil and line_ * 0.618034 % 1 < ruined
		if isRuin then
			name = `Ruin{name}`
		end
		local template = models:WaitForChild(name, 30) :: MeshPart?
		if run ~= mine then
			return
		elseif not template then
			continue
		end
		local info = VillageData.Models[name]
		local times = Vector3.one * scale
		if name == "Ground" then
			times, places = Vector3.new(1, 1, groundTimes), { groundMoves }
		else
			times *= Vector3.new(VillageSize.getWidth(name), 1, 1)
		end
		for index, along in places do
			local size = info.Size * times
			if name ~= "Ground" and name ~= "StreetStrings" and kind ~= "Flat" and size.X < 120 and isAtToad(stage, if isTurned then -x else x, if isTurned then TURNED - along else along, size) then
				continue
			end
			local part: BasePart = if size.Z > LONGEST then stretch(template, size) else template:Clone()
			part.Anchored = true
			part.CanCollide, part.CanQuery, part.CanTouch = false, false, false
			if part:IsA("MeshPart") then
				part.Size = size
			end
			local frame = place(x, along, up) * CFrame.Angles(0, turn, 0)
			part.CFrame = frame * CFrame.new(info.Middle * times) * CFrame.Angles(0, math.pi, 0) -- Roblox turned the models half around when they were uploaded
			local isNear = kind == "Fixed" or (math.abs(x) < SHADOWS and along > -60 and along < COURSE_END)
			part.CastShadow = isNear and kind ~= "Flat" and not isLow
			part.Parent = folder
			if isRuin and fires < mostFires and math.abs(x) < FIRE_REACH and along > -90 and along < FIRE_END and (line_ + index * 7 - 7) * 0.754878 % 1 < burning then
				fires += 1
				local spot = fireSpots[line_ % #fireSpots + 1]
				VillageDrama.addFire(folder, frame * CFrame.new(spot * scale), 1.5 + line_ % 3 * 0.35, not isLow and fires % 2 == 1, not isLow and fires <= LIGHTS, not isLow)
			end
			count += 1
			if count % BATCH == 0 then
				task.wait()
				if run ~= mine then
					return
				end
			end
		end
	end
end

local function update()
	local camera = Workspace.CurrentCamera
	local name = player:GetAttribute("Island") or ""
	local island = map:FindFirstChild(name)
	for _, other in away do
		if other.Name == name then
			island = other -- they moved to an island that was put away
		end
	end
	if not camera or not island or type(island:GetAttribute("Middle")) ~= "number" then
		return
	end
	local isHome = (camera.CFrame.Position * Vector3.new(1, 0, 1)).Magnitude < HOME_DISTANCE
	local isThere = island:GetAttribute("Village") == true and player:GetAttribute("PlayLevel") == WORLD
	local playing = player:GetAttribute("PlayStage")
	local stage = if type(playing) == "number" then playing else 1
	local wanted = `{island.Name} {stage} {Settings.get("LowGraphics")}`
	hideOthers(island, isThere)
	if not isThere then
		if village then
			run += 1
			VillageDrama.clear()
			village:Destroy()
			village = nil
			builtFor = ""
		end
	elseif builtFor ~= wanted then
		builtFor = wanted
		task.spawn(build, island, stage, Settings.get("LowGraphics"))
	end
	if isThere then
		showStartHouse(island, stage < TURNED_FROM)
	end
	-- In town it is put away, and it is back at once afterwards.
	if village then
		local parent = if isHome then Workspace else nil
		if village.Parent ~= parent then
			village.Parent = parent
		end
	end
end

Settings.onChanged("LowGraphics", update)
while true do
	update()
	task.wait(0.25)
end
