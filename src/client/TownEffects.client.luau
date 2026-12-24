--!strict
-- For show only: energy in the town, made of real 3D models. Most of the time it is calm: gold flames
-- burn round the hero statue, and rune rings and crystals circle the gem on top of the great portal.
-- Every PERIOD seconds three comets hit the gem, each bigger and faster than the last. A storm grows
-- above it with every hit. Then the gem lets it all go: a pillar of light tears the storm apart, a
-- wave rolls over the plaza, and crystals shoot out of the ground behind it.
--
-- The models are in ReplicatedStorage.TownEffectModels, only in the place and not in the repo. Don't
-- delete or rename them. Without them this script waits, and the town has no effects.
--
-- Everyone sees the same moment, because it follows the server's clock. Low graphics has none of it,
-- and reduced motion only the calm part, slower. The storm is the only thing that grows, and there is
-- never more than one flash in two seconds: keep it that way, or it hides the players and hurts eyes.

local CollectionService = game:GetService("CollectionService")
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local Settings = require(script.Parent:WaitForChild("Settings"))

local V, C, A = Vector3.new, CFrame.new, CFrame.Angles
local RGB = Color3.fromRGB
local PI = math.pi

-- Every colour has a deep body, and a light that shines out of it.
type Paint = { Body: Color3, Light: Color3 }
local VIOLET: Paint = { Body = RGB(122, 44, 255), Light = RGB(196, 120, 255) }
local CYAN: Paint = { Body = RGB(16, 150, 255), Light = RGB(110, 215, 255) }
local PINK: Paint = { Body = RGB(255, 36, 140), Light = RGB(255, 130, 200) }
local GOLD: Paint = { Body = RGB(255, 128, 10), Light = RGB(255, 186, 80) }
local CLOUD: Paint = { Body = RGB(92, 62, 190), Light = RGB(190, 100, 255) }
local STONE: Paint = { Body = RGB(120, 96, 190), Light = RGB(200, 130, 255) }
local BRIGHT: Paint = { Body = RGB(255, 255, 255), Light = RGB(205, 225, 255) }

-- Every model was drawn 1 stud big round a point, such as the foot of a flame or the nose of a comet. A
-- MeshPart only knows its own middle, so this says how big each was, and how far its middle is from there.
local MODELS: { [string]: { Size: Vector3, Middle: Vector3 } } = {
	Aura = { Size = V(1.0889, 1.2674, 1.1018), Middle = V(-0.0131, 0.6278, 0.0155) },
	BoltA = { Size = V(0.2796, 1.0092, 0.3228), Middle = V(-0.0043, 0.5044, 0.1553) },
	BoltB = { Size = V(0.3091, 1.0014, 0.2465), Middle = V(-0.0997, 0.5006, -0.1030) },
	BoltGlowA = { Size = V(0.2847, 1.0294, 0.3364), Middle = V(-0.0018, 0.5139, 0.1486) },
	BoltGlowB = { Size = V(0.3243, 1.0044, 0.2628), Middle = V(-0.0921, 0.5018, -0.0963) },
	Burst = { Size = V(2.0438, 0.8316, 2.1189), Middle = V(-0.0134, 0.3884, 0.0176) },
	Comet = { Size = V(1.9068, 1.9040, 8.2073), Middle = V(0.0016, 0.0053, 3.0669) },
	Core = { Size = V(1.9041, 1.9922, 2.1355), Middle = V(-0.0302, -0.0635, 0.0162) },
	CrystalA = { Size = V(0.9673, 1.1323, 0.7408), Middle = V(0.0345, 0.4244, 0.0656) },
	CrystalB = { Size = V(0.7378, 1.1525, 0.8572), Middle = V(-0.0125, 0.4229, -0.0851) },
	Pillar = { Size = V(2.0423, 1.0000, 2.1115), Middle = V(0.0729, 0.5000, -0.0152) },
	Ribbon = { Size = V(1.0000, 1.0160, 0.9511), Middle = V(0.0000, 0.4581, 0.0000) },
	Rune = { Size = V(2.6000, 0.1100, 2.6000), Middle = V(0.0000, 0.0000, 0.0000) },
	Shard = { Size = V(0.3740, 1.0000, 0.3705), Middle = V(0.0359, 0.0500, 0.0088) },
	Storm = { Size = V(2.1596, 0.6224, 2.1214), Middle = V(0.0602, -0.1061, 0.0491) },
	Swirl = { Size = V(0.9973, 1.0373, 0.9567), Middle = V(0.0014, 0.4808, -0.0139) },
	Wave = { Size = V(2.2058, 1.1508, 2.2028), Middle = V(-0.0012, 0.5754, -0.0079) },
}

