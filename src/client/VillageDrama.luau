--!strict
-- The danger in the higher stages of Ninja Village, by Crisp1237: fires, the red-haired ninja who
-- floats high above the finish (Stages 5 to 7), and the ten shadows all over the stone wall under
-- the red moon (from Stage 8). For show only, on the player's own device. NinjaVillage says when and
-- where. An avatar is about 5.7 studs tall, and the characters here are 10.4 times their scale.

local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local VillageData = require(Shared:WaitForChild("VillageData"))
local VillageSize = require(Shared:WaitForChild("VillageSize"))

local SMOKE_TEXTURE = "rbxasset://textures/particles/smoke_main.dds"
local FIRE, FIRE_CORE = Color3.fromRGB(255, 122, 30), Color3.fromRGB(255, 214, 96)
local SUN_TEXTURE = "rbxasset://sky/sun.jpg" -- a soft glow on black, for light that adds up
local NINJA = { Along = VillageSize.Finish.Along + 14, Up = 112, Scale = 1.6 } -- high in the sky, right above the finish
local SHADOW_SCALE = 1.6
local MOON = { X = 0, Along = 1150, Up = 450, Scale = 26 } -- behind the cliff
local INK = Color3.fromRGB(16, 12, 22)
local MOON_RED, CRATER = Color3.fromRGB(255, 26, 18), Color3.fromRGB(120, 3, 8)
-- The dark spots on the moon: across, up, how wide and how tall, all as a share of the moon.
local CRATERS = { { 0.21, 0.11, 0.29, 0.29 }, { -0.27, 0.14, 0.14, 0.14 }, { 0.015, 0.175, 0.1, 0.1 }, { 0.17, 0.42, 0.12, 0.06 }, { 0.35, 0.25, 0.1, 0.17 }, { -0.2, 0.33, 0.2, 0.14 }, { -0.1, -0.15, 0.22, 0.2 } }
local PALE, RED = Color3.fromRGB(150, 164, 220), Color3.fromRGB(255, 36, 24)

local VillageDrama = {}

type Flame = { Parts: { BasePart }, Sizes: { Vector3 }, At: CFrame, Phase: number }
type Rock = { Part: BasePart, Outline: BasePart, Scale: number }
local flames: { Flame } = {}
local ninja: { Part: BasePart, Outline: BasePart, Rocks: { Rock }, Frame: CFrame, Glow: BasePart }? = nil
local rays: { { Beam: Beam, From: Attachment, To: Attachment, Turn: number, Long: number } } = {}

local function prepare(part: BasePart, name: string)
	part.Name = name
	part.Anchored = true
	part.CanCollide, part.CanQuery, part.CanTouch = false, false, false
	part.CastShadow = false
end

local function clone(model: string, scale: number): BasePart
	local part = (ReplicatedStorage :: any).NinjaVillageModels[model]:Clone() :: BasePart
	prepare(part, model)
	part.Size = VillageData.Models[model].Size * scale
	if string.match(model, "Ink$") then
		(part :: MeshPart).DoubleSided = false -- an outline only shows its inside
	end
	return part
end

-- A glowing model in one colour. The painted picture goes off, because it hides the glow of Neon.
local function light(part: BasePart, color: Color3)
	local paint = part:FindFirstChildOfClass("SurfaceAppearance")
	if paint then
		paint:Destroy()
	end
	part.Material = Enum.Material.Neon
	part.Color = color
end

-- Where a model has to be to stand on this place.
local function stand(model: string, scale: number, at: CFrame): CFrame
	return at * CFrame.new(VillageData.Models[model].Middle * scale) * CFrame.Angles(0, math.pi, 0)
end

local function disc(wide: number, at: CFrame, color: Color3): BasePart
	local part = Instance.new("Part")
	part.Shape = Enum.PartType.Cylinder
	prepare(part, "MoonLight")
	part.Material = Enum.Material.Neon
	part.Color = color
	part.Size = Vector3.new(1, wide, wide)
	part.CFrame = at * CFrame.Angles(0, math.pi / 2, 0)
	return part
