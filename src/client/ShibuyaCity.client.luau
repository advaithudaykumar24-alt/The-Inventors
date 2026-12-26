--!strict
-- The city around the course of World 5, by Crisp1237: a big zebra crossing at dusk, between towers with video
-- screens, golden trees, people who wait at the corners, cars and a train. For show only, and only on the device of the
-- player who is there, so nothing here can be stood on. The course itself is in Server/ShibuyaCourse.
--
-- The models are in ReplicatedStorage.ShibuyaModels, only in the place and not in this repo.
-- Where everything stands is in Shared/ShibuyaData, which is written by a script.

local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Settings = require(script.Parent:WaitForChild("Settings"))
local ShibuyaData = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("ShibuyaData"))

local WORLD = 5
local HOME_DISTANCE = 2000 -- studs. The town is much farther away.
local BATCH = 20 -- pieces to place before waiting for the next frame
local LOW = { People = true, PeopleB = true, Lamp = true, StreetTree = true, CarRed = true, CarWhite = true, CarTaxi = true, CarBus = true } -- only half of these in low graphics
local GLOWS: { [string]: Color3 } = ShibuyaData.Glows

local STREET = -45 -- how far below the start the street is
local LAND = Color3.fromRGB(50, 60, 84) -- behind the last houses

-- The evening sky: a ring of walls that fade from the horizon upwards, and a flat ceiling.
local MIDDLE = 150 -- studs along the course: the sky is around this place
local WALLS, WALL_AWAY, WALL_TALL = 32, 1160, 1400
local TOP, HIGH, LOWER, HORIZON = Color3.fromRGB(44, 40, 104), Color3.fromRGB(104, 66, 150), Color3.fromRGB(236, 112, 132), Color3.fromRGB(255, 190, 120)
local BACKING = Color3.fromRGB(70, 44, 84) -- Neon is much brighter than it says
local SUN = { X = -330, Up = 330, Along = 1010, Wide = 210 }
local SUN_TOP, SUN_LOW = Color3.fromRGB(255, 226, 130), Color3.fromRGB(255, 112, 110)

-- The train behind the finish goes back and forth.
local METRO = { Along = 404, Up = -18, Reach = 760, Time = 15, Wait = 6 } -- studs to each side, seconds for the way, and between two trips

local player = Players.LocalPlayer
local map = Workspace:WaitForChild("Map")
local models = ReplicatedStorage:WaitForChild("ShibuyaModels", 600)
if not models then
	return -- a place without them has the old parkour and its own scenery
end

local city: Folder? = nil
local builtFor = "" -- the island and the graphics it was built for
local run = 0 -- goes up with every change, so an older one stops

-- Everyone is alone in their own city, so the islands of the other players are taken off the map on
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

-- What drives: every part of it, and where that is from the middle of the whole thing.
type Mover = { Parts: { BasePart }, Offsets: { CFrame }, Get: (number) -> CFrame }
local movers: { Mover } = {}

local function add(folder: Instance, model: string, frame: CFrame, scale: number, isLow: boolean): ({ BasePart }, { CFrame })
	local parts: { BasePart }, offsets: { CFrame } = {}, {}
	for _, ending in { "", "Ink", "Gold", "Pink", "Cyan" } do
		local name = model .. ending
		local info = ShibuyaData.Models[name]
		if not info or (isLow and ending == "Ink") then
			continue
		end
		local template = models:WaitForChild(name, 30) :: MeshPart?
		if not template then
			continue
		end
		local part = template:Clone()
		part.Anchored = true
		part.CanCollide, part.CanQuery, part.CanTouch = false, false, false
		part.CastShadow = false
		part.Size = info.Size * scale
		local offset = CFrame.new(info.Middle * scale) * CFrame.Angles(0, math.pi, 0) -- Roblox turned the models half around when they were uploaded
		part.CFrame = frame * offset
		if ending == "Ink" then
			part.DoubleSided = false -- an outline only shows its inside
		elseif GLOWS[ending] then
			part.TextureID = "" -- before it is in the world, or it stays dull
			part.Material = Enum.Material.Neon
			part.Color = GLOWS[ending]
		end
		part.Parent = folder
		table.insert(parts, part)
		table.insert(offsets, offset)
	end
	return parts, offsets
