--!strict
-- Gets the hero models that people edit in Workspace.HeroModels ready for the game. A model's name
-- is the hero's id. When the game starts, the folder moves to ServerStorage, so players never see
-- or download the line-up.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local ServerStorage = game:GetService("ServerStorage")
local Workspace = game:GetService("Workspace")

local BeastIdles = require(ReplicatedStorage.Shared.BeastIdles)
local HeroIdles = require(ReplicatedStorage.Shared.HeroIdles)
local Blueprints = require(script.Parent.Blueprints)
local Effects = require(script.Parent.Effects)

local FEET = 2.95 -- studs from the middle of a hero to its feet

local folder = Workspace:FindFirstChild(Blueprints.Folder)
if folder and RunService:IsRunning() then
	folder.Parent = ServerStorage
end

local ready: { [string]: Model } = {}

local Templates = {}

local function find(id: string): Model?
	local found: Model? = nil
	for _, item in if folder then folder:GetDescendants() else {} do
		if item.Name == id and item:IsA("Model") then
			if found then
				warn(`{Blueprints.Folder} has two models called {id}. Only the first one is used.`)
				break
			end
			found = item
		end
	end
	if found and not found:FindFirstChildWhichIsA("BasePart", true) then
		warn(`The model of {id} is empty`)
		return nil
	end
	return found
end

-- The Root, or a new one if someone deleted it or built a hero without one. That one goes by the
-- lowest point of the model, so the hero still stands on its feet.
local function getRoot(model: Model): (BasePart, number)
	local root = model:FindFirstChild("Root", true)
	if root and root:IsA("BasePart") then
		return root, model:GetScale()
	end
	model.PrimaryPart = nil
	model.WorldPivot = CFrame.identity -- so the box around it is upright
	local box, size = model:GetBoundingBox()
	local new = Instance.new("Part")
	new.Name = "Root"
	new.Size = Vector3.new(1.9, 1.8, 1.3)
	new.CFrame = CFrame.new(box.Position + Vector3.new(0, FEET - size.Y / 2, 0))
	new.Transparency = 1
	new.CastShadow = false
	return new, 1
end

-- The limb of an R6 rig that this part belongs to. The visible meshes are inside the limbs, and
-- can have the same names, so the outermost one counts.
local function getLimb(part: BasePart, rig: Model): BasePart?
	local limb: BasePart? = nil
	local item: Instance? = part
	while item and item ~= rig do
		if item:IsA("BasePart") and table.find(HeroIdles.Limbs, item.Name) then
			limb = item
		end
		item = item.Parent
	end
	return limb
end

-- Remembers which limb each part of a rigged hero moves with, if it has an idle of its own.
local function readRig(copy: Model, model: Model, id: string, middle: CFrame)
	local body = copy:FindFirstChild("HumanoidRootPart")
	if not HeroIdles.has(id) or not body or not body:IsA("BasePart") then
		return
	end
	for _, name in HeroIdles.Limbs do
		if not copy:FindFirstChild(name) then
			return
		end
	end
	model:SetAttribute("Idle", id)
	model:SetAttribute("IdleOrigin", middle:ToObjectSpace(body.CFrame))
	model:SetAttribute("IdleScale", body.Size.Y / 2)
	for _, part in copy:GetDescendants() do
		if part:IsA("BasePart") and part ~= body and part.Name ~= "Root" then
			local limb = getLimb(part, copy) or copy:FindFirstChild("Torso") :: BasePart
			part:SetAttribute("Limb", limb.Name)
			part:SetAttribute("Offset", limb.CFrame:ToObjectSpace(part.CFrame))
			part:AddTag("HeroLimb")
		end
	end
end

-- Marks the mesh of a hero with bones, if it has an idle of its own.
local function readBeast(copy: Model, model: Model, id: string)
	if not BeastIdles.has(id) then
		return
	end
	local bones = 0
	for _, item in copy:GetDescendants() do
		if item:IsA("Bone") then
			bones += 1
		elseif item:IsA("MeshPart") and item:FindFirstChildOfClass("Bone") then
			item:AddTag(BeastIdles.Tag)
		end
	end
	if bones > 0 then
		model:SetAttribute("Beast", id)
		model:SetAttribute("Bones", bones) -- so a device knows when all of them have arrived
	end
end

