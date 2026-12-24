--!strict
-- The anime sky over the town. It has a painted sky with tall clouds that drifts slowly, clouds that
-- float over the mountains, and a laughing sun with bright sunshine: a white-hot middle, gold around
-- it, and long soft rays. The sun is where Client/WorldSky puts the real one, which is hidden. Nothing
-- that WorldSky changes is changed here. Only drawn on this device. In low graphics only the painted
-- sky stays, with the normal sun. The sky, the clouds and the sun were made in Blender. The models are
-- in ReplicatedStorage.SkyModels.

local ContentProvider = game:GetService("ContentProvider")
local GuiService = game:GetService("GuiService")
local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Settings = require(script.Parent:WaitForChild("Settings"))

local TOWN_DISTANCE = 2000 -- studs. The same as in WorldSky.
local TOWN = Vector3.new(0, 60, 6030) -- the middle of the plaza

-- The painted sky. Opposite sides have the same picture, and all of them fit together.
local PAINTED: { [string]: string } = {
	SkyboxFt = "rbxassetid://102796916112622",
	SkyboxBk = "rbxassetid://102796916112622",
	SkyboxLf = "rbxassetid://123190742905513",
	SkyboxRt = "rbxassetid://123190742905513",
	SkyboxUp = "rbxassetid://86504871039208",
}
-- It swings slowly around SKY_MIDDLE, where there is blue sky behind the sun. In degrees.
local SKY_MIDDLE, SKY_SWING = -44, 20
local SKY_SPEED = 0.006 -- radians of the swing a second, so it moves 0.12 degrees a second at most

local CLOUD_SCALE, CLOUD_TURN = 100, 0.1 -- times the model's size, and degrees a second around the town

local SUN_FAR = 350 -- studs to the sun. Farther away, the haze bleaches it until the face is gone.
local SUN_SCALE = 40 -- the model's face has a radius of 1 stud
local LOOK, LOOK_SPEED = 24, 0.35 -- degrees that the sun turns its head to the sides
local SWAY, SWAY_SPEED = 5, 0.8 -- degrees that it leans over
local LAUGH, LAUGH_SPEED = 3, 24 -- degrees that it shakes while it laughs, about every nine seconds

-- The sunshine is a few layers of light behind the sun. They are very bright but almost see-through,
-- so they add light to the sky like real sunshine, and don't cover it with a colour.
local SHINE_FAR = 1900 -- studs: behind the mountains, but not so far that the haze hides it
local SHINE_WIDE = 2.6 -- how wide all of it is, as a share of SHINE_FAR
local SHINE_BRIGHT = 10 -- no layer can be brighter. White paper is 1.
local PULSE, PULSE_SPEED = 0.12, 1.3 -- the share that the light goes up and down
local BEAMS, BEAM_SPREAD = 0.1, 0.8 -- Roblox's own sunbeams. Normally 0.01 and 0.1. More bleaches the face.

