--!strict
-- The white desert around the course of World 2, by Crisp1237: dunes and peaks, dead trees, giant bones,
-- red pillars, ruins, a white palace and a crescent moon. For show only, and only on the device of the player who
-- is there, so nothing here can be stood on. The course itself is in Server/DuneCourse.
--
-- The models are in ReplicatedStorage.BoneDunesModels, only in the place and not in this repo.
-- Where everything stands is in Shared/DuneData, which is written by a script.

local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local SoundService = game:GetService("SoundService")
local Workspace = game:GetService("Workspace")

local Settings = require(script.Parent:WaitForChild("Settings"))
local DuneData = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("DuneData"))
local Crumble = require(ReplicatedStorage.Shared:WaitForChild("Simulation"):WaitForChild("Crumble"))
local Sounds = require(ReplicatedStorage.Shared:WaitForChild("Sounds"))
local VillageDrama = require(script.Parent:WaitForChild("VillageDrama"))
local DuneGiants = require(script.Parent:WaitForChild("DuneGiants"))

local WORLD = 2
local HOME_DISTANCE = 2000 -- studs. The town is much farther away.
local BATCH = 20 -- pieces to place before waiting for the next frame
local SHADOWS = 120 -- studs to the side of the course. Farther things have no shadow.
local LOW = { TreeA = true, TreeB = true, TreeC = true, Rubble = true, Backbone = true } -- only half of these in low graphics

-- It hangs in the open sky to the left, beside the giant ribs. Roll turns its opening.
local MOON = { X = -700, Along = 950, Up = 500, Scale = 13, Roll = 0.75 }
local EYE = Vector3.new(0, 22, 0) -- where players see it from
local NEARER, HIGHER = 0.7, 140 -- how far away it is in the violet sky, which is a shell of 2,048 studs: the limit for a part
local MOON_WHITE = Color3.fromRGB(232, 236, 248) -- not pure white, or it glares
local SHINE_WHITE = Color3.fromRGB(190, 206, 255)
local NIGHT = Color3.fromRGB(10, 13, 25) -- the sky behind it up to Stage 4
local FADES = { 0, 0.14, 0.3, 0.46, 0.62, 0.76, 0.87 } -- how much each band of it has of the sky
-- Clouds in front of it, in units of the moon: it is 20 wide.
local CLOUDS = {
	{ X = -5, Y = -6.5, Long = 38, Tall = 7, Rise = 1.5 },
	{ X = 9, Y = -2, Long = 30, Tall = 4.5, Rise = -1 },
	{ X = 2, Y = -11, Long = 46, Tall = 9, Rise = 0.5 },
}

-- The violet sky from Stage 5, with banks of purple mist around the mountains and up in the sky.
local SKY = Color3.fromRGB(83, 77, 97) -- looks right in the live place. A test copy has other light, and shows it greyer.
local MIST_TEXTURE = "rbxasset://textures/particles/smoke_main.dds"
local MIST = { Color3.fromRGB(150, 104, 196), Color3.fromRGB(112, 78, 164), Color3.fromRGB(176, 132, 214), Color3.fromRGB(88, 62, 136) }
local MIST_MIDDLE = 150 -- studs along the course: the mist is a wide ring around this place
local BANKS, LOW_BANKS = 46, 16
local DRIFT = 0.004 -- radians per second

-- These glow in one colour. Their picture has to go before they are in the world, or they stay dull.
local GLOWS: { [string]: boolean } = { VioletSky = true, MoonDark = true, MoonSeas = true }
for index in FADES do
	GLOWS[`MoonBand{index}`] = true
end

-- What it looks like when a step crumbles or slips away. Simulation/Crumble decides when.
local SHARDS = 12 -- pieces of one step
local SHARD_TIME = 1.1 -- seconds that they fall
local SHAKE = 0.2 -- studs to each side
local CRACK_VOLUME = 0.5 -- as a share of how loud it is in a fall
local CRACKS = { "BoneCrack1", "BoneCrack2" }
local CRACK_START = 0.1 -- seconds to skip, because the recordings start with silence

