--!strict
-- The green valley around the course of World 3, by Crisp1237: hills with blue grass, a green river, tall trees with
-- round tops, white dome houses, tan cliffs, a waterfall, and two planets in a green sky. For show only, and only on
-- the device of the player who is there, so nothing here can be stood on. The course is in Server/GroveCourse.
--
-- The models are in ReplicatedStorage.DomeGroveModels, only in the place and not in this repo.
-- Where everything stands is in Shared/GroveData, which is written by a script.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Settings = require(script.Parent:WaitForChild("Settings"))
local GroveData = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("GroveData"))

local WORLD = 3
local HOME_DISTANCE = 2000 -- studs. The town is much farther away.
local BATCH = 20 -- pieces to place before waiting for the next frame
local SHADOWS = 120 -- studs to the side of the course. Farther things have no shadow.
local LOW = { TreeA = true, TreeB = true, TreeC = true, Trees = true, Rocks = true, Grass = true } -- only half of these in low graphics
-- These glow in one colour, so the light of the world can't change them. Neon looks lighter than its colour.
local GLOWS = { GreenSky = Color3.fromRGB(74, 142, 70) }
-- Far away or flat on the ground, so without a shadow.
local FLAT = { LandNear = true, LandFar = true, Water = true, WaterLines = true, FarCliffs = true, GreenSky = true, Planet = true, RedPlanet = true, CloudA = true, CloudB = true }

local player = Players.LocalPlayer
local map = Workspace:WaitForChild("Map")
local models = ReplicatedStorage:WaitForChild("DomeGroveModels", 600)
if not models then
	return -- a place without them has the old parkour and its own scenery
end

local valley: Folder? = nil
local builtFor = "" -- the island and the graphics it was built for
local run = 0 -- goes up with every change, so an older one stops

-- Everyone is alone in their own valley, so the islands of the other players are taken off the map on
-- this device while it is there. The same as in NinjaVillage and BoneDunes.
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

local function add(folder: Instance, model: string, frame: CFrame, scale: number): BasePart?
	local template = models:WaitForChild(model, 30) :: MeshPart?
	if not template then
		return nil
	end
	local info = GroveData.Models[model]
	local part = template:Clone()
	part.Anchored = true
	part.CanCollide, part.CanQuery, part.CanTouch = false, false, false
	part.Size = info.Size * scale
	part.CFrame = frame * CFrame.new(info.Middle * scale) * CFrame.Angles(0, math.pi, 0) -- Roblox turned the models half around when they were uploaded
	if string.match(model, "Ink$") then
		part.DoubleSided = false -- an outline only shows its inside
		part.CastShadow = false
	end
	local glow = GLOWS[model]
	if glow then
		part.TextureID = "" -- it has to go before the part is in the world, or it stays dull
		part.Material = Enum.Material.Neon
		part.Color = glow
	end
	part.Parent = folder
	return part
end

local function build(island: Instance, isLow: boolean)
	run += 1
	local mine = run
	if valley then
		valley:Destroy()
	end
	local folder = Instance.new("Folder")
	folder.Name = "DomeGrove"
	folder.Parent = Workspace
	valley = folder
	local start = CFrame.new(Vector3.new(island:GetAttribute("Middle") :: number, GroveData.Start.Y, GroveData.Start.Z))
	local count, skipped = 0, 0
	for line in string.gmatch(GroveData.Scenery, "[^\n]+") do
		local piece = string.split(line, ",")
		local name = piece[1]
		local number: { number } = {}
		for index = 2, #piece do
			table.insert(number, tonumber(piece[index]) :: number)
		end
		local x, along, up, turn, scale, lean = table.unpack(number)
		if isLow and LOW[name] then
			skipped += 1
			if skipped % 2 == 0 then
				continue
			end
		end
		local frame = start * CFrame.new(x, up, -along) * CFrame.Angles(0, turn, 0) * CFrame.Angles(0, 0, lean)
		local part = add(folder, name, frame, scale)
		if run ~= mine then
			return
		end
		if part then
			part.CastShadow = not isLow and math.abs(x) < SHADOWS and not FLAT[name]
		end
		if not isLow and GroveData.Models[`{name}Ink`] then
			add(folder, `{name}Ink`, frame, scale)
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
	local isThere = island:GetAttribute("Domes") == true and player:GetAttribute("PlayLevel") == WORLD
	local wanted = `{island.Name} {Settings.get("LowGraphics")}`
	if isThere or #away > 0 then
		hideOthers(if isThere then island else nil)
	end
	if not isThere then
		if valley then
			run += 1
			valley:Destroy()
			valley = nil
			builtFor = ""
		end
	elseif builtFor ~= wanted then
		builtFor = wanted
		task.spawn(build, island, Settings.get("LowGraphics"))
	end
	-- In town it is put away, and it is back at once afterwards.
	if valley then
		local parent = if isHome then Workspace else nil
		if valley.Parent ~= parent then
			valley.Parent = parent
		end
	end
end

Settings.onChanged("LowGraphics", update)
while true do
	update()
	task.wait(0.25)
end
