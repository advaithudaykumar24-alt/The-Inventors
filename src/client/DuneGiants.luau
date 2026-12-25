--!strict
-- The giants of World 2, by Crisp1237: from Stage 5 they come closer in every stage, and from Stage 8
-- they fire beams at the player. For show only. BoneDunes places them and gives them to this script,
-- which makes them wander and draws the beams. When a beam comes, what it hits and where a giant walks
-- is decided in Shared/Simulation/GiantBeams.
--
-- In Stages 5 to 7 they only shoot at random places in the desert, far from the course. That is just
-- something to look at, so it is different for everyone and never hits anybody.

local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local SoundService = game:GetService("SoundService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local DuneData = require(Shared:WaitForChild("DuneData"))
local GiantBeams = require(Shared:WaitForChild("Simulation"):WaitForChild("GiantBeams"))
local Sounds = require(Shared:WaitForChild("Sounds"))
local Settings = require(script.Parent:WaitForChild("Settings"))

local HOT, BODY, DEEP = Color3.fromRGB(255, 226, 214), Color3.fromRGB(255, 24, 24), Color3.fromRGB(110, 0, 8)
local AIM, LOCKED = Color3.fromRGB(200, 60, 50), Color3.fromRGB(255, 20, 20) -- the line and the ring once it doesn't move any more
local FADE = 0.28 -- seconds that the beam takes to get thin and go
local RING, DASHES = 5.4, 12 -- studs wide at first, and pieces of the ring around the target
local FEET = 2.7 -- studs from the middle of a player to the floor
local BALL = 12 -- studs wide, the light in its mouth just before it fires
local SWAY = 0.03 -- radians that they lean from side to side with each step
local STEP = 1.5 -- radians per second: how fast they step
local HEAVE = 1.6 -- studs that they go up and down

-- The shots into the desert.
local FAR_WAIT, FAR_LOW_WAIT = NumberRange.new(1.2, 3), NumberRange.new(4, 7) -- seconds between two of them
local FAR_CHARGE, FAR_TIME, FAR_FADE, FAR_DUST = 1, 0.35, 0.45, 2.2 -- seconds
local FAR_SAFE = 110 -- studs to the side of the course that stay free, and around the player
local FAR_LOUD = 0.22 -- as a share of a beam at the player
local BURST = "SandBurst" -- the model of the sand it throws up

local player = Players.LocalPlayer
local DuneGiants = {}

type Giant = { Part: BasePart, Frame: CFrame, Offset: CFrame, Mouth: Vector3?, Walk: Vector3, Index: number }
local giants: { Giant } = {}
local startAt, stageNow = CFrame.identity, 0

local folder = Instance.new("Folder")
folder.Name = "GiantBeams"

local function create(name: string, shape: Enum.PartType, color: Color3, transparency: number): BasePart
	local part = Instance.new("Part")
	part.Name = name
	part.Shape = shape
	part.Anchored = true
	part.CanCollide, part.CanQuery, part.CanTouch, part.CastShadow = false, false, false, false
	part.Material = Enum.Material.Neon
	part.Color = color
	part.Transparency = transparency
	part.Size = Vector3.one * 0.1
	part.Parent = folder
	return part
end

local line = create("Aim", Enum.PartType.Cylinder, BODY, 0.35)
local ring: { BasePart } = {}
for _ = 1, DASHES do
	table.insert(ring, create("Ring", Enum.PartType.Block, BODY, 0))
end
local ballCore, ballBody = create("BallCore", Enum.PartType.Ball, HOT, 0), create("BallBody", Enum.PartType.Ball, BODY, 0.45)
local core, body, twin = create("Core", Enum.PartType.Cylinder, HOT, 0), create("Body", Enum.PartType.Cylinder, BODY, 0.3), create("DarkTwin", Enum.PartType.Cylinder, DEEP, 0.6)
local lightAt = create("Light", Enum.PartType.Ball, HOT, 1)
local light = Instance.new("PointLight")
light.Color, light.Range, light.Brightness = BODY, 40, 0
light.Parent = lightAt
local sparks = Instance.new("ParticleEmitter")
sparks.Name = "Debris"
sparks.Color = ColorSequence.new(HOT, BODY)
sparks.LightEmission, sparks.LightInfluence = 1, 0
sparks.Size = NumberSequence.new(0.7, 0)
sparks.Lifetime = NumberRange.new(0.3, 0.8)
sparks.Speed = NumberRange.new(16, 40)
sparks.SpreadAngle = Vector2.new(180, 180)
sparks.Acceleration = Vector3.new(0, -50, 0)
sparks.Drag = 2
sparks.Enabled = false
sparks.Parent = lightAt

local function createSound(name: string, speed: number): AudioPlayer
	local sound = Instance.new("AudioPlayer")
	sound.Name = name
	sound.Asset = Sounds.List[name].Asset
	sound.Volume = Sounds.List[name].Volume
	sound.PlaybackSpeed = speed -- slower is deeper too
	local wire = Instance.new("Wire")
	wire.SourceInstance = sound
	wire.TargetInstance = SoundService:WaitForChild("EffectsOutput")
	wire.Parent = sound
	sound.Parent = script
	return sound
end
local charge, blast, boom = createSound("GiantCharge", 1), createSound("GiantBeam", 0.5), createSound("FallThud", 0.8)
local farBlast = createSound("GiantBeam", 0.35)
farBlast.Volume *= FAR_LOUD
local BOOM_START = 0.18 -- seconds to skip, because the recording starts with silence

local function play(sound: AudioPlayer, from: number)
	sound.TimePosition = from
	sound:Play()
end

-- A tube from one place to another.
local function stretch(part: BasePart, from: Vector3, to: Vector3, wide: number)
	part.Size = Vector3.new((to - from).Magnitude, wide, wide)
	part.CFrame = CFrame.lookAt((from + to) / 2, to) * CFrame.Angles(0, math.pi / 2, 0)
end

local function show(part: BasePart, isShown: boolean)
	part.LocalTransparencyModifier = if isShown then 0 else 1
end

-- start is the middle of the island's front edge. They come in the same order as in DuneData.Giants.
function DuneGiants.add(part: BasePart, frame: CFrame, start: CFrame, stage: number)
	local index = #giants + 1
	local info = DuneData.Giants[stage] and DuneData.Giants[stage][index]
	local mouth = info and frame:PointToObjectSpace(start * Vector3.new(info.Mouth.X, info.Mouth.Y, -info.Mouth.Z))
	table.insert(giants, { Part = part, Frame = frame, Offset = frame:ToObjectSpace(part.CFrame), Mouth = mouth, Walk = if info then info.Walk else Vector3.zero, Index = index })
	startAt, stageNow = start, stage
end

-- Where a giant is now, with its walk and the way it leans.
local function getFrame(giant: Giant): CFrame
	local now = time()
	local frame = giant.Frame + GiantBeams.getWalk(giant.Index, giant.Walk, now)
	if GuiService.ReducedMotionEnabled then
		return frame
	end
	local step = now * STEP + giant.Index * 1.9
	return frame * CFrame.new(0, math.abs(math.sin(step)) * HEAVE, 0) * CFrame.Angles(math.sin(step * 0.5) * SWAY * 0.4, 0, math.sin(step) * SWAY)
end

function DuneGiants.clear()
	table.clear(giants)
end

-- Sand and stones that jump out of the ground, and sink back.
type Burst = { Part: BasePart, At: Vector3, Size: Vector3, Start: number }
local bursts: { Burst } = {}

local function throwSand(at: Vector3?, scale: number)
	local models = ReplicatedStorage:FindFirstChild("BoneDunesModels")
	local template = models and models:FindFirstChild(BURST)
	if not at or not template or not template:IsA("BasePart") then
		return
	end
	local part = template:Clone()
	part.Anchored = true
	part.CanCollide, part.CanQuery, part.CanTouch, part.CastShadow = false, false, false, false
	part.CFrame = CFrame.new(at) * CFrame.Angles(0, math.random() * 6.28, 0)
	part.Parent = Workspace
	table.insert(bursts, { Part = part, At = at, Size = DuneData.Models[BURST].Size * scale, Start = os.clock() })
end

local function moveSand()
	for index = #bursts, 1, -1 do
		local burst = bursts[index]
		local age = (os.clock() - burst.Start) / FAR_DUST
		if age >= 1 then
			burst.Part:Destroy()
			table.remove(bursts, index)
			continue
		end
		local grown = 1 - (1 - math.min(age / 0.18, 1)) ^ 3 -- up at once
		local sunk = math.clamp((age - 0.3) / 0.7, 0, 1) ^ 2 -- and slowly back
		burst.Part.Size = burst.Size * Vector3.new(0.55 + 0.45 * grown + 0.25 * sunk, math.max(grown * (1 - sunk), 0.02), 0.55 + 0.45 * grown + 0.25 * sunk)
		burst.Part.Position = burst.At + Vector3.new(0, burst.Part.Size.Y * 0.42, 0)
	end
end

-- Where a beam goes into the sand. The desert has no shape that a ray could find, so it is flat here.
local function ground(from: Vector3, through: Vector3): Vector3?
	local way = through - from
	local level = startAt.Y - 26
	return if way.Y < -1 then from + way * ((level - from.Y) / way.Y) else nil
end

-- A shot into the desert, in Stages 5 to 7.
type Shot = { Giant: Giant, To: Vector3, Start: number, HasHit: boolean }
local shot: Shot? = nil
local nextShot = 0
local farBall, farCore, farBody, farGlow = create("FarBall", Enum.PartType.Ball, BODY, 0.1), create("FarCore", Enum.PartType.Cylinder, HOT, 0), create("FarBody", Enum.PartType.Cylinder, BODY, 0.3), create("FarGlow", Enum.PartType.Ball, BODY, 0.35)
local farParts = { farBall, farCore, farBody, farGlow }
for _, part in farParts do
	part.Parent = nil
end

-- A random place that is never close to the course or the player. The whole beam stays away from both.
local function pickTarget(from: Vector3): Vector3?
	local mouth = startAt:PointToObjectSpace(from)
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
	local me = if root then startAt:PointToObjectSpace(root.Position) else Vector3.zero
	for _ = 1, 12 do
		local side = if math.abs(mouth.X) > 90 then math.sign(mouth.X) else (if math.random() < 0.5 then -1 else 1)
		local to = Vector3.new(side * math.random(170, 520), -26, -math.random(120, 700))
		local isFree = true
		for step = 0, 10 do
			local at = mouth:Lerp(to, step / 10)
			local isBesideCourse = -at.Z < 340 and math.abs(at.X) < FAR_SAFE
			local isAtPalace = step > 5 and math.abs(at.X) < 130 and -at.Z > 380 and -at.Z < 520
			if isBesideCourse or isAtPalace or ((at - me) * Vector3.new(1, 0, 1)).Magnitude < FAR_SAFE then
				isFree = false
				break
			end
		end
		if isFree then
			return startAt * to
		end
	end
	return nil
end

local function drawFar()
	local now = os.clock()
	local isLow = Settings.get("LowGraphics")
	if #giants == 0 or GiantBeams.getPeriod(player) then
		shot = nil -- from Stage 8 they have someone to shoot at
	elseif not shot and now > nextShot then
		local wait = if isLow then FAR_LOW_WAIT else FAR_WAIT
		nextShot = now + FAR_CHARGE + wait.Min + math.random() * (wait.Max - wait.Min)
		local giant = giants[math.random(#giants)]
		local to = giant.Mouth and pickTarget(getFrame(giant) * giant.Mouth)
		if to then
			shot = { Giant = giant, To = to, Start = now, HasHit = false }
		end
	end
	local current = shot
	local age = if current then now - current.Start else math.huge
	if not current or age > FAR_CHARGE + FAR_TIME + FAR_FADE then
		shot = nil
		for _, part in farParts do
			part.Parent = nil
		end
		return
	end
	local from = getFrame(current.Giant) * (current.Giant.Mouth :: Vector3)
	local isFiring = age >= FAR_CHARGE
	local left = 1 - math.clamp((age - FAR_CHARGE - FAR_TIME) / FAR_FADE, 0, 1)
	local size = BALL * 1.5 * (if isFiring then left else (age / FAR_CHARGE) ^ 1.5)
	farBall.Size, farBall.Position = Vector3.one * math.max(size, 0.1), from
	farBall.Parent = Workspace
	if not isFiring then
		return
	end
	stretch(farCore, from, current.To, math.max(3.4 * left, 0.05))
	stretch(farBody, from, current.To, math.max(8 * left, 0.05))
	farGlow.Size, farGlow.Position = Vector3.one * math.max(34 * left * math.min((age - FAR_CHARGE) / 0.12, 1), 0.1), current.To
	farCore.Parent, farBody.Parent, farGlow.Parent = Workspace, Workspace, Workspace
	if not current.HasHit then
		current.HasHit = true
		throwSand(current.To, 3.4)
		play(farBlast, 0)
	end
end

local charged, fired = "", "" -- the last beam that was heard

local function hide()
	if folder.Parent then
		folder.Parent = nil
	end
end

local function draw()
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
	local period = GiantBeams.getPeriod(player)
	if #giants == 0 or not root or not period or not GiantBeams.getMiddle(player) then
		hide()
		return
	end
	local start, count, way = root:GetAttribute("ShurikenStart"), root:GetAttribute("ShurikenCount"), root:GetAttribute("ShurikenWay")
	if type(start) ~= "number" or start == 0 or type(count) ~= "number" or count < 1 or way == 0 then
		hide()
		return
	end
	local age = time() - GiantBeams.getTime(start, count, period)
	local isLocked = root:GetAttribute("ShurikenHeight") == count
	local place = if isLocked then root:GetAttribute("ShurikenFrom") :: Vector3 else root.Position
	local shooter, mouth = GiantBeams.getShooter(player, count, place)
	if not shooter or age < 0 or age > GiantBeams.WARNING + GiantBeams.TIME + FADE then
		hide()
		return
	end
	if not folder.Parent then
		folder.Parent = Workspace
	end
	local giant = giants[shooter]
	local from = if giant and giant.Mouth then getFrame(giant) * giant.Mouth else mouth -- it leans a little

	local id = `{start} {count}`
	if charged ~= id then
		charged = id
		play(charge, 0)
	end
	local isFiring = age >= GiantBeams.WARNING and isLocked
	local grown = math.clamp(age / GiantBeams.WARNING, 0, 1)
	local isCalm = GuiService.ReducedMotionEnabled

	-- The warning: a light that grows in its mouth, a thin line, and a ring that closes around the place.
	local shiver = if isCalm then 0 else math.sin(age * 60) * 0.06 * grown
	local wide = BALL * (grown ^ 1.5 + shiver) * (if isFiring then math.max(0, 1 - (age - GiantBeams.WARNING) / (GiantBeams.TIME + FADE)) else 1)
	ballBody.Size, ballCore.Size = Vector3.one * math.max(wide, 0.1), Vector3.one * math.max(wide * 0.55, 0.1)
	ballBody.Position, ballCore.Position = from, from
	show(line, not isFiring)
	local color = if isLocked then LOCKED else AIM
	line.Color = color
	stretch(line, from, place, if isLocked then 0.45 else 0.22)
	local radius = GiantBeams.RADIUS + (RING - GiantBeams.RADIUS) * (1 - grown)
	local floor = place - Vector3.new(0, FEET, 0)
	for index, dash in ring do
		show(dash, not isFiring)
		local turn = index / DASHES * 2 * math.pi + (if isCalm or isLocked then 0 else age * 2)
		dash.Color = color
		dash.Size = Vector3.new(radius * 0.34, 0.25, 0.4)
		dash.CFrame = CFrame.new(floor) * CFrame.Angles(0, turn, 0) * CFrame.new(0, 0, radius)
	end

	-- The beam: white inside red inside a dark one. It is there at once and gets thin at the end.
	for _, part in { core, body, twin } do
		show(part, isFiring)
	end
	if isFiring then
		local left = 1 - math.clamp((age - GiantBeams.WARNING - GiantBeams.TIME) / FADE, 0, 1)
		local till = place + (place - mouth).Unit * GiantBeams.PAST
		stretch(core, from, till, math.max(1.7 * left, 0.05))
		stretch(body, from, till, math.max(4 * left, 0.05))
		stretch(twin, from, till, math.max(5.6 * left, 0.05))
		light.Brightness = if Settings.get("LowGraphics") then 0 else 6 * left
		if fired ~= id then
			fired = id
			play(blast, 0)
			play(boom, BOOM_START)
			lightAt.Position = floor
			throwSand(ground(mouth, place), 0.5)
			if not Settings.get("LowGraphics") then
				sparks:Emit(40)
			end
		end
	else
		light.Brightness = 0
	end
end

RunService.RenderStepped:Connect(function()
	for _, giant in giants do
		giant.Part.CFrame = getFrame(giant) * giant.Offset
	end
	moveSand()
	drawFar()
	draw()
end)

return DuneGiants
