--!strict
-- The sky and light of each world: a clear day over Iwagao Village, a white desert under a
-- crescent moon in Bellfall Dunes, a starry violet dusk on Shardmoon, a foggy night in Oddwick, a dark
-- blue night over the ruins of Shibuya, and a warm afternoon in Town. Players only get the one of the level on
-- their own island, and the normal one comes back on levels without a look. It also hides the
-- landmarks of other players' courses, because the islands are close together and the landmarks
-- are as big as mountains.
-- All of it only changes what this device draws.

local CollectionService = game:GetService("CollectionService")
local GuiService = game:GetService("GuiService")
local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local Settings = require(script.Parent:WaitForChild("Settings"))

local TOWN_DISTANCE = 2000 -- studs. The town has its own sky, and is this far from the islands.
local TAG = "OwnLandmark"

local player = Players.LocalPlayer
local map = Workspace:WaitForChild("Map")

-- The sky ---------------------------------------------------------------------------------

local grade = Instance.new("ColorCorrectionEffect")
grade.Name = "WorldGrade" -- the events have their own, so the two work together
grade.Parent = Lighting

-- LowGraphics takes the atmosphere away while it is on, so remember the thing itself.
local atmosphere = Lighting:FindFirstChildOfClass("Atmosphere")
local sky = Lighting:FindFirstChildOfClass("Sky")
local clouds = Workspace.Terrain:WaitForChild("Clouds") -- made by the server, in Land

type Goals = { [string]: any }
type Look = { Lighting: Goals, Atmosphere: Goals, Grade: Goals, Sky: Goals?, Clouds: Goals?, Sea: Color3?, HasAurora: boolean? }

