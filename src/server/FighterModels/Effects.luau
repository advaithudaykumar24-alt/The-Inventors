--!strict
-- The glow and magic around heroes. The rarer the hero, the more there is:
--   Epic: a few particles of its own kind.
--   Legendary: more of them, a soft glow, and a streak of light that circles it.
--   Ascendant: an aura of flames, a magic circle on the ground, and two streaks.
--   Arcane: all of that but bigger, with shockwaves, a burst of light behind and three streaks.
-- That is for heroes made by a design script. A model made by hand can get its own in addAura.
-- HeroEffects moves the streaks on each player's device. Rates are low, for phones.

local CollectionService = game:GetService("CollectionService")

local TEXTURES = "rbxasset://textures/particles/"
local STAR = TEXTURES .. "sparkles_main.dds"
local SMOKE = TEXTURES .. "smoke_main.dds"
local FIRE = TEXTURES .. "fire_main.dds"
local CIRCLE = TEXTURES .. "forcefield_vortex_main.dds"
local WAVE = TEXTURES .. "explosion01_shockwave_main.dds"
local GLOW = TEXTURES .. "explosion01_implosion_main.dds"
local FLAME = TEXTURES .. "explosion01_core_main.dds"
local SQUARE = TEXTURES .. "SquareParticle.png"

local rgb = Color3.fromRGB

type Theme = { Kind: string, A: Color3, B: Color3 }

-- Heroes that aren't listed use sparkles in their own colours.
local THEMES: { [string]: Theme } = {
	BambooBlade = { Kind = "Drift", A = rgb(130, 220, 90), B = rgb(80, 170, 80) },
	InkWitch = { Kind = "Ink", A = rgb(120, 230, 240), B = rgb(20, 20, 35) },
	GearGuardian = { Kind = "Sparks", A = rgb(255, 200, 80), B = rgb(255, 120, 40) },
	MoonlitMaster = { Kind = "Stars", A = rgb(150, 170, 255), B = rgb(235, 240, 255) },
	PetalMage = { Kind = "Drift", A = rgb(255, 160, 205), B = rgb(255, 225, 240) },
	ClockworkRonin = { Kind = "Sparks", A = rgb(255, 200, 110), B = rgb(255, 90, 60) },
	VioletViper = { Kind = "Bubbles", A = rgb(160, 255, 80), B = rgb(150, 60, 230) },
	TwilightEdge = { Kind = "Stars", A = rgb(255, 120, 215), B = rgb(100, 120, 255) },
	KiteDrone = { Kind = "Drift", A = rgb(255, 150, 90), B = rgb(255, 225, 120) },
	GaleRunner = { Kind = "Wind", A = rgb(160, 255, 230), B = rgb(50, 200, 190) },
	HorizonKnight = { Kind = "Fire", A = rgb(255, 180, 70), B = rgb(255, 100, 90) },
	CometSage = { Kind = "Stars", A = rgb(140, 250, 255), B = rgb(90, 120, 255) },
	EmberShade = { Kind = "Fire", A = rgb(255, 150, 50), B = rgb(255, 80, 30) },
	MagmaDuelist = { Kind = "Fire", A = rgb(255, 170, 60), B = rgb(255, 70, 30) },
	CinderOracle = { Kind = "Fire", A = rgb(255, 90, 130), B = rgb(255, 150, 90) },
	TitanZero = { Kind = "Sparks", A = rgb(255, 60, 60), B = rgb(255, 150, 90) },
	StarlitFencer = { Kind = "Stars", A = rgb(255, 240, 170), B = rgb(140, 160, 255) },
	NebulaSeer = { Kind = "Stars", A = rgb(255, 130, 240), B = rgb(110, 230, 255) },
	OrbitSentinel = { Kind = "Stars", A = rgb(120, 200, 255), B = rgb(100, 110, 255) },
	BeetleGuard = { Kind = "Sparks", A = rgb(150, 255, 170), B = rgb(70, 200, 120) },
	NightOwl = { Kind = "Wind", A = rgb(255, 210, 120), B = rgb(130, 120, 200) },
	RootQueen = { Kind = "Drift", A = rgb(255, 150, 200), B = rgb(130, 220, 110) },
	LeafShadow = { Kind = "Drift", A = rgb(255, 140, 50), B = rgb(150, 220, 80) },
	GlassLancer = { Kind = "Stars", A = rgb(120, 230, 230), B = rgb(255, 170, 210) },
	BuriedEngine = { Kind = "Sparks", A = rgb(110, 240, 230), B = rgb(255, 205, 100) },
	MirageDancer = { Kind = "Wind", A = rgb(255, 130, 200), B = rgb(120, 230, 255) },
	LastBell = { Kind = "Ink", A = rgb(130, 255, 225), B = rgb(60, 50, 95) },
	TidePilot = { Kind = "Bubbles", A = rgb(120, 220, 255), B = rgb(255, 160, 230) },
	PrismHunter = { Kind = "Stars", A = rgb(255, 130, 220), B = rgb(120, 255, 200) },
	GravityDuke = { Kind = "Stars", A = rgb(200, 120, 255), B = rgb(90, 60, 200) },
	StarBreaker = { Kind = "Fire", A = rgb(120, 240, 255), B = rgb(255, 100, 190) },
	TeacupKnight = { Kind = "Wind", A = rgb(230, 240, 255), B = rgb(90, 140, 240) },
	SnackTitan = { Kind = "Sparks", A = rgb(130, 255, 200), B = rgb(255, 120, 130) },
	MirrorTwin = { Kind = "Stars", A = rgb(200, 235, 255), B = rgb(255, 120, 180) },
	MidnightTailor = { Kind = "Ink", A = rgb(255, 90, 160), B = rgb(50, 35, 80) },
	PearlFencer = { Kind = "Bubbles", A = rgb(240, 245, 255), B = rgb(120, 220, 215) },
	LighthouseWarden = { Kind = "Stars", A = rgb(255, 235, 150), B = rgb(255, 130, 110) },
	KrakenAdmiral = { Kind = "Bubbles", A = rgb(120, 255, 220), B = rgb(130, 80, 210) },
	StormTyrant = { Kind = "Sparks", A = rgb(140, 220, 255), B = rgb(255, 255, 160) },
	EclipsePhantom = { Kind = "Fire", A = rgb(255, 210, 100), B = rgb(150, 70, 255) },
}

