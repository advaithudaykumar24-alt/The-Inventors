--!strict
-- Hands out copies of the heroes. What they look like is up to the models in Workspace.HeroModels,
-- which people edit by hand. Templates gets those ready, and a modifier changes the whole look.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Fighters = require(ReplicatedStorage.Shared.Fighters)
local Blueprints = require(script.Blueprints)
local Crest = require(script.Crest)
local Templates = require(script.Templates)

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

-- How much of a painted hero shows through its modifier. Faces show a little more.
local COAT, FACE_COAT = 0.35, 0.45

local FighterModels = {}

-- The picture on a mesh hides the colour and material of the part. So a painted part gets a coat: a
-- slightly bigger, see-through copy without the picture. With a transparency of 0 it only loses its
-- picture. Does nothing for other parts.
function FighterModels.addCoat(part: BasePart, material: Enum.Material, color: Color3, transparency: number)
	if not part:IsA("MeshPart") then
		return
	end
	local picture = part:FindFirstChildOfClass("SurfaceAppearance")
	if part.TextureID == "" and not picture then
		return
	end
	if transparency <= 0 then
		part.TextureID = ""
		if picture then
			picture:Destroy()
		end
		part.Material = material
		part.Color = color
		return
	end
	local coat = part:Clone() -- with its tags and attributes, so it moves along in HeroIdle
	local bones = 0
	for _, item in coat:GetDescendants() do
		if item:IsA("Bone") then
			bones += 1
		else
			item:Destroy() -- also the effects in the bones, which the hero already has
		end
	end
	coat.TextureID = ""
	if bones > 0 then
		-- The bones have to grow with the mesh, and only a model does that.
		local model = Instance.new("Model")
		coat.Parent = model
		model:ScaleTo(1.03)
		if part.Parent then
			part.Parent:SetAttribute("Bones", (part.Parent:GetAttribute("Bones") :: number? or 0) + bones)
		end
	else
		coat.Size = part.Size * 1.03
	end
	coat.Material = material
	coat.Color = color
	coat.Transparency = transparency
	coat.CastShadow = false
	if string.find(part.Name, "Leg") then
		-- A bigger copy would sink below the top of the feet, so it goes up a little.
		local up = CFrame.new(0, part.Size.Y * 0.015 + 0.012, 0)
		coat.CFrame *= up
		local offset = part:GetAttribute("Offset") :: CFrame?
		if offset then
			coat:SetAttribute("Offset", offset * up)
		end
	end
	coat.Parent = part.Parent
end

local function addLook(model: Model, body: BasePart, look: Look)
	for _, part in model:GetChildren() do
		-- Eyes keep their colours, so the hero is still easy to recognise.
		if part:IsA("BasePart") and part.Name ~= "Face" and part ~= body then
			if part.Material ~= Enum.Material.Neon then
				part.Material = look.Material
			end
			part.Color = part.Color:Lerp(look.Color, look.Blend)
			FighterModels.addCoat(part, look.Material, look.Color, if part.Name == "Head" then FACE_COAT else COAT)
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

-- The parts that hang on a rig by its own joints. Those can move while it is carried, which
-- Client/CarriedIdles does.
local function getJointed(model: Model): { [Instance]: boolean }
	-- GetJoints finds nothing here, because the model isn't in the Workspace yet.
	local joints: { [BasePart]: { BasePart } } = {}
	for _, joint in model:GetDescendants() do
		if joint:IsA("JointInstance") and joint.Part0 and joint.Part1 then
			local parts = joints[joint.Part0] or {}
			table.insert(parts, joint.Part1)
			joints[joint.Part0] = parts
		end
	end
	local jointed: { [Instance]: boolean } = {}
	local function follow(part: BasePart)
		for _, held in joints[part] or {} do
			if not jointed[held] then
				jointed[held] = true
				follow(held)
			end
		end
	end
	local root = model:FindFirstChild("HumanoidRootPart")
	if root and root:IsA("BasePart") then
		follow(root)
	end
	return jointed
end

local function weldTogether(model: Model, body: BasePart)
	local jointed = getJointed(model)
	for _, part in model:GetChildren() do
		if part:IsA("BasePart") and part ~= body and not jointed[part] then
			local weld = Instance.new("WeldConstraint")
			weld.Part0 = body
			weld.Part1 = part
			weld.Parent = part
		end
	end
end

local function copy(id: string, anchored: boolean, modifier: string?, isEvolved: boolean?): Model
	local model = Templates.get(id):Clone()
	local body = model.PrimaryPart :: BasePart
	local look = modifier and LOOKS[modifier]
	if look then
		addLook(model, body, look)
	end
	if isEvolved then
		Crest.add(model, body, Fighters[id])
	end
	if not anchored then
		weldTogether(model, body)
		for _, part in model:GetChildren() do
			if part:IsA("BasePart") then
				part.Anchored = false
			end
		end
	end
	return model
end

-- The same hooded figure for every hero, for the stand and for carrying. Nothing about it
-- says who is inside, because players can read everything the server sends them.
function FighterModels.createMystery(anchored: boolean): Model
	return copy(Blueprints.Mystery, anchored)
end

-- anchored = true for a stand or a house, false for one being carried. Evolved heroes also get a crest.
function FighterModels.create(fighter: Fighters.Fighter, anchored: boolean, modifier: string?, isEvolved: boolean?): Model
	return copy(fighter.Id, anchored, modifier, isEvolved)
end

return FighterModels