local TURN = A(0, PI, 0) -- Roblox turned the models round when they were uploaded

-- Places. Town/GrandPortal and Town/Scenery have the real ones.
local TOWN_Z = 6000
local STATUE = 20 -- studs from the middle of the plaza, away from the portal
local SWIRL_HEIGHT = 12 -- the middle of the portal's swirls above the ground
local GEM_HEIGHT = 28 -- the middle of the gem above the middle of the swirls
local STORM_HEIGHT = 30 -- above the gem
local STEPS = 20 -- studs from the middle of the portal to the edge of its steps

-- The big moment, in seconds from the start of a round.
local PERIOD = 32
local COMETS = {
	{ Hit = 13, Flight = 2.7, Size = 5, Paint = CYAN, From = V(-205, 62, 95), Bend = V(-20, 60, 0) },
	{ Hit = 16, Flight = 2.2, Size = 6.5, Paint = PINK, From = V(212, 66, 90), Bend = V(30, 75, -30) },
	{ Hit = 18.6, Flight = 1.8, Size = 8.5, Paint = GOLD, From = V(20, 120, 230), Bend = V(-50, 95, 0) },
}
local STORM_SIZES = { 20, 33, 48 } -- after each comet
local GATHER, RELEASE = 19.6, 20.4 -- the gem pulls everything in, and lets go
local HIT_TIME = 0.75
local PILLAR_TIME, PILLAR_HEIGHT = 1.7, 210
local WAVE_TIME, WAVE_REACH = 1.7, 96
local WAVE_LOW = 5 -- how high the wave is on the plaza: below the camera, so it never fills the screen
local CRYSTAL_STAY = 1.5
local STROKES = { { 0, 0.07, 0 }, { 0.07, 0.11, 0.6 }, { 0.11, 0.17, 0.25 } } -- from, to and how clear

local FRONT = 0.5 -- no crystals this far to each side of the way to the portal, in radians
local SHARDS, FLYING, CRYSTALS, RINGS = 8, 14, 16, 3

local player = Players.LocalPlayer

type Piece = { Part: MeshPart, Look: SurfaceAppearance?, Size: Vector3, Middle: Vector3, IsShown: boolean }
type Comet = { Core: Piece, Flames: { Piece }, Wake: ParticleEmitter }
type Shard = { Piece: Piece, Way: Vector3, Spin: Vector3, Size: number }
type Crystal = { Piece: Piece, At: CFrame, Far: number, Size: number }
type Stage = {
	Folder: Folder,
	Gem: Vector3,
	Floor: Vector3,
	Statue: Vector3,
	Aura: Piece,
	AuraRibbons: Piece,
	Runes: { Piece },
	Circling: { Piece },
	Comets: { Comet },
	Bursts: { Piece },
	HitWave: Piece,
	Flying: { Shard },
	Sparks: ParticleEmitter,
	Storm: Piece,
	Pillar: Piece,
	PillarCore: Piece,
	PillarSwirls: { Piece },
	Rings: { Piece },
	Wave: Piece,
	Crystals: { Crystal },
	Bolts: { Piece },
	BoltGlows: { Piece },
	Embers: ParticleEmitter,
	Clock: number,
	Loop: RBXScriptConnection?,
}
local stage: Stage? = nil

-- Tools -----------------------------------------------------------------------------------

local function easeOut(share: number): number
	return 1 - (1 - math.clamp(share, 0, 1)) ^ 3
end

-- Shoots past its goal a little, and comes back.
local function overshoot(share: number): number
	local rest = math.clamp(share, 0, 1) - 1
	return 1 + 2.9 * rest ^ 3 + 1.9 * rest ^ 2
end

local function blend(from: number, to: number, share: number): number
	return from + (to - from) * math.clamp(share, 0, 1)
end