-- By level, in the same order as Config.Levels, and Town. A level without one has the normal sky.
local LOOKS: { [number | string]: Look } = {
	-- The sun is to the side, so the mountains look good both ways.
	Town = {
		Lighting = { ClockTime = 15.6, GeographicLatitude = 23.5, Brightness = 3.4, ColorShift_Top = Color3.fromRGB(44, 28, 8), OutdoorAmbient = Color3.fromRGB(68, 69, 82) },
		Atmosphere = { Color = Color3.fromRGB(160, 194, 240), Decay = Color3.fromRGB(110, 138, 204), Density = 0.25, Haze = 0.6 },
		Grade = { Saturation = 0.05, Contrast = 0.08, TintColor = Color3.fromRGB(255, 251, 245) },
	},
	-- The sun is behind the player, so it shines on the faces in the cliff.
	[1] = {
		Lighting = { ClockTime = 14.4, GeographicLatitude = 46, Brightness = 3.4, ColorShift_Top = Color3.fromRGB(46, 30, 8), OutdoorAmbient = Color3.fromRGB(66, 67, 77) },
		Atmosphere = { Color = Color3.fromRGB(150, 194, 244), Decay = Color3.fromRGB(104, 138, 210), Density = 0.24, Haze = 0.6 },
		Grade = { Saturation = 0.07, Contrast = 0.08, TintColor = Color3.fromRGB(255, 250, 241) },
		Clouds = { Cover = 0.62, Density = 0.5 },
	},
	-- Ninja Village from Stage 5: a dark, smoky night.
	["1 night"] = {
		Lighting = { ClockTime = 0, GeographicLatitude = 46, Brightness = 2.8, ColorShift_Top = Color3.fromRGB(30, 38, 74), OutdoorAmbient = Color3.fromRGB(205, 210, 255), Ambient = Color3.fromRGB(150, 150, 205) },
		Atmosphere = { Color = Color3.fromRGB(58, 60, 104), Decay = Color3.fromRGB(120, 62, 50), Density = 0.27, Haze = 1.3 },
		Grade = { Saturation = 0.04, Contrast = 0.1, TintColor = Color3.fromRGB(236, 238, 255) },
		Sky = { MoonAngularSize = 0, StarCount = 3000 },
		Clouds = { Cover = 0.55, Density = 0.3, Color = Color3.fromRGB(70, 66, 100) },
	},
	-- And from Stage 8: the red moon.
	["1 red"] = {
		Lighting = { ClockTime = 0, GeographicLatitude = 46, Brightness = 2.8, ColorShift_Top = Color3.fromRGB(110, 26, 26), OutdoorAmbient = Color3.fromRGB(255, 190, 215), Ambient = Color3.fromRGB(190, 130, 150) },
		Atmosphere = { Color = Color3.fromRGB(92, 26, 40), Decay = Color3.fromRGB(150, 30, 30), Density = 0.27, Haze = 1.5 },
		Grade = { Saturation = 0.06, Contrast = 0.12, TintColor = Color3.fromRGB(255, 226, 222) },
		Sky = { MoonAngularSize = 0, StarCount = 1200 },
		Clouds = { Cover = 0.6, Density = 0.35, Color = Color3.fromRGB(92, 40, 52) },
	},
	-- The bone desert: white sand under a black sky, with the crescent moon of Client/BoneDunes.
	[2] = {
		Sea = Color3.fromRGB(150, 156, 176),
		Lighting = { ClockTime = 0, GeographicLatitude = 40, Brightness = 2.6, ColorShift_Top = Color3.fromRGB(40, 46, 66), OutdoorAmbient = Color3.fromRGB(236, 238, 250), Ambient = Color3.fromRGB(176, 178, 196) },
		Atmosphere = { Color = Color3.fromRGB(74, 78, 96), Decay = Color3.fromRGB(40, 42, 56), Density = 0.24, Offset = 0, Haze = 1 },
		Grade = { Saturation = -0.12, Contrast = 0.12, TintColor = Color3.fromRGB(244, 247, 255) },
		Sky = { MoonAngularSize = 0, StarCount = 2600 },
		Clouds = { Cover = 0.45, Density = 0.14, Color = Color3.fromRGB(96, 98, 112) },
	},
	-- And from Stage 5, when the giants come: a violet sky. Client/BoneDunes draws its sky and mist.
	["2 violet"] = {
		Sea = Color3.fromRGB(122, 104, 160),
		Lighting = { ClockTime = 0, GeographicLatitude = 40, Brightness = 2.6, ColorShift_Top = Color3.fromRGB(70, 40, 84), OutdoorAmbient = Color3.fromRGB(226, 208, 250), Ambient = Color3.fromRGB(172, 154, 204) },
		Atmosphere = { Color = Color3.fromRGB(104, 84, 146), Decay = Color3.fromRGB(110, 76, 140), Density = 0.22, Offset = 0, Haze = 1 },
		Grade = { Saturation = 0.06, Contrast = 0.12, TintColor = Color3.fromRGB(248, 238, 255) },
		Sky = { MoonAngularSize = 0, StarCount = 900 },
		Clouds = { Cover = 0, Density = 0 },
	},
	[3] = {
		Sea = Color3.fromRGB(40, 112, 138),
		Lighting = { ClockTime = 0.6, Brightness = 2.4, ColorShift_Top = Color3.fromRGB(40, 24, 70), OutdoorAmbient = Color3.fromRGB(107, 94, 134), Ambient = Color3.fromRGB(74, 64, 93) },
		Atmosphere = { Color = Color3.fromRGB(168, 122, 214), Decay = Color3.fromRGB(96, 66, 176), Density = 0.26, Offset = 0.05, Haze = 1.6 },
		Grade = { Saturation = 0.08, Contrast = 0.09, TintColor = Color3.fromRGB(246, 238, 255) },
		Sky = { MoonAngularSize = 0, StarCount = 5000 },
		Clouds = { Cover = 0.38, Density = 0.1, Color = Color3.fromRGB(190, 150, 220) },
	},
	[4] = {
		Sea = Color3.fromRGB(34, 96, 116),
		Lighting = { ClockTime = 23.2, Brightness = 2.1, ColorShift_Top = Color3.fromRGB(34, 34, 60), OutdoorAmbient = Color3.fromRGB(88, 83, 114), Ambient = Color3.fromRGB(64, 58, 78) },
		Atmosphere = { Color = Color3.fromRGB(92, 88, 140), Decay = Color3.fromRGB(60, 48, 100), Density = 0.32, Offset = 0.05, Haze = 2 },
		Grade = { Saturation = 0.06, Contrast = 0.09, TintColor = Color3.fromRGB(244, 240, 255) },
		Sky = { StarCount = 3000 },
		Clouds = { Cover = 0.6, Density = 0.25, Color = Color3.fromRGB(120, 112, 160) },
	},
	-- Shibuya in ruins, at night in a cold, dusty moonlight. Client/ShibuyaCity draws the sky itself.
	[5] = {
		Sea = Color3.fromRGB(24, 30, 44),
		Lighting = { ClockTime = 0.8, GeographicLatitude = 40, Brightness = 2.2, ColorShift_Top = Color3.fromRGB(18, 28, 54), OutdoorAmbient = Color3.fromRGB(92, 106, 142), Ambient = Color3.fromRGB(66, 76, 106) },
		Atmosphere = { Color = Color3.fromRGB(62, 74, 106), Decay = Color3.fromRGB(44, 48, 72), Density = 0.27, Offset = 0, Haze = 1.4 },
		Grade = { Saturation = -0.1, Contrast = 0.12, TintColor = Color3.fromRGB(236, 243, 255) },
		Sky = { MoonAngularSize = 0, StarCount = 0 },
		Clouds = { Cover = 0, Density = 0 },
	},
}

