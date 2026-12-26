--!strict
-- The Lantern Maw, the boss of the last stage of the Ninja Village: a giant paper lantern that tore open and grew
-- teeth, with one eye and two hands of smoke. For show only. Client/BossClient says where it is.
--
-- It is built from pieces, and each one hangs on a bone. In every frame the bones move, and all pieces follow.
-- The lantern stands on the middle of its bottom and looks along -Z. SIZE changes everything at once.

local Workspace = game:GetService("Workspace")

export type Maw = {
	-- at is where it stands. time makes it move, and danger, from 0 to 1, is how close it is to its prey. look is
	-- what its eye follows. bite, from 0 to 1, shuts its mouth.
	pose: (at: CFrame, time: number, danger: number, look: Vector3, bite: number) -> (),
	setFaded: (faded: number) -> (), -- see-through, for when the camera is inside
	setSmoke: (isOn: boolean) -> (),
	Model: Model,
}

local PAPER, PAPER_LIT, PAPER_TOP = Color3.fromRGB(158, 28, 22), Color3.fromRGB(222, 82, 26), Color3.fromRGB(116, 18, 26)
local INK, WOOD, GOLD = Color3.fromRGB(22, 14, 24), Color3.fromRGB(58, 32, 30), Color3.fromRGB(255, 190, 70)
local BONE, FLAME = Color3.fromRGB(255, 238, 206), Color3.fromRGB(255, 196, 84)
local EYE, IRIS = Color3.fromRGB(255, 244, 190), Color3.fromRGB(222, 30, 40)
local SHADOW, SHADOW_EDGE, CLAW = Color3.fromRGB(40, 22, 60), Color3.fromRGB(92, 46, 140), Color3.fromRGB(255, 120, 60)
local SMOKE_TEXTURE = "rbxasset://textures/particles/smoke_main.dds"

local NEON, PLASTIC = Enum.Material.Neon, Enum.Material.SmoothPlastic
local HINGE = Vector3.new(0, 14.5, 7) -- where the upper half turns, at the back
local RINGS_LOW = { { 1.9, 7.6 }, { 4.7, 10.6 }, { 7.5, 12.4 }, { 10.3, 13.2 } } -- how high, and how far from the middle
local RINGS_HIGH = { { 18.7, 13.2 }, { 21.5, 12.6 }, { 24.3, 11.2 }, { 27.1, 9 }, { 29.6, 6.6 } }
local EYE_AT = Vector3.new(0, 24.6, -10.6)
local SHOULDER, REACH = Vector3.new(11.5, 9, 0), 15
local SIDES: { [string]: number } = { Left = -1, Right = 1 }

local LanternMaw = {}