local function getCount(count: number): number
	return if UserInputService.PreferredInput == Enum.PreferredInput.Touch then math.ceil(count * 0.6) else count
end

local function paint(piece: Piece, colors: Paint, glow: number)
	piece.Part.Color = colors.Body
	if piece.Look then
		piece.Look.Color = colors.Body
		piece.Look.EmissiveTint = colors.Light
		piece.Look.EmissiveStrength = glow
	end
end

-- A piece is made once and used again every round.
local function createPiece(parent: Instance, models: Instance, name: string, colors: Paint, glow: number): Piece
	local part = (models:FindFirstChild(name) :: MeshPart):Clone()
	part.Anchored = true
	part.CanCollide, part.CanTouch, part.CanQuery = false, false, false
	part.CastShadow = false
	part.Transparency = 1
	part.Parent = parent
	local piece: Piece = {
		Part = part,
		Look = part:FindFirstChildOfClass("SurfaceAppearance"),
		Size = MODELS[name].Size,
		Middle = MODELS[name].Middle,
		IsShown = false,
	}
	paint(piece, colors, glow)
	return piece
end

local function show(piece: Piece, at: CFrame, size: Vector3, clear: number)
	piece.Part.Size = piece.Size * size
	piece.Part.CFrame = at * C(piece.Middle * size) * TURN
	piece.Part.Transparency = math.clamp(clear, 0, 1)
	piece.IsShown = true
end

local function hide(piece: Piece)
	if piece.IsShown then
		piece.Part.Transparency = 1
		piece.IsShown = false
	end
end

local function createEmitter(parent: Instance, colors: Paint, size: number, speed: NumberRange, life: NumberRange, drag: number, pull: number): ParticleEmitter
	local emitter = Instance.new("ParticleEmitter")
	emitter.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	emitter.Color = ColorSequence.new(Color3.new(1, 1, 1), colors.Body)
	emitter.Size = NumberSequence.new(size, 0)
	emitter.Speed, emitter.Lifetime = speed, life
	emitter.Drag = drag
	emitter.Acceleration = V(0, pull, 0)
	emitter.SpreadAngle = Vector2.new(180, 180)
	emitter.RotSpeed = NumberRange.new(-180, 180)
	emitter.LightEmission, emitter.LightInfluence = 0.8, 0
	emitter.Enabled = false
	emitter.Rate = 0
	emitter.Parent = parent
	return emitter
end

local function createPoint(parent: Instance, name: string, at: Vector3): Attachment
	local part = Instance.new("Part")
	part.Name = name
	part.Anchored = true
	part.CanCollide, part.CanTouch, part.CanQuery = false, false, false
	part.CastShadow = false
	part.Transparency = 1
	part.Size = V(1, 1, 1)
	part.Position = at
	part.Parent = parent
	local point = Instance.new("Attachment")
	point.Parent = part
	return point
end

-- Building --------------------------------------------------------------------------------

