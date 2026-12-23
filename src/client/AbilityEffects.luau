--!strict
-- For show only: what flies around a player who uses an ability. AbilityPoses starts these on every
-- device. Nothing here can be bumped into, and low graphics turns it all off.

local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local Settings = require(script.Parent:WaitForChild("Settings"))

local TEXTURES = "rbxasset://textures/particles/"
local SPARKLE, SMOKE = TEXTURES .. "sparkles_main.dds", TEXTURES .. "smoke_main.dds"
local WHITE = Color3.new(1, 1, 1)
local COLORS = {
	Ninja = Color3.fromRGB(120, 215, 255),
	Swordsman = Color3.fromRGB(255, 176, 62),
	Sorcerer = Color3.fromRGB(186, 128, 255),
	Robot = Color3.fromRGB(255, 142, 66),
}
local FEET = 2.9 -- studs below the middle of a player
local PIXELS = 40 -- for each stud of a ring
-- Where ribbons of light start, seen from the middle of a player: the shoulders and the feet.
local RIBBONS = { Vector3.new(1.5, 1, 0.4), Vector3.new(-1.5, 1, 0.4), Vector3.new(0.6, -2.5, 0.2), Vector3.new(-0.6, -2.5, 0.2) }
local RIBBON_LIFE = 0.3 -- seconds
local BODY = { "Head", "Torso", "Right Arm", "Left Arm", "Right Leg", "Left Leg" }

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

-- An invisible plate with a drawing on its top, seen from both sides.
local function createPlate(width: number, place: CFrame): (Part, { Frame })
	local plate = createPart(Vector3.new(width, 0.05, width), place)
	plate.Transparency = 1
	local pages: { Frame } = {}
	for _, face in { Enum.NormalId.Top, Enum.NormalId.Bottom } do
		local gui = Instance.new("SurfaceGui")
		gui.Face = face
		gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
		gui.PixelsPerStud = PIXELS
		gui.LightInfluence = 0
		gui.Brightness = 2
		local page = Instance.new("Frame")
		page.Size = UDim2.fromScale(1, 1)
		page.BackgroundTransparency = 1
		page.Parent = gui
		gui.Parent = plate
		table.insert(pages, page)
	end
	return plate, pages
end

-- A circle, or a square that is turned by some degrees.
local function draw(page: Frame, share: number, thickness: number, color: Color3, turned: number?): (Frame, UIStroke)
	local shape = Instance.new("Frame")
	shape.AnchorPoint = Vector2.new(0.5, 0.5)
	shape.Position = UDim2.fromScale(0.5, 0.5)
	shape.Size = UDim2.fromScale(share, share)
	shape.BackgroundTransparency = 1
	shape.Rotation = turned or 0
	if not turned then
		local corner = Instance.new("UICorner")
		corner.CornerRadius = UDim.new(0.5, 0)
		corner.Parent = shape
	end
	local stroke = Instance.new("UIStroke")
	stroke.Color = color
	stroke.Thickness = thickness
	stroke.Parent = shape
	shape.Parent = page
	return shape, stroke
end

-- A ring that opens and fades.
local function ring(place: CFrame, width: number, time: number, color: Color3, thickness: number)
	local plate, pages = createPlate(width, place)
	for _, page in pages do
		local shape, stroke = draw(page, 0.12, thickness, color)
		tween(shape, time, { Size = UDim2.fromScale(0.94, 0.94) })
		tween(stroke, time, { Transparency = 1, Thickness = 1 }, Enum.EasingStyle.Sine)
	end
	plate.Parent = folder
	task.delay(time + 0.05, plate.Destroy, plate)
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
	local source = createPart(Vector3.new(1.4, 0.1, 1.4), place)
	source.Transparency = 1
	local emitter = createEmitter(cloud)
	emitter.Parent = source
	source.Parent = folder
	task.delay(cloud.Life + 0.3, source.Destroy, source)
	task.spawn(function()
		RunService.PreRender:Wait() -- a new emitter can't throw anything before its first frame
		emitter:Emit(cloud.Count)
	end)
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
		line.Color = color:Lerp(WHITE, random:NextNumber(0.2, 0.8))
		line.Transparency = 0.15
		line.Parent = folder
		tween(line, time, { CFrame = start * CFrame.new(0, 0, -far), Size = Vector3.new(0.02, 0.02, long * 0.4), Transparency = 1 }, Enum.EasingStyle.Sine)
		task.delay(time + 0.05, line.Destroy, line)
	end