end

-- A plain block without a shadow.
local function block(folder: Instance, name: string, size: Vector3, at: CFrame, color: Color3, material: Enum.Material): Part
	local part = Instance.new("Part")
	part.Name = name
	part.Anchored = true
	part.CanCollide, part.CanQuery, part.CanTouch = false, false, false
	part.CastShadow = false
	part.Size, part.CFrame = size, at
	part.Color, part.Material = color, material
	part.Parent = folder
	return part
end

-- A flat screen in the sky that looks at the players and has its own light. Something plain is behind it, because a screen
-- can take a moment to appear.
local function addScreen(folder: Instance, at: CFrame, wide: number, tall: number, pixels: Vector2, hasBack: boolean): SurfaceGui
	local screen = block(folder, "SkyScreen", Vector3.new(wide, tall, 0.1), at, TOP, Enum.Material.SmoothPlastic)
	screen.Transparency = 1
	local gui = Instance.new("SurfaceGui")
	gui.Face = Enum.NormalId.Front
	gui.CanvasSize = pixels
	gui.MaxDistance = 5000
	gui.LightInfluence, gui.Brightness = 0, 1
	gui.Parent = screen
	if hasBack then
		block(folder, "SkyBacking", Vector3.new(wide + 6, tall + 40, 1), at * CFrame.new(0, 0, 12), BACKING, Enum.Material.Neon)
	end
	return gui
end

local function addPlate(gui: SurfaceGui, color: Color3): Frame
	local plate = Instance.new("Frame")
	plate.Size = UDim2.fromScale(1, 1)
	plate.BackgroundColor3 = color
	plate.BorderSizePixel = 0
	plate.Parent = gui
	return plate
end