local function build(middle: Vector3, models: Instance, isCalm: boolean): Stage
	local folder = Instance.new("Folder")
	folder.Name = "TownEffects"
	local random = Random.new(7) -- the same for everyone
	local gem = middle + V(0, GEM_HEIGHT, 0)
	local floor = middle - V(0, SWIRL_HEIGHT, 0)
	local function piece(name: string, colors: Paint, glow: number): Piece
		return createPiece(folder, models, name, colors, glow)
	end

	local circling: { Piece } = {}
	for index = 1, SHARDS do
		table.insert(circling, piece("Shard", if index % 2 == 0 then VIOLET else CYAN, 3))
	end
	local comets: { Comet }, flying: { Shard }, crystals: { Crystal }, rings: { Piece } = {}, {}, {}, {}
	if not isCalm then
		for _, plan in COMETS do
			table.insert(comets, {
				Core = piece("Core", { Body = plan.Paint.Light, Light = plan.Paint.Light:Lerp(Color3.new(1, 1, 1), 0.5) }, 9),
				Flames = { piece("Comet", plan.Paint, 2.6), piece("Comet", plan.Paint, 1.4) },
				Wake = createEmitter(createPoint(folder, "Wake", gem), plan.Paint, plan.Size * 0.5, NumberRange.new(4, 14), NumberRange.new(0.5, 1), 2, -8),
			})
		end
		for _ = 1, getCount(FLYING) do
			local way = V(random:NextNumber(-1, 1), random:NextNumber(-0.1, 1), random:NextNumber(-1, 1)).Unit
			table.insert(flying, {
				Piece = piece("Shard", VIOLET, 3),
				Way = way * random:NextNumber(26, 46),
				Spin = V(random:NextNumber(-9, 9), random:NextNumber(-9, 9), random:NextNumber(-9, 9)),
				Size = random:NextNumber(2, 4.5),
			})
		end
		for index = 1, CRYSTALS do
			local angle = FRONT + (index - 0.5 + random:NextNumber(-0.3, 0.3)) / CRYSTALS * 2 * (PI - FRONT)
			local far = STEPS + random:NextNumber(4, 17)
			local out = V(math.sin(angle), 0, math.cos(angle))
			table.insert(crystals, {
				Piece = piece(if index % 2 == 0 then "CrystalA" else "CrystalB", if index % 3 == 0 then CYAN else VIOLET, 3),
				At = CFrame.lookAlong(floor + out * far, out) * A(-0.3, 0, 0) * A(0, random:NextNumber(0, 6), 0), -- leans outwards
				Far = far,
				Size = random:NextNumber(7, 13),
			})
		end
		for _ = 1, RINGS do
			table.insert(rings, piece("Rune", STONE, 6))
		end
	end

	local new: Stage = {
		Folder = folder,
		Gem = gem,
		Floor = floor,
		Statue = V(middle.X, floor.Y, TOWN_Z + STATUE),
		Aura = piece("Aura", GOLD, 3.5), -- low, so it never hides the heroes on the statue
		AuraRibbons = piece("Ribbon", GOLD, 5),
		Runes = { piece("Rune", STONE, 9), piece("Rune", STONE, 9) },
		Circling = circling,
		Comets = comets,
		Bursts = { piece("Burst", VIOLET, 5), piece("Burst", VIOLET, 5) },
		HitWave = piece("Wave", VIOLET, 4),
		Flying = flying,
		Sparks = createEmitter(createPoint(folder, "Sparks", gem), BRIGHT, 2.4, NumberRange.new(40, 90), NumberRange.new(0.4, 0.9), 3, -30),
		Storm = piece("Storm", CLOUD, 3.5),
		Pillar = piece("Pillar", VIOLET, 5),
		PillarCore = piece("Pillar", BRIGHT, 6),
		PillarSwirls = { piece("Swirl", CYAN, 5), piece("Swirl", PINK, 5) },
		Rings = rings,
		Wave = piece("Wave", VIOLET, 5),
		Crystals = crystals,
		Bolts = { piece("BoltA", BRIGHT, 6), piece("BoltB", BRIGHT, 6) },
		BoltGlows = { piece("BoltGlowA", VIOLET, 3), piece("BoltGlowB", VIOLET, 3) },
		Embers = createEmitter(createPoint(folder, "Embers", floor + V(0, 3, 0)), VIOLET, 1.6, NumberRange.new(20, 60), NumberRange.new(1, 2), 2, 10),
		Clock = 0,
		Loop = nil,
	}
	folder.Parent = Workspace
	return new
end

-- The calm part ---------------------------------------------------------------------------

-- gather is how much the gem pulls everything in, from 0 to 1.
local function moveCalm(self: Stage, now: number, gather: number)
	local breath = math.sin(now * 2.1)
	local flicker = math.sin(now * 7.3) * 0.04 + math.sin(now * 4.7) * 0.05
	show(self.Aura, C(self.Statue + V(0, 1, 0)) * A(0, now * 0.7, 0), V(20, 7 * (1 + breath * 0.08 + flicker), 20), 0.15)
	show(self.AuraRibbons, C(self.Statue + V(0, 2, 0)) * A(0, now * 1.6, 0), V(19, 36 + breath, 19), 0.05)

	-- Two rings round the gem, each tilted its own way, like a globe in its stand.
	local spin, close = now * 0.5, 1 - gather * 0.45
	show(self.Runes[1], C(self.Gem) * A(0.35, 0, math.sin(now * 0.4) * 0.2) * A(0, spin, 0), V(1, 1, 1) * 11 * close, 0)
	show(self.Runes[2], C(self.Gem) * A(-0.5, 0, 0.5 + math.cos(now * 0.33) * 0.2) * A(0, -spin * 1.4, 0), V(1, 1, 1) * 8.4 * close, 0)
	for index, shard in self.Circling do
		local angle = index / #self.Circling * 2 * PI + now * 0.45
		local far = 17 * (1 - gather * 0.7)
		local at = self.Gem + V(math.sin(angle) * far, math.sin(now * 1.3 + index * 1.7) * 3, math.cos(angle) * far)
		show(shard, C(at) * A(0.25, now * 1.2 + index, 0.2), V(1, 1, 1) * (3.4 + index % 3 * 0.9), 0)
	end