function LanternMaw.create(size: number): Maw
	local model = Instance.new("Model")
	model.Name = "LanternMaw"
	local parts: { BasePart }, bones: { string }, offsets: { CFrame } = {}, {}, {}
	local places: { [string]: CFrame } = {}

	local function add(bone: string, name: string, extent: Vector3, offset: CFrame, color: Color3, material: Enum.Material, shape: string?): BasePart
		local part: BasePart
		if shape == "Wedge" then
			part = Instance.new("WedgePart")
		else
			local block = Instance.new("Part")
			if shape == "Cylinder" then
				block.Shape = Enum.PartType.Cylinder
			elseif shape == "Oval" then
				local mesh = Instance.new("SpecialMesh")
				mesh.MeshType = Enum.MeshType.Sphere
				mesh.Parent = block
			end
			part = block
		end
		part.Name = name
		part.Size = extent * size
		part.Color = color
		part.Material = material
		part.Anchored = true
		part.CanCollide, part.CanQuery, part.CanTouch = false, false, false
		part.CastShadow = false
		part.TopSurface, part.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
		part.Parent = model
		table.insert(parts, part)
		table.insert(bones, bone)
		table.insert(offsets, CFrame.new(offset.Position * size) * offset.Rotation)
		return part
	end
	local UP = CFrame.Angles(0, 0, math.pi / 2) -- stands a cylinder up
	local function ring(bone: string, name: string, y: number, high: number, radius: number, color: Color3, material: Enum.Material)
		add(bone, name, Vector3.new(high, radius * 2, radius * 2), CFrame.new(0, y, 0) * UP, color, material, "Cylinder")
	end
	-- A flat triangle that points down (or up) and out of the lantern, from two wedges.
	local function tooth(bone: string, turn: number, y: number, radius: number, wide: number, tall: number, isUpper: boolean)
		local lean = if isUpper then math.rad(9) else math.rad(-9)
		local at = CFrame.Angles(0, turn, 0) * CFrame.new(0, y, -radius) * CFrame.Angles(lean, 0, 0)
		for _, side in { -1, 1 } do
			local half = at * CFrame.new(side * wide / 4, (if isUpper then -tall else tall) / 2, 0)
			local flip = if isUpper then CFrame.Angles(math.pi, 0, 0) else CFrame.identity
			add(bone, "Tooth", Vector3.new(0.9, tall, wide / 2), half * flip * CFrame.Angles(0, -side * math.pi / 2, 0), BONE, PLASTIC, "Wedge")
		end
	end

	-- The paper, with a dark rib between every two rings.
	for index, spot in RINGS_LOW do
		ring("Low", "Paper", spot[1], 2.8, spot[2], if index % 2 == 0 then PAPER_LIT else PAPER, NEON)
		ring("Low", "Rib", spot[1] - 1.4, 0.55, spot[2] + 0.25, INK, PLASTIC)
	end
	ring("Low", "Lip", 11.9, 0.8, 13.5, INK, PLASTIC)
	ring("Low", "Foot", 0, 1.6, 6.2, WOOD, PLASTIC)
	ring("Low", "FootBand", 0.7, 0.4, 6.6, GOLD, PLASTIC)
	for index, spot in RINGS_HIGH do
		ring("High", "Paper", spot[1], 2.8, spot[2], if index >= 4 then PAPER_TOP elseif index % 2 == 1 then PAPER_LIT else PAPER, NEON)
		ring("High", "Rib", spot[1] + 1.4, 0.55, spot[2] + 0.1, INK, PLASTIC)
	end
	ring("High", "Lip", 17.1, 0.8, 13.5, INK, PLASTIC)
	ring("High", "Cap", 31.6, 1.8, 5.2, WOOD, PLASTIC)
	ring("High", "CapBand", 30.9, 0.4, 5.6, GOLD, PLASTIC)
	-- The handle: an arch of short pieces.
	for index = 0, 6 do
		local turn = math.pi * index / 6
		add("High", "Handle", Vector3.new(0.8, 2.4, 0.8), CFrame.new(math.cos(turn) * 4, 32.2 + math.sin(turn) * 4, 0) * CFrame.Angles(0, 0, turn), WOOD, PLASTIC)
	end

	-- The throat, with a flame in it.
	ring("Low", "Throat", 12.2, 0.5, 11.9, INK, PLASTIC)
	ring("High", "Throat", 16.8, 0.5, 11.9, INK, PLASTIC)
	local flame = add("Low", "Flame", Vector3.new(11, 7, 11), CFrame.new(0, 13.6, 2), Color3.fromRGB(255, 112, 26), NEON, "Oval")
	add("Low", "Core", Vector3.new(7, 5.4, 7), CFrame.new(0, 13.8, -1.6), FLAME, NEON, "Oval")
	for index = -4, 4 do
		tooth("High", index * math.rad(19), 16.9, 13, if index % 2 == 0 then 4 else 3, if index % 2 == 0 then 4.6 else 3, true)
	end
	for index = -3, 4 do
		tooth("Low", (index - 0.5) * math.rad(19), 12.1, 13, if index % 2 == 0 then 3.6 else 2.8, if index % 2 == 0 then 3.8 else 2.6, false)
	end

	-- One eye that follows its prey, under a heavy brow, and one that was sewn shut.
	add("High", "Socket", Vector3.new(9.6, 7.8, 5), CFrame.new(EYE_AT + Vector3.new(-3.6, -0.6, 1)), INK, PLASTIC, "Oval")
	add("High", "Eye", Vector3.new(8.2, 6.4, 5), CFrame.new(EYE_AT + Vector3.new(-3.6, -0.6, 0.1)), EYE, NEON, "Oval")
	add("Eye", "Iris", Vector3.new(3.6, 3.9, 1.2), CFrame.new(0, 0, -2.2), IRIS, NEON, "Oval")
	add("Eye", "Pupil", Vector3.new(1, 3.2, 1.2), CFrame.new(0, 0, -2.6), INK, PLASTIC, "Oval")
	add("High", "Brow", Vector3.new(10.5, 2.4, 3), CFrame.new(EYE_AT + Vector3.new(-3.4, 2.8, -0.9)) * CFrame.Angles(0, 0, math.rad(-17)), INK, PLASTIC, "Oval")
	for _, turn in { 40, -40 } do
		add("High", "Stitch", Vector3.new(6.4, 1, 1), CFrame.new(EYE_AT + Vector3.new(5.6, -0.9, 0.3)) * CFrame.Angles(0, math.rad(-28), math.rad(turn)), INK, PLASTIC)
	end
	add("High", "Brow", Vector3.new(7.5, 2, 3), CFrame.new(EYE_AT + Vector3.new(5.4, 2.4, 0.3)) * CFrame.Angles(0, math.rad(-28), math.rad(20)), INK, PLASTIC, "Oval")

	-- Old paper seals that came loose, and a tassel under the foot.
	for index, spot in { { -58, 22.4, 12.6 }, { 64, 20.4, 13.2 }, { -104, 24, 11.6 }, { 112, 22.6, 12.4 } } do
		local bone = `Seal{index}`
		add(bone, "Seal", Vector3.new(3, 7.4, 0.25), CFrame.new(0, -3.7, -0.2), BONE, PLASTIC)
		-- A red eye, like its own, and two lines.
		add(bone, "Mark", Vector3.new(0.3, 1.9, 1.9), CFrame.new(0, -2.3, -0.25) * CFrame.Angles(0, math.pi / 2, 0), IRIS, PLASTIC, "Cylinder")
		add(bone, "Mark", Vector3.new(0.36, 0.8, 0.8), CFrame.new(0, -2.3, -0.26) * CFrame.Angles(0, math.pi / 2, 0), INK, PLASTIC, "Cylinder")
		add(bone, "Mark", Vector3.new(1.9, 0.45, 0.3), CFrame.new(0, -4.5, -0.25), IRIS, PLASTIC)
		add(bone, "Mark", Vector3.new(1.3, 0.45, 0.3), CFrame.new(0, -5.6, -0.25), IRIS, PLASTIC)
		places[`{bone}Rest`] = CFrame.Angles(0, -math.rad(spot[1]), 0) * CFrame.new(0, spot[2], -spot[3] - 0.3)
	end

	-- Two hands of smoke.
	for _, hand in { "Left", "Right" } do
		local side = if hand == "Left" then -1 else 1
		add(`{hand}Upper`, "Arm", Vector3.new(5, 5, 1), CFrame.identity, SHADOW, PLASTIC, "Oval")
		add(`{hand}Lower`, "Arm", Vector3.new(4.4, 4.4, 1), CFrame.identity, SHADOW, PLASTIC, "Oval")
		add(`{hand}Palm`, "Palm", Vector3.new(7.4, 3.2, 7.4), CFrame.identity, SHADOW, PLASTIC, "Oval")
		for finger = -1.5, 1.5 do
			local base = CFrame.new(finger * 2, 0.2, -2.6) * CFrame.Angles(0, -finger * 0.17, 0)
			add(`{hand}Fingers`, "Finger", Vector3.new(1.9, 1.9, 5.4), base * CFrame.new(0, 0.7, -2.2) * CFrame.Angles(0.35, 0, 0), SHADOW, PLASTIC, "Oval")
			add(`{hand}Fingers`, "Finger", Vector3.new(1.5, 1.5, 4.6), base * CFrame.new(0, -0.1, -5.6) * CFrame.Angles(-0.55, 0, 0), SHADOW_EDGE, PLASTIC, "Oval")
			add(`{hand}Fingers`, "Claw", Vector3.new(1, 1, 3), base * CFrame.new(0, -1.9, -7.8) * CFrame.Angles(-1, 0, 0), CLAW, NEON, "Oval")
		end
		add(`{hand}Palm`, "Thumb", Vector3.new(1.8, 1.8, 5), CFrame.new(-side * 3.6, 0, -2.4) * CFrame.Angles(-0.3, side * 0.8, 0), SHADOW_EDGE, PLASTIC, "Oval")
	end
	-- What is left of the ghost below the lantern.
	for index = 1, 4 do
		local wide = 11 - index * 2
		add(`Tail{index}`, "Tail", Vector3.new(wide, 5, wide), CFrame.identity, if index % 2 == 0 then SHADOW_EDGE else SHADOW, PLASTIC, "Oval")
	end

	local light = Instance.new("PointLight")
	light.Color = Color3.fromRGB(255, 120, 50)
	light.Range = 60
	light.Brightness = 3
	light.Shadows = false
	light.Parent = flame
	local emitters: { ParticleEmitter } = {}
	local function smoke(name: string, color: ColorSequence, rate: number, from: number, to: number, speed: number, glow: number)
		local emitter = Instance.new("ParticleEmitter")
		emitter.Name = name
		emitter.Texture = SMOKE_TEXTURE
		emitter.Color = color
		emitter.LightEmission, emitter.LightInfluence = glow, 0
		emitter.Rate = rate
		emitter.Lifetime = NumberRange.new(1.2, 2)
		emitter.Speed = NumberRange.new(speed * 0.6, speed)
		emitter.SpreadAngle = Vector2.new(60, 60)
		emitter.Rotation = NumberRange.new(0, 360)
		emitter.RotSpeed = NumberRange.new(-30, 30)
		emitter.Size = NumberSequence.new(from * size, to * size)
		emitter.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.15, 0.45), NumberSequenceKeypoint.new(1, 1) })
		emitter.Parent = flame
		table.insert(emitters, emitter)
	end
	smoke("Smoke", ColorSequence.new(SHADOW_EDGE, INK), 12, 9, 20, 9, 0)
	smoke("Embers", ColorSequence.new(FLAME, CLAW), 9, 0.9, 0.2, 22, 1)

	local frames: { CFrame } = table.create(#parts, CFrame.identity)
	local arms: { [string]: { Upper: BasePart, Lower: BasePart } } = {}
	for index, part in parts do
		local hand, piece = string.match(bones[index], "^(%a+)(%u%l+)$")
		if (hand == "Left" or hand == "Right") and part.Name == "Arm" then
			local arm: any = arms[hand] or {}
			arm[piece :: string] = part
			arms[hand] = arm
		end
	end

	local function pose(at: CFrame, time: number, danger: number, look: Vector3, bite: number)
		local function place(position: Vector3): CFrame
			return CFrame.new(position * size)
		end
		-- It hops along: down fast, and up slowly, with a squeeze in between.
		local beat = time * (3.2 + danger * 1.6)
		local hop = math.abs(math.sin(beat)) ^ 0.7
		local body = at * place(Vector3.new(0, 2 + hop * 3.4, 0)) * CFrame.Angles(math.rad(-6 - danger * 9) + math.cos(beat * 2) * 0.05, math.sin(beat) * 0.09, math.sin(beat) * 0.12)
		places.Low = body
		-- The mouth opens at the top of every hop, and wider when it is close.
		local open = (0.16 + danger * 0.3 + hop * (0.12 + danger * 0.2)) * (1 - bite) - bite * 0.24
		places.High = body * place(HINGE) * CFrame.Angles(open, 0, math.sin(beat * 0.5) * 0.04) * place(-HINGE)

		local eye = places.High * place(EYE_AT + Vector3.new(-3.6, -0.6, 0.1))
		local way = eye:PointToObjectSpace(look)
		local flat = Vector2.new(way.X, way.Y) / math.max(way.Magnitude, 1)
		places.Eye = eye * place(Vector3.new(math.clamp(flat.X, -0.6, 0.6) * 3, math.clamp(flat.Y, -0.5, 0.4) * 2.4, 0))
		for index = 1, 4 do
			local swing = math.sin(beat * 1.1 + index * 1.7) * 0.22
			places[`Seal{index}`] = places.High * CFrame.new(places[`Seal{index}Rest`].Position * size) * places[`Seal{index}Rest`].Rotation * CFrame.Angles(0.2 + math.abs(swing), 0, swing)
			local drop = index * 3
			places[`Tail{index}`] = body * place(Vector3.new(math.sin(beat - index * 0.7) * index * 0.7, -drop + 0.5, index * 1.3))
		end

		-- One hand pulls while the other one reaches forward.
		for hand, side in SIDES do
			local step = beat + (if side < 0 then 0 else math.pi)
			local forward, lift = math.cos(step), math.max(math.sin(step), 0)
			local shoulder = body * (Vector3.new(SHOULDER.X * side, SHOULDER.Y, SHOULDER.Z) * size)
			local palm = at * (Vector3.new(side * (15.5 + lift * 2 - danger * 3), 2.4 + lift * 11, -7 - forward * REACH * 0.6 - danger * 5) * size)
			local elbow = (shoulder + palm) / 2 + at.UpVector * (4 + lift * 2) * size + at.RightVector * side * 4.5 * size
			local arm = arms[hand]
			local function stretch(part: BasePart, bone: string, from: Vector3, to: Vector3)
				part.Size = Vector3.new(part.Size.X, part.Size.Y, (to - from).Magnitude * 1.25)
				places[bone] = CFrame.lookAt((from + to) / 2, to, at.UpVector)
			end
			stretch(arm.Upper, `{hand}Upper`, shoulder, elbow)
			stretch(arm.Lower, `{hand}Lower`, elbow, palm)
			local wrist = CFrame.new(palm) * at.Rotation * CFrame.Angles(lift * 0.7 - 0.1, side * 0.16, -side * lift * 0.3)
			places[`{hand}Palm`] = wrist
			places[`{hand}Fingers`] = wrist * place(Vector3.new(0, 0, -2.4)) * CFrame.Angles(lift * 0.6 - (1 - lift) * 0.18, 0, 0) * place(Vector3.new(0, 0, 2.4))
		end
		for index, bone in bones do
			frames[index] = places[bone] * offsets[index]
		end
		light.Brightness = 2.5 + danger * 3 + math.sin(time * 13) * 0.4
		if model:IsDescendantOf(Workspace) then
			Workspace:BulkMoveTo(parts, frames, Enum.BulkMoveMode.FireCFrameChanged)
		else
			for index, part in parts do
				part.CFrame = frames[index]
			end
		end
	end

	local fadedNow = 0
	return {
		Model = model,
		pose = pose,
		setFaded = function(faded: number)
			faded = math.round(faded * 10) / 10
			if faded ~= fadedNow then
				fadedNow = faded
				for _, part in parts do
					part.LocalTransparencyModifier = faded
				end
			end
		end,
		setSmoke = function(isOn: boolean)
			for _, emitter in emitters do
				emitter.Enabled = isOn
			end
			light.Enabled = isOn
		end,
	}
end

return LanternMaw
