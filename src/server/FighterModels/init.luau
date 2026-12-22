--!strict
-- Builds the heroes. Designs says what each one looks like, Effects adds the magic that comes
-- with its rarity, and a modifier changes its whole look.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Fighters = require(ReplicatedStorage.Shared.Fighters)
local Designs = require(script.Designs)
local Effects = require(script.Effects)
local Kit = require(script.Kit)
local buildMystery = require(script.Mystery)
local WorldHeroes1 = require(script.WorldHeroes1)
local WorldHeroes2 = require(script.WorldHeroes2)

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
	Shadow = { Material = Enum.Material.Plastic, Color = Color3.fromRGB(15, 10, 25), Blend = 0.85, Texture = SMOKE, Particles = Color3.fromRGB(45, 25, 70), Speed = 1.5 },
	Golden = { Material = Enum.Material.Foil, Color = Color3.fromRGB(255, 200, 40), Blend = 0.9, Texture = SPARKLE, Particles = Color3.fromRGB(255, 235, 140), Speed = 1 },
	Storm = { Material = Enum.Material.Foil, Color = Color3.fromRGB(90, 150, 255), Blend = 0.6, Texture = SPARKLE, Particles = Color3.fromRGB(255, 255, 120), Speed = 7 },
	Cosmic = { Material = Enum.Material.Foil, Color = Color3.fromRGB(95, 30, 150), Blend = 0.75, Texture = SPARKLE, Particles = Color3.fromRGB(230, 200, 255), Speed = 0.6, Glow = true },
}

local rank: { [string]: number } = {}
for index, rarity in Config.Rarities do
	rank[rarity.Name] = index
end

local FighterModels = {}

local function addLook(model: Model, body: BasePart, look: Look)
	for _, part in model:GetChildren() do
		-- Eyes keep their colours, so the hero is still easy to recognise.
		if part:IsA("BasePart") and part.Name ~= "Face" then
			if part.Material ~= Enum.Material.Neon then
				part.Material = look.Material
			end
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

local function weldTogether(model: Model, body: BasePart)
	for _, part in model:GetChildren() do
		if part:IsA("BasePart") and part ~= body then
			local weld = Instance.new("WeldConstraint")
			weld.Part0 = body
			weld.Part1 = part
			weld.Parent = part
		end
	end
end

-- The same hooded figure for every hero, for the stand and for carrying. Nothing about it
-- says who is inside, because players can read everything the server sends them.
function FighterModels.createMystery(anchored: boolean): Model
	local model = Instance.new("Model")
	model.Name = "MysteryHero"
	buildMystery(Kit.new(model, anchored), function()
		return model.PrimaryPart :: BasePart
	end)
	if not anchored then
		weldTogether(model, model.PrimaryPart :: BasePart)
	end
	return model
end

-- anchored = true for a stand or a house, false for one being carried.
function FighterModels.create(fighter: Fighters.Fighter, anchored: boolean, modifier: string?): Model
	local model = Instance.new("Model")
	model.Name = fighter.Id

	local design = Designs[fighter.Id] or WorldHeroes1[fighter.Id] or WorldHeroes2[fighter.Id]
	if not design then
		warn(`{fighter.Id} has no design yet`)
		design = Designs.RookieNinja
	end
	design(Kit.new(model, anchored), fighter.MainColor, fighter.AccentColor)
	local body = model.PrimaryPart :: BasePart
	Effects.add(body, fighter.Id, fighter.MainColor, fighter.AccentColor, rank[fighter.Rarity] or 1)

	local look = modifier and LOOKS[modifier]
	if look then
		addLook(model, body, look)
	end

	if not anchored then
		weldTogether(model, body)
	end

	return model
end

return FighterModels