type Look = {
	Texture: string,
	Color: ColorSequence,
	Size: NumberSequence,
	Fade: NumberSequence,
	Life: NumberRange,
	Rate: number,
	Speed: NumberRange?,
	Spread: number?,
	Pull: Vector3?,
	Turn: number?,
	Light: number?,
	Bright: boolean?, -- as bright in the dark
	Follow: boolean?,
	Ground: boolean?,
	Behind: number?,
}

local Effects = {}

local function sequence(points: { { number } }): NumberSequence
	local keys = {}
	for _, point in points do
		table.insert(keys, NumberSequenceKeypoint.new(point[1], point[2]))
	end
	return NumberSequence.new(keys)
end

local APPEAR = sequence({ { 0, 1 }, { 0.2, 0.15 }, { 0.7, 0.4 }, { 1, 1 } })

local function emit(parent: Instance, name: string, look: Look)
	local emitter = Instance.new("ParticleEmitter")
	emitter.Name = name
	emitter.Texture = look.Texture
	emitter.Color = look.Color
	emitter.Size = look.Size
	emitter.Transparency = look.Fade
	emitter.Lifetime = look.Life
	emitter.Rate = look.Rate
	emitter.Speed = look.Speed or NumberRange.new(0.01)
	emitter.SpreadAngle = Vector2.one * (look.Spread or 0)
	emitter.Acceleration = look.Pull or Vector3.zero
	emitter.Rotation = NumberRange.new(0, 360)
	local turn = look.Turn or 0
	emitter.RotSpeed = NumberRange.new(if look.Ground then turn else -turn, turn)
	emitter.LightEmission = look.Light or 1
	if look.Bright then
		emitter.LightInfluence = 0
	end
	emitter.LockedToPart = look.Follow == true
	emitter.ZOffset = look.Behind or 0
	if look.Ground then
		emitter.Orientation = Enum.ParticleOrientation.VelocityPerpendicular -- flat on the ground
	end
	emitter.Parent = parent
end

local function point(body: BasePart, name: string, position: Vector3): Attachment
	local attachment = Instance.new("Attachment")
	attachment.Name = name
	attachment.Position = position
	attachment.Parent = body
	return attachment
end

