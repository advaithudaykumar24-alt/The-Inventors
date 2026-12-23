--!strict
-- The village around the rooftop course of World 1, by Crisp1237: stone streets, houses, forest and
-- the cliff with the five faces. For show only, and only on the device of the player who is there,
-- so nothing here can be stood on. The course itself is in Server/VillageCourse.
--
-- The models are in ReplicatedStorage.NinjaVillageModels, only in the place and not in this repo.
-- Where everything stands is in Shared/VillageData, which is written by a script.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Settings = require(script.Parent:WaitForChild("Settings"))
local VillageData = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("VillageData"))

local WORLD = 1
local HOME_DISTANCE = 2000 -- studs. The town is much farther away.
local BATCH = 25 -- pieces to place before waiting for the next frame
local LANE = 58 -- half as wide as the strip that another player's island and course need
local LANE_BACK, LANE_END = -110, 335 -- where that strip begins and ends, along the course
local SHADOWS = 110 -- studs to the side of the course. Farther houses and trees have no shadow.
-- In low graphics only some of these are drawn: one in so many.
local LOW = { Tree = 3, House = 2 }

local player = Players.LocalPlayer
local map = Workspace:WaitForChild("Map")
local models = ReplicatedStorage:WaitForChild("NinjaVillageModels", 600)
if not models then
	return -- a place without them has the old parkour and its own scenery
end

local village: Folder? = nil
local builtFor = "" -- the island and the graphics it was built for
local run = 0 -- goes up with every change, so an older one stops

-- The strips of the other islands, sideways from this one. Those players see their own village
-- around them, and here only their houses to run on are drawn.
local function getLanes(mine: Instance): { number }
	local lanes = {}
	local middle = mine:GetAttribute("Middle") :: number
	for _, island in map:GetChildren() do
		local other = island:GetAttribute("Middle")
		if island ~= mine and type(other) == "number" then
			table.insert(lanes, other - middle)
		end
	end
	return lanes
end

local function isTaken(lanes: { number }, x: number, along: number, radius: number): boolean
	if along < LANE_BACK or along > LANE_END then
		return false
	end
	for _, lane in lanes do
		if math.abs(x - lane) < LANE + radius then
			return true
		end
	end
	return false
end

local function build(island: Instance, isLow: boolean)
	run += 1
	local mine = run
	if village then
		village:Destroy()
	end
	local folder = Instance.new("Folder")
	folder.Name = "NinjaVillage"
	folder.Parent = Workspace
	village = folder

	local start = Vector3.new(island:GetAttribute("Middle") :: number, VillageData.Start.Y, VillageData.Start.Z)
	local lanes = getLanes(island)
	local count = 0
	local skipped = { Tree = 0, House = 0 }
	for line in string.gmatch(VillageData.Scenery, "[^\n]+") do
		local piece = string.split(line, ",")
		local name, kind = piece[1], piece[2]
		local x, along, up = tonumber(piece[3]) :: number, tonumber(piece[4]) :: number, tonumber(piece[5]) :: number
		local turn, scale = tonumber(piece[6]) :: number, tonumber(piece[7]) :: number
		if kind == "House" or kind == "Tree" then
			if isTaken(lanes, x, along, if kind == "House" then 9 else 5) then
				continue
			end
			if isLow then
				skipped[kind] += 1
				if skipped[kind] % LOW[kind] ~= 0 then
					continue
				end
			end
		end
		local template = models:WaitForChild(name, 30) :: MeshPart?
		if run ~= mine then
			return
		elseif not template then
			continue
		end
		local info = VillageData.Models[name]
		local part = template:Clone()
		part.Anchored = true
		part.CanCollide, part.CanQuery, part.CanTouch = false, false, false
		part.Size = info.Size * scale
		part.CFrame = CFrame.new(start + Vector3.new(x, up, -along)) * CFrame.Angles(0, turn, 0) * CFrame.new(info.Middle * scale) * CFrame.Angles(0, math.pi, 0) -- Roblox turned the models half around when they were uploaded
		local isNear = kind == "Fixed" or (math.abs(x) < SHADOWS and along > -60 and along < LANE_END)
		part.CastShadow = isNear and kind ~= "Flat" and not isLow
		part.Parent = folder
		count += 1
		if count % BATCH == 0 then
			task.wait()
			if run ~= mine then
				return
			end
		end
	end
end

local function update()
	local camera = Workspace.CurrentCamera
	local island = map:FindFirstChild(player:GetAttribute("Island") or "")
	if not camera or not island or type(island:GetAttribute("Middle")) ~= "number" then
		return
	end
	local isHome = (camera.CFrame.Position * Vector3.new(1, 0, 1)).Magnitude < HOME_DISTANCE
	local isThere = island:GetAttribute("Village") == true and player:GetAttribute("PlayLevel") == WORLD
	local wanted = `{island.Name} {Settings.get("LowGraphics")}`
	if not isThere then
		if village then
			run += 1
			village:Destroy()
			village = nil
			builtFor = ""
		end
	elseif builtFor ~= wanted then
		builtFor = wanted
		task.spawn(build, island, Settings.get("LowGraphics"))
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