-- Round layers. Wide is a share of the whole light. A step has how far from the middle it is, how
-- see-through the light is there, how bright, and its colour. It is gold next to the sun and cream
-- farther out, like real sunshine. Gold on the blue sky would turn grey.
type Step = { Out: number, Clear: number, Bright: number, Color: Color3 }
local GLOWS: { { Name: string, Wide: number, Over: number, Steps: { Step } } } = {
	{
		Name = "Air", -- makes the sky around the sun lighter
		Wide = 1,
		Over = 1,
		Steps = {
			{ Out = 0, Clear = 0.92, Bright = 10, Color = Color3.fromRGB(255, 232, 180) },
			{ Out = 0.2, Clear = 0.945, Bright = 9.5, Color = Color3.fromRGB(255, 236, 192) },
			{ Out = 0.4, Clear = 0.972, Bright = 9, Color = Color3.fromRGB(255, 240, 206) },
			{ Out = 0.7, Clear = 0.992, Bright = 8.5, Color = Color3.fromRGB(255, 244, 220) },
			{ Out = 1, Clear = 1, Bright = 8, Color = Color3.fromRGB(255, 246, 226) },
		},
	},
	{
		Name = "Gold",
		Wide = 0.58,
		Over = 2,
		Steps = {
			{ Out = 0, Clear = 0.3, Bright = 7, Color = Color3.fromRGB(255, 214, 96) },
			{ Out = 0.3, Clear = 0.42, Bright = 5.5, Color = Color3.fromRGB(255, 200, 58) },
			{ Out = 0.4, Clear = 0.6, Bright = 5, Color = Color3.fromRGB(255, 198, 58) },
			{ Out = 0.5, Clear = 0.8, Bright = 5.5, Color = Color3.fromRGB(255, 212, 104) },
			{ Out = 0.62, Clear = 0.915, Bright = 6.5, Color = Color3.fromRGB(255, 229, 164) },
			{ Out = 0.8, Clear = 0.976, Bright = 7, Color = Color3.fromRGB(255, 240, 204) },
			{ Out = 1, Clear = 1, Bright = 7, Color = Color3.fromRGB(255, 244, 216) },
		},
	},
	{
		Name = "Hot", -- so bright that it spills over the edges of the sun
		Wide = 0.24,
		Over = 6,
		Steps = {
			{ Out = 0, Clear = 0.15, Bright = 8, Color = Color3.fromRGB(255, 252, 236) },
			{ Out = 0.45, Clear = 0.25, Bright = 7, Color = Color3.fromRGB(255, 248, 220) },
			{ Out = 0.62, Clear = 0.52, Bright = 6.5, Color = Color3.fromRGB(255, 245, 210) },
			{ Out = 0.8, Clear = 0.85, Bright = 6, Color = Color3.fromRGB(255, 236, 182) },
			{ Out = 1, Clear = 1, Bright = 5, Color = Color3.fromRGB(255, 226, 150) },
		},
	},
}

-- Three layers of rays that turn against each other, so the light shimmers. In a layer, every ray has
-- its own sixth of the circle, and takes a share of it between Thin and Thick. Clear and Faint are how
-- see-through the strongest and the weakest ray can be. Turn is in degrees a second.
local RAYS = {
	{ Wide = 3, Thin = 0.16, Thick = 0.42, Clear = 0.74, Faint = 0.88, Turn = 0.9 },
	{ Wide = 2.5, Thin = 0.3, Thick = 0.7, Clear = 0.76, Faint = 0.9, Turn = -1.3 },
	{ Wide = 1.7, Thin = 0.3, Thick = 0.8, Clear = 0.72, Faint = 0.86, Turn = 2 },
}
local RAY_COUNT = 6 -- in a layer. Each takes three steps of a gradient, and Roblox allows 20.
local RAY_APART = 47 -- degrees between the layers at the start
local RAY_BRIGHT, RAY_COLOR = 9, Color3.fromRGB(255, 232, 168)
local RAY_PICTURE = "rbxasset://textures/particles/explosion01_implosion_main.dds" -- a soft white disc, part of Roblox

local sky = Lighting:WaitForChild("Sky") :: Sky
local clouds = Workspace.Terrain:WaitForChild("Clouds") :: Clouds -- Roblox's own, made by Land
local sunRays = Lighting:FindFirstChildOfClass("SunRaysEffect")
local normalSize, normalTurn = sky.SunAngularSize, sky.SkyboxOrientation
local normalBeams = if sunRays then sunRays.Intensity else 0
local normalSpread = if sunRays then sunRays.Spread else 0
local normalPictures: { [string]: string } = {}
for side in PAINTED do
	normalPictures[side] = (sky :: any)[side]
end

-- The pictures are loaded first, so that the sky never turns black.
local isLoaded = false
task.spawn(function()
	local all = Instance.new("Sky")
	for side, picture in PAINTED do
		(all :: any)[side] = picture
	end
	local hasFailed = false
	ContentProvider:PreloadAsync({ all }, function(_, status)
		if status ~= Enum.AssetFetchStatus.Success then
			hasFailed = true
		end
	end)
	isLoaded = not hasFailed
end)

-- The sunshine -------------------------------------------------------------------------------