end

-- The big moment --------------------------------------------------------------------------

local function moveComets(self: Stage, clock: number)
	for index, plan in COMETS do
		local comet = self.Comets[index]
		local share = 1 - (plan.Hit - clock) / plan.Flight
		if share >= 0 and share < 1 then
			local from, to = self.Gem + plan.From, self.Gem
			local bend = (from + to) / 2 + plan.Bend
			local t = share ^ 1.25
			local at = from:Lerp(bend, t):Lerp(bend:Lerp(to, t), t)
			local ahead = (bend - from):Lerp(to - bend, t)
			local face = CFrame.lookAlong(at, ahead)
			local size = plan.Size * easeOut(share / 0.15)
			show(comet.Core, face * A(clock * 5, clock * 3, 0), V(1, 1, 1) * size * 0.72, 0)
			show(comet.Flames[1], face * A(0, 0, clock * 6), V(size, size, size * (1 + share * 0.5)), 0.05)
			show(comet.Flames[2], face * A(0, 0, -clock * 4 + 1), V(size * 1.35, size * 1.35, size * (1.3 + share * 0.7)), 0.4)
			local point = comet.Wake.Parent :: Attachment;
			(point.Parent :: Part).Position = at
			comet.Wake.Enabled = true
			comet.Wake.Rate = getCount(26)
		else
			hide(comet.Core)
			for _, flame in comet.Flames do
				hide(flame)
			end
			comet.Wake.Enabled = false
		end
	end
end

-- The spikes, the ring and the shards of whatever burst last: a comet, or the gem itself.
local function moveBurst(self: Stage, clock: number)
	local since, size, colors = math.huge, 0, VIOLET
	for index, plan in COMETS do
		if clock >= plan.Hit then
			since, size, colors = clock - plan.Hit, 17 + index * 6, plan.Paint
		end
	end
	if clock >= RELEASE then
		since, size, colors = clock - RELEASE, 52, VIOLET
	end
	local share = since / HIT_TIME
	if share < 1 then
		local grow, fade = easeOut(share * 1.7), math.clamp((share - 0.3) / 0.7, 0, 1)
		for index, burst in self.Bursts do
			paint(burst, colors, blend(6, 2, share))
			local turn = if index == 1 then A(0, since * 1.5, 0) else A(PI, 1 - since, 0)
			show(burst, C(self.Gem) * turn, V(1, 1, 1) * size * (0.25 + 0.75 * grow) * (if index == 1 then 1 else 0.8), 0.02 + fade ^ 1.5)
		end
		paint(self.HitWave, colors, 4)
		show(self.HitWave, C(self.Gem - V(0, 1, 0)) * A(0, since, 0), V(size * (0.3 + grow), size * 0.22 * (1 - share * 0.6), size * (0.3 + grow)), 0.05 + share ^ 1.5)
	else
		hide(self.Bursts[1])
		hide(self.Bursts[2])
		hide(self.HitWave)
	end
	local life = since / 1.5
	for _, shard in self.Flying do
		if life < 1 then
			paint(shard.Piece, colors, 3)
			local at = self.Gem + shard.Way * (size / 30) * easeOut(life * 1.2) - V(0, 34 * since * since, 0)
			local turn = shard.Spin * since
			show(shard.Piece, C(at) * A(turn.X, turn.Y, turn.Z), V(1, 1, 1) * shard.Size * (1 - life ^ 3) * (size / 26), 0)
		else
			hide(shard.Piece)
		end
	end
end

