--!strict
-- What a giant's beam does to a player in World 2, by Crisp1237: they char black with a red-hot edge, and
-- fall apart into ash that the wind carries off, from the side the beam came from to the other. Their heroes
-- go with them. For show only: Shared/Simulation/GiantBeams decides who is hit and holds them still, and
-- CarryService sends them home when it is over.
--
-- BeamHit on the Humanoid is the only thing this needs. If the server says that it was no hit after all, it
-- goes back to 0, and everything is put back.

local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local SoundService = game:GetService("SoundService")
local Workspace = game:GetService("Workspace")

local Settings = require(script.Parent:WaitForChild("Settings"))
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Sounds = require(Shared:WaitForChild("Sounds"))
local GiantBeams = require(Shared:WaitForChild("Simulation"):WaitForChild("GiantBeams"))

local CHAR = 0.16 -- seconds until they are black
local GOES_FROM, GOES_TO = 0.2, 1.05 -- when the first and the last piece of them turns to ash
local FADES = 0.14 -- seconds that each piece takes
local FLAKES, FLAKES_LOW = 90, 32 -- for one player
local LIFE = NumberRange.new(0.7, 1.25) -- seconds that a flake flies
local WIND = Vector3.new(0, 5, 3.5) -- studs per second, and to the side that the beam pushes
local ACROSS = 9
local HOT, EMBER = Color3.fromRGB(255, 236, 220), Color3.fromRGB(255, 52, 24)
local ASHES = { Color3.fromRGB(38, 32, 40), Color3.fromRGB(70, 62, 72), Color3.fromRGB(116, 108, 116), Color3.fromRGB(20, 16, 24) }
local SEEN_FROM = 260 -- studs

local player = Players.LocalPlayer
local folder = Instance.new("Folder")
folder.Name = "BeamDust"
folder.Parent = Workspace

type Piece = { Part: BasePart, At: number, HasGone: boolean }
type Dust = {
	Hit: number,
	Pieces: { Piece },
	Glow: Highlight,
	Light: Part,
	Lamp: PointLight,
	Ring: Part,
	Way: number,
	Each: number, -- flakes for each stud of a piece
}
type Flake = { Part: Part, At: Vector3, Speed: Vector3, Spin: Vector3, Size: Vector3, Start: number, Life: number, Color: Color3 }
local dusts: { [Humanoid]: Dust } = {}
local flakes: { Flake } = {}
local spare: { Part } = {}

local function create(name: string, shape: Enum.PartType, material: Enum.Material, color: Color3): Part
	local part = Instance.new("Part")
	part.Name = name
	part.Shape = shape
	part.Anchored = true
	part.CanCollide, part.CanQuery, part.CanTouch, part.CastShadow = false, false, false, false
	part.Material = material
	part.Color = color
	return part
end

-- The same crack that a bone makes when it breaks, but deep and slow: a body that falls apart.
local function createSound(name: string, speed: number, share: number): AudioPlayer
	local sound = Instance.new("AudioPlayer")
	sound.Name = name
	sound.Asset = Sounds.List[name].Asset
	sound.Volume = Sounds.List[name].Volume * share
	sound.PlaybackSpeed = speed
	local wire = Instance.new("Wire")
	wire.SourceInstance = sound
	wire.TargetInstance = SoundService:WaitForChild("EffectsOutput")
	wire.Parent = sound
	sound.Parent = script
	return sound
end
local crumble, blow = createSound("BoneCrack2", 0.7, 0.8), createSound("FallSand", 0.8, 0.8)
local CRUMBLE_START = 0.1 -- seconds to skip: the recording starts with silence