local shine = Instance.new("Part")
shine.Name = "Sunshine"
shine.Anchored = true
shine.CanCollide, shine.CanTouch, shine.CanQuery = false, false, false
shine.CastShadow = false
shine.Transparency = 1
shine.Size = Vector3.one

local shineGui = Instance.new("BillboardGui")
shineGui.Size = UDim2.fromScale(SHINE_FAR * SHINE_WIDE, SHINE_FAR * SHINE_WIDE)
shineGui.LightInfluence = 0
shineGui.Brightness = SHINE_BRIGHT
shineGui.MaxDistance = math.huge
shineGui.Adornee = shine

-- The gui makes everything SHINE_BRIGHT times as bright, so a layer that should be less bright needs a
-- darker colour. Brightness works on light, and colours are stored differently: that is the 2.2.
local function light(color: Color3, bright: number): Color3
	local share = (bright / SHINE_BRIGHT) ^ (1 / 2.2)
	return Color3.new(color.R * share, color.G * share, color.B * share)
end

local function addLayer(object: GuiObject, name: string, wide: number, over: number)
	object.Name = name
	object.AnchorPoint = Vector2.new(0.5, 0.5)
	object.Position = UDim2.fromScale(0.5, 0.5)
	object.Size = UDim2.fromScale(wide, wide)
	object.BorderSizePixel = 0
	object.ZIndex = over
	object.Parent = shineGui
end

for _, glow in GLOWS do
	local colors: { ColorSequenceKeypoint }, clears: { NumberSequenceKeypoint } = {}, {}
	for index, step in glow.Steps do
		colors[index] = ColorSequenceKeypoint.new(step.Out, light(step.Color, step.Bright))
		clears[index] = NumberSequenceKeypoint.new(step.Out, step.Clear)
	end
	local frame = Instance.new("Frame")
	frame.BackgroundColor3 = Color3.new(1, 1, 1)
	local fade = Instance.new("UIGradient")
	fade.Type = Enum.GradientType.Radial
	fade.Color = ColorSequence.new(colors)
	fade.Transparency = NumberSequence.new(clears)
	fade.Parent = frame
	addLayer(frame, glow.Name, glow.Wide, glow.Over)
end

local random = Random.new(11) -- the same rays for everyone
local rays: { ImageLabel } = {}
for index, look in RAYS do
	-- Once around the sun. It is see-through (1), except in the middle of each ray.
	local steps = { NumberSequenceKeypoint.new(0, 1) }
	for ray = 1, RAY_COUNT do
		local share = random:NextNumber(look.Thin, look.Thick)
		local from = (ray - 1 + random:NextNumber(0.02, 0.98 - share)) / RAY_COUNT
		local wide = share / RAY_COUNT
		table.insert(steps, NumberSequenceKeypoint.new(from, 1))
		table.insert(steps, NumberSequenceKeypoint.new(from + wide / 2, random:NextNumber(look.Clear, look.Faint)))
		table.insert(steps, NumberSequenceKeypoint.new(from + wide, 1))
	end
	table.insert(steps, NumberSequenceKeypoint.new(1, 1))
	local picture = Instance.new("ImageLabel")
	picture.BackgroundTransparency = 1
	picture.Image = RAY_PICTURE
	picture.ImageColor3 = light(RAY_COLOR, RAY_BRIGHT)
	local fade = Instance.new("UIGradient")
	fade.Type = Enum.GradientType.Conical
	fade.Transparency = NumberSequence.new(steps)
	fade.Parent = picture
	addLayer(picture, "Rays", look.Wide, 2 + index)
	rays[index] = picture
end
shineGui.Parent = shine

-- The models ---------------------------------------------------------------------------------

local models = ReplicatedStorage:WaitForChild("SkyModels")
local holder = Instance.new("Folder")
holder.Name = "AnimeSky"

local parts: { BasePart } = {}
local places: { CFrame } = {}
type Piece = { Index: number, Offset: CFrame } -- its number in parts and places, and where it is in its model

local function add(model: string, name: string, scale: number): Piece
	local node = models:WaitForChild(model):WaitForChild(name .. "_Node") :: Model
	local original = node:WaitForChild(name) :: BasePart
	local offset = node:GetPivot():ToObjectSpace(original.CFrame)
	local part = original:Clone()
	part.Size *= scale
	part.Parent = holder
	table.insert(parts, part)
	table.insert(places, CFrame.identity)
	return { Index = #parts, Offset = offset.Rotation + offset.Position * scale }
end

local function place(piece: Piece, at: CFrame)
	places[piece.Index] = at * piece.Offset
end

local sun: { Piece }, floating: { Piece } = {}, {}
for _, name in { "SunLight", "SunGold", "SunAmber", "SunShade", "SunInk", "SunWhite" } do
	table.insert(sun, add("LaughingSun", name, SUN_SCALE))
end
for _, name in { "CloudWhite", "CloudPale", "CloudBlue" } do
	table.insert(floating, add("Clouds", name, CLOUD_SCALE))
end

local function moveModels(from: Vector3, toSun: Vector3, now: number)
	local laugh = math.max(0, math.sin(now * 0.7)) ^ 6
	local nod = math.rad(LAUGH) * laugh * math.sin(now * LAUGH_SPEED)
	local face = CFrame.lookAt(from + toSun * SUN_FAR, from)
		* CFrame.Angles(nod, math.rad(LOOK) * math.sin(now * LOOK_SPEED), 0)
		* CFrame.Angles(0, 0, math.rad(SWAY) * math.sin(now * SWAY_SPEED))
	for _, piece in sun do
		place(piece, face)
	end
	local around = CFrame.new(TOWN) * CFrame.Angles(0, math.rad(now * CLOUD_TURN % 360), 0)
	for _, piece in floating do
		place(piece, around)
	end
	Workspace:BulkMoveTo(parts, places, Enum.BulkMoveMode.FireCFrameChanged)
end

-- Turning it on and off ----------------------------------------------------------------------

local isPainted, isOn, isLow = false, false, false

local function setPainted(new: boolean)
	isPainted = new
	local pictures = if new then PAINTED else normalPictures
	for side, picture in pictures do
		(sky :: any)[side] = picture
	end
	if not new then
		sky.SkyboxOrientation = normalTurn
	end
end

local function setOn(new: boolean)
	isOn = new
	shine.Parent = if new then Workspace else nil
	holder.Parent = if new then Workspace else nil
	sky.SunAngularSize = if new then 0 else normalSize
	if sunRays then
		sunRays.Intensity = if new then BEAMS else normalBeams
		sunRays.Spread = if new then BEAM_SPREAD else normalSpread
	end
end

RunService.PreRender:Connect(function()
	local camera = Workspace.CurrentCamera
	if not camera then
		return
	end
	local from = camera.CFrame.Position
	local toSun = Lighting:GetSunDirection()
	local isInTown = (from * Vector3.new(1, 0, 1)).Magnitude >= TOWN_DISTANCE and from.Z > 0 -- race tracks are on the other side
	local wasPainted, wasLow = isPainted, isLow
	isLow = Settings.get("LowGraphics")
	if isPainted ~= (isInTown and isLoaded) then
		setPainted(not isPainted)
	end
	if isOn ~= (isInTown and toSun.Y > 0 and not isLow) then
		setOn(not isOn)
	end
	if isPainted ~= wasPainted or isLow ~= wasLow then
		-- LowGraphics hides Roblox's clouds everywhere, and the painted sky has its own.
		clouds.Enabled = not isPainted and not isLow
	end

	local isStill = GuiService.ReducedMotionEnabled
	local now = if isStill then 0 else os.clock()
	if isPainted then
		sky.SkyboxOrientation = Vector3.new(0, SKY_MIDDLE + SKY_SWING * math.sin(now * SKY_SPEED), 0)
	end
	if not isOn then
		return
	end
	moveModels(from, toSun, now)
	shine.Position = from + toSun * SHINE_FAR
	shineGui.Brightness = SHINE_BRIGHT * (1 + PULSE * math.sin(now * PULSE_SPEED))
	for index, look in RAYS do
		rays[index].Rotation = (index * RAY_APART + now * look.Turn) % 360
	end
end)