-- One stroke of lightning, from the storm down to a place.
local function moveBolt(self: Stage, index: number, since: number, from: Vector3, to: Vector3)
	local clear = 1
	for _, stroke in STROKES do
		if since >= stroke[1] and since < stroke[2] then
			clear = stroke[3]
		end
	end
	if clear < 1 then
		local long = (from - to).Magnitude
		local at = CFrame.lookAlong(to, from - to) * A(-PI / 2, 0, 0)
		show(self.Bolts[index], at, V(long * 0.9, long, long * 0.9), clear)
		show(self.BoltGlows[index], at, V(long * 0.9, long, long * 0.9), 0.3 + clear * 0.7)
	else
		hide(self.Bolts[index])
		hide(self.BoltGlows[index])
	end
end

local function moveStorm(self: Stage, clock: number, gather: number)
	local size, isThere = 0, false
	for index, plan in COMETS do
		if clock >= plan.Hit then
			size = blend(if index == 1 then 4 else STORM_SIZES[index - 1], STORM_SIZES[index], overshoot((clock - plan.Hit) / 0.9))
			isThere = true
		end
	end
	local since = clock - RELEASE
	local gone = math.clamp(since / 1.1, 0, 1)
	if isThere and gone < 1 then
		size *= (1 - gather * 0.25) * (1 + easeOut(gone) * 1.5)
		local spin = clock * 0.9 + gather ^ 2 * 2 + math.max(since, 0) * 2
		local first = math.clamp((clock - COMETS[1].Hit) / 0.4, 0, 1)
		show(self.Storm, C(self.Gem + V(0, STORM_HEIGHT + gone * 16, 0)) * A(0, spin, 0), V(size, size * 0.62, size), math.max(0.04 + gone ^ 0.8, 1 - first))
	else
		hide(self.Storm)
	end
end

local function moveRelease(self: Stage, clock: number)
	local since = clock - RELEASE

	-- The pillar shoots up, winds, and thins out.
	local share = since / PILLAR_TIME
	if share >= 0 and share < 1 then
		local rise = easeOut(since / 0.28)
		local thin = 1 - math.clamp((share - 0.35) / 0.65, 0, 1) ^ 2
		local fade = math.clamp((share - 0.55) / 0.45, 0, 1)
		local foot = C(self.Gem - V(0, 4, 0))
		local width = 21 * thin * (1 + math.sin(since * 26) * 0.03)
		show(self.Pillar, foot * A(0, -since * 4, 0), V(width, PILLAR_HEIGHT * rise, width), 0.05 + fade * 0.95)
		show(self.PillarCore, foot * A(0, since * 6, 0), V(width * 0.42, PILLAR_HEIGHT * rise, width * 0.42), 0.05 + fade * 0.95)
		for index, swirl in self.PillarSwirls do
			local turn = since * 9 + index * PI / 2
			show(swirl, foot * A(0, turn, 0), V(1, 0, 1) * (width * 1.3 + 8 + index * 5) + V(0, blend(20, 120, since / 0.7), 0), 0.05 + share ^ 2)
		end
	else
		hide(self.Pillar)
		hide(self.PillarCore)
		for _, swirl in self.PillarSwirls do
			hide(swirl)
		end
	end
	for index, ring in self.Rings do -- they climb the pillar, one after the other
		local climb = (since - 0.12 * index) / 1.3
		if climb > 0 and climb < 1 then
			local size = blend(9, 24 + index * 3, easeOut(climb))
			show(ring, C(self.Gem + V(0, easeOut(climb) * (30 + index * 22), 0)) * A(0, since * (if index % 2 == 0 then 3 else -3), 0), V(1, 1, 1) * size, math.clamp((climb - 0.6) / 0.4, 0, 1))
		else
			hide(ring)
		end
	end

	-- The wave rolls over the plaza, and gets lower on the way.
	local roll = since / WAVE_TIME
	local reach = blend(STEPS * 0.6, WAVE_REACH, 1 - (1 - math.clamp(roll, 0, 1)) ^ 2)
	if roll > 0 and roll < 1 then
		show(self.Wave, C(self.Floor + V(0, 0.2, 0)) * A(0, since * 0.4, 0), V(reach, blend(12, WAVE_LOW, (reach - STEPS) / 12) * easeOut(roll * 8), reach), 0.04 + math.clamp((roll - 0.45) / 0.55, 0, 1) * 0.96)
	else
		hide(self.Wave)
	end
	for index, crystal in self.Crystals do -- where the wave has passed, crystals break out
		local age = since - (1 - math.sqrt(1 - (crystal.Far - STEPS * 0.6) / (WAVE_REACH - STEPS * 0.6))) * WAVE_TIME
		local sink = (age - CRYSTAL_STAY - index % 4 * 0.12) / 0.55
		if age > 0 and sink < 1 then
			local size = crystal.Size * math.max(overshoot(age / 0.3), 0.05)
			show(crystal.Piece, crystal.At * C(0, -crystal.Size * 1.2 * math.max(sink, 0) ^ 2, 0), V(crystal.Size, size, crystal.Size), 0)
		else
			hide(crystal.Piece)
		end
	end
