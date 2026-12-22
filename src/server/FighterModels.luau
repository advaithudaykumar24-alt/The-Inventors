--!strict
-- Builds simple fighters out of blocks. The class decides their gear, the rarity how fancy
-- they are, and a modifier changes their whole look. Replace with real models later.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Fighters = require(ReplicatedStorage.Shared.Fighters)

type Look = {
	Material: Enum.Material,
	Color: Color3,
	Blend: number, -- how much of the fighter's own colour is replaced, from 0 to 1
	Texture: string,
	Particles: Color3,
	Speed: number,
	Glow: boolean?,
}

local SPARKLE = "rbxasset://textures/particles/sparkles_main.dds"
local SMOKE = "rbxasset://textures/particles/smoke_main.dds"
local FIRE = "rbxasset://textures/particles/fire_main.dds"

local LOOKS: { [string]: Look } = {
	Frozen = { Material = Enum.Material.Ice, Color = Color3.fromRGB(160, 225, 255), Blend = 0.7, Texture = SMOKE, Particles = Color3.fromRGB(220, 245, 255), Speed = 0.5 },
	Blazing = { Material = Enum.Material.CrackedLava, Color = Color3.fromRGB(255, 130, 60), Blend = 1, Texture = FIRE, Particles = Color3.fromRGB(255, 150, 50), Speed = 3 },
	Shadow = { Material = Enum.Material.SmoothPlastic, Color = Color3.fromRGB(15, 10, 25), Blend = 0.85, Texture = SMOKE, Particles = Color3.fromRGB(45, 25, 70), Speed = 1.5 },
	Golden = { Material = Enum.Material.Foil, Color = Color3.fromRGB(255, 200, 40), Blend = 0.9, Texture = SPARKLE, Particles = Color3.fromRGB(255, 235, 140), Speed = 1 },
	Storm = { Material = Enum.Material.Neon, Color = Color3.fromRGB(90, 150, 255), Blend = 0.6, Texture = SPARKLE, Particles = Color3.fromRGB(255, 255, 120), Speed = 7 },
	Cosmic = { Material = Enum.Material.Neon, Color = Color3.fromRGB(95, 30, 150), Blend = 0.75, Texture = SPARKLE, Particles = Color3.fromRGB(230, 200, 255), Speed = 0.6, Glow = true },
}

local rank: { [string]: number } = {}
for index, rarity in Config.Rarities do
	rank[rarity.Name] = index
end

local FighterModels = {}

local function addLook(model: Model, body: BasePart, look: Look)
	for _, part in model:GetChildren() do
		if part:IsA("BasePart") then
			part.Material = look.Material
			part.Color = part.Color:Lerp(look.Color, look.Blend)
		end
	end

	local emitter = Instance.new("ParticleEmitter")
	emitter.Name = "ModifierEffect"
	emitter.Texture = look.Texture
	emitter.Color = ColorSequence.new(look.Particles)
	emitter.Size = NumberSequence.new(0.7, 0)
	emitter.Transparency = NumberSequence.new(0.3, 1)
	emitter.LightEmission = if look.Texture == SMOKE then 0 else 0.7
	emitter.Lifetime = NumberRange.new(0.8, 1.4)
	emitter.Speed = NumberRange.new(look.Speed)
	emitter.SpreadAngle = Vector2.new(180, 180)
	emitter.Rate = 7 -- kept low for phones, where a house can hold twenty of these
	emitter.Parent = body

	if look.Glow then
		local light = Instance.new("PointLight")
		light.Color = look.Particles
		light.Range = 7
		light.Parent = body
	end
end

