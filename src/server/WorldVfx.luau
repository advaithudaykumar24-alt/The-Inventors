--!strict
-- Effects for the course worlds: particles, light beams, and parts that swing, float or turn.
-- The server only marks what should move. Client/WorldEffects moves it on each device.
-- Rates are low, because six courses can be in view on a phone.

local CollectionService = game:GetService("CollectionService")

local TEXTURES = "rbxasset://textures/particles/"

local WorldVfx = {
	Star = TEXTURES .. "sparkles_main.dds",
	Smoke = TEXTURES .. "smoke_main.dds",
	Square = TEXTURES .. "SquareParticle.png",
	Circle = TEXTURES .. "forcefield_vortex_main.dds",
	Wave = TEXTURES .. "explosion01_shockwave_main.dds",
	Glow = TEXTURES .. "explosion01_implosion_main.dds",
}

export type Look = {
	Texture: string,
	Color: Color3,
	Color2: Color3?,
	Size: number,
	Grow: number?, -- size at the end, as a share of Size
	Rate: number,
	Life: number,
	Speed: number?,
	Spread: number?,
	Pull: Vector3?,
	Light: number?,
	Fade: number?, -- how see-through it is at its clearest
	Turn: number?,
	Direction: Enum.NormalId?,
	Flat: boolean?, -- lies on the ground
	Flutter: boolean?, -- turns over as it falls, like a petal or a leaf
}

function WorldVfx.emit(parent: Instance, look: Look): ParticleEmitter
	local emitter = Instance.new("ParticleEmitter")
	emitter.Name = "WorldParticles"
	emitter.Texture = look.Texture
	emitter.Color = ColorSequence.new(look.Color, look.Color2 or look.Color)
	emitter.Size = NumberSequence.new(look.Size, look.Size * (look.Grow or 1))
	emitter.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1),
		NumberSequenceKeypoint.new(0.2, look.Fade or 0.1),
		NumberSequenceKeypoint.new(0.7, (look.Fade or 0.1) + 0.1),
		NumberSequenceKeypoint.new(1, 1),
	})
	emitter.Lifetime = NumberRange.new(look.Life * 0.7, look.Life)
	emitter.Rate = look.Rate
	emitter.Speed = NumberRange.new((look.Speed or 0.01) * 0.6, look.Speed or 0.01)
	emitter.SpreadAngle = Vector2.one * (look.Spread or 0)
	emitter.Acceleration = look.Pull or Vector3.zero
	emitter.LightEmission = look.Light or 0
	emitter.LightInfluence = if (look.Light or 0) > 0 then 0 else 1
	emitter.Rotation = NumberRange.new(0, 360)
	emitter.RotSpeed = NumberRange.new(-(look.Turn or 0), look.Turn or 0)
	emitter.EmissionDirection = look.Direction or Enum.NormalId.Top
	if parent:IsA("BasePart") then
		emitter.Shape = Enum.ParticleEmitterShape.Box
		emitter.ShapeStyle = Enum.ParticleEmitterShapeStyle.Volume
	end
	if look.Flutter then
		local folds = {}
		for index = 0, 10 do
			table.insert(folds, NumberSequenceKeypoint.new(index / 10, if index % 2 == 0 then 0.05 else 0.75))
		end
		emitter.Squash = NumberSequence.new(folds)
	end
	if look.Flat then
		emitter.Orientation = Enum.ParticleOrientation.VelocityPerpendicular
	end
	emitter.Parent = parent
	return emitter
end

-- An invisible box that particles come from.
function WorldVfx.area(parent: Instance, at: CFrame, size: Vector3): Part
	local part = Instance.new("Part")
	part.Name = "EffectArea"
	part.Anchored = true
	part.CanCollide = false
	part.CanTouch = false
	part.CanQuery = false
	part.CastShadow = false
	part.Transparency = 1
	part.Size = size
	part.CFrame = at
	part.Parent = parent
	return part
end

function WorldVfx.light(part: BasePart, color: Color3, range: number, brightness: number?)
	local light = Instance.new("PointLight")
	light.Color = color
	light.Range = range
	light.Brightness = brightness or 0.6
	light.Shadows = false
	light.Parent = part
end

-- A soft shaft of light between two places on a part, wider at the far end.
function WorldVfx.shaft(part: BasePart, from: Vector3, to: Vector3, color: Color3, startWidth: number, endWidth: number)
	local ends = {}
	for index, position in { from, to } do
		local attachment = Instance.new("Attachment")
		attachment.Position = position
		attachment.Parent = part
		ends[index] = attachment
	end
	local beam = Instance.new("Beam")
	beam.Attachment0 = ends[1]
	beam.Attachment1 = ends[2]
	beam.Color = ColorSequence.new(color)
	beam.Width0 = startWidth
	beam.Width1 = endWidth
	beam.FaceCamera = true
	beam.LightEmission = 1
	beam.LightInfluence = 0
	beam.Segments = 2
	beam.Transparency = NumberSequence.new(0.6, 1)
	beam.Parent = part
end

local function mark(part: BasePart, kind: string, speed: number, amount: number, pivot: Vector3, axis: Vector3, phase: number)
	part.CanCollide, part.CanQuery = false, false -- devices move it, so the server can't know where it is
	part:SetAttribute("Kind", kind)
	part:SetAttribute("Rest", part.CFrame)
	part:SetAttribute("Pivot", pivot)
	part:SetAttribute("Axis", axis)
	part:SetAttribute("Speed", speed)
	part:SetAttribute("Amount", amount)
	part:SetAttribute("Phase", phase)
	CollectionService:AddTag(part, "WorldMotion")
end

-- Everything given together moves as one piece. pivot and axis are in the world.
function WorldVfx.spin(parts: { BasePart }, pivot: Vector3, axis: Vector3, speed: number)
	for _, part in parts do
		mark(part, "Spin", speed, 0, pivot, axis, 0)
	end
end

function WorldVfx.swing(parts: { BasePart }, pivot: Vector3, amount: number, phase: number)
	for _, part in parts do
		mark(part, "Swing", 1.3, amount, pivot, Vector3.zAxis, phase)
	end
end

function WorldVfx.float(parts: { BasePart }, amount: number, phase: number)
	for _, part in parts do
		mark(part, "Float", 0.9, amount, Vector3.zero, Vector3.yAxis, phase)
	end
end

return WorldVfx