end

-- A copy of the body in light, that stays behind and fades.
local function ghost(character: Model, color: Color3, time: number)
	for _, name in BODY do
		local limb = character:FindFirstChild(name)
		if limb and limb:IsA("BasePart") then
			local size = if name == "Head" then Vector3.new(1.15, 1.15, 1.15) else limb.Size * 0.96
			local shade = createPart(size, limb.CFrame)
			shade.Material = Enum.Material.Neon
			shade.Color = color
			shade.Transparency = 0.7
			shade.Parent = folder
			tween(shade, time, { Transparency = 1, Size = size * 0.8 }, Enum.EasingStyle.Sine)
			task.delay(time + 0.05, shade.Destroy, shade)
		end
	end
end

-- Thin ribbons of light that follow the shoulders and feet for some seconds.
local function ribbons(root: BasePart, color: Color3, time: number)
	local source = createPart(Vector3.new(0.1, 0.1, 0.1), root.CFrame)
	source.Transparency = 1
	for _, place in RIBBONS do
		local trail = Instance.new("Trail")
		local top, bottom = Instance.new("Attachment"), Instance.new("Attachment")
		top.Position, bottom.Position = place + Vector3.new(0, 0.14, 0), place - Vector3.new(0, 0.14, 0)
		top.Parent, bottom.Parent = source, source
		trail.Attachment0, trail.Attachment1 = top, bottom
		trail.Color = ColorSequence.new(color:Lerp(WHITE, 0.6), color)
		trail.Transparency = NumberSequence.new(0.15, 1)
		trail.WidthScale = NumberSequence.new(1, 0)
		trail.Lifetime = RIBBON_LIFE
		trail.MinLength = 0.05
		trail.LightEmission, trail.LightInfluence = 0.7, 0
		trail.FaceCamera = true
		trail.Parent = source
	end
	source.Parent = folder
	local left = time
	while left > 0 and root.Parent do
		left -= RunService.PreRender:Wait()
		source.CFrame = root.CFrame
	end
	task.delay(RIBBON_LIFE + 0.05, source.Destroy, source)
end

-- Waits until just before a frame is drawn, because only then the body is in its pose.
local function pause(seconds: number)
	task.wait(seconds)
	RunService.PreRender:Wait()
end

type Effect = (character: Model, root: BasePart, isOn: () -> boolean) -> ()