-- The particles that say what kind of hero this is.
local function addOwnKind(body: BasePart, theme: Theme, rate: number)
	local colors = ColorSequence.new(theme.A, theme.B)
	local small = sequence({ { 0, 0.1 }, { 0.3, 0.45 }, { 1, 0 } })
	if theme.Kind == "Drift" then
		emit(body, "Drift", { Texture = SQUARE, Color = colors, Size = NumberSequence.new(0.2, 0.12), Fade = APPEAR, Life = NumberRange.new(1.8, 2.6), Rate = rate, Speed = NumberRange.new(1.5, 2.5), Spread = 180, Pull = Vector3.new(0.6, -1.4, 0), Turn = 160, Light = 0.2 })
	elseif theme.Kind == "Ink" then
		emit(body, "Ink", { Texture = SMOKE, Color = ColorSequence.new(theme.B), Size = NumberSequence.new(0.5, 1.6), Fade = sequence({ { 0, 0.4 }, { 1, 1 } }), Life = NumberRange.new(1.2, 1.8), Rate = rate * 0.7, Speed = NumberRange.new(1), Spread = 180, Pull = Vector3.new(0, 1.2, 0), Turn = 60, Light = 0 })
		emit(body, "Drops", { Texture = GLOW, Color = ColorSequence.new(theme.A), Size = small, Fade = APPEAR, Life = NumberRange.new(1, 1.6), Rate = rate, Speed = NumberRange.new(1.5, 2.5), Spread = 180, Pull = Vector3.new(0, 1.5, 0) })
	elseif theme.Kind == "Sparks" then
		emit(body, "Sparks", { Texture = SQUARE, Color = colors, Size = NumberSequence.new(0.16, 0), Fade = NumberSequence.new(0), Life = NumberRange.new(0.5, 1), Rate = rate * 1.3, Speed = NumberRange.new(4, 7), Spread = 180, Pull = Vector3.new(0, -9, 0), Turn = 300 })
	elseif theme.Kind == "Bubbles" then
		emit(body, "Mist", { Texture = SMOKE, Color = colors, Size = NumberSequence.new(0.8, 2.2), Fade = sequence({ { 0, 0.75 }, { 1, 1 } }), Life = NumberRange.new(1.4, 2), Rate = rate * 0.5, Speed = NumberRange.new(0.8), Spread = 180, Turn = 50, Light = 0.4 })
		emit(body, "Bubbles", { Texture = GLOW, Color = ColorSequence.new(theme.A), Size = small, Fade = APPEAR, Life = NumberRange.new(1, 1.8), Rate = rate, Speed = NumberRange.new(1, 2), Spread = 180, Pull = Vector3.new(0, 2.5, 0) })
	elseif theme.Kind == "Wind" then
		emit(body, "Wind", { Texture = CIRCLE, Color = colors, Size = sequence({ { 0, 1 }, { 1, 4 } }), Fade = sequence({ { 0, 0.3 }, { 1, 1 } }), Life = NumberRange.new(0.7, 1), Rate = rate * 0.35, Turn = 400, Follow = true })
		emit(body, "Gusts", { Texture = STAR, Color = ColorSequence.new(theme.A), Size = small, Fade = APPEAR, Life = NumberRange.new(0.6, 1), Rate = rate, Speed = NumberRange.new(4, 6), Spread = 180 })
	elseif theme.Kind == "Fire" then
		emit(body, "Embers", { Texture = GLOW, Color = colors, Size = sequence({ { 0, 0.4 }, { 1, 0 } }), Fade = NumberSequence.new(0, 0.6), Life = NumberRange.new(0.8, 1.5), Rate = rate, Speed = NumberRange.new(1.5, 3), Spread = 180, Pull = Vector3.new(0, 5, 0) })
	else
		emit(body, "Stars", { Texture = STAR, Color = colors, Size = sequence({ { 0, 0 }, { 0.4, 0.85 }, { 1, 0 } }), Fade = NumberSequence.new(0), Life = NumberRange.new(0.9, 1.6), Rate = rate, Speed = NumberRange.new(1.5, 3), Spread = 180, Turn = 90 })
	end
end

local function addStreak(body: BasePart, index: number, count: number, theme: Theme, radius: number)
	local low, high = point(body, "StreakLow", Vector3.new(radius, 0, 0)), point(body, "StreakHigh", Vector3.new(radius, 0.3, 0))
	local trail = Instance.new("Trail")
	trail.Name = "Streak"
	trail.Attachment0 = low
	trail.Attachment1 = high
	trail.Color = ColorSequence.new(if index % 2 == 1 then theme.A else theme.B, if index % 2 == 1 then theme.B else theme.A)
	trail.Transparency = NumberSequence.new(0, 1)
	trail.WidthScale = NumberSequence.new(1, 0)
	trail.Lifetime = 0.55
	trail.LightEmission = 1
	trail.FaceCamera = true
	trail:SetAttribute("Radius", radius)
	trail:SetAttribute("Phase", (index - 1) / count)
	trail:SetAttribute("Speed", 3.4 + index * 0.35)
	trail:SetAttribute("Tilt", if count == 1 then 0.35 else (index - (count + 1) / 2) * 0.7)
	CollectionService:AddTag(trail, "HeroStreak")
	trail.Parent = body
