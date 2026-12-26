--!strict
-- The city around the course of World 5, by Crisp1237: Shibuya at night after a huge fight. Broken towers, craters in
-- the big zebra crossing, wrecks, smoke, and pieces of houses that float in the air. Only a few screens still
-- work, and they flicker. For show only, and only on the device of the player who is there, so nothing here can be
-- stood on. The course itself is in Server/ShibuyaCourse.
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
local LOW = { WreckA = true, WreckB = true, WreckC = true, Lamp = true, DeadTree = true, RubbleB = true } -- only half of these in low graphics

local STREET = -45 -- how far below the start the street is
local LAND = Color3.fromRGB(26, 30, 42) -- behind the last houses

-- The night sky: a ring of walls that fade from the horizon upwards, and a flat ceiling.
local MIDDLE = 150 -- studs along the course: the sky is around this place
local WALLS, WALL_AWAY, WALL_TALL = 32, 1160, 1400
local TOP, HIGH, LOWER, HORIZON = Color3.fromRGB(9, 12, 26), Color3.fromRGB(18, 26, 50), Color3.fromRGB(44, 56, 88), Color3.fromRGB(92, 88, 108)
local BACKING = Color3.fromRGB(12, 15, 28) -- Neon is much brighter than it says

local BOB, BOB_TIME, TURN = 1.6, 9, 0.05 -- what floats: studs up and down, seconds for one time, and how far it turns
local SMOKE = "rbxasset://textures/particles/smoke_main.dds"
local FLICKER = { ["BldAPink"] = true, ["BldACyan"] = true, ["BldAGold"] = true, ["BldECyan"] = true, ["BldEndPink"] = true } -- the signs that go off for a moment now and then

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

-- What floats: every part of it, and where that is from the middle of the whole thing.
type Mover = { Parts: { BasePart }, Offsets: { CFrame }, At: CFrame, Shift: number }
local movers: { Mover } = {}
local flickers: { BasePart } = {}

local function add(folder: Instance, model: string, frame: CFrame, scale: number, isLow: boolean): ({ BasePart }, { CFrame })
	local parts: { BasePart }, offsets: { CFrame } = {}, {}
	for ending, look in ShibuyaData.Looks do
		local name = model .. ending
		local info = ShibuyaData.Models[name]
		if not info or (isLow and ending == "Rust") then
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
		part.TextureID = "" -- or its material doesn't show
		part.Material, part.Color = look.Material, look.Color
		part.Transparency, part.Reflectance = look.Transparency or 0, look.Reflectance or 0
		part.DoubleSided = true -- walls and glass are thin
		part.Size = info.Size * scale
		local offset = CFrame.new(info.Middle * scale) * CFrame.Angles(0, math.pi, 0) -- Roblox turned the models half around when they were uploaded
		part.CFrame = frame * offset
		part.Parent = folder
		if FLICKER[name] then
			table.insert(flickers, part)
		end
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
		block(folder, "Land", Vector3.new(2048, 2, 2048), start * CFrame.new(0, STREET - 18, 0) * spot, LAND, Enum.Material.SmoothPlastic)
	end
end

-- An invisible block that something comes out of.
local function addSource(folder: Instance, name: string, size: Vector3, at: CFrame): Part
	local source = block(folder, name, size, at, TOP, Enum.Material.SmoothPlastic)
	source.Transparency = 1
	return source
end