local EFFECTS: { [string]: Effect } = {
	-- Kicks off from the air: two rings and a puff under the feet, and a few lines downwards.
	Ninja = function(character, root)
		local color = COLORS.Ninja
		local feet = CFrame.new(root.Position - Vector3.new(0, FEET, 0))
		ring(feet, 9, 0.45, color, 10)
		burst(feet, { Texture = SMOKE, Color = WHITE, Count = 9, Size = 1.1, Speed = 9, Life = 0.55, Spread = Vector2.new(85, 85), Glow = 0.3 })
		burst(feet, { Texture = SPARKLE, Color = color, Count = 10, Size = 0.4, Speed = 13, Life = 0.5, Spread = Vector2.new(75, 75), Glow = 1 })
		lines(feet.Position, -Vector3.yAxis, 7, color, 1.8, 4)
		pause(0.09)
		ring(feet * CFrame.new(0, -0.5, 0), 5.5, 0.4, WHITE, 6)
		ghost(character, color, 0.3)
	end,

	-- A ring and dust where the dash starts, ribbons behind the player, and lines rushing past. Nothing
	-- that covers the player, because the camera is right behind.
	Swordsman = function(character, root)
		local color = COLORS.Swordsman
		local speed = root.AssemblyLinearVelocity * Vector3.new(1, 0, 1)
		local ahead = if speed.Magnitude > 2 then speed.Unit else (root.CFrame.LookVector * Vector3.new(1, 0, 1)).Unit
		local start = root.Position
		local back = CFrame.lookAt(start, start + ahead) * CFrame.Angles(math.rad(90), 0, 0) -- its top points back
		ring(back, 8, 0.4, color, 9)
		burst(CFrame.new(start - Vector3.new(0, FEET, 0)) * back.Rotation, { Texture = SMOKE, Color = WHITE, Count = 10, Size = 1.2, Speed = 12, Life = 0.6, Spread = Vector2.new(35, 60), Up = 3, Glow = 0.2 })
		lines(start + ahead * 2, -ahead, 8, color, 2.6, 5)
		task.spawn(ribbons, root, color, 0.32)
		pause(0.03)
		ghost(character, color:Lerp(WHITE, 0.5), 0.24)
		pause(0.07)
		lines(root.Position + ahead * 2, -ahead, 8, color, 2.6, 5)
		burst(CFrame.new(root.Position) * back.Rotation, { Texture = SPARKLE, Color = color, Count = 10, Size = 0.4, Speed = 9, Life = 0.55, Spread = Vector2.new(50, 50), Glow = 1 })
	end,

	-- A magic circle that turns slowly under the feet, with sparks that drift upwards.
	Sorcerer = function(_, root, isOn)
		local color = COLORS.Sorcerer
		local plate, pages = createPlate(6.4, CFrame.new(root.Position - Vector3.new(0, FEET, 0)))
		local strokes: { UIStroke } = {}
		for _, page in pages do
			for _, shape in { { 0.94, 6 }, { 0.84, 2.5 }, { 0.38, 4 }, { 0.58, 3, 0 }, { 0.58, 3, 45 } } do
				local _, stroke = draw(page, shape[1], shape[2], if shape[3] then color:Lerp(WHITE, 0.45) else color, shape[3])
				stroke.Transparency = 1
				tween(stroke, 0.25, { Transparency = 0.1 })
				table.insert(strokes, stroke)
			end
		end
		local sparks = createEmitter({ Texture = SPARKLE, Color = color, Count = 0, Size = 0.42, Speed = 3, Life = 1, Spread = Vector2.new(20, 20), Up = 5, Glow = 1 })
		sparks.Rate = 22
		sparks.Enabled = true
		sparks.Parent = plate
		plate.Parent = folder
		ring(plate.CFrame, 9, 0.5, color, 7)

		local turned = 0
		while isOn() and root.Parent do
			turned += RunService.PreRender:Wait() * 1.6
			plate.CFrame = CFrame.new(root.Position - Vector3.new(0, FEET + 0.25, 0)) * CFrame.Angles(0, turned, 0)
		end
		sparks.Enabled = false
		for _, stroke in strokes do
			tween(stroke, 0.3, { Transparency = 1 })
		end
		task.delay(1.1, plate.Destroy, plate)
	end,

	-- A heavy ring along the floor with dust, then steam and sparks as the weight goes up.
	Robot = function(_, root)
		local color = COLORS.Robot
		local floor = CFrame.new(root.Position - Vector3.new(0, FEET, 0))
		task.wait(0.12)
		ring(floor, 8, 0.5, color, 11)
		burst(floor, { Texture = SMOKE, Color = Color3.fromRGB(226, 214, 200), Count = 12, Size = 1.1, Speed = 9, Life = 0.7, Spread = Vector2.new(88, 88), Glow = 0.1 })
		task.wait(0.2)
		burst(floor, { Texture = SPARKLE, Color = color, Count = 12, Size = 0.4, Speed = 15, Life = 0.6, Spread = Vector2.new(35, 35), Glow = 1 })
		lines(root.Position - Vector3.new(0, 1.5, 0), Vector3.yAxis, 8, color, 2.4, 4)
	end,
}

-- isOn says if the move is still going on.
function AbilityEffects.play(name: string, character: Model, root: BasePart, isOn: () -> boolean)
	local effect = EFFECTS[name]
	if effect and not Settings.get("LowGraphics") then
		task.spawn(effect, character, root, isOn)
	end
end

return AbilityEffects
