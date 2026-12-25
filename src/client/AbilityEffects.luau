--!strict
-- For show only: what flies around a player who dashes, jumps in the air or uses an ability.
-- PlayerAnimator starts these on every device. Nothing here can be bumped into, and low graphics turns it
-- all off. Other players get fewer lines and shadows than your own.

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local Settings = require(script.Parent:WaitForChild("Settings"))

local TEXTURES = "rbxasset://textures/particles/"
local SPARKLE, SMOKE = TEXTURES .. "sparkles_main.dds", TEXTURES .. "smoke_main.dds"
local WHITE = Color3.new(1, 1, 1)
local COLORS = {
	Basic = Color3.fromRGB(84, 190, 255), -- what everyone can do
	Ninja = Color3.fromRGB(96, 255, 160),
	Swordsman = Color3.fromRGB(255, 176, 62),
	Sorcerer = Color3.fromRGB(186, 128, 255),
	Robot = Color3.fromRGB(255, 142, 66),
}
local FEET = 3.2 -- studs below the middle of a player
local THICK = 0.3 -- studs, a line of the biggest rings
local OVERLAP = 4 -- degrees. A circle is four bows, and small gaps would show between them.
local BEND = 4 / 3 * math.tan(math.rad(90 + OVERLAP) / 4) -- how far the handles of a bow reach, for each stud of radius
local RIBBON_LIFE = 0.26 -- seconds
local HANDS, FOOTS = { "RightHand", "LeftHand" }, { "RightFoot", "LeftFoot" }
local ALL_FOUR = { "RightHand", "LeftHand", "RightFoot", "LeftFoot" }
local NOT_SHOWN = { HumanoidRootPart = true, CollisionPart = true }

local random = Random.new()
local folder = Instance.new("Folder")
folder.Name = "AbilityEffects"
folder.Parent = Workspace

local AbilityEffects = {}

local function createPart(size: Vector3, place: CFrame): Part
	local part = Instance.new("Part")
	part.Size = size
	part.CFrame = place
	part.Anchored = true
	part.CanCollide, part.CanTouch, part.CanQuery = false, false, false
	part.CastShadow = false
	return part
end

local function tween(item: Instance, time: number, goal: { [string]: any }, style: Enum.EasingStyle?)
	TweenService:Create(item, TweenInfo.new(time, style or Enum.EasingStyle.Quart, Enum.EasingDirection.Out), goal):Play()
end

-- Rings and stars are made of beams. A drawing on a part would be simpler, but Roblox shows a new one up to
-- half a second late, and then most of these effects are over.
type Outline = { Points: { [Attachment]: number }, Beams: { Beam }, Bend: number } -- Points: with their angles

local function getPoint(angle: number, radius: number): CFrame
	return CFrame.Angles(0, -angle, 0) * CFrame.new(radius, 0, 0) * CFrame.Angles(0, math.rad(-90), 0)
end

local function set(item: Instance, time: number, goal: { [string]: any }, style: Enum.EasingStyle?)
	if time > 0 then
		tween(item, time, goal, style)
	else
		for name, value in goal do
			(item :: any)[name] = value
		end
	end
end

local function widen(outline: Outline, radius: number, time: number)
	for point, angle in outline.Points do
		set(point, time, { CFrame = getPoint(angle, radius) })
	end
	for _, beam in outline.Beams do
		set(beam, time, { CurveSize0 = radius * outline.Bend, CurveSize1 = radius * outline.Bend })
	end
end

local function thicken(outline: Outline, thick: number, time: number)
	for _, beam in outline.Beams do
		set(beam, time, { Width0 = thick, Width1 = thick }, Enum.EasingStyle.Linear)
	end
end