end

local function addLight(body: BasePart, color: Color3, range: number)
	local light = Instance.new("PointLight")
	light.Name = "HeroLight"
	light.Color = color
	light.Range = range
	light.Brightness = 1.2
	light.Parent = body
end

-- rank is 1 for the most common rarity and 5 for the rarest.
function Effects.add(body: BasePart, id: string, main: Color3, accent: Color3, rank: number)
	if rank < 2 then
		return
	end
	local theme: Theme = THEMES[id] or { Kind = "Stars", A = accent, B = main }
	addOwnKind(body, theme, 1 + rank * 2.4)
	if rank < 3 then
		return
	end

	local colors = ColorSequence.new(theme.A, theme.B)
	local middle = point(body, "Middle", Vector3.new(0, 0.3, 0.4))
	emit(middle, "Glow", { Texture = GLOW, Color = colors, Size = NumberSequence.new(4 + rank), Fade = sequence({ { 0, 1 }, { 0.5, 0.78 }, { 1, 1 } }), Life = NumberRange.new(1.6), Rate = 1.5, Follow = true, Behind = -2 })
	addLight(body, theme.A, 5 + rank * 1.5)
	for index = 1, rank - 2 do
		addStreak(body, index, rank - 2, theme, 1.5 + rank * 0.2)
	end
	if rank < 4 then
		return
	end

	local big = rank >= 5
	local feet = point(body, "Feet", Vector3.new(0, -2.9, 0))
	-- Flames that rise around the hero, drawn behind it so the face stays clear.
	emit(feet, "Aura", { Texture = FIRE, Color = colors, Size = sequence({ { 0, 1.6 }, { 0.3, if big then 3.6 else 2.8 }, { 1, 0.4 } }), Fade = sequence({ { 0, 1 }, { 0.2, 0.35 }, { 1, 1 } }), Life = NumberRange.new(0.8, 1.2), Rate = if big then 16 else 11, Speed = NumberRange.new(4, 6), Spread = 14, Turn = 60, Follow = true, Behind = -1.5 })
	emit(feet, "MagicCircle", { Texture = CIRCLE, Color = colors, Size = NumberSequence.new(if big then 9 else 6.5), Fade = sequence({ { 0, 1 }, { 0.25, 0.1 }, { 0.75, 0.1 }, { 1, 1 } }), Life = NumberRange.new(2), Rate = 1.5, Turn = 70, Follow = true, Ground = true })
	if not big then
		return
	end

	emit(feet, "Shockwave", { Texture = WAVE, Color = ColorSequence.new(theme.A), Size = NumberSequence.new(1, 14), Fade = sequence({ { 0, 0.1 }, { 1, 1 } }), Life = NumberRange.new(1.1), Rate = 0.7, Follow = true, Ground = true })
	local back = point(body, "BurstOfLight", Vector3.new(0, 1.2, 1.4))
	emit(back, "Rays", { Texture = STAR, Color = colors, Size = NumberSequence.new(10, 12), Fade = sequence({ { 0, 1 }, { 0.5, 0.55 }, { 1, 1 } }), Life = NumberRange.new(2.4), Rate = 1.2, Turn = 25, Follow = true, Behind = -3 })
	emit(body, "BrightStars", { Texture = STAR, Color = ColorSequence.new(Color3.new(1, 1, 1), theme.A), Size = sequence({ { 0, 0 }, { 0.3, 1.3 }, { 1, 0 } }), Fade = NumberSequence.new(0), Life = NumberRange.new(0.5, 0.9), Rate = 5, Speed = NumberRange.new(3, 6), Spread = 180, Turn = 200 })
end