end

-- A soft patch of light that always faces the camera. turn is how far it is turned, for long rays.
local function glow(part: BasePart, long: number, wide: number, turn: number, color: Color3, strength: number, back: number): (Beam, Attachment, Attachment)
	local from, to = Instance.new("Attachment"), Instance.new("Attachment")
	local way = Vector3.new(math.cos(turn), math.sin(turn), 0) * long / 2
	from.Position, to.Position = way + Vector3.new(0, 0, back), -way + Vector3.new(0, 0, back)
	from.Parent, to.Parent = part, part
	local beam = Instance.new("Beam")
	beam.Name = "Glow"
	beam.Texture = SUN_TEXTURE
	beam.TextureMode = Enum.TextureMode.Stretch
	beam.TextureSpeed = 0
	beam.Attachment0, beam.Attachment1 = from, to
	beam.CurveSize0, beam.CurveSize1 = 0, 0
	beam.Segments = 1
	beam.Width0, beam.Width1 = wide, wide
	beam.FaceCamera = true
	beam.LightEmission, beam.LightInfluence = 1, 0
	beam.Color = ColorSequence.new(color)
	beam.Transparency = NumberSequence.new(1 - strength)
	beam.Parent = part
	return beam, from, to
end

local function holder(at: CFrame): BasePart
	local part = Instance.new("Part")
	prepare(part, "GlowHolder")
	part.Transparency = 1
	part.Size = Vector3.one
	part.CFrame = at
	return part
end

-- Client/BoneDunes uses these for its moon.
VillageDrama.light, VillageDrama.glow, VillageDrama.holder = light, glow, holder

function VillageDrama.clear()
	table.clear(flames)
	table.clear(rays)
	ninja = nil
end

-- A fire of two flames inside each other, with smoke above it.
function VillageDrama.addFire(folder: Instance, at: CFrame, scale: number, hasSmoke: boolean, hasLight: boolean, hasOutline: boolean)
	local flame: Flame = { Parts = {}, Sizes = {}, At = at, Phase = #flames * 1.7 }
	for _, model in if hasOutline then { "FlameOut", "FlameIn", "FlameOutInk" } else { "FlameOut", "FlameIn" } do
		local part = clone(model, scale)
		if model ~= "FlameOutInk" then
			light(part, if model == "FlameOut" then FIRE else FIRE_CORE)
			part.Transparency = if model == "FlameOut" then 0.35 else 0 -- the yellow one shines through
		end
		part.CFrame = stand(model, scale, at)
		part.Parent = folder
		table.insert(flame.Parts, part)
		table.insert(flame.Sizes, part.Size)
	end
	if hasSmoke then
		local smoke = Instance.new("ParticleEmitter")
		smoke.Name = "Tail"
		smoke.Texture = SMOKE_TEXTURE
		smoke.Color = ColorSequence.new(Color3.fromRGB(70, 54, 66), Color3.fromRGB(26, 22, 34))
		smoke.LightInfluence = 0.2
		smoke.Lifetime = NumberRange.new(5, 7)
		smoke.Rate = 2.2
		smoke.Speed = NumberRange.new(7, 10)
		smoke.SpreadAngle = Vector2.new(9, 9)
		smoke.Acceleration = Vector3.new(1.5, 0.6, 0)
		smoke.Rotation = NumberRange.new(0, 360)
		smoke.RotSpeed = NumberRange.new(-14, 14)
		smoke.Size = NumberSequence.new(4 * scale, 13 * scale)
		smoke.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.12, 0.35), NumberSequenceKeypoint.new(0.6, 0.6), NumberSequenceKeypoint.new(1, 1) })
		smoke.Parent = flame.Parts[1]
	end
	if hasLight then
		local light = Instance.new("PointLight")
		light.Color = FIRE
		light.Brightness = 2.4
		light.Range = 34
		light.Shadows = false
		light.Parent = flame.Parts[1]
	end
	table.insert(flames, flame)