-- A circle that lies on top of a part, or a square that is turned by some degrees.
local function createOutline(hub: BasePart, radius: number, thick: number, color: Color3, turned: number?): Outline
	local outline: Outline = { Points = {}, Beams = {}, Bend = if turned then 0 else BEND }
	local half = math.rad(if turned then 45 else 45 + OVERLAP / 2)
	for side = 1, 4 do
		local middle = math.rad(side * 90 + (turned or 0))
		local from, to = Instance.new("Attachment"), Instance.new("Attachment")
		outline.Points[from], outline.Points[to] = middle - half, middle + half
		from.Parent, to.Parent = hub, hub
		local beam = Instance.new("Beam")
		beam.Attachment0, beam.Attachment1 = from, to
		beam.Color = ColorSequence.new(color)
		beam.Transparency = NumberSequence.new(0)
		beam.Segments = if turned then 1 else 12
		beam.FaceCamera = true
		beam.LightEmission, beam.LightInfluence = 0.35, 0
		beam.Parent = hub
		table.insert(outline.Beams, beam)
	end
	widen(outline, radius, 0)
	thicken(outline, thick, 0)
	return outline
end

local function createHub(size: Vector3, place: CFrame): Part
	local hub = createPart(size, place)
	hub.Transparency = 1
	return hub
end

-- A ring that opens, and gets thinner until it is gone.
local function ring(place: CFrame, width: number, time: number, color: Color3, thick: number)
	local hub = createHub(Vector3.one * 0.1, place)
	local outline = createOutline(hub, width * 0.08, thick, color)
	hub.Parent = folder
	widen(outline, width / 2, time)
	thicken(outline, 0, time)
	task.delay(time + 0.05, hub.Destroy, hub)
end

-- A step of light in the air: a disc with a star of two squares, that turns a little and breaks up.
local function airStep(place: CFrame, width: number, time: number, color: Color3)
	local hub = createHub(Vector3.one * 0.1, place)
	local edge = createOutline(hub, width * 0.18, 0.24, WHITE)
	widen(edge, width * 0.32, time)
	thicken(edge, 0, time)
	for _, turned in { 0, 45 } do
		local square = createOutline(hub, width * 0.14, 0.14, color:Lerp(WHITE, 0.6), turned)
		widen(square, width * 0.44, time)
		thicken(square, 0, time)
	end
	hub.Parent = folder
	tween(hub, time, { CFrame = place * CFrame.Angles(0, math.rad(80), 0) })

	local disc = createPart(Vector3.new(0.06, width * 0.36, width * 0.36), place * CFrame.Angles(0, 0, math.rad(90)))
	disc.Shape = Enum.PartType.Cylinder
	disc.Material = Enum.Material.Neon
	disc.Color = color
	disc.Transparency = 0.35
	disc.Parent = folder
	tween(disc, time, { Size = Vector3.new(0.06, width * 0.62, width * 0.62), Transparency = 1 })
	task.delay(time + 0.05, function()
		hub:Destroy()
		disc:Destroy()
	end)
end

type Cloud = { Texture: string, Color: Color3, Count: number, Size: number, Speed: number, Life: number, Spread: Vector2, Up: number?, Glow: number }

local function createEmitter(cloud: Cloud): ParticleEmitter
	local emitter = Instance.new("ParticleEmitter")
	emitter.Texture = cloud.Texture
	emitter.Color = ColorSequence.new(cloud.Color:Lerp(WHITE, 0.5), cloud.Color)
	emitter.Size = NumberSequence.new({
		NumberSequenceKeypoint.new(0, cloud.Size * 0.5),
		NumberSequenceKeypoint.new(0.25, cloud.Size),
		NumberSequenceKeypoint.new(1, if cloud.Texture == SMOKE then cloud.Size * 1.5 else 0),
	})
	emitter.Transparency = NumberSequence.new(if cloud.Texture == SMOKE then 0.55 else 0.1, 1)
	emitter.Lifetime = NumberRange.new(cloud.Life * 0.6, cloud.Life)
	emitter.Speed = NumberRange.new(cloud.Speed * 0.5, cloud.Speed)
	emitter.SpreadAngle = cloud.Spread
	emitter.Rotation = NumberRange.new(0, 360)
	emitter.RotSpeed = NumberRange.new(-60, 60)
	emitter.Drag = 4
	emitter.Acceleration = Vector3.new(0, cloud.Up or 0, 0)
	emitter.LightEmission = cloud.Glow
	emitter.LightInfluence = 1 - cloud.Glow
	emitter.Enabled = false
	return emitter
end