end

local function moveBig(self: Stage, clock: number): number
	local last = self.Clock
	local function passes(moment: number): boolean
		return clock >= moment and last < moment and clock - moment < 0.5
	end
	local gather = if clock < RELEASE then math.clamp((clock - GATHER) / (RELEASE - GATHER), 0, 1) ^ 2 else 1 - math.clamp((clock - RELEASE) / 0.35, 0, 1)
	for index, plan in COMETS do
		if passes(plan.Hit) then
			self.Sparks.Color = ColorSequence.new(Color3.new(1, 1, 1), plan.Paint.Body)
			self.Sparks:Emit(getCount(14 + index * 6))
		end
	end
	if passes(RELEASE) then
		self.Sparks.Color = ColorSequence.new(Color3.new(1, 1, 1), VIOLET.Body)
		self.Sparks:Emit(getCount(36))
		self.Embers:Emit(getCount(40))
	end

	moveComets(self, clock)
	moveBurst(self, clock)
	moveStorm(self, clock, gather)
	moveRelease(self, clock)
	local cloud = self.Gem + V(0, STORM_HEIGHT - 6, 0)
	if clock < GATHER then -- the second comet wakes the storm up
		moveBolt(self, 1, clock - COMETS[2].Hit - 0.35, cloud + V(-9, 0, 4), self.Gem + V(1, 3, 0))
		moveBolt(self, 2, -1, cloud, self.Gem)
	else
		moveBolt(self, 1, clock - RELEASE - 0.1, cloud + V(-22, 4, 6), self.Floor + V(-27, 0, 9))
		moveBolt(self, 2, clock - RELEASE - 0.1, cloud + V(22, 4, 4), self.Floor + V(26, 0, 12))
	end
	return gather
end

-- Starting and stopping -------------------------------------------------------------------

local function getMiddle(): Vector3?
	local sum, count = Vector3.zero, 0
	for _, marker in CollectionService:GetTagged("PortalSurface") do
		if marker:IsA("BasePart") and marker:GetAttribute("Grand") and marker:IsDescendantOf(Workspace) then
			sum += marker.Position
			count += 1
		end
	end
	return if count == 4 then sum / count else nil
end

local models = ReplicatedStorage:WaitForChild("TownEffectModels", math.huge) :: Instance

local function update()
	local middle = if player:GetAttribute("InTown") == true and not Settings.get("LowGraphics") then getMiddle() else nil
	if stage then
		if middle then
			return
		end
		if stage.Loop then
			stage.Loop:Disconnect()
		end
		stage.Folder:Destroy()
		stage = nil
	elseif middle then
		local isCalm = GuiService.ReducedMotionEnabled
		local new = build(middle, models, isCalm)
		stage = new
		new.Loop = RunService.PreRender:Connect(function()
			local now = Workspace:GetServerTimeNow()
			local clock = now % PERIOD
			local gather = if isCalm then 0 else moveBig(new, clock)
			moveCalm(new, now % 3600 * (if isCalm then 0.3 else 1), gather)
			new.Clock = clock
		end)
	end
end

player:GetAttributeChangedSignal("InTown"):Connect(update)
Settings.onChanged("LowGraphics", update)
CollectionService:GetInstanceAddedSignal("PortalSurface"):Connect(function()
	task.defer(update)
end)
CollectionService:GetInstanceRemovedSignal("PortalSurface"):Connect(function()
	task.defer(update)
end)
update()