local function addSky(folder: Instance, start: CFrame)
	local wide = 2 * WALL_AWAY * math.tan(math.pi / WALLS) + 1
	for index = 1, WALLS do
		local at = start * CFrame.new(0, STREET - 20 + WALL_TALL / 2, -MIDDLE) * CFrame.Angles(0, index / WALLS * 2 * math.pi, 0) * CFrame.new(0, 0, WALL_AWAY)
		local fade = Instance.new("UIGradient")
		fade.Rotation = 90
		fade.Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, TOP),
			ColorSequenceKeypoint.new(0.4, TOP),
			ColorSequenceKeypoint.new(0.62, HIGH),
			ColorSequenceKeypoint.new(0.8, LOWER),
			ColorSequenceKeypoint.new(0.93, HORIZON),
			ColorSequenceKeypoint.new(1, HORIZON),
		})
		fade.Parent = addPlate(addScreen(folder, at, wide, WALL_TALL, Vector2.new(64, 512), true), Color3.new(1, 1, 1))
	end
	for corner = 0, 3 do -- a part can't be larger than 2,048 studs, so the ceiling and the land are made of four
		local spot = CFrame.new((corner % 2 - 0.5) * 2048, 0, -MIDDLE + (corner // 2 - 0.5) * 2048)
		addPlate(addScreen(folder, start * CFrame.new(0, STREET - 21 + WALL_TALL, 0) * spot * CFrame.Angles(-math.pi / 2, 0, 0), 2048, 2048, Vector2.new(64, 64), true), TOP)
		block(folder, "Land", Vector3.new(2048, 2, 2048), start * CFrame.new(0, STREET - 2.2, 0) * spot, LAND, Enum.Material.SmoothPlastic)
	end
	-- The low sun, with a soft light around it.
	local spot = Vector3.new(SUN.X, SUN.Up, -SUN.Along)
	local gui = addScreen(folder, start * CFrame.lookAt(spot, Vector3.new(0, 20, 0)), SUN.Wide * 2, SUN.Wide * 2, Vector2.new(512, 512), false)
	for index, ring in { { 500, 0.88 }, { 400, 0.8 }, { 320, 0.7 }, { 256, 0 } } do
		local disc = addPlate(gui, if index == 4 then Color3.new(1, 1, 1) else HORIZON)
		disc.AnchorPoint, disc.Position = Vector2.new(0.5, 0.5), UDim2.fromScale(0.5, 0.5)
		disc.Size = UDim2.fromOffset(ring[1], ring[1])
		disc.BackgroundTransparency = ring[2]
		disc.ZIndex = index
		local corner = Instance.new("UICorner")
		corner.CornerRadius = UDim.new(0.5, 0)
		corner.Parent = disc
		if index == 4 then
			local fade = Instance.new("UIGradient")
			fade.Rotation = 90
			fade.Color = ColorSequence.new(SUN_TOP, SUN_LOW)
			fade.Parent = disc
		end
	end
end

local function build(island: Instance, isLow: boolean)
	run += 1
	local mine = run
	table.clear(movers)
	if city then
		city:Destroy()
	end
	local folder = Instance.new("Folder")
	folder.Name = "ShibuyaCity"
	folder.Parent = Workspace
	city = folder
	local start = CFrame.new(Vector3.new(island:GetAttribute("Middle") :: number, ShibuyaData.Start.Y, ShibuyaData.Start.Z))
	addSky(folder, start)

	local count, skipped = 0, 0
	for line in string.gmatch(ShibuyaData.Scenery, "[^\n]+") do
		local piece = string.split(line, ",")
		local name = piece[1]
		if isLow and LOW[name] then
			skipped += 1
			if skipped % 2 == 0 then
				continue
			end
		end
		local x, along, up, turn, scale = tonumber(piece[2]) :: number, tonumber(piece[3]) :: number, tonumber(piece[4]) :: number, tonumber(piece[5]) :: number, tonumber(piece[6]) :: number
		add(folder, name, start * CFrame.new(x, up, -along) * CFrame.Angles(0, turn, 0), scale, isLow)
		count += 1
		if count % BATCH == 0 then
			task.wait()
		end
		if run ~= mine then
			return
		end
	end

	for index, car in ShibuyaData.Cars do
		if isLow and index % 2 == 0 then
			continue
		end
		local turn = if car.To > car.From then 0 else math.pi
		local function get(now: number): CFrame
			local share = (now / car.Time + car.Share) % 1
			return start * CFrame.new(car.X, STREET - 0.3, -(car.From + (car.To - car.From) * share)) * CFrame.Angles(0, turn, 0)
		end
		local parts, offsets = add(folder, car.Model, get(0), 1, isLow)
		if run ~= mine then
			return
		end
		table.insert(movers, { Parts = parts, Offsets = offsets, Get = get })
	end
	local function getMetro(now: number): CFrame
		local trip = METRO.Time + METRO.Wait
		local share = math.min(now % trip / METRO.Time, 1)
		local way = if now // trip % 2 == 0 then 1 else -1
		return start * CFrame.new(way * (share * 2 - 1) * METRO.Reach, METRO.Up, -METRO.Along)
	end
	local parts, offsets = add(folder, "Metro", getMetro(METRO.Time / 2), 1, isLow)
	if run ~= mine then
		return
	end
	table.insert(movers, { Parts = parts, Offsets = offsets, Get = getMetro })
end

RunService.RenderStepped:Connect(function()
	if #movers == 0 or GuiService.ReducedMotionEnabled then
		return
	end
	local now = time()
	local parts: { BasePart }, places: { CFrame } = {}, {}
	for _, mover in movers do
		local at = mover.Get(now)
		for index, part in mover.Parts do
			table.insert(parts, part)
			table.insert(places, at * mover.Offsets[index])
		end
	end
	Workspace:BulkMoveTo(parts, places, Enum.BulkMoveMode.FireCFrameChanged)
end)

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
	local isThere = island:GetAttribute("Shibuya") == true and player:GetAttribute("PlayLevel") == WORLD
	if isThere or #away > 0 then
		hideOthers(if isThere then island else nil)
	end
	local wanted = `{island.Name} {Settings.get("LowGraphics")}`
	if not isThere then
		if city then
			run += 1
			table.clear(movers)
			city:Destroy()
			city = nil
			builtFor = ""
		end
	elseif builtFor ~= wanted then
		builtFor = wanted
		task.spawn(build, island, Settings.get("LowGraphics"))
	end
	-- In town it is put away, and it is back at once afterwards.
	if city then
		local parent = if isHome then Workspace else nil
		if city.Parent ~= parent then
			city.Parent = parent
		end
	end
end

Settings.onChanged("LowGraphics", update)
while true do
	update()
	task.wait(0.25)
end