-- Particles that leave in the direction of the place's top.
local function burst(place: CFrame, cloud: Cloud)
	local source = createHub(Vector3.new(1.4, 0.1, 1.4), place)
	local emitter = createEmitter(cloud)
	emitter.Parent = source
	source.Parent = folder
	task.delay(cloud.Life + 0.3, source.Destroy, source)
	task.spawn(function()
		RunService.PreRender:Wait() -- a new emitter can't throw anything before its first frame
		emitter:Emit(cloud.Count)
	end)
end

local function puff(place: CFrame, count: number, speed: number, spread: Vector2)
	burst(place, { Texture = SMOKE, Color = WHITE, Count = count, Size = 1.2, Speed = speed, Life = 0.6, Spread = spread, Up = 3, Glow = 0.25 })
end

local function sparks(place: CFrame, color: Color3, count: number, speed: number, spread: Vector2)
	burst(place, { Texture = SPARKLE, Color = color, Count = count, Size = 0.42, Speed = speed, Life = 0.55, Spread = spread, Glow = 1 })
end

-- Thin lines of light that shoot along a direction, around a place.
local function lines(place: Vector3, direction: Vector3, count: number, color: Color3, wide: number, far: number)
	local along = CFrame.lookAt(Vector3.zero, direction, if math.abs(direction.Y) > 0.9 then Vector3.xAxis else Vector3.yAxis)
	for _ = 1, count do
		local angle, away = random:NextNumber(0, 2 * math.pi), random:NextNumber(0.5, 1) * wide
		local long, time = random:NextNumber(1.6, 3.8), random:NextNumber(0.2, 0.36)
		local start = CFrame.new(place) * along * CFrame.new(math.cos(angle) * away, math.sin(angle) * away, random:NextNumber(-1.5, 1.5))
		local line = createPart(Vector3.new(0.07, 0.07, long), start)
		line.Material = Enum.Material.Neon
		line.Color = color:Lerp(WHITE, random:NextNumber(0, 0.7))
		line.Transparency = 0.15
		line.Parent = folder
		tween(line, time, { CFrame = start * CFrame.new(0, 0, -far), Size = Vector3.new(0.02, 0.02, long * 0.4), Transparency = 1 }, Enum.EasingStyle.Sine)
		task.delay(time + 0.05, line.Destroy, line)
	end
end

-- A flash of light around a player.
local function flash(root: BasePart, color: Color3, time: number)
	local light = Instance.new("PointLight")
	light.Color = color
	light.Brightness, light.Range = 3.5, 13
	light.Shadows = false
	light.Parent = root
	tween(light, time, { Brightness = 0 }, Enum.EasingStyle.Sine)
	task.delay(time + 0.05, light.Destroy, light)
end

-- Plain copies of someone's body parts, to make shadows of light from.
local shapes: { [Model]: { [string]: BasePart } } = setmetatable({}, { __mode = "k" }) :: any
local function getShapes(character: Model): { [string]: BasePart }
	local known = shapes[character]
	if known then
		return known
	end
	local made: { [string]: BasePart } = {}
	for _, part in character:GetChildren() do
		if part:IsA("BasePart") and not NOT_SHOWN[part.Name] and part.Transparency < 1 then
			local shape = part:Clone()
			shape:ClearAllChildren()
			if shape:IsA("MeshPart") then
				shape.TextureID = ""
			end
			shape.Material = Enum.Material.Neon
			shape.Anchored = true
			shape.CanCollide, shape.CanTouch, shape.CanQuery = false, false, false
			shape.CastShadow = false
			shape.LocalTransparencyModifier = 0
			made[part.Name] = shape
		end
	end
	shapes[character] = made
	return made
end

-- A copy of the body in light, that stays behind and fades.
local function ghost(character: Model, color: Color3, time: number, clear: number)
	for name, shape in getShapes(character) do
		local limb = character:FindFirstChild(name)
		if limb and limb:IsA("BasePart") and limb.LocalTransparencyModifier < 0.5 then -- hidden in first person
			local shade = shape:Clone()
			shade.CFrame = limb.CFrame
			shade.Color = color
			shade.Transparency = clear
			shade.Parent = folder
			tween(shade, time, { Transparency = 1 }, Enum.EasingStyle.Sine)
			task.delay(time + 0.05, shade.Destroy, shade)
		end
	end