-- anchored = true for a stand or a house, false for one being carried.
function FighterModels.create(fighter: Fighters.Fighter, anchored: boolean, modifier: string?): Model
	local model = Instance.new("Model")
	model.Name = fighter.Id

	local function addPart(name: string, size: Vector3, offset: Vector3 | CFrame, color: Color3, material: Enum.Material?): Part
		local part = Instance.new("Part")
		part.Name = name
		part.Size = size
		part.CFrame = if typeof(offset) == "CFrame" then offset else CFrame.new(offset)
		part.Color = color
		part.Material = material or Enum.Material.SmoothPlastic
		part.TopSurface = Enum.SurfaceType.Smooth
		part.BottomSurface = Enum.SurfaceType.Smooth
		part.Anchored = anchored
		part.CanCollide = false
		part.CanTouch = false
		part.CanQuery = false
		part.Massless = true
		part.Parent = model
		return part
	end

	local main, accent = fighter.MainColor, fighter.AccentColor
	local steel = Color3.fromRGB(205, 215, 230)
	local neon = Enum.Material.Neon
	local isRobot = fighter.Class == "Robot"

	local body = addPart("Body", Vector3.new(2, 2, 1), Vector3.zero, main)
	addPart("FighterHead", Vector3.new(1.2, 1.2, 1.2), Vector3.new(0, 1.6, 0), if isRobot then steel else Color3.fromRGB(255, 210, 170))
	addPart("Belt", Vector3.new(2.1, 0.3, 1.1), Vector3.new(0, -0.7, 0), accent)
	addPart("LegL", Vector3.new(0.9, 2, 0.9), Vector3.new(-0.5, -2, 0), main)
	addPart("LegR", Vector3.new(0.9, 2, 0.9), Vector3.new(0.5, -2, 0), main)
	model.PrimaryPart = body

	-- Fighters face -Z, so gear on the back is at +Z.
	if fighter.Class == "Ninja" then
		addPart("Headband", Vector3.new(1.3, 0.3, 1.3), Vector3.new(0, 1.85, 0), accent)
		addPart("Mask", Vector3.new(1.25, 0.5, 1.25), Vector3.new(0, 1.25, 0), main)
		addPart("Knot", Vector3.new(0.3, 0.9, 0.15), CFrame.new(0.2, 1.5, 0.75) * CFrame.Angles(0.4, 0, 0.3), accent)
	elseif fighter.Class == "Swordsman" then
		addPart("Hair", Vector3.new(1.3, 0.45, 1.3), Vector3.new(0, 2.15, 0), accent)
		addPart("Blade", Vector3.new(0.25, 3.2, 0.12), CFrame.new(0, 0.1, 0.65) * CFrame.Angles(0, 0, 0.7), steel)
		addPart("Hilt", Vector3.new(0.7, 0.2, 0.3), CFrame.new(1.05, 1.32, 0.65) * CFrame.Angles(0, 0, 0.7), accent)
	elseif fighter.Class == "Sorcerer" then
		addPart("HatBrim", Vector3.new(2, 0.2, 2), Vector3.new(0, 2.2, 0), accent)
		addPart("HatMiddle", Vector3.new(1.2, 0.6, 1.2), Vector3.new(0, 2.6, 0), main)
		addPart("HatTip", Vector3.new(0.6, 0.6, 0.6), Vector3.new(0, 3.2, 0), main)
		addPart("Robe", Vector3.new(2.05, 1.3, 1.1), Vector3.new(0, -1.5, 0), main)
	elseif isRobot then
		addPart("Visor", Vector3.new(1, 0.3, 0.2), Vector3.new(0, 1.7, -0.55), accent, neon)
		addPart("Antenna", Vector3.new(0.12, 0.8, 0.12), Vector3.new(0, 2.6, 0), steel)
		addPart("AntennaTip", Vector3.new(0.3, 0.3, 0.3), Vector3.new(0, 3.05, 0), accent, neon)
		addPart("Core", Vector3.new(0.6, 0.6, 0.15), Vector3.new(0, 0.2, -0.5), accent, neon)
	end

	local fancy = rank[fighter.Rarity] or 1
	if fancy >= 2 then
		addPart("Emblem", Vector3.new(0.5, 0.5, 0.12), CFrame.new(0, 0.4, -0.52) * CFrame.Angles(0, 0, math.pi / 4), accent)
	end
	if fancy >= 3 then
		addPart("ShoulderL", Vector3.new(0.6, 0.4, 1.2), Vector3.new(-1, 0.95, 0), accent)
		addPart("ShoulderR", Vector3.new(0.6, 0.4, 1.2), Vector3.new(1, 0.95, 0), accent)
	end
	if fancy >= 4 then
		addPart("Cape", Vector3.new(1.8, 2.8, 0.12), CFrame.new(0, -0.5, 0.85) * CFrame.Angles(-0.15, 0, 0), accent)
	end
	if fancy >= 5 then
		for index = 0, 5 do
			local turn = CFrame.Angles(0, 0, index * math.pi / 3)
			addPart("Halo", Vector3.new(0.75, 0.15, 0.15), CFrame.new(0, 1.7, 1.05) * turn * CFrame.new(0, 1.1, 0), accent, neon)
		end
	end

	local look = modifier and LOOKS[modifier]
	if look then
		addLook(model, body, look)
	end

	for _, part in model:GetChildren() do
		if part:IsA("BasePart") and part ~= body then
			local weld = Instance.new("WeldConstraint")
			weld.Part0 = body
			weld.Part1 = part
			weld.Parent = part
		end
	end

	return model
end

return FighterModels