local function addAir(folder: Instance, start: CFrame, isLow: boolean)
	for index, spot in ShibuyaData.Smoke do
		if isLow and index % 2 == 0 then
			continue
		end
		local smoke = Instance.new("ParticleEmitter")
		smoke.Texture = SMOKE
		smoke.Color = ColorSequence.new(Color3.fromRGB(34, 36, 46), Color3.fromRGB(58, 62, 78))
		smoke.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 14), NumberSequenceKeypoint.new(1, 58) })
		smoke.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.15, 0.5), NumberSequenceKeypoint.new(0.6, 0.72), NumberSequenceKeypoint.new(1, 1) })
		smoke.Lifetime = NumberRange.new(13, 17)
		smoke.Rate = 1.6
		smoke.Speed = NumberRange.new(10, 14)
		smoke.SpreadAngle = Vector2.new(7, 7)
		smoke.Acceleration = Vector3.new(0.9, 0, 0)
		smoke.Rotation, smoke.RotSpeed = NumberRange.new(0, 360), NumberRange.new(-7, 7)
		smoke.LightInfluence = 0
		smoke.Parent = addSource(folder, "Smoke", Vector3.new(12, 1, 12), start * CFrame.new(spot))
		smoke:Emit(16)
	end
	-- Dust and small crumbs that slowly rise, as if things there had no weight.
	local dust = Instance.new("ParticleEmitter")
	dust.Texture = SMOKE
	dust.Color = ColorSequence.new(Color3.fromRGB(168, 176, 198))
	dust.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.12), NumberSequenceKeypoint.new(1, 0.22) })
	dust.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.2, 0.25), NumberSequenceKeypoint.new(0.8, 0.4), NumberSequenceKeypoint.new(1, 1) })
	dust.Lifetime = NumberRange.new(8, 12)
	dust.Rate = if isLow then 12 else 40
	dust.Speed = NumberRange.new(0.6, 2)
	dust.SpreadAngle = Vector2.new(50, 50)
	dust.LightInfluence = 0
	dust.Parent = addSource(folder, "Dust", Vector3.new(100, 30, 300), start * CFrame.new(0, 4, -MIDDLE))
	for index, lamp in ShibuyaData.Lamps do
		if isLow and index > 3 then
			break
		end
		local light = Instance.new("PointLight")
		light.Color = ShibuyaData.Looks[lamp.Look].Color
		light.Range, light.Brightness = lamp.Range, 1.5
		light.Parent = addSource(folder, "Lamp", Vector3.one, start * CFrame.new(lamp.At))
	end
end

local function build(island: Instance, isLow: boolean)
	run += 1
	local mine = run
	table.clear(movers)
	table.clear(flickers)
	if city then
		city:Destroy()
	end
	local folder = Instance.new("Folder")
	folder.Name = "ShibuyaCity"
	folder.Parent = Workspace
	city = folder
	local start = CFrame.new(Vector3.new(island:GetAttribute("Middle") :: number, ShibuyaData.Start.Y, ShibuyaData.Start.Z))
	addSky(folder, start)
	addAir(folder, start, isLow)

	local count, skipped = 0, 0
	local function place(list: string, isFloating: boolean): boolean -- false when something newer is being built
		for line in string.gmatch(list, "[^\n]+") do
			local piece = string.split(line, ",")
			local name = piece[1]
			if isLow and (isFloating or LOW[name]) then
				skipped += 1
				if skipped % 2 == 0 then
					continue
				end
			end
			local x, along, up, turn, scale = tonumber(piece[2]) :: number, tonumber(piece[3]) :: number, tonumber(piece[4]) :: number, tonumber(piece[5]) :: number, tonumber(piece[6]) :: number
			local at = start * CFrame.new(x, up, -along) * CFrame.Angles(0, turn, 0)
			local parts, offsets = add(folder, name, at, scale, isLow)
			if run ~= mine then
				return false
			end
			if isFloating then
				table.insert(movers, { Parts = parts, Offsets = offsets, At = at, Shift = #movers * 1.7 })
			end
			count += 1
			if count % BATCH == 0 then
				task.wait()
				if run ~= mine then
					return false
				end
			end
		end
		return true
	end
	if place(ShibuyaData.Scenery, false) then
		place(ShibuyaData.Floating, true)
	end
end

RunService.RenderStepped:Connect(function()
	if #movers == 0 or GuiService.ReducedMotionEnabled then
		return
	end
	local now = time()
	local parts: { BasePart }, places: { CFrame } = {}, {}
	for _, mover in movers do
		local wave = now / BOB_TIME * 2 * math.pi + mover.Shift
		local at = mover.At * CFrame.new(0, math.sin(wave) * BOB, 0) * CFrame.Angles(math.sin(wave * 0.6) * TURN * 0.5, math.sin(wave * 0.4) * TURN, math.cos(wave * 0.5) * TURN * 0.5)
		for index, part in mover.Parts do
			table.insert(parts, part)
			table.insert(places, at * mover.Offsets[index])
		end
	end
	Workspace:BulkMoveTo(parts, places, Enum.BulkMoveMode.FireCFrameChanged)
end)

-- Now and then one of the screens goes off for a moment. Never quickly on and off again, because that isn't safe for everyone.
task.spawn(function()
	while true do
		task.wait(math.random(30, 70) / 10)
		if #flickers > 0 and not GuiService.ReducedMotionEnabled then
			local part = flickers[math.random(#flickers)]
			part.Transparency = 0.75
			task.wait(math.random(4, 9) / 10)
			part.Transparency = 0
		end
	end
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
			table.clear(flickers)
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
