--!strict
-- Purple particles that fly out of every portal's swirl, more of them while the player holds the
-- prompt. For show only, on this device. Low graphics turns particles off by itself.

local CollectionService = game:GetService("CollectionService")
local ProximityPromptService = game:GetService("ProximityPromptService")
local Workspace = game:GetService("Workspace")

local TAG = "PortalSurface"
local TEXTURES = "rbxasset://textures/particles/"
local HOLD_RATE = 3 -- how many times more particles while the prompt is held
local BRIGHT, PURPLE, DEEP = Color3.fromRGB(190, 90, 255), Color3.fromRGB(145, 40, 245), Color3.fromRGB(85, 15, 190)

type Effect = { Points: { Attachment }, Emitters: { [ParticleEmitter]: number } } -- with the normal rate
local effects: { [BasePart]: Effect } = {}

local function createEmitter(point: Attachment, texture: string, rate: number, size: NumberSequence, speed: NumberRange, life: NumberRange): ParticleEmitter
	local emitter = Instance.new("ParticleEmitter")
	emitter.Texture = TEXTURES .. texture
	emitter.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, BRIGHT),
		ColorSequenceKeypoint.new(0.35, PURPLE),
		ColorSequenceKeypoint.new(1, DEEP),
	})
	emitter.Size = size
	emitter.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.6),
		NumberSequenceKeypoint.new(0.15, 0.05),
		NumberSequenceKeypoint.new(0.7, 0.2),
		NumberSequenceKeypoint.new(1, 1),
	})
	emitter.EmissionDirection = Enum.NormalId.Front
	emitter.Speed = speed
	emitter.SpreadAngle = Vector2.new(38, 38)
	emitter.Drag = 1.2
	emitter.Acceleration = Vector3.new(0, 1.5, 0)
	emitter.Lifetime = life
	emitter.Rate = rate
	emitter.Rotation = NumberRange.new(0, 360)
	emitter.RotSpeed = NumberRange.new(-120, 120)
	emitter.LightEmission = 0.15 -- more turns the purple white
	emitter.LightInfluence = 0
	emitter.Parent = point
	return emitter
end

local function add(marker: Instance)
	if not marker:IsA("BasePart") or effects[marker] or not marker:IsDescendantOf(Workspace) then
		return
	end
	local effect: Effect = { Points = {}, Emitters = {} }
	-- The portals on the islands are open on both sides. The one in town has a wall behind each swirl.
	local sides = if marker:GetAttribute("Grand") then { 0 } else { 0, math.pi }
	for _, turn in sides do
		local point = Instance.new("Attachment")
		point.Name = "PortalParticles"
		point.CFrame = CFrame.Angles(0, turn, 0) * CFrame.new(0, 0, -0.6)
		point.Parent = marker
		table.insert(effect.Points, point)
		local share = 1 / #sides
		local pixels = createEmitter(point, "SquareParticle.png", 34 * share, NumberSequence.new(0.75, 0.15), NumberRange.new(6, 13), NumberRange.new(1.2, 2.2))
		local sparks = createEmitter(point, "sparkles_main.dds", 15 * share, NumberSequence.new(1.2, 0.3), NumberRange.new(4, 9), NumberRange.new(1.4, 2.4))
		effect.Emitters[pixels] = pixels.Rate
		effect.Emitters[sparks] = sparks.Rate
	end
	effects[marker] = effect
end

local function remove(marker: Instance)
	local effect = effects[marker :: BasePart]
	if effect then
		for _, point in effect.Points do
			point:Destroy()
		end
		effects[marker :: BasePart] = nil
	end
end

local function setHeld(prompt: ProximityPrompt, held: boolean)
	local marker = prompt:FindFirstAncestorWhichIsA("BasePart")
	local effect = marker and effects[marker]
	if effect then
		for emitter, rate in effect.Emitters do
			emitter.Rate = if held then rate * HOLD_RATE else rate
		end
	end
end

CollectionService:GetInstanceAddedSignal(TAG):Connect(add)
CollectionService:GetInstanceRemovedSignal(TAG):Connect(remove)
for _, marker in CollectionService:GetTagged(TAG) do
	add(marker)
end

ProximityPromptService.PromptButtonHoldBegan:Connect(function(prompt)
	setHeld(prompt, true)
end)
ProximityPromptService.PromptButtonHoldEnded:Connect(function(prompt)
	setHeld(prompt, false)
end)