-- The Raging Fox stands in its own fire: foxfire on the tip of every tail, flames and red haze from
-- the ground, embers, and a burning circle that sends out a wave now and then.
local function addFoxFire(model: Model, root: BasePart)
	local fire = ColorSequence.new({
		ColorSequenceKeypoint.new(0, rgb(255, 170, 60)),
		ColorSequenceKeypoint.new(0.35, rgb(255, 70, 20)),
		ColorSequenceKeypoint.new(1, rgb(130, 0, 8)),
	})
	local hot, deep = rgb(255, 120, 30), rgb(255, 30, 12)
	for _, bone in model:GetDescendants() do
		if bone:IsA("Bone") and string.match(bone.Name, "^Tail_.+_6$") then
			emit(bone, "FoxFire", { Texture = FLAME, Color = fire, Size = sequence({ { 0, 0.7 }, { 0.3, 1.5 }, { 1, 0.2 } }), Fade = sequence({ { 0, 1 }, { 0.12, 0.25 }, { 0.6, 0.5 }, { 1, 1 } }), Life = NumberRange.new(0.6, 1), Rate = 4, Speed = NumberRange.new(0.8, 1.8), Spread = 20, Pull = Vector3.new(0, 3, 0), Turn = 60, Light = 0.45, Bright = true, Behind = -0.3 })
		end
	end

	-- As long as the fox, so the fire comes from under the whole body.
	local ground = Instance.new("Part")
	ground.Name = "AuraGround"
	ground.Size = Vector3.new(3.4, 0.3, 7.5)
	ground.Transparency = 1
	ground.Anchored = true
	ground.CanCollide, ground.CanTouch, ground.CanQuery = false, false, false
	ground.CastShadow = false
	ground.Massless = true
	ground.CFrame = root.CFrame * CFrame.new(0, -2.8, -0.4)
	ground.Parent = model
	emit(ground, "Flames", { Texture = FLAME, Color = fire, Size = sequence({ { 0, 1.2 }, { 0.35, 2.8 }, { 1, 0.5 } }), Fade = sequence({ { 0, 1 }, { 0.15, 0.45 }, { 0.6, 0.65 }, { 1, 1 } }), Life = NumberRange.new(0.9, 1.4), Rate = 13, Speed = NumberRange.new(2.5, 4.5), Spread = 12, Turn = 50, Light = 0.4, Bright = true, Behind = -1.2 })
	emit(ground, "Haze", { Texture = SMOKE, Color = ColorSequence.new(rgb(190, 16, 10), rgb(50, 0, 6)), Size = sequence({ { 0, 3.5 }, { 1, 7.5 } }), Fade = sequence({ { 0, 1 }, { 0.3, 0.72 }, { 1, 1 } }), Life = NumberRange.new(2, 3), Rate = 4, Speed = NumberRange.new(1.2, 2.4), Spread = 30, Turn = 25, Light = 0.1, Bright = true, Behind = -2.5 })
	emit(ground, "Embers", { Texture = GLOW, Color = ColorSequence.new(rgb(255, 150, 50), deep), Size = sequence({ { 0, 0 }, { 0.15, 0.3 }, { 1, 0 } }), Fade = NumberSequence.new(0), Life = NumberRange.new(1.8, 3), Rate = 8, Speed = NumberRange.new(1.5, 3.5), Spread = 22, Light = 0.35, Bright = true })

	local feet = point(root, "Feet", Vector3.new(0, -2.88, -0.4))
	emit(feet, "MagicCircle", { Texture = CIRCLE, Color = ColorSequence.new(hot, deep), Size = NumberSequence.new(12), Fade = sequence({ { 0, 1 }, { 0.25, 0.1 }, { 0.75, 0.1 }, { 1, 1 } }), Life = NumberRange.new(2.4), Rate = 1.2, Turn = 45, Light = 0.6, Bright = true, Follow = true, Ground = true })
	emit(feet, "Pressure", { Texture = WAVE, Color = ColorSequence.new(deep), Size = NumberSequence.new(3, 22), Fade = sequence({ { 0, 1 }, { 0.15, 0.3 }, { 1, 1 } }), Life = NumberRange.new(2.2), Rate = 0.45, Light = 0.5, Bright = true, Follow = true, Ground = true })
	addLight(root, rgb(255, 90, 30), 14)
end

local AURAS: { [string]: (model: Model, root: BasePart) -> () } = {
	GearGuardian = addFoxFire,
}

-- For models without any effects. If a person adds particles by hand, those stay as they are.
function Effects.addAura(model: Model, root: BasePart)
	local add = AURAS[model.Name]
	if add and not model:FindFirstChildWhichIsA("ParticleEmitter", true) then
		add(model, root)
	end
end

return Effects