local function throwFlake(from: BasePart, way: number)
	local part = table.remove(spare) or create("Flake", Enum.PartType.Block, Enum.Material.Neon, EMBER)
	local size = from.Size
	local spot = from.CFrame * Vector3.new((math.random() - 0.5) * size.X, (math.random() - 0.5) * size.Y, (math.random() - 0.5) * size.Z)
	local wide = 0.16 + math.random() * 0.34
	local flake: Flake = {
		Part = part,
		At = spot,
		Speed = Vector3.new(way * ACROSS * (0.5 + math.random()), WIND.Y * (0.1 + math.random() * 1.3), (math.random() - 0.5) * 2 * WIND.Z),
		Spin = Vector3.new(math.random() * 9 - 4.5, math.random() * 9 - 4.5, math.random() * 9 - 4.5),
		Size = Vector3.new(wide, wide * (0.6 + math.random() * 0.7), 0.07),
		Start = os.clock(),
		Life = LIFE.Min + math.random() * (LIFE.Max - LIFE.Min),
		Color = ASHES[math.random(#ASHES)],
	}
	part.Material, part.Color = Enum.Material.Neon, EMBER
	part.Size = flake.Size
	part.CFrame = CFrame.new(spot)
	part.Parent = folder
	table.insert(flakes, flake)
end

-- Flakes leave quickly, slow down, and rise with the wind. They glow at first and cool down to grey.
local function moveFlakes()
	local now = os.clock()
	for index = #flakes, 1, -1 do
		local flake = flakes[index]
		local age = now - flake.Start
		local share = age / flake.Life
		if share >= 1 then
			flake.Part.Parent = nil
			table.insert(spare, flake.Part)
			flakes[index] = flakes[#flakes]
			table.remove(flakes)
			continue
		end
		local far = (1 - math.exp(-2.2 * age)) / 2.2 * 1.8 -- with drag
		local sway = math.sin(age * 5 + flake.Spin.X) * 0.35 * age
		flake.Part.CFrame = CFrame.new(flake.At + flake.Speed * far + Vector3.new(0, 2.4 * age * age, sway)) * CFrame.Angles(flake.Spin.X * age, flake.Spin.Y * age, flake.Spin.Z * age)
		flake.Part.Size = flake.Size * (1 - share * share * 0.92)
		if share > 0.22 and flake.Part.Material == Enum.Material.Neon then
			flake.Part.Material = Enum.Material.SmoothPlastic
		end
		flake.Part.Color = EMBER:Lerp(flake.Color, math.min(share / 0.35, 1))
	end
end

local function begin(character: Model, humanoid: Humanoid, root: BasePart, hit: number, isMe: boolean): Dust
	local side = root:GetAttribute("ShurikenWay")
	local way = if type(side) == "number" and side ~= 0 then side else 1
	local pieces: { Piece } = {}
	local low, high, volume = math.huge, -math.huge, 0
	for _, part in character:GetDescendants() do
		if part:IsA("BasePart") and part.Transparency < 1 then
			-- From the side of the beam to the other, and from the top to the feet.
			local offset = part.Position - root.Position
			local at = offset.X * way * 0.8 - offset.Y * 0.45
			low, high = math.min(low, at), math.max(high, at)
			volume += part.Size.Magnitude
			table.insert(pieces, { Part = part, At = at, HasGone = false })
		end
	end
	for _, piece in pieces do
		piece.At = GOES_FROM + (GOES_TO - GOES_FROM - FADES) * (piece.At - low) / math.max(high - low, 0.1)
	end

	local glow = Instance.new("Highlight")
	glow.Name = "Body"
	glow.FillColor = HOT
	glow.OutlineColor = EMBER
	glow.FillTransparency, glow.OutlineTransparency = 1, 1
	glow.DepthMode = Enum.HighlightDepthMode.Occluded
	glow.Adornee = character
	glow.Parent = folder

	local light = create("Light", Enum.PartType.Ball, Enum.Material.Neon, HOT)
	light.CFrame = CFrame.new(root.Position)
	light.Size = Vector3.one * 0.1
	local lamp = Instance.new("PointLight")
	lamp.Color, lamp.Range, lamp.Brightness = EMBER, 26, 0
	lamp.Parent = light
	light.Parent = folder

	local ring = create("Contact", Enum.PartType.Cylinder, Enum.Material.Neon, EMBER)
	local sees = RaycastParams.new()
	sees.FilterDescendantsInstances = { character }
	sees.RespectCanCollide = true
	local floor = Workspace:Raycast(root.Position, Vector3.new(0, -5, 0), sees)
	if floor then
		ring.CFrame = CFrame.lookAlong(floor.Position + floor.Normal * 0.05, floor.Normal) * CFrame.Angles(0, math.pi / 2, 0)
		ring.Size = Vector3.new(0.08, 0.1, 0.1)
		ring.Parent = folder
	end

	if isMe then
		crumble.TimePosition = CRUMBLE_START
		crumble:Play()
		blow.TimePosition = 0
		blow:Play()
	end
	local most = if Settings.get("LowGraphics") then FLAKES_LOW else FLAKES
	return { Hit = hit, Pieces = pieces, Glow = glow, Light = light, Lamp = lamp, Ring = ring, Way = way, Each = most / math.max(volume, 1) }
end

local function finish(humanoid: Humanoid, dust: Dust)
	for _, piece in dust.Pieces do
		piece.Part.LocalTransparencyModifier = 0
	end
	dust.Glow:Destroy()
	dust.Light:Destroy()
	dust.Ring:Destroy()
	dusts[humanoid] = nil
end

local function draw(dust: Dust, age: number)
	local isCalm = GuiService.ReducedMotionEnabled
	-- White-hot at once, then black.
	local black = math.clamp((age - 0.04) / CHAR, 0, 1)
	dust.Glow.FillColor = HOT:Lerp(ASHES[4], black)
	dust.Glow.FillTransparency = if isCalm then 0.35 else 0.06
	dust.Glow.OutlineTransparency = math.clamp((age - GOES_TO + 0.2) / 0.3, 0, 1)

	local flash = 1 - math.clamp(age / 0.22, 0, 1)
	dust.Light.Size = Vector3.one * math.max((if isCalm then 0 else 5.5) * flash, 0.1)
	dust.Light.Transparency = 0.25 + 0.75 * (1 - flash)
	dust.Lamp.Brightness = 7 * (1 - math.clamp(age / 0.7, 0, 1))

	local open = 1 - (1 - math.clamp(age / 0.3, 0, 1)) ^ 3
	dust.Ring.Size = Vector3.new(0.08, 1 + 5.5 * open, 1 + 5.5 * open)
	dust.Ring.Color = EMBER:Lerp(ASHES[4], math.clamp(age / 0.6, 0, 1))
	dust.Ring.Transparency = 0.15 + 0.85 * math.clamp((age - 0.7) / 0.6, 0, 1)

	for _, piece in dust.Pieces do
		local part = piece.Part
		if age >= piece.At and not piece.HasGone then
			piece.HasGone = true
			local count = part.Size.Magnitude * dust.Each
			for _ = 1, math.floor(count) + (if math.random() < count % 1 then 1 else 0) do
				throwFlake(part, dust.Way)
			end
		end
		part.LocalTransparencyModifier = math.clamp((age - piece.At) / FADES, 0, 1)
	end
end

-- After everything else that changes how see-through a character is, such as the camera.
RunService:BindToRenderStep("BeamDust", Enum.RenderPriority.Last.Value, function()
	local camera = Workspace.CurrentCamera
	local seen: { [Humanoid]: boolean } = {}
	for _, other in Players:GetPlayers() do
		local character = other.Character
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		local root = character and character:FindFirstChild("HumanoidRootPart")
		if not character or not humanoid or not root or not root:IsA("BasePart") then
			continue
		end
		local hit = GiantBeams.getHit(humanoid)
		local dust = dusts[humanoid]
		if dust and dust.Hit ~= hit then
			finish(humanoid, dust)
			dust = nil
		end
		if hit > 0 and (other == player or (camera.CFrame.Position - root.Position).Magnitude < SEEN_FROM) then
			local mine = dust or begin(character, humanoid, root, hit, other == player)
			dusts[humanoid] = mine
			draw(mine, math.max(time() - hit, 0))
		end
		seen[humanoid] = true
	end
	for humanoid, dust in dusts do
		if not seen[humanoid] then
			finish(humanoid, dust) -- they left
		end
	end
	moveFlakes()
end)