end

-- Ribbons of light that follow hands and feet until isOn says no.
local function ribbons(character: Model, names: { string }, color: Color3, wide: number, isOn: () -> boolean)
	local sources: { [BasePart]: Part } = {}
	for _, name in names do
		local limb = character:FindFirstChild(name)
		if limb and limb:IsA("BasePart") then
			local source = createHub(Vector3.one * 0.1, limb.CFrame)
			local trail = Instance.new("Trail")
			local top, bottom = Instance.new("Attachment"), Instance.new("Attachment")
			top.Position, bottom.Position = Vector3.new(wide, 0, 0), Vector3.new(-wide, 0, 0)
			top.Parent, bottom.Parent = source, source
			trail.Attachment0, trail.Attachment1 = top, bottom
			trail.Color = ColorSequence.new(color:Lerp(WHITE, 0.3), color)
			trail.Transparency = NumberSequence.new(0.1, 1)
			trail.WidthScale = NumberSequence.new(1, 0)
			trail.Lifetime = RIBBON_LIFE
			trail.MinLength = 0.05
			trail.LightEmission, trail.LightInfluence = 0.5, 0
			trail.FaceCamera = true
			trail.Parent = source
			source.Parent = folder
			sources[limb] = source
		end
	end
	while isOn() and character:IsDescendantOf(Workspace) do
		RunService.PreRender:Wait() -- the body is in its pose only then
		for limb, source in sources do
			source.CFrame = limb.CFrame
		end
	end
	for _, source in sources do
		task.delay(RIBBON_LIFE + 0.05, source.Destroy, source)
	end
end

local function during(seconds: number): () -> boolean
	local ends = os.clock() + seconds
	return function()
		return os.clock() < ends
	end
end

-- Waits until just before a frame is drawn, because only then the body is in its pose.
local function pause(seconds: number)
	task.wait(seconds)
	RunService.PreRender:Wait()
end

-- Where someone moves over the ground, or looks.
local function getAhead(root: BasePart): Vector3
	local speed = root.AssemblyLinearVelocity * Vector3.new(1, 0, 1)
	return if speed.Magnitude > 2 then speed.Unit else (root.CFrame.LookVector * Vector3.new(1, 0, 1)).Unit
end

local function getFeet(root: BasePart): CFrame
	return CFrame.new(root.Position - Vector3.new(0, FEET, 0))
end

type Effect = (character: Model, root: BasePart, isOn: () -> boolean, isOwn: boolean) -> ()