local player = Players.LocalPlayer
local map = Workspace:WaitForChild("Map")
local models = ReplicatedStorage:WaitForChild("BoneDunesModels", 600)
if not models then
	return -- a place without them has the old parkour and its own scenery
end

local desert: Folder? = nil
local builtFor = "" -- the island, the stage and the graphics it was built for
local run = 0 -- goes up with every change, so an older one stops

-- Everyone is alone in their own desert, so the islands of the other players are taken off the map on
-- this device while it is there. The same as in NinjaVillage.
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
	local info = DuneData.Models[model]
	local part = template:Clone()
	part.Anchored = true
	part.CanCollide, part.CanQuery, part.CanTouch = false, false, false
	part.Size = info.Size * scale
	part.CFrame = frame * CFrame.new(info.Middle * scale) * CFrame.Angles(0, math.pi, 0) -- Roblox turned the models half around when they were uploaded
	if string.match(model, "Ink$") then
		part.DoubleSided = false -- an outline only shows its inside
		part.CastShadow = false
	end
	if GLOWS[model] and part:IsA("MeshPart") then
		part.TextureID = ""
	end
	part.Parent = folder
	return part
end

-- A crescent that fades into the sky: seven bands from its bright edge to the dark side, which has nearly the colour
-- of the sky. Around it soft light, and in front of it thin clouds in the colours of the sky.
local function addMoon(folder: Instance, start: CFrame, near: number)
	local isNear = near < 1
	local size = MOON.Scale * near -- closer and smaller, so it looks the same
	local sky = if isNear then SKY else NIGHT
	local spot = EYE + (Vector3.new(MOON.X, MOON.Up + (if isNear then HIGHER else 0), -MOON.Along) - EYE) * near
	local at = start * CFrame.lookAt(spot, spot * 2 - EYE) * CFrame.Angles(0, 0, MOON.Roll) -- its front looks at the players
	local function layer(model: string, share: number)
		local part = add(folder, model, at, size)
		if part then
			VillageDrama.light(part, MOON_WHITE:Lerp(sky, share))
			part.CastShadow = false
		end
	end
	layer("MoonDark", 0.95)
	for index, share in FADES do
		layer(`MoonBand{index}`, share)
	end
	layer("MoonSeas", 0.1)
	-- Far behind it on the same line of sight, so the moon hides the bright middle.
	local way = (spot - EYE).Unit
	local back = VillageDrama.holder(start * CFrame.new(spot + way * (if isNear then 70 else 260)))
	local shine = SHINE_WHITE:Lerp(sky, 0.35)
	for _, ring in if isNear then { { 72, 0.86 }, { 48, 0.78 }, { 32, 0.66 } } else { { 120, 0.86 }, { 80, 0.78 }, { 48, 0.68 } } do
		VillageDrama.glow(back, ring[1] * size, ring[1] * size, 0, shine, ring[2], 0)
	end
	back.Parent = folder

	local front = VillageDrama.holder(start * CFrame.lookAlong(spot - way * 40 * near, way))
	front.Name = "MoonClouds"
	for index, cloud in CLOUDS do
		local from, to = Instance.new("Attachment"), Instance.new("Attachment")
		from.Position = Vector3.new(cloud.X - cloud.Long / 2, cloud.Y, 0) * size
		to.Position = Vector3.new(cloud.X + cloud.Long / 2, cloud.Y + cloud.Rise, 0) * size
		from.Parent, to.Parent = front, front
		local bank = Instance.new("Beam")
		bank.Name = `MoonCloud{index}`
		bank.Texture = MIST_TEXTURE
		bank.TextureMode = Enum.TextureMode.Stretch
		bank.TextureSpeed = 0
		bank.Attachment0, bank.Attachment1 = from, to
		bank.Segments = 8
		bank.Width0, bank.Width1 = cloud.Tall * size, cloud.Tall * size
		bank.FaceCamera = true
		bank.LightEmission, bank.LightInfluence = 0, 0
		bank.Color = ColorSequence.new(sky:Lerp(shine, 0.22))
		bank.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.3, 0.3), NumberSequenceKeypoint.new(0.7, 0.3), NumberSequenceKeypoint.new(1, 1) })
		bank.Parent = front
	end
	front.Parent = folder
end

-- Soft puffs that always face the camera. They all hang on one block, so turning it lets them drift.
local mist: BasePart? = nil
local mistHome = CFrame.identity

local function addMist(folder: Instance, start: CFrame, isLow: boolean)
	local random = Random.new(5) -- the same mist every time
	mistHome = start * CFrame.new(0, 0, -MIST_MIDDLE)
	local middle = VillageDrama.holder(mistHome)
	middle.Name = "Mist"
	for index = 1, if isLow then LOW_BANKS else BANKS do
		local turn = index * 2.39996 -- spread evenly, without a pattern
		local isLowBank = index % 2 == 0 -- half of it lies along the mountains
		local up = if isLowBank then random:NextNumber(60, 190) else random:NextNumber(220, 620)
		local away = if isLowBank then random:NextNumber(560, 820) else random:NextNumber(700, 880) - up * 0.35
		local long, tall = random:NextNumber(420, 760), random:NextNumber(120, 240)
		local at = Vector3.new(math.sin(turn) * away, up, math.cos(turn) * away)
		local side = Vector3.new(math.cos(turn), random:NextNumber(-0.12, 0.12), -math.sin(turn)) * long / 2
		local from, to = Instance.new("Attachment"), Instance.new("Attachment")
		from.Position, to.Position = at - side, at + side
		from.Parent, to.Parent = middle, middle
		local bank = Instance.new("Beam")
		bank.Name = "MistBank"
		bank.Texture = MIST_TEXTURE
		bank.TextureMode = Enum.TextureMode.Stretch
		bank.TextureSpeed = 0
		bank.Attachment0, bank.Attachment1 = from, to
		bank.CurveSize0, bank.CurveSize1 = 0, 0
		bank.Segments = 1
		bank.Width0, bank.Width1 = tall, tall
		bank.FaceCamera = true
		bank.LightEmission, bank.LightInfluence = 0.15, 0
		bank.Color = ColorSequence.new(MIST[index % #MIST + 1])
		bank.Transparency = NumberSequence.new(random:NextNumber(0.25, 0.5))
		bank.Parent = middle
	end
	middle.Parent = folder
	mist = middle
end

local function build(island: Instance, stage: number, isLow: boolean)
	run += 1
	local mine = run
	if desert then
		desert:Destroy()
	end
	local folder = Instance.new("Folder")
	folder.Name = "BoneDunes"
	folder.Parent = Workspace
	desert = folder
	-- NinjaVillage puts its fires away first, or it would take these with them.
	while Workspace:FindFirstChild("NinjaVillage") do
		task.wait()
	end
	if run ~= mine then
		return
	end
	VillageDrama.clear()
	DuneGiants.clear()

	local start = CFrame.new(Vector3.new(island:GetAttribute("Middle") :: number, DuneData.Start.Y, DuneData.Start.Z))
	addMoon(folder, start, if stage >= 5 then NEARER else 1)
	mist = nil
	if stage >= 5 then
		addMist(folder, start, isLow)
	end
	local count, skipped = 0, 0
	for line in string.gmatch(DuneData.Scenery, "[^\n]+") do
		local piece = string.split(line, ",")
		local name = piece[1]
		local number: { number } = {}
		for index = 2, #piece do
			table.insert(number, tonumber(piece[index]) :: number)
		end
		local x, along, up, turn, scale, lean, from, to = table.unpack(number)
		if stage < from or stage > to then
			continue
		end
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
		if part and name == "VioletSky" then
			VillageDrama.light(part, SKY)
			part.CastShadow = false
		elseif part and string.match(name, "^Giant") then
			part.CastShadow = false
			DuneGiants.add(part, frame, start, stage)
		elseif part then
			part.CastShadow = not isLow and math.abs(x) < SHADOWS and not string.match(name, "^Dune") and name ~= "Peaks"
		end
		if not isLow and DuneData.Models[`{name}Ink`] then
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

-- Steps that crumble or slip away ------------------------------------------------------------

type Step = { Looks: { [BasePart]: CFrame }, Solid: BasePart, IsGone: boolean, IsCracked: boolean }
local steps: { [number]: Step } = {}
local stepsOf: Instance? = nil
local stepCount = -1

type Shard = { Part: BasePart, From: Vector3, Speed: Vector3, Spin: Vector3, Start: number }
local shards: { Shard } = {}

local cracks: { AudioPlayer } = {}
for _, name in CRACKS do
	local sound = Instance.new("AudioPlayer")
	sound.Name = "Crumble"
	sound.Asset = Sounds.List[name].Asset
	sound.Volume = Sounds.List[name].Volume * CRACK_VOLUME
	local wire = Instance.new("Wire")
	wire.SourceInstance = sound
	wire.TargetInstance = SoundService:WaitForChild("EffectsOutput")
	wire.Parent = sound
	sound.Parent = script
	table.insert(cracks, sound)
end
local nextCrack = 1

local function crack()
	local sound = cracks[nextCrack]
	nextCrack = nextCrack % #cracks + 1
	sound.TimePosition = CRACK_START
	sound:Play()
end

-- What belongs together: the shape that players stand on and what they see there.
local function findSteps(course: Instance?)
	local children = if course then course:GetChildren() else {}
	if course == stepsOf and #children == stepCount then
		return
	end
	stepsOf, stepCount = course, #children
	table.clear(steps)
	local solids: { [number]: BasePart } = {}
	for _, part in children do
		local index = part:GetAttribute("Step")
		if type(index) == "number" and part:IsA("BasePart") then
			solids[index] = part
		end
	end
	for _, part in children do
		local index = part:GetAttribute("LookOf")
		local solid = if type(index) == "number" then solids[index] else nil
		if solid and part:IsA("BasePart") then
			local home = part:GetAttribute("Home") -- its place before it was ever moved
			if typeof(home) ~= "CFrame" then
				home = part.CFrame
				part:SetAttribute("Home", home)
			end
			steps[index] = steps[index] or { Looks = {}, Solid = solid, IsGone = false, IsCracked = false }
			steps[index].Looks[part] = home
		end
	end
end

local function breakApart(step: Step)
	local size, at = Vector3.zero, CFrame.identity
	for look, home in step.Looks do
		if look.Size.Magnitude > size.Magnitude then
			size, at = look.Size, home
		end
	end
	local solidHome = step.Solid:GetAttribute("Home") :: CFrame
	local isGrey = step.Solid:GetAttribute("IsGrey") == true
	for index = 1, if Settings.get("LowGraphics") then SHARDS // 3 else SHARDS do
		local template = models:FindFirstChild(if isGrey then "ShardGrey" else "Shard") :: MeshPart?
		if not template then
			return
		end
		local part = template:Clone()
		part.Anchored = true
		part.CanCollide, part.CanQuery, part.CanTouch = false, false, false
		part.CastShadow = false
		part.Size = template.Size * (0.7 + math.random() * 1.1)
		local across = at:VectorToWorldSpace(Vector3.new((index / SHARDS - 0.5) * math.min(size.X, 12) * 0.8, 0, math.random() * 2 - 1))
		local from = Vector3.new(at.Position.X + across.X, solidHome.Position.Y - math.random() * 3, at.Position.Z + across.Z)
		part.Position = from
		part.Parent = Workspace
		table.insert(shards, {
			Part = part,
			From = from,
			Speed = Vector3.new(math.random() * 10 - 5, math.random() * 8, math.random() * 10 - 5),
			Spin = Vector3.new(math.random() - 0.5, math.random() - 0.5, math.random() - 0.5) * 14,
			Start = time(),
		})
	end
end

RunService.RenderStepped:Connect(function()
	local now = time()
	local isCalm = GuiService.ReducedMotionEnabled
	if mist and not isCalm then
		mist.CFrame = mistHome * CFrame.Angles(0, now * DRIFT, 0)
	end
	for _, step in steps do
		local fallAt = step.Solid:GetAttribute("FallAt")
		local offset, isGone, isCracked = Vector3.zero, false, false
		if type(fallAt) == "number" and fallAt > 0 then
			isCracked = true
			if step.Solid:GetAttribute("Falls") == "Slide" then
				local depth = Crumble.getDepth(fallAt, step.Solid:GetAttribute("Speed") :: number)
				offset = Vector3.new(0, -depth, 0)
				isGone = depth >= Crumble.DEEP
			else
				local share = (now - fallAt) / (step.Solid:GetAttribute("Wait") :: number)
				isGone = share >= 1
				local sway = if isCalm then 0 else SHAKE * math.clamp(share, 0.25, 1)
				offset = Vector3.new(math.sin(now * 53) * sway, -0.25 * math.clamp(share, 0, 1), math.cos(now * 47) * sway)
			end
		end
		if not isCracked and not step.IsCracked then
			continue -- nobody stood on it yet
		end
		local crumbles = step.Solid:GetAttribute("Falls") == "Crumble"
		if crumbles and isCracked and not step.IsCracked then
			crack()
		end
		if crumbles and isGone and not step.IsGone then
			crack()
			breakApart(step)
		end
		step.IsCracked, step.IsGone = isCracked, isGone
		for look, home in step.Looks do
			look.LocalTransparencyModifier = if isGone then 1 else 0
			look.CFrame = home + offset
		end
	end
	for index = #shards, 1, -1 do
		local shard = shards[index]
		local age = now - shard.Start
		if age > SHARD_TIME or age < 0 then
			shard.Part:Destroy()
			table.remove(shards, index)
			continue
		end
		local turn = shard.Spin * age
		shard.Part.CFrame = CFrame.new(shard.From + shard.Speed * age - Vector3.new(0, 60 * age * age, 0)) * CFrame.Angles(turn.X, turn.Y, turn.Z)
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
	local isThere = island:GetAttribute("Dunes") == true and player:GetAttribute("PlayLevel") == WORLD
	local playing = player:GetAttribute("PlayStage")
	local stage = if type(playing) == "number" then playing else 1
	local wanted = `{island.Name} {stage} {Settings.get("LowGraphics")}`
	if isThere or #away > 0 then
		hideOthers(if isThere then island else nil)
	end
	findSteps(if isThere then island:FindFirstChild("Course") else nil)
	if not isThere then
		if desert then
			run += 1
			if player:GetAttribute("PlayLevel") ~= 1 then
				VillageDrama.clear() -- in World 1 NinjaVillage does it, before it makes its own
			end
			DuneGiants.clear()
			mist = nil
			desert:Destroy()
			desert = nil
			builtFor = ""
		end
	elseif builtFor ~= wanted then
		builtFor = wanted
		task.spawn(build, island, stage, Settings.get("LowGraphics"))
	end
	-- In town it is put away, and it is back at once afterwards.
	if desert then
		local parent = if isHome then Workspace else nil
		if desert.Parent ~= parent then
			desert.Parent = parent
		end
	end
end

Settings.onChanged("LowGraphics", update)
while true do
	update()
	task.wait(0.25)
end