local PARTS: { [string]: Instance? } = { Lighting = Lighting, Atmosphere = atmosphere, Grade = grade, Sky = sky, Clouds = clouds }
local normal: { [string]: Goals } = {}
for name, item in PARTS do
	normal[name] = {}
	for _, look in LOOKS do
		for property in (look :: any)[name] or {} do
			normal[name][property] = (item :: any)[property]
		end
	end
end

-- The terrain's sea ends 1,024 studs away. This goes on from there to the horizon.
local SEA_COLOR = Color3.fromRGB(80, 146, 182)
local farSea = Instance.new("Part")
farSea.Name = "FarSea"
farSea.Anchored = true
farSea.CanCollide, farSea.CanTouch, farSea.CanQuery = false, false, false
farSea.CastShadow = false
farSea.Material = Enum.Material.SmoothPlastic
farSea.Size = Vector3.new(2048, 1, 2048)
farSea.Color = SEA_COLOR
local plate = Instance.new("SpecialMesh")
plate.MeshType = Enum.MeshType.Brick
plate.Scale = Vector3.new(12, 1, 12)
plate.Parent = farSea
farSea.Parent = Workspace

local function setSky(look: Look?)
	TweenService:Create(farSea, TweenInfo.new(1), { Color = look and look.Sea or SEA_COLOR }):Play()
	for name, item in PARTS do
		local goals: Goals = {}
		for property, value in normal[name] do
			local new = look and (look :: any)[name] and (look :: any)[name][property]
			if new == nil then
				new = value
			end
			if property == "ClockTime" or property == "GeographicLatitude" or name == "Sky" then
				(item :: any)[property] = new -- at once, so the sun doesn't race across the sky
			else
				goals[property] = new
			end
		end
		if next(goals) then
			TweenService:Create(item :: Instance, TweenInfo.new(1), goals):Play()
		end
	end
end

-- The aurora: two curtains of tall, soft beams that sway slowly. ---------------------------

local AURORA = {
	{ Count = 34, Radius = 430, Middle = -0.1, Turn = 2.3, Low = 120, High = 340, Bottom = Color3.fromRGB(40, 255, 70), Top = Color3.fromRGB(190, 60, 255), Clear = 0.74 },
	{ Count = 24, Radius = 520, Middle = 0.5, Turn = 1.7, Low = 230, High = 470, Bottom = Color3.fromRGB(60, 255, 100), Top = Color3.fromRGB(230, 60, 255), Clear = 0.8 },
}
type Ray = { Low: Attachment, High: Attachment, Angle: number, Curtain: any, Beam: Beam }
local aurora: Part? = nil
local rays: { Ray } = {}