local EFFECTS: { [string]: Effect } = {
	-- Shoots off: two rings and dust behind the player, lines rushing past, shadows of light that stay
	-- behind, and ribbons from the hands and feet. The camera is right behind, so nothing big stays there.
	Dash = function(character, root, _, isOwn)
		local color = COLORS.Basic
		local ahead, start = getAhead(root), root.Position
		local back = CFrame.lookAt(start, start + ahead) * CFrame.Angles(math.rad(90), 0, 0) -- its top points back
		local onGround = root:GetAttribute("InAir") ~= true
		flash(root, color, 0.3)
		ring(back, 9.5, 0.36, color, THICK)
		ring(back * CFrame.new(0, 1.2, 0), 5.5, 0.42, WHITE, 0.18)
		if onGround then
			puff(getFeet(root) * back.Rotation, if isOwn then 14 else 7, 15, Vector2.new(35, 65))
		end
		lines(start + ahead * 2, -ahead, if isOwn then 12 else 5, color, 2.8, 6)
		task.spawn(ribbons, character, ALL_FOUR, color, 0.16, during(0.3))
		for number = 1, if isOwn then 3 else 2 do
			pause(if number == 1 then 0.02 else 0.045)
			ghost(character, color:Lerp(WHITE, 0.3 - number * 0.1), 0.24, 0.52 + number * 0.08)
			if number == 2 then
				lines(root.Position + ahead * 2, -ahead, if isOwn then 9 else 4, color, 2.8, 6)
			end
		end
		sparks(CFrame.new(root.Position) * back.Rotation, color, if isOwn then 14 else 7, 11, Vector2.new(50, 50))
		if onGround then
			puff(getFeet(root) * back.Rotation, 6, 7, Vector2.new(30, 80))
		end
	end,

	-- Steps on the air: a disc of light under the feet that breaks up, rings, a puff and lines downwards.
	-- Ribbons draw the flip.
	DoubleJump = function(character, root, _, isOwn)
		local color = COLORS.Basic
		local feet = getFeet(root)
		flash(root, color, 0.35)
		airStep(feet, 9, 0.42, color)
		ring(feet, 11, 0.45, color, THICK)
		puff(feet, if isOwn then 12 else 6, 11, Vector2.new(85, 85))
		sparks(feet * CFrame.Angles(math.pi, 0, 0), color, if isOwn then 16 else 8, 15, Vector2.new(70, 70))
		lines(feet.Position, -Vector3.yAxis, if isOwn then 10 else 4, color, 2, 5)
		task.spawn(ribbons, character, ALL_FOUR, color, 0.16, during(0.44))
		pause(0.06)
		ghost(character, color:Lerp(WHITE, 0.2), 0.3, 0.55)
		ring(feet * CFrame.new(0, -0.7, 0), 6, 0.4, WHITE, 0.16)
		if isOwn then
			pause(0.08)
			ghost(character, color, 0.28, 0.65)
		end
	end,

	-- A High Jump: springs of light on the floor, and sparks that rise around the feet while it lasts.
	Ninja = function(character, root, isOn, isOwn)
		local color = COLORS.Ninja
		pause(0.12)
		local feet = getFeet(root)
		flash(root, color, 0.5)
		for step = 0, 2 do
			task.delay(step * 0.07, function()
				ring(feet * CFrame.new(0, 0.2 + step * 1.3, 0), 8 - step * 1.8, 0.45, color:Lerp(WHITE, step * 0.25), 0.26 - step * 0.05)
			end)
		end
		lines(feet.Position + Vector3.new(0, 1, 0), Vector3.yAxis, if isOwn then 12 else 5, color, 2.2, 6)
		sparks(feet, color, 16, 15, Vector2.new(35, 35))
		local source = createHub(Vector3.new(2.2, 0.2, 2.2), feet)
		local emitter = createEmitter({ Texture = SPARKLE, Color = color, Count = 0, Size = 0.4, Speed = 5, Life = 0.8, Spread = Vector2.new(12, 12), Up = 7, Glow = 1 })
		emitter.Rate = if isOwn then 20 else 10
		emitter.Enabled = true
		emitter.Parent = source
		source.Parent = folder
		task.spawn(ribbons, character, FOOTS, color, 0.14, isOn)
		while isOn() and root.Parent do
			RunService.PreRender:Wait()
			source.CFrame = getFeet(root)
		end
		emitter.Enabled = false
		task.delay(1, source.Destroy, source)
	end,
	-- Every jump while it lasts.
	Leap = function(_, root, _, isOwn)
		local color, feet = COLORS.Ninja, getFeet(root)
		ring(feet, 10, 0.45, color, THICK)
		ring(feet * CFrame.new(0, 0.6, 0), 6, 0.4, WHITE, 0.16)
		puff(feet, if isOwn then 10 else 5, 12, Vector2.new(88, 88))
		lines(feet.Position + Vector3.new(0, 1.5, 0), Vector3.yAxis, if isOwn then 9 else 4, color, 1.9, 6)
	end,

	-- A Speed Rush: bursts off, then ribbons, dust and lines follow the player until it ends.
	Swordsman = function(character, root, isOn, isOwn)
		local color = COLORS.Swordsman
		pause(0.12)
		local ahead = getAhead(root)
		local back = CFrame.lookAt(root.Position, root.Position + ahead) * CFrame.Angles(math.rad(90), 0, 0)
		flash(root, color, 0.5)
		ring(back, 9, 0.42, color, THICK)
		ring(getFeet(root), 7, 0.45, color:Lerp(WHITE, 0.4), 0.18)
		lines(root.Position + ahead * 2, -ahead, if isOwn then 10 else 5, color, 2.6, 6)
		sparks(CFrame.new(root.Position) * back.Rotation, color, 16, 13, Vector2.new(45, 45))
		task.spawn(ribbons, character, HANDS, color, 0.2, isOn)
		task.spawn(ribbons, character, FOOTS, color:Lerp(WHITE, 0.3), 0.12, isOn)
		while isOn() and root.Parent do
			pause(0.13)
			local speed = (root.AssemblyLinearVelocity * Vector3.new(1, 0, 1)).Magnitude
			if speed > 10 then
				ahead = getAhead(root)
				lines(root.Position + ahead * 3, -ahead, if isOwn then 3 else 1, color, 3, 7)
				if root:GetAttribute("InAir") ~= true then
					puff(getFeet(root) * CFrame.lookAt(Vector3.zero, ahead) * CFrame.Angles(math.rad(70), 0, 0), 2, 8, Vector2.new(25, 40))
				end
			end
		end
	end,

	-- A magic circle that turns slowly under the feet, with sparks that drift upwards.
	Sorcerer = function(_, root, isOn)
		local color = COLORS.Sorcerer
		local hub = createHub(Vector3.new(5, 0.1, 5), getFeet(root))
		local outlines: { Outline } = {}
		-- radius, thickness, and the squares are turned
		for _, shape in { { 3, 0.17 }, { 2.7, 0.08 }, { 1.2, 0.12 }, { 2.62, 0.1, 0 }, { 2.62, 0.1, 45 } } do
			local outline = createOutline(hub, shape[1] * 0.3, 0, if shape[3] then color:Lerp(WHITE, 0.45) else color, shape[3])
			widen(outline, shape[1], 0.35)
			thicken(outline, shape[2], 0.2)
			table.insert(outlines, outline)
		end
		local drops = createEmitter({ Texture = SPARKLE, Color = color, Count = 0, Size = 0.42, Speed = 3, Life = 1, Spread = Vector2.new(20, 20), Up = 5, Glow = 1 })
		drops.Rate = 22
		drops.Enabled = true
		drops.Parent = hub
		hub.Parent = folder
		ring(hub.CFrame, 9, 0.5, color, 0.18)

		local turned = 0
		while isOn() and root.Parent do
			turned += RunService.PreRender:Wait() * 1.6
			hub.CFrame = CFrame.new(root.Position - Vector3.new(0, FEET + 0.25, 0)) * CFrame.Angles(0, turned, 0)
		end
		drops.Enabled = false
		for _, outline in outlines do
			thicken(outline, 0, 0.3)
		end
		task.delay(1.1, hub.Destroy, hub)
	end,

	-- A heavy ring along the floor with dust, then steam and sparks as the weight goes up.
	Robot = function(_, root)
		local color = COLORS.Robot
		local floor = getFeet(root)
		task.wait(0.12)
		ring(floor, 8, 0.5, color, THICK)
		burst(floor, { Texture = SMOKE, Color = Color3.fromRGB(226, 214, 200), Count = 12, Size = 1.1, Speed = 9, Life = 0.7, Spread = Vector2.new(88, 88), Glow = 0.1 })
		task.wait(0.2)
		sparks(floor, color, 12, 15, Vector2.new(35, 35))
		lines(root.Position - Vector3.new(0, 1.5, 0), Vector3.yAxis, 8, color, 2.4, 4)
	end,
}

-- ParkourEffects draws with the same things.
AbilityEffects.Tools = {
	ring = ring,
	airStep = airStep,
	puff = puff,
	sparks = sparks,
	lines = lines,
	flash = flash,
	ghost = ghost,
	ribbons = ribbons,
	burst = burst,
	during = during,
	pause = pause,
	getAhead = getAhead,
	getFeet = getFeet,
}

-- isOn says if what started this is still going on.
function AbilityEffects.play(name: string, character: Model, root: BasePart, isOn: () -> boolean)
	local effect = EFFECTS[name]
	if effect and not Settings.get("LowGraphics") then
		task.spawn(effect, character, root, isOn, character == Players.LocalPlayer.Character)
	end
end

return AbilityEffects