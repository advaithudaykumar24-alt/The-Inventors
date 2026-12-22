--!strict
-- Glowing mist and sparks that fly out of the ring in every portal. While the player holds the
-- prompt there are more of them, and they are sucked in instead. Portals paints the ring itself.
-- For show only, on this device. Low graphics turns particles off by itself.

local CollectionService = game:GetService("CollectionService")
local ProximityPromptService = game:GetService("ProximityPromptService")
local Workspace = game:GetService("Workspace")

local TAG = "PortalSurface"
local TEXTURES = "rbxasset://textures/particles/"
local HOLD_RATE = 3 -- how many times more particles while the prompt is held
local POINTS = 10 -- around the ring
local RING = 0.6 -- how far out they are, as a share of the opening
local WIDE_RING, IN_FRONT = 1.3, 6 -- where they start while being sucked in. The second is in studs.
local HIDE_BLOCKS = true -- the blocks that PortalWorlds pushes in and out of the swirl
local PINK, PURPLE, BLUE = Color3.fromRGB(255, 190, 255), Color3.fromRGB(150, 50, 250), Color3.fromRGB(60, 40, 230)

type Point = { Out: CFrame, In: CFrame } -- which way its particles fly
type Effect = { Points: { [Attachment]: Point }, Emitters: { [ParticleEmitter]: number } } -- with the normal rate
local effects: { [BasePart]: Effect } = {}

local function createEmitter(point: Attachment, texture: string, rate: number, size: NumberSequence, speed: NumberRange, life: NumberRange, colors: { Color3 }, clear: number): ParticleEmitter
	local emitter = Instance.new("ParticleEmitter")
	emitter.Texture = TEXTURES .. texture
	emitter.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, colors[1]),
		ColorSequenceKeypoint.new(0.35, colors[2]),
		ColorSequenceKeypoint.new(1, colors[3]),
	})
	emitter.Size = size
	emitter.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1),
		NumberSequenceKeypoint.new(0.15, clear),
		NumberSequenceKeypoint.new(0.6, clear + (1 - clear) * 0.3),
		NumberSequenceKeypoint.new(1, 1),
	})
	emitter.EmissionDirection = Enum.NormalId.Front
	emitter.Speed = speed
	emitter.SpreadAngle = Vector2.new(25, 25)
	emitter.Drag = 1.2
	emitter.Lifetime = life
	emitter.Rate = rate
	emitter.Rotation = NumberRange.new(0, 360)
	emitter.RotSpeed = NumberRange.new(-120, 120)
	emitter.LightEmission = 0.4 -- more turns the purple white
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
		for index = 1, POINTS do
			local angle = index / POINTS * 2 * math.pi
			local away = Vector3.new(math.cos(angle) * marker.Size.X, math.sin(angle) * marker.Size.Y, 0) / 2
			local point = Instance.new("Attachment")
			point.Name = "PortalParticles"
			-- Faces outwards from the ring, and a little towards the player.
			local at = away * RING - Vector3.zAxis * 0.8
			local out = CFrame.Angles(0, turn, 0) * CFrame.lookAt(at, at + away.Unit - Vector3.zAxis * 0.7)
			point.CFrame = out
			point.Parent = marker
			effect.Points[point] = { Out = out, In = CFrame.Angles(0, turn, 0) * CFrame.lookAt(away * WIDE_RING - Vector3.zAxis * IN_FRONT, Vector3.zero) }
			local share = 1 / #sides
			local mist = createEmitter(point, "smoke_main.dds", 6 * share, NumberSequence.new(1.6, 4.2), NumberRange.new(3, 6), NumberRange.new(0.9, 1.5), { PINK, PURPLE, BLUE }, 0.25)
			local sparks = createEmitter(point, "SquareParticle.png", 4 * share, NumberSequence.new(0.5, 0.15), NumberRange.new(7, 14), NumberRange.new(0.8, 1.8), { PINK, PURPLE, BLUE }, 0)
			effect.Emitters[mist] = mist.Rate
			effect.Emitters[sparks] = sparks.Rate
		end
	end
	effects[marker] = effect
end

local function remove(marker: Instance)
	local effect = effects[marker :: BasePart]
	if effect then
		for point in effect.Points do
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
		for point, places in effect.Points do
			point.CFrame = if held then places.In else places.Out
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

if HIDE_BLOCKS then
	local looks = Workspace:WaitForChild("PortalLooks")
	local function hide(item: Instance)
		if item:IsA("BasePart") and item.Name == "Pixel" then
			item.Transparency = 1
		end
	end
	looks.DescendantAdded:Connect(function(item)
		task.defer(hide, item) -- it gets its name just after it is added
	end)
	for _, item in looks:GetDescendants() do
		hide(item)
	end
end