local function moveAurora(now: number)
	for _, ray in rays do
		local curtain, angle = ray.Curtain, ray.Angle
		local sway = math.sin(angle * 5 + now * 0.13) * 0.05 + math.sin(angle * 11 - now * 0.09) * 0.02
		local radius = curtain.Radius + math.sin(angle * 7 + now * 0.1) * 50
		local lift = math.sin(angle * 4 + now * 0.17) * 40
		local turn = angle + sway
		local flat = Vector3.new(math.sin(turn), 0, -math.cos(turn)) * radius
		ray.Low.Position = flat + Vector3.new(0, curtain.Low + lift, 0)
		ray.High.Position = flat * 1.06 + Vector3.new(0, curtain.High + lift * 1.6, 0)
	end
end

local function setAurora(isOn: boolean)
	if isOn == (aurora ~= nil) then
		return
	end
	if aurora then
		aurora:Destroy()
		aurora = nil
		table.clear(rays)
		return
	end
	local island = map:FindFirstChild(player:GetAttribute("Island") or "")
	local course = island and island:FindFirstChild("EndPlatform", true)
	local holder = Instance.new("Part")
	holder.Name = "Aurora"
	holder.Anchored = true
	holder.CanCollide, holder.CanTouch, holder.CanQuery = false, false, false
	holder.CastShadow = false
	holder.Transparency = 1
	holder.Size = Vector3.one
	holder.Position = if course and course:IsA("BasePart") then course.Position * Vector3.new(1, 0, 0) else Vector3.zero
	for _, curtain in AURORA do
		for index = 1, curtain.Count do
			local low, high = Instance.new("Attachment"), Instance.new("Attachment")
			low.Parent, high.Parent = holder, holder
			local beam = Instance.new("Beam")
			beam.Attachment0, beam.Attachment1 = low, high
			beam.Color = ColorSequence.new(curtain.Bottom, curtain.Top)
			beam.Transparency = NumberSequence.new({
				NumberSequenceKeypoint.new(0, 1),
				NumberSequenceKeypoint.new(0.15, curtain.Clear),
				NumberSequenceKeypoint.new(0.5, curtain.Clear + 0.1),
				NumberSequenceKeypoint.new(1, 1),
			})
			-- Wide enough to overlap, which makes the folds of the curtain.
			local width = curtain.Radius * curtain.Turn / curtain.Count * (2 + index % 3 * 0.5)
			beam.Width0, beam.Width1 = width, width * 1.2
			beam.FaceCamera = true
			beam.LightEmission = 1
			beam.LightInfluence = 0
			beam.Segments = 6
			beam.Parent = holder
			table.insert(rays, { Low = low, High = high, Angle = curtain.Middle + (index / curtain.Count - 0.5) * curtain.Turn, Curtain = curtain, Beam = beam })
		end
	end
	-- Bigger stars that slowly come and go, among the small ones of the sky itself.
	local stars = Instance.new("ParticleEmitter")
	stars.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	stars.Color = ColorSequence.new(Color3.fromRGB(235, 235, 255))
	stars.Size = NumberSequence.new(8, 8)
	stars.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.3, 0.1), NumberSequenceKeypoint.new(0.7, 0.1), NumberSequenceKeypoint.new(1, 1) })
	stars.Lifetime = NumberRange.new(12, 20)
	stars.Rate = 7
	stars.Speed = NumberRange.new(0)
	stars.LightEmission = 1
	stars.LightInfluence = 0
	local dome = holder:Clone()
	dome:ClearAllChildren()
	dome.Name = "Stars"
	dome.Size = Vector3.new(1100, 240, 60)
	dome.Position = holder.Position + Vector3.new(0, 400, -480)
	stars.Shape = Enum.ParticleEmitterShape.Box
	stars.ShapeStyle = Enum.ParticleEmitterShapeStyle.Volume
	stars.Parent = dome
	dome.Parent = holder
	aurora = holder
	moveAurora(os.clock())
	holder.Parent = Workspace