end

-- frame is the middle of the front edge of the start, looking along the course.
function VillageDrama.addNinja(folder: Instance, frame: CFrame)
	local part = clone("RedNinja", NINJA.Scale)
	local lamp = Instance.new("Attachment")
	lamp.Position = Vector3.new(0, 2, -7) -- the model was turned half around, so this is in front
	lamp.Parent = part
	local light = Instance.new("PointLight")
	light.Color = Color3.fromRGB(255, 226, 206)
	light.Brightness = 3
	light.Range = 26
	light.Shadows = false
	light.Parent = lamp
	part.Parent = folder
	local outline = clone("RedNinjaInk", NINJA.Scale)
	outline.Parent = folder
	-- Soft light right behind him, so his shape shows against the dark sky.
	local back = holder(frame)
	glow(back, NINJA.Scale * 30, NINJA.Scale * 30, 0, PALE, 0.45, 0)
	back.Parent = folder
	local rocks: { Rock } = {}
	for index = 1, 7 do
		local scale = 0.4 + index % 3 * 0.28
		local rock = { Part = clone("Boulder", scale), Outline = clone("BoulderInk", scale), Scale = scale }
		rock.Part.Parent, rock.Outline.Parent = folder, folder
		table.insert(rocks, rock)
	end
	ninja = { Part = part, Outline = outline, Rocks = rocks, Frame = frame, Glow = back }
end

-- frame is the same as above, already turned around. place turns a spot of the scenery into a CFrame.
function VillageDrama.addShadows(folder: Instance, place: (x: number, along: number, up: number) -> CFrame)
	for index, spot in VillageData.Shadows do
		for _, model in { `Shadow{index}`, `Shadow{index}Ink` } do
			local part = clone(model, SHADOW_SCALE)
			part.CFrame = stand(model, SHADOW_SCALE, place(spot.X, spot.Y, spot.Z))
			part.Parent = folder
		end
		-- A soft red light behind each one, so its shape shows against the dark rock.
		local shine = holder(place(spot.X, spot.Y + 2.5, spot.Z + 5.5 * SHADOW_SCALE))
		glow(shine, 21 * SHADOW_SCALE, 21 * SHADOW_SCALE, 0, RED, 0.8, 0)
		shine.Parent = folder
	end
	local at = place(MOON.X, MOON.Along, MOON.Up)
	local wide = MOON.Scale * 20
	-- The comic outline: a dark ring behind the moon.
	local ring = disc(wide * 1.03, at * CFrame.new(0, 0, 3), INK)
	ring.Material = Enum.Material.SmoothPlastic
	ring.Parent = folder
	local face = clone("Moon", MOON.Scale)
	light(face, MOON_RED)
	-- Flat, so the dark spots can lie on it. It has one colour, so nobody sees that.
	face.Size = Vector3.new(wide, wide, 1)
	face.CFrame = at * CFrame.new(0, 0, 5) * CFrame.Angles(0, math.pi, 0)
	face.Parent = folder
	for _, crater in CRATERS do
		local spot = disc(1, at * CFrame.new(crater[1] * wide, crater[2] * wide, 18), CRATER)
		spot.Size = Vector3.new(1, crater[4] * wide, crater[3] * wide)
		spot.Parent = folder
	end
	-- Red light that shines out from behind it: a wide soft glow, a brighter one close to the edge, and
	-- long soft rays that turn slowly and get stronger and weaker.
	local back = holder(at)
	glow(back, wide * 4.2, wide * 4.2, 0, RED, 0.55, 40)
	glow(back, wide * 2.3, wide * 2.3, 0, RED, 0.85, 30)
	for index = 1, 9 do
		local long = wide * (2.7 + index * 7 % 5 * 0.32)
		local turn = math.pi * (index + 0.35 * math.sin(index * 2.4)) / 9
		local beam, from, to = glow(back, long, wide * (0.2 + index * 3 % 4 * 0.06), turn, RED, 0.4, 34)
		table.insert(rays, { Beam = beam, From = from, To = to, Turn = turn, Long = long })
	end
	for _, beam in back:GetChildren() do
		if beam:IsA("Beam") then
			beam.ZOffset = -300 -- drawn behind the moon, also where the light leans forward
		end
	end
	back.Parent = folder
