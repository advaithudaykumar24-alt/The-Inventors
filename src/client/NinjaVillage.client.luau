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
local COURSE_END = 335 -- how far the course reaches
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

-- Everyone is alone in their own village: the islands and courses of the other players would stand
-- in the middle of its houses, so on this device they are taken off the map while it is there.
local away: { Instance } = {}

local function hideOthers(mine: Instance?)
	for index = #away, 1, -1 do
		if not mine or away[index] == mine then
			away[index].Parent = map
			table.remove(away, index)
		end
	end
	if not mine then
		return
	end
	for _, island in map:GetChildren() do
		if island ~= mine and island:GetAttribute("Middle") then
			table.insert(away, island)
			island.Parent = nil
		end
	end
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
	local count = 0
	local skipped = { Tree = 0, House = 0 }
	for line in string.gmatch(VillageData.Scenery, "[^\n]+") do
		local piece = string.split(line, ",")
		local name, kind = piece[1], piece[2]
		local x, along, up = tonumber(piece[3]) :: number, tonumber(piece[4]) :: number, tonumber(piece[5]) :: number
		local turn, scale = tonumber(piece[6]) :: number, tonumber(piece[7]) :: number
		if kind == "House" or kind == "Tree" then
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
		local isNear = kind == "Fixed" or (math.abs(x) < SHADOWS and along > -60 and along < COURSE_END)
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
	local wanted = `{island.Name} {Settings.get("LowGraphics")}`
	hideOthers(if isThere then island else nil)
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