end

local current: (number | string)? = nil
local function updateSky()
	local camera = Workspace.CurrentCamera
	if not camera then
		return
	end
	local isHome = (camera.CFrame.Position * Vector3.new(1, 0, 1)).Magnitude < TOWN_DISTANCE
	local level = player:GetAttribute("PlayLevel")
	local wanted: (number | string)? = nil
	if not isHome then
		wanted = "Town"
	elseif type(level) == "number" and LOOKS[level] then
		wanted = level
		local stage = player:GetAttribute("PlayStage")
		if level == 1 and type(stage) == "number" and stage >= 5 then
			wanted = if stage >= 8 then "1 red" else "1 night"
		elseif level == 2 and type(stage) == "number" and stage >= 5 then
			wanted = "2 violet"
		end
	end
	if wanted == current then
		return
	end
	current = wanted
	farSea.Position = Vector3.new(0, -7, if wanted == "Town" then 6000 else 0)
	local look = if wanted then LOOKS[wanted] else nil
	setSky(look)
	setAurora(look ~= nil and look.HasAurora == true)
end

-- Other players' landmarks ----------------------------------------------------------------

local paused: { [Instance]: boolean } = {} -- effects that this script turned off

local function islandOf(item: Instance): string?
	while item.Parent and item.Parent ~= map do
		item = item.Parent
	end
	return if item.Parent == map then item.Name else nil
end

local function show(item: Instance, isMine: boolean)
	if item:IsA("BasePart") or item:IsA("Decal") then -- decals are the painted shade on walls
		-- On the player's own island, low graphics decides.
		if not isMine then
			(item :: any).LocalTransparencyModifier = 1
		elseif not Settings.get("LowGraphics") then
			(item :: any).LocalTransparencyModifier = 0
		end
	elseif item:IsA("ParticleEmitter") or item:IsA("Beam") or item:IsA("Light") then
		if not isMine and (item :: any).Enabled then
			paused[item] = true
			;(item :: any).Enabled = false
		elseif isMine and paused[item] then
			paused[item] = nil
			;(item :: any).Enabled = not Settings.get("LowGraphics")
		end
	elseif item:IsA("SurfaceGui") then
		item.Enabled = isMine
	end
end

local function update(landmark: Instance)
	local isMine = islandOf(landmark) == player:GetAttribute("Island")
	for _, item in landmark:GetDescendants() do
		show(item, isMine)
	end
end

local links: { [Instance]: RBXScriptConnection } = {}
local function add(landmark: Instance)
	if not landmark:IsDescendantOf(Workspace) or links[landmark] then
		return
	end
	-- Its parts load and unload as the player travels.
	links[landmark] = landmark.DescendantAdded:Connect(function(item)
		show(item, islandOf(landmark) == player:GetAttribute("Island"))
	end)
	update(landmark)
end
CollectionService:GetInstanceAddedSignal(TAG):Connect(add)
CollectionService:GetInstanceRemovedSignal(TAG):Connect(function(landmark)
	local link = links[landmark]
	if link then
		link:Disconnect()
		links[landmark] = nil
	end
	for item in paused do
		if not item:IsDescendantOf(game) then
			paused[item] = nil
		end
	end
end)

local function updateAll()
	for _, landmark in CollectionService:GetTagged(TAG) do
		add(landmark)
		update(landmark)
	end
end
player:GetAttributeChangedSignal("Island"):Connect(updateAll)
Settings.onChanged("LowGraphics", function()
	task.defer(updateAll) -- after LowGraphics has shown everything again
end)
updateAll()

task.spawn(function()
	while true do
		task.wait(0.05)
		if aurora and not Settings.get("LowGraphics") and not GuiService.ReducedMotionEnabled then
			moveAurora(os.clock())
		end
	end
end)

while true do
	updateSky()
	task.wait(0.5)
end