end

RunService.RenderStepped:Connect(function(deltaTime)
	local isCalm = GuiService.ReducedMotionEnabled
	local now = if isCalm then 0 else os.clock()
	for _, flame in flames do
		for index, part in flame.Parts do
			local step = if index == 3 then 1 else index -- the outline moves with its flame
			local beat = now * (7 + step) + flame.Phase + step
			local size = flame.Sizes[index]
			local tall = 1 + 0.16 * math.sin(beat) + 0.09 * math.sin(beat * 1.7)
			local wide = 1 + 0.07 * math.sin(beat * 1.3 + 1)
			part.Size = size * Vector3.new(wide, tall, wide)
			part.CFrame = flame.At * CFrame.new(0, size.Y * tall / 2, 0) * CFrame.Angles(0, 0.25 * math.sin(beat * 0.4), 0.07 * math.sin(beat * 0.8))
		end
	end

	local him = ninja
	local character = Players.LocalPlayer.Character
	local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
	local camera = Workspace.CurrentCamera
	if him and root and camera then
		-- He stays above the finish, floats up and down slowly, and always looks down at the player.
		local spot = him.Frame * Vector3.new(0, NINJA.Up, -NINJA.Along)
		local at = spot + Vector3.new(0, math.sin(now * 0.9) * 0.9, 0)
		local flat = CFrame.lookAt(at, Vector3.new(root.Position.X, at.Y, math.max(root.Position.Z, at.Z + 4)))
		local down = math.atan2(at.Y - root.Position.Y, ((root.Position - at) * Vector3.new(1, 0, 1)).Magnitude)
		local pose = flat * CFrame.Angles(-math.min(down, 0.5), 0, 0)
		local feet = pose * CFrame.new(0, -NINJA.Scale * 5.5, 0) * CFrame.Angles(0, math.pi, 0)
		him.Part.CFrame = stand("RedNinja", NINJA.Scale, feet)
		him.Outline.CFrame = stand("RedNinjaInk", NINJA.Scale, feet)
		him.Glow.CFrame = CFrame.lookAt(at + (at - camera.CFrame.Position).Unit * 8, camera.CFrame.Position)
		for index, rock in him.Rocks do
			local turn = index * 0.898 + now * 0.25
			local reach = NINJA.Scale * (7 + index % 3 * 1.8)
			local place = CFrame.new(at + Vector3.new(math.cos(turn) * reach, -NINJA.Scale * 5 + index % 4 * 1.7 + math.sin(now + index) * 0.4, math.sin(turn) * reach)) * CFrame.Angles(now * 0.2 + index, now * 0.15 + index * 2, 0)
			rock.Part.CFrame = stand("Boulder", rock.Scale, place)
			rock.Outline.CFrame = stand("BoulderInk", rock.Scale, place)
		end
	end

	for index, ray in rays do
		local turn = ray.Turn + now * 0.012
		local way = Vector3.new(math.cos(turn), math.sin(turn), 0) * ray.Long / 2 * (1 + 0.08 * math.sin(now * 0.5 + index * 1.9))
		ray.From.Position, ray.To.Position = way + Vector3.new(0, 0, 34), -way + Vector3.new(0, 0, 34)
		ray.Beam.Transparency = NumberSequence.new(0.6 + 0.2 * math.sin(now * 0.37 + index * 2.3))
	end
end)

return VillageDrama