-- Puts a rigged hero in its pose. The joints go, because they would pull it out of that pose.
local function poseRig(model: Model)
	local id = model:GetAttribute("Idle") :: string?
	if not id then
		return
	end
	local origin = model:GetAttribute("IdleOrigin") :: CFrame
	local size = model:GetAttribute("IdleScale") :: number
	local limbs = HeroIdles.getPlaces(id, 0)
	for _, item in model:GetDescendants() do
		if item:IsA("JointInstance") or item:IsA("WeldConstraint") then
			item:Destroy()
		end
	end
	for _, part in model:GetChildren() do
		if part:IsA("BasePart") and part:HasTag("HeroLimb") then
			local limb = limbs[part:GetAttribute("Limb") :: string]
			part.CFrame = origin * (limb.Rotation + limb.Position * size) * (part:GetAttribute("Offset") :: CFrame)
		end
	end
	-- Only classic clothes need the Humanoid, and it costs time on every device.
	local humanoid = model:FindFirstChildOfClass("Humanoid")
	if humanoid and not model:FindFirstChildWhichIsA("Clothing") then
		humanoid:Destroy()
	end
end

-- A clean copy that stands around 0. Parts may be grouped, resized, scaled or come from another
-- model: here they all end up directly in the model, and none of them can get in a player's way.
local function prepare(source: Model, id: string): Model
	local copy = source:Clone()
	local model = Instance.new("Model") -- a new one, so the game's own scaling starts at 1
	model.Name = id
	local root, scale = getRoot(copy)
	-- A scaled hero stays with its feet on the ground, so its middle moves.
	local lift = Vector3.new(0, FEET * (scale - 1), 0)
	local middle = root.CFrame * CFrame.new(-lift)

	readRig(copy, model, id, middle)
	readBeast(copy, model, id)

	local parts: { BasePart } = {}
	for _, item in copy:GetDescendants() do
		if item:IsA("LuaSourceContainer") then
			item:Destroy() -- free models can bring scripts along
		elseif item:IsA("ValueBase") or item:IsA("AnimationController") then
			item:Destroy() -- left behind by an animation editor, sometimes hundreds of them
		elseif item:IsA("BasePart") then
			table.insert(parts, item)
		elseif item:IsA("Humanoid") then
			item.EvaluateStateMachine = false
			item.RequiresNeck = false
			item.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
			item.HealthDisplayType = Enum.HumanoidHealthDisplayType.AlwaysOff
		elseif item:IsA("Trail") and item:HasTag("HeroStreak") then
			item:SetAttribute("Radius", (item:GetAttribute("Radius") :: number? or 2) * scale)
		end
	end
	if not table.find(parts, root) then
		table.insert(parts, root)
	end

	for _, part in parts do
		local place = middle:ToObjectSpace(part.CFrame)
		if part:HasTag("HeroSpin") then
			-- HeroEffects turns it around a point of the hero. If someone moved the part, that point
			-- and its direction move along.
			local now = CFrame.new((place.Position - lift) / scale) * place.Rotation
			local rest = part:GetAttribute("Rest") :: CFrame? or now
			local moved = now * rest:Inverse()
			local pivot = part:GetAttribute("Pivot") :: Vector3? or rest.Position
			local axis = part:GetAttribute("Axis") :: Vector3? or Vector3.zAxis
			part:SetAttribute("Pivot", moved * pivot * scale + lift)
			part:SetAttribute("Axis", moved:VectorToWorldSpace(axis))
			part:SetAttribute("Rest", place)
			part:SetAttribute("Speed", part:GetAttribute("Speed") :: number? or 1)
		end
		part.Anchored = true
		part.CanCollide, part.CanTouch, part.CanQuery = false, false, false
		part.Massless = true
		part.Parent = model
		part.CFrame = place
	end
	root.CFrame = CFrame.identity
	for _, item in root:GetChildren() do
		if item:IsA("Attachment") then
			item.Position += lift
		end
	end
	for _, item in copy:GetChildren() do
		if not item:IsA("Folder") or #item:GetChildren() > 0 then
			item.Parent = model -- clothes, joints and anything else that isn't a part
		end
	end
	copy:Destroy()
	poseRig(model)
	root.Name = "Root"
	model.PrimaryPart = root
	Effects.addAura(model, root)
	return model
end

-- The model to copy for this hero. Never change it.
function Templates.get(id: string): Model
	local template = ready[id]
	if not template then
		local source = find(id)
		if not source then
			if folder then
				warn(`{Blueprints.Folder} has no model called {id}, so its design script is used`)
			end
			source = Blueprints.build(id)
		end
		template = prepare(source :: Model, id)
		ready[id] = template
	end
	return template
end

return Templates
