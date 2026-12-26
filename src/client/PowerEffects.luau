--!strict
-- For show only: the light, smoke, crows and giants of the ten hero abilities of Shared/Simulation/Powers.
-- PlayerAnimator starts them on every device, by the name of the ability. It adds them to AbilityEffects, which has the
-- tools and turns everything off in low graphics. PowerRoots draws the roots of Deep Forest Emergence.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local PowerState = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Simulation"):WaitForChild("PowerState"))
local AbilityEffects = require(script.Parent:WaitForChild("AbilityEffects"))
local ParkourEffects = require(script.Parent:WaitForChild("ParkourEffects"))
local CameraKick = require(script.Parent:WaitForChild("CameraKick"))
local PowerGuardian = require(script.Parent:WaitForChild("PowerGuardian"))
local PowerScreen = require(script.Parent:WaitForChild("PowerScreen"))
local Numbers = require(ReplicatedStorage.Shared.Simulation:WaitForChild("Powers"):WaitForChild("Numbers"))

local Tools = AbilityEffects.Tools
local ring, puff, sparks, lines, flash, ribbons = Tools.ring, Tools.puff, Tools.sparks, Tools.lines, Tools.flash, Tools.ribbons
local burst, during, pause, getAhead, getFeet, tween = Tools.burst, Tools.during, Tools.pause, Tools.getAhead, Tools.getFeet, Tools.tween

local TEXTURES = "rbxasset://textures/particles/"
local WHITE, UP, OVER = Color3.new(1, 1, 1), Vector3.yAxis, Vector3.new(1, 0, 1)
local HANDS, FOOTS = { "RightHand", "LeftHand" }, { "RightFoot", "LeftFoot" }
local ALL_FOUR = { "RightHand", "LeftHand", "RightFoot", "LeftFoot" }
local RESCUE, PUNCH, SHADOW = Color3.fromRGB(96, 224, 170), Color3.fromRGB(255, 104, 168), Color3.fromRGB(70, 92, 176)
local SIGHT, WIRE, HEAVEN = Color3.fromRGB(226, 220, 255), Color3.fromRGB(126, 226, 214), Color3.fromRGB(255, 214, 110)
local FEATHER, BLOOD = Color3.fromRGB(26, 22, 34), Color3.fromRGB(214, 44, 62)
local FOX, FLAME = Color3.fromRGB(255, 128, 32), Color3.fromRGB(255, 206, 84)
local LEAF, GUARD, GLARE = Color3.fromRGB(122, 214, 96), Color3.fromRGB(142, 72, 255), Color3.fromRGB(226, 196, 255)

local random = Random.new()
local folder = Instance.new("Folder")
folder.Name = "PowerEffects"
folder.Parent = Workspace

local function create(size: Vector3, place: CFrame, color: Color3, clear: number?, material: Enum.Material?): Part
	local part = Instance.new("Part")
	part.Size = size
	part.CFrame = place
	part.Color = color
	part.Transparency = clear or 0
	part.Material = material or Enum.Material.Neon
	part.Anchored = true
	part.CanCollide, part.CanTouch, part.CanQuery = false, false, false
	part.CastShadow = false
	return part
end

-- A place whose top points along a direction, for rings and bursts.
local function facing(place: Vector3, way: Vector3): CFrame
	return CFrame.lookAt(place, place + way, if math.abs(way.Unit.Y) > 0.9 then Vector3.xAxis else UP) * CFrame.Angles(math.rad(-90), 0, 0)
end

local function getLimb(character: Model, name: string): BasePart?
	local part = character:FindFirstChild(name)
	return if part and part:IsA("BasePart") then part else nil
end

local function getVector(humanoid: Humanoid?, name: string): Vector3?
	local value = humanoid and humanoid:GetAttribute(name)
	return if typeof(value) == "Vector3" then value else nil
end

-- A picture of someone's body as it is now, moved to another place.
local function copy(character: Model, move: CFrame, color: Color3?): Model
	local model = Instance.new("Model")
	for _, part in character:GetDescendants() do
		if part:IsA("BasePart") and part.Transparency < 1 and part.Name ~= "HumanoidRootPart" and (part.Parent == character or part:FindFirstAncestorOfClass("Accessory")) then
			local shape = part:Clone()
			for _, item in shape:GetChildren() do
				if not item:IsA("SurfaceAppearance") and not item:IsA("SpecialMesh") and not item:IsA("Decal") then
					item:Destroy()
				end
			end
			shape.Anchored, shape.CanCollide, shape.CanTouch, shape.CanQuery, shape.CastShadow = true, false, false, false, false
			shape.LocalTransparencyModifier = 0
			if color then
				shape.Color = color
			end
			shape.CFrame = move * part.CFrame
			shape.Parent = model
		end
	end
	model.Parent = folder
	return model
end

-- Stones that jump out of the floor in a circle, and fall back.
local function rocks(place: Vector3, wide: number, count: number, color: Color3)
	local stones: { { Part: Part, From: Vector3, Speed: Vector3, Spin: Vector3 } } = {}
	for index = 1, count do
		local angle = index / count * 2 * math.pi + random:NextNumber(-0.25, 0.25)
		local out = Vector3.new(math.cos(angle), 0, math.sin(angle))
		local size = random:NextNumber(0.7, 2.1)
		local part = create(Vector3.new(size, size * 0.7, size * 1.2), CFrame.new(place), color:Lerp(Color3.new(), random:NextNumber(0, 0.35)), 0, Enum.Material.Slate)
		part.Parent = folder
		table.insert(stones, { Part = part, From = place + out * wide * random:NextNumber(0.4, 1), Speed = out * random:NextNumber(8, 22) + UP * random:NextNumber(26, 52), Spin = random:NextUnitVector() * 9 })
	end
	local began = os.clock()
	while os.clock() - began < 1 do
		local age = os.clock() - began
		for _, stone in stones do
			local place2 = stone.From + stone.Speed * age - UP * 60 * age * age
			stone.Part.CFrame = CFrame.new(place2) * CFrame.Angles(stone.Spin.X * age, stone.Spin.Y * age, stone.Spin.Z * age)
			stone.Part.Transparency = math.clamp((age - 0.7) / 0.3, 0, 1)
		end
		RunService.PreRender:Wait()
	end
	for _, stone in stones do
		stone.Part:Destroy()
	end
end

-- Glowing cracks that run out over the floor.
local function cracks(place: Vector3, long: number, count: number, color: Color3)
	for index = 1, count do
		local angle = index / count * 2 * math.pi + random:NextNumber(-0.2, 0.2)
		local from = place + UP * 0.12
		for piece = 1, 3 do
			angle += random:NextNumber(-0.5, 0.5)
			local far = long / 3 * random:NextNumber(0.7, 1.1)
			local to = from + Vector3.new(math.cos(angle), 0, math.sin(angle)) * far
			local wide = 0.5 / piece
			local part = create(Vector3.new(wide, 0.06, 0.1), CFrame.lookAt(from, to), color)
			part.Parent = folder
			local place2 = CFrame.lookAt((from + to) / 2, to)
			task.delay((piece - 1) * 0.05, tween, part, 0.1, { Size = Vector3.new(wide, 0.06, far), CFrame = place2 }, nil)
			task.delay(0.4 + piece * 0.08, tween, part, 0.45, { Transparency = 1, Size = Vector3.new(0.02, 0.06, far) }, nil)
			task.delay(1.2, part.Destroy, part)
			from = to
		end
	end
end

-- A crescent of light, thick in the middle and thin at its ends. It lies flat in place, with its middle ahead. move is how
-- far it flies and turns before it is gone.
local function crescent(place: CFrame, radius: number, wide: number, color: Color3, time: number, move: CFrame?, half: number?)
	local hub = create(Vector3.one * 0.1, place, color, 1)
	local angle = math.rad(half or 74)
	local bend = 4 / 3 * math.tan(angle / 4) * radius
	local function point(at: number): Attachment
		local attachment = Instance.new("Attachment")
		attachment.CFrame = CFrame.Angles(0, -at, 0) * CFrame.new(radius, 0, 0) * CFrame.Angles(0, math.rad(-90), 0)
		attachment.Parent = hub
		return attachment
	end
	local ahead = math.rad(-90)
	local points = { point(ahead - angle), point(ahead), point(ahead + angle) }
	for layer = 1, 2 do
		local thick = if layer == 1 then wide else wide * 0.36
		for side = 1, 2 do
			local beam = Instance.new("Beam")
			beam.Attachment0, beam.Attachment1 = points[side], points[side + 1]
			beam.Color = ColorSequence.new(if layer == 1 then color else color:Lerp(WHITE, 0.85))
			beam.Transparency = NumberSequence.new(if layer == 1 then 0.25 else 0)
			beam.Width0, beam.Width1 = if side == 1 then 0 else thick, if side == 1 then thick else 0
			beam.CurveSize0, beam.CurveSize1 = bend, bend
			beam.Segments, beam.FaceCamera, beam.ZOffset = 14, true, layer * 0.1
			beam.LightEmission, beam.LightInfluence = 0.6, 0
			beam.Parent = hub
			task.delay(time * 0.35, tween, beam, time * 0.65, { Width0 = 0, Width1 = 0 }, Enum.EasingStyle.Sine)
		end
	end
	hub.Parent = folder
	if move then
		tween(hub, time, { CFrame = place * move }, Enum.EasingStyle.Quad)
	end
	task.delay(time + 0.05, hub.Destroy, hub)
end

-- A bubble of pressure that bursts outwards.
local function dome(place: Vector3, wide: number, color: Color3, time: number)
	for layer = 1, 2 do
		local ball = create(Vector3.one, CFrame.new(place), color, if layer == 1 then 0 else 0.72, if layer == 1 then Enum.Material.ForceField else Enum.Material.Neon)
		ball.Shape = Enum.PartType.Ball
		ball.Parent = folder
		tween(ball, time * (if layer == 1 then 1 else 0.6), { Size = Vector3.one * wide * (if layer == 1 then 1 else 0.7), Transparency = 1 })
		task.delay(time + 0.05, ball.Destroy, ball)
	end
end

-- A pillar of light that shoots up from a place, and gets thinner until it is gone.
local function pillar(floor: Vector3, wide: number, high: number, color: Color3, time: number)
	for layer = 1, 2 do
		local thick = if layer == 1 then wide else wide * 0.45
		local upright = CFrame.new(floor + UP * high / 2) * CFrame.Angles(0, 0, math.rad(90))
		local part = create(Vector3.new(high * 0.2, thick * 0.4, thick * 0.4), CFrame.new(floor + UP * high * 0.1) * upright.Rotation, if layer == 1 then color else color:Lerp(WHITE, 0.8), if layer == 1 then 0.55 else 0.15)
		part.Shape = Enum.PartType.Cylinder
		part.Parent = folder
		tween(part, 0.12, { Size = Vector3.new(high, thick, thick), CFrame = upright })
		task.delay(0.14, tween, part, time - 0.14, { Size = Vector3.new(high, 0.05, 0.05), Transparency = 1 }, Enum.EasingStyle.Sine)
		task.delay(time + 0.05, part.Destroy, part)
	end
end

-- Slabs of the floor that are pushed up around a place, stay for a moment and sink away.
local function crater(floor: Vector3, wide: number, count: number, color: Color3, stays: number)
	for index = 1, count do
		local angle = index / count * 2 * math.pi + random:NextNumber(-0.12, 0.12)
		local out = Vector3.new(math.cos(angle), 0, math.sin(angle))
		local size = Vector3.new(random:NextNumber(0.24, 0.42) * wide, random:NextNumber(0.5, 1), random:NextNumber(0.2, 0.4) * wide)
		local up = CFrame.lookAt(floor + out * wide * random:NextNumber(0.85, 1.1), floor) * CFrame.Angles(math.rad(-random:NextNumber(24, 58)), 0, math.rad(random:NextNumber(-14, 14)))
		local part = create(size, up - UP * 2.5, color:Lerp(Color3.new(), random:NextNumber(0, 0.3)), 0, Enum.Material.Slate)
		part.Parent = folder
		tween(part, 0.14, { CFrame = up }, Enum.EasingStyle.Back)
		task.delay(stays, tween, part, 0.45, { CFrame = up - UP * 3, Transparency = 1 }, Enum.EasingStyle.Quad)
		task.delay(stays + 0.5, part.Destroy, part)
	end
end

-- Shards of light that are sucked in from all sides, for as long as a power gathers.
local function gather(root: BasePart, color: Color3, seconds: number, isOwn: boolean)
	local ends = os.clock() + seconds
	while os.clock() < ends and root.Parent do
		for _ = 1, if isOwn then 5 else 2 do
			local out = random:NextUnitVector()
			local from = root.Position + out * random:NextNumber(8, 15)
			local shard = create(Vector3.new(0.12, 0.12, random:NextNumber(1.4, 3.4)), CFrame.lookAt(from, root.Position), color:Lerp(WHITE, random:NextNumber(0, 0.5)), 0.1)
			shard.Parent = folder
			tween(shard, 0.26, { CFrame = CFrame.lookAt(root.Position + out, root.Position), Size = Vector3.new(0.03, 0.03, 0.6), Transparency = 0.5 }, Enum.EasingStyle.Quad)
			task.delay(0.27, shard.Destroy, shard)
		end
		ring(getFeet(root), 13, 0.3, color, 0.14)
		pause(0.05)
	end
end

type Effect = (character: Model, root: BasePart, isOn: () -> boolean, isOwn: boolean) -> ()
local EFFECTS: { [string]: Effect } = {}

-- Wind that is cut in two: a pair of ribbons beside the player, and rings they shoot through.
EFFECTS.RescueRush = function(character: Model, root: BasePart, _: () -> boolean, isOwn: boolean)
	local ahead, start = getAhead(root), root.Position
	local along = CFrame.lookAlong(start, ahead)
	flash(root, RESCUE, 0.45)
	if isOwn then
		PowerScreen.rush(0.42, RESCUE, 1)
	end
	dome(start - ahead, 15, RESCUE, 0.36)
	ring(facing(start - ahead, ahead), 20, 0.42, RESCUE, 0.6)
	ring(facing(start - ahead * 2, ahead), 12, 0.36, WHITE, 0.36)
	puff(getFeet(root) * facing(Vector3.zero, -ahead).Rotation, if isOwn then 30 else 12, 30, Vector2.new(34, 70))
	cracks(getFeet(root).Position, 8, if isOwn then 6 else 3, RESCUE)
	-- Two blades of wind that cut the air on both sides.
	for _, side in { -1, 1 } do
		crescent(along * CFrame.new(side * 1.5, 0, 0) * CFrame.Angles(0, 0, math.rad(side * 52)), 7, 1.7, RESCUE, 0.5, CFrame.new(0, 0, -24))
	end
	task.spawn(ribbons, character, ALL_FOUR, RESCUE, 0.5, during(0.44))
	for number = 1, 6 do
		pause(0.04)
		ring(facing(root.Position + ahead * 2, ahead), 14 - number * 1.4, 0.34, if number % 2 == 0 then WHITE else RESCUE, 0.32)
		lines(root.Position + ahead * 4, -ahead, if isOwn then 9 else 3, RESCUE, 3.6, 15)
	end
	sparks(facing(root.Position, ahead), RESCUE, if isOwn then 34 else 12, 34, Vector2.new(50, 50))
	pause(0.06) -- and the floor smokes where they brake
	puff(getFeet(root) * facing(Vector3.zero, ahead).Rotation, if isOwn then 16 else 6, 20, Vector2.new(26, 60))
	crescent(getFeet(root) * CFrame.new(0, 0.4, 0) * along.Rotation, 6, 1, WHITE, 0.4, CFrame.new(0, 0, -5))
end

-- The air itself is hit: rings that grow far ahead, a spray of petals, and dust that is blown away.
-- A giant fist of light flies where they punch.
local function throwFist(place: CFrame, size: number, far: number, time: number)
	local parts: { Part } = {}
	local spots: { CFrame } = {}
	local function add(shape: Vector3, spot: CFrame, color: Color3, clear: number)
		local part = create(shape * size, place * CFrame.new(spot.Position * size) * spot.Rotation, color, clear)
		local mesh = Instance.new("SpecialMesh")
		mesh.MeshType = Enum.MeshType.Sphere
		mesh.Parent = part
		part.Parent = folder
		table.insert(parts, part)
		table.insert(spots, CFrame.new(spot.Position * size) * spot.Rotation)
	end
	add(Vector3.new(1.15, 1, 1), CFrame.new(0, 0, 0.35), PUNCH, 0.3)
	for finger = 0, 3 do
		add(Vector3.new(0.34, 0.5, 0.62), CFrame.new((finger - 1.5) * 0.29, 0.2, -0.24), PUNCH:Lerp(WHITE, 0.3), 0.15)
		add(Vector3.new(0.32, 0.36, 0.5), CFrame.new((finger - 1.5) * 0.29, -0.2, -0.16), PUNCH, 0.15)
	end
	add(Vector3.new(0.72, 0.32, 0.34), CFrame.new(-0.1, -0.42, -0.3) * CFrame.Angles(0, 0, 0.3), PUNCH:Lerp(WHITE, 0.3), 0.15)
	add(Vector3.new(0.8, 0.76, 1.7), CFrame.new(0, 0, 1.2), PUNCH, 0.6)
	add(Vector3.new(1.4, 1.3, 2.6), CFrame.new(0, 0, 1.2), Color3.fromRGB(255, 190, 220), 0.82)
	for index, part in parts do
		local ends = place * CFrame.new(0, 0, -far) * CFrame.new(spots[index].Position * 1.5) * spots[index].Rotation
		tween(part, time, { CFrame = ends, Size = part.Size * 1.5 })
		task.delay(time * 0.5, tween, part, time * 0.5, { Transparency = 1 }, Enum.EasingStyle.Sine)
		task.delay(time + 0.05, part.Destroy, part)
	end
end

EFFECTS.ChakraPunch = function(character: Model, root: BasePart, _: () -> boolean, isOwn: boolean)
	task.spawn(ribbons, character, { "RightHand" }, PUNCH, 0.8, during(0.5))
	crescent(CFrame.new(root.Position), 5, 1.2, PUNCH, 0.3, CFrame.Angles(0, math.rad(200), 0), 88)
	pause(0.13)
	local ahead = (root.CFrame.LookVector * OVER).Unit
	local from = root.Position + ahead * 2.4 + UP * 0.6
	local along = CFrame.lookAlong(from, ahead)
	flash(root, PUNCH, 0.6)
	if isOwn then
		PowerScreen.impact()
		PowerScreen.rush(0.4, PUNCH, 0.9)
	end
	throwFist(along * CFrame.new(0, 1.5, -5), if isOwn then 7.5 else 6, 40, 0.6)
	dome(from + ahead * 3, 24, PUNCH, 0.42)
	crater(getFeet(root).Position, 6.5, if isOwn then 11 else 6, Color3.fromRGB(126, 116, 108), 0.8)
	cracks(getFeet(root).Position + ahead * 3, 16, if isOwn then 9 else 4, PUNCH)
	puff(getFeet(root) * facing(Vector3.zero, ahead).Rotation, if isOwn then 34 else 12, 46, Vector2.new(30, 70))
	sparks(facing(from, ahead), PUNCH, if isOwn then 60 else 20, 70, Vector2.new(34, 34))
	burst(facing(from, ahead), { Texture = TEXTURES .. "sparkles_main.dds", Color = Color3.fromRGB(255, 190, 220), Count = if isOwn then 44 else 16, Size = 1.1, Speed = 44, Life = 1.2, Spread = Vector2.new(50, 50), Glow = 0.6 })
	for number, shape in { { 3, 14, 1 }, { 11, 22, 0.8 }, { 21, 31, 0.7 }, { 34, 42, 0.6 } } do
		local place = from + ahead * shape[1]
		ring(facing(place, ahead), shape[2], 0.5, if number % 2 == 1 then PUNCH else WHITE, shape[3])
		lines(place, ahead, if isOwn then 12 else 4, PUNCH, shape[2] * 0.4, 24)
		pause(0.045)
	end
end

-- A dark clone under the player throws them up, and goes up in smoke.
EFFECTS.CloneBoost = function(character: Model, root: BasePart, _: () -> boolean, isOwn: boolean)
	local feet = getFeet(root)
	local smoke: any = { Texture = TEXTURES .. "smoke_main.dds", Color = Color3.fromRGB(222, 226, 244), Count = if isOwn then 30 else 12, Size = 2.8, Speed = 17, Life = 0.7, Spread = Vector2.new(180, 180), Glow = 0.3 }
	-- Three clones stand in a triangle and throw together.
	local clones: { Model } = {}
	local spots = { Vector3.new(0, -2.4, 0), Vector3.new(-3.2, -2.9, 1.6), Vector3.new(3.2, -2.9, 1.6) }
	for index, spot in spots do
		if index == 1 or isOwn then
			local place = CFrame.new(feet.Position) * CFrame.Angles(0, math.rad(({ 180, 100, 260 })[index]), 0) * CFrame.new(-root.Position)
			table.insert(clones, copy(character, CFrame.new(root.CFrame:VectorToWorldSpace(spot * OVER) + UP * spot.Y) * place, SHADOW:Lerp(Color3.new(), 0.2)))
		end
	end
	burst(feet, smoke)
	flash(root, SHADOW, 0.5)
	if isOwn then
		PowerScreen.rush(0.4, SHADOW:Lerp(WHITE, 0.4), 0.8)
	end
	pillar(feet.Position - UP * 3, 6, 40, SHADOW:Lerp(WHITE, 0.2), 0.5)
	dome(feet.Position, 18, SHADOW:Lerp(WHITE, 0.2), 0.42)
	ring(feet, 26, 0.5, SHADOW, 0.6)
	ring(feet * CFrame.new(0, 0.8, 0), 15, 0.42, WHITE, 0.34)
	lines(feet.Position, UP, if isOwn then 26 else 9, SHADOW:Lerp(WHITE, 0.2), 4, 24)
	task.spawn(ribbons, character, ALL_FOUR, SHADOW:Lerp(WHITE, 0.35), 0.44, during(0.8))
	for number = 1, 4 do
		pause(0.08)
		ring(getFeet(root), 12 - number * 1.6, 0.4, if number % 2 == 0 then WHITE else SHADOW, 0.3)
		crescent(getFeet(root) * CFrame.Angles(math.rad(14), number * 1.7, 0), 5, 0.9, SHADOW:Lerp(WHITE, 0.3), 0.36, CFrame.Angles(0, -2.4, 0), 80)
	end
	for _, clone in clones do
		clone:Destroy()
	end
	smoke.Count //= 2
	for index = 1, #clones do
		burst(CFrame.new(feet.Position + root.CFrame:VectorToWorldSpace(spots[index] * OVER) + UP * spots[index].Y), smoke)
	end
end

-- A pulse from the eyes over the whole course. Only the player sees what it shows: PowerFocus.
EFFECTS.ByakuganFocus = function(character: Model, root: BasePart, isOn: () -> boolean, isOwn: boolean)
	task.spawn(gather, root, SIGHT, 0.14, isOwn)
	pause(0.22)
	local head = getLimb(character, "Head")
	local place = CFrame.new(if head then head.Position else root.Position)
	flash(root, SIGHT, 0.9)
	if isOwn then
		PowerScreen.impact()
		PowerScreen.rush(0.5, SIGHT, 0.7)
	end
	-- An eye as big as a house opens behind the head: a lid above, one below, and an iris that turns.
	local look = (root.CFrame.LookVector * OVER).Unit
	local eye = CFrame.lookAlong(place.Position - look * 2.5 + UP * 5, UP, look) -- its rings stand upright
	for _, side in { -1, 1 } do
		crescent(eye * CFrame.Angles(0, if side == 1 then 0 else math.pi, 0) * CFrame.new(0, 0, 9), 16, 1.5, SIGHT, 1, CFrame.new(0, 0, -2.4), 46)
	end
	for number, wide in { 13, 8.5, 4 } do
		ring(eye, wide, 0.9 + number * 0.1, if number == 2 then WHITE else SIGHT, 0.5)
	end
	for index = 1, 12 do -- veins
		local way = eye:VectorToWorldSpace(Vector3.new(math.cos(index * math.pi / 6), 0, math.sin(index * math.pi / 6)))
		lines(eye.Position + way * 7, way, if isOwn then 2 else 1, SIGHT, 0.5, 9)
	end
	for number = 1, 4 do
		dome(place.Position, 26 + number * 34, SIGHT, 0.7 + number * 0.12)
		ring(place, 26 + number * 34, 0.8 + number * 0.14, if number % 2 == 0 then WHITE else SIGHT, 0.6)
		pause(0.09)
	end
	sparks(place, SIGHT, if isOwn then 34 else 12, 22, Vector2.new(180, 180))
	while isOn() and root.Parent do -- a slow halo while it lasts
		if head then
			ring(CFrame.new(head.Position), 8, 0.9, SIGHT, 0.16)
			ring(CFrame.new(head.Position) * CFrame.Angles(math.rad(70), os.clock() * 2, 0), 6, 0.8, WHITE, 0.1)
		end
		task.wait(0.5)
	end
end

-- A throwing star on a thin wire flies ahead, bites, and pulls.
EFFECTS.WireShuriken = function(character: Model, root: BasePart, _: () -> boolean, isOwn: boolean)
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	local to = getVector(humanoid, "PwC")
	local hand = getLimb(character, "RightHand")
	if not to or not hand or not humanoid then
		return
	end
	local star = Instance.new("Model")
	for blade = 0, 3 do
		local part = create(Vector3.new(0.3, if blade % 2 == 0 then 1.1 else 0.7, if blade % 2 == 0 then 5.4 else 3.6), CFrame.Angles(math.rad(45 * blade), 0, 0), WIRE:Lerp(WHITE, 0.4))
		part.Parent = star
	end
	star.WorldPivot = CFrame.identity
	local tip = Instance.new("Attachment")
	local tipPart = create(Vector3.one * 0.1, hand.CFrame, WHITE, 1)
	tip.Parent = tipPart
	local grip = Instance.new("Attachment")
	local gripPart = create(Vector3.one * 0.1, hand.CFrame, WHITE, 1)
	grip.Parent = gripPart
	local wires: { Beam } = {}
	for number, wide in { 0.16, 0.7 } do
		local wire = Instance.new("Beam")
		wire.Attachment0, wire.Attachment1 = grip, tip
		wire.Color = ColorSequence.new(if number == 1 then WHITE else WIRE)
		wire.Width0, wire.Width1 = wide, wide
		wire.Transparency = NumberSequence.new(if number == 1 then 0 else 0.6)
		wire.LightEmission, wire.LightInfluence, wire.FaceCamera, wire.Segments = 0.6, 0, true, 14
		wire.Parent = gripPart
		wires[number] = wire
	end
	star.Parent, tipPart.Parent, gripPart.Parent = folder, folder, folder
	local target = to - UP * 2.6
	local from, began, hasHit = hand.Position, os.clock(), false
	task.spawn(ribbons, character, ALL_FOUR, WIRE, 0.36, during(0.7))
	flash(root, WIRE, 0.5)
	crescent(CFrame.lookAt(from, target) * CFrame.Angles(0, 0, math.rad(70)), 6, 1.2, WIRE, 0.36, CFrame.new(0, 0, -9))
	if isOwn then
		PowerScreen.rush(0.6, WIRE, 1)
	end
	local passed = 0
	while os.clock() - began < 1 and root.Parent and (PowerState.getDo(humanoid) == PowerState.Does.Wire or os.clock() - began < 0.12) do
		RunService.PreRender:Wait()
		local share = math.min((os.clock() - began) / 0.09, 1)
		local place = from:Lerp(target, share)
		local way = target - from
		if os.clock() - passed > 0.06 and hasHit then -- they are pulled through rings
			passed = os.clock()
			ring(facing(root.Position, way), 11, 0.34, WIRE, 0.28)
		end
		star:PivotTo(CFrame.lookAt(place, place + way) * CFrame.Angles(if share < 1 then os.clock() * 40 else 0.6, 0, 0))
		tipPart.CFrame, gripPart.CFrame = CFrame.new(place), CFrame.new(hand.Position)
		local slack = if share < 1 then 0 else math.max(0, 0.3 - (os.clock() - began)) * 3
		for _, wire in wires do
			wire.CurveSize0, wire.CurveSize1 = slack, -slack
		end
		if share == 1 and not hasHit then
			hasHit = true
			ring(CFrame.new(place), 18, 0.45, WIRE, 0.5)
			ring(facing(place, way), 12, 0.4, WHITE, 0.34)
			dome(place, 13, WIRE, 0.4)
			cracks(place, 9, if isOwn then 8 else 4, WIRE)
			task.spawn(rocks, place, 2, if isOwn then 10 else 4, Color3.fromRGB(126, 116, 108))
			sparks(CFrame.new(place), WIRE, if isOwn then 40 else 14, 34, Vector2.new(80, 80))
			lines(root.Position, way.Unit, if isOwn then 20 else 7, WIRE, 3.6, 26)
		end
	end
	star:Destroy()
	tipPart:Destroy()
	gripPart:Destroy()
	ring(getFeet(root), 16, 0.45, WIRE, 0.4)
	puff(getFeet(root), if isOwn then 18 else 7, 18, Vector2.new(85, 85))
end

-- Gold gathers in the heel and streaks down with it.
EFFECTS.HeavenlyStomp = function(character: Model, root: BasePart, isOn: () -> boolean, isOwn: boolean)
	flash(root, HEAVEN, 0.4)
	task.spawn(ribbons, character, { "RightFoot" }, HEAVEN, 1, isOn)
	task.spawn(gather, root, HEAVEN, 0.16, isOwn)
	-- Heaven opens: rings high above, and light that falls on them.
	for number = 1, 3 do
		ring(CFrame.new(root.Position + UP * (8 + number * 9)), 10 + number * 9, 0.6, if number == 2 then WHITE else HEAVEN, 0.6)
	end
	crescent(root.CFrame * CFrame.Angles(0, 0, math.rad(90)), 5, 1.6, HEAVEN, 0.3, CFrame.Angles(0, math.rad(-190), 0), 88)
	pause(0.12)
	local foot = getLimb(character, "RightFoot")
	if foot then
		ring(CFrame.new(foot.Position), 12, 0.26, HEAVEN, 0.6)
		sparks(CFrame.new(foot.Position), HEAVEN, if isOwn then 26 else 10, 18, Vector2.new(180, 180))
	end
	while isOn() and root.Parent do
		lines(root.Position, UP, if isOwn then 7 else 2, HEAVEN, 4, 22)
		pause(0.04)
	end
end

-- The heel hits: the floor breaks, everything is blown off, and the player shoots into the sky.
EFFECTS.StompLaunch = function(character: Model, root: BasePart, _: () -> boolean, isOwn: boolean)
	local floor = getFeet(root)
	local STONE = Color3.fromRGB(126, 116, 108)
	flash(root, HEAVEN, 1)
	if isOwn then
		PowerScreen.impact()
		PowerScreen.rush(0.7, HEAVEN, 1)
	end
	pillar(floor.Position, 15, 170, HEAVEN, 0.75)
	dome(floor.Position, 54, HEAVEN, 0.6)
	crater(floor.Position, 8, if isOwn then 12 else 6, STONE, 1.3)
	crater(floor.Position, 14, if isOwn then 16 else 7, STONE, 1.1)
	task.spawn(rocks, floor.Position, 12, if isOwn then 30 else 11, STONE)
	cracks(floor.Position, 30, if isOwn then 14 else 6, HEAVEN)
	ring(floor * CFrame.new(0, 0.3, 0), 40, 0.45, WHITE, 1.1)
	ring(floor * CFrame.new(0, 0.6, 0), 84, 0.7, HEAVEN, 1.2)
	burst(floor, { Texture = TEXTURES .. "smoke_main.dds", Color = Color3.fromRGB(226, 212, 190), Count = if isOwn then 56 else 20, Size = 4, Speed = 70, Life = 1.1, Spread = Vector2.new(88, 88), Glow = 0.1 })
	lines(floor.Position, UP, if isOwn then 36 else 12, HEAVEN, 7, 44)
	-- A lotus of light opens around the crater.
	for petal = 1, 8 do
		crescent(floor * CFrame.Angles(0, petal * math.pi / 4, 0) * CFrame.new(0, 1, -7) * CFrame.Angles(math.rad(62), 0, 0), 6, 1.3, if petal % 2 == 0 then WHITE else HEAVEN, 0.7, CFrame.new(0, 0, -6), 62)
	end
	task.spawn(ribbons, character, ALL_FOUR, HEAVEN, 0.5, during(1.1))
	pause(0.1)
	ring(floor * CFrame.new(0, 0.2, 0), 120, 0.9, HEAVEN, 0.7)
	for number = 1, 6 do
		ring(getFeet(root), 18 - number * 1.6, 0.5, if number % 2 == 0 then HEAVEN else WHITE, 0.4)
		crescent(CFrame.new(root.Position) * CFrame.Angles(math.rad(12), number * 2, 0), 5.5, 0.9, HEAVEN, 0.4, CFrame.Angles(0, -2.6, 0), 80)
		pause(0.08)
	end
end

-- A crow: a body and two wings that beat.
type Crow = { Body: Part, Wings: { Part }, From: Vector3, By: Vector3, To: Vector3, Late: number, Beat: number, Size: number }
local function flap(crow: Crow, place: Vector3, way: Vector3, now: number)
	local size = crow.Size
	local frame = CFrame.lookAt(place, place + (if way.Magnitude > 0.01 then way else Vector3.zAxis))
	crow.Body.CFrame = frame
	local angle = math.sin(now * 26 + crow.Beat) * 0.95
	crow.Wings[1].CFrame = frame * CFrame.Angles(0, 0, angle) * CFrame.new(0.75 * size, 0, 0)
	crow.Wings[2].CFrame = frame * CFrame.Angles(0, 0, -angle) * CFrame.new(-0.75 * size, 0, 0)
end

-- The player falls apart into crows. They fly to the safe place, and become the player again.
EFFECTS.CrowSubstitution = function(character: Model, root: BasePart, isOn: () -> boolean, isOwn: boolean)
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	local from, to = getVector(humanoid, "PwA"), getVector(humanoid, "PwB")
	if not from or not to then
		return
	end
	local show = ParkourEffects.hide(character)
	local feathers: any = { Texture = TEXTURES .. "smoke_main.dds", Color = FEATHER, Count = if isOwn then 44 else 16, Size = 2.4, Speed = 26, Life = 0.9, Spread = Vector2.new(180, 180), Glow = 0 }
	burst(CFrame.new(from), feathers)
	if isOwn then
		PowerScreen.impact()
		PowerScreen.rush(0.5, BLOOD, 0.8)
	end
	-- A red moon stands behind both places.
	local function rise(place: Vector3)
		local way = to - from
		local moon = CFrame.lookAlong(place + UP * 5 + (if (way * OVER).Magnitude > 1 then (way * OVER).Unit else Vector3.zAxis) * 7, UP, Vector3.xAxis)
		dome(place, 20, BLOOD, 0.45)
		ring(moon, 24, 0.7, BLOOD, 1)
		ring(CFrame.new(place), 26, 0.5, BLOOD, 0.5)
		for blade = 1, 3 do
			crescent(CFrame.new(place) * CFrame.Angles(random:NextNumber(-0.9, 0.9), blade * 2.1, 0), 7, 1.3, if blade == 2 then FEATHER else BLOOD, 0.4, CFrame.Angles(0, 2, 0), 80)
		end
	end
	rise(from)
	local crows: { Crow } = {}
	for index = 1, if isOwn then 40 else 14 do
		local size = if index == 1 then 5.5 elseif index < 6 then random:NextNumber(1.8, 2.6) else random:NextNumber(0.75, 1.35)
		local crow: Crow = {
			Body = create(Vector3.new(0.34, 0.34, 1.3) * size, CFrame.new(from), FEATHER, 0, Enum.Material.SmoothPlastic),
			Wings = {},
			From = from + random:NextUnitVector() * 1.8,
			By = (from + to) / 2 + UP * 12 + random:NextUnitVector() * 15,
			To = to + random:NextUnitVector() * 1.6,
			Late = random:NextNumber(0, 0.14),
			Beat = index * 1.7,
			Size = size,
		}
		for side = 1, 2 do
			crow.Wings[side] = create(Vector3.new(1.4, 0.07, 0.75) * size, CFrame.new(from), if index % 4 == 0 then BLOOD:Lerp(FEATHER, 0.55) else FEATHER, 0, Enum.Material.SmoothPlastic)
			crow.Wings[side].Parent = folder
		end
		crow.Body.Parent = folder
		crows[index] = crow
	end
	local began, isBack, last = os.clock(), false, 0
	while os.clock() - began < 1.05 do
		RunService.PreRender:Wait()
		local age = os.clock() - began
		for _, crow in crows do
			local share = math.clamp((age - crow.Late) / 0.46, 0, 1)
			local place = crow.From:Lerp(crow.By, share):Lerp(crow.By:Lerp(crow.To, share), share)
			local way = (crow.By - crow.From):Lerp(crow.To - crow.By, share)
			if isBack then -- a few fly off
				local left = age - last
				place = crow.To + (crow.To - to).Unit * left * 48 + UP * left * 22
				way = crow.To - to + UP * 0.6
				for _, part in { crow.Body, crow.Wings[1], crow.Wings[2] } do
					part.Transparency = math.clamp(left / 0.4, 0, 1)
				end
			end
			flap(crow, place, way, age)
		end
		if not isBack and (not isOn() or age > 0.62) then
			isBack, last = true, age
			show()
			burst(CFrame.new(to), feathers)
			rise(to)
			cracks(to - UP * 3.1, 10, if isOwn then 7 else 3, BLOOD)
		end
	end
	if not isBack then
		show()
	end
	for _, crow in crows do
		crow.Body:Destroy()
		crow.Wings[1]:Destroy()
		crow.Wings[2]:Destroy()
	end
end

-- A flame that is always there, on a part.
local function addFire(home: Instance, color: Color3, size: number, rate: number, speed: number): ParticleEmitter
	local fire = Instance.new("ParticleEmitter")
	fire.Texture = "rbxasset://textures/particles/fire_main.dds"
	fire.Color = ColorSequence.new(color:Lerp(WHITE, 0.4), color)
	fire.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, size), NumberSequenceKeypoint.new(1, 0) })
	fire.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.5), NumberSequenceKeypoint.new(1, 1) })
	fire.Lifetime = NumberRange.new(0.3, 0.55)
	fire.Speed = NumberRange.new(speed * 0.5, speed)
	fire.Acceleration = UP * 9
	fire.Rotation, fire.RotSpeed = NumberRange.new(0, 360), NumberRange.new(-90, 90)
	fire.LightEmission, fire.LightInfluence = 0.8, 0
	fire.Rate = rate
	fire.Parent = home
	return fire
end

type Bone = { Part: BasePart, Place: CFrame, Joint: string }
type Builder = {
	Model: Model,
	Bones: { Bone },
	add: (joint: string, size: Vector3, place: CFrame, color: Color3, clear: number, isRound: boolean) -> (),
	limb: (joint: string, from: Vector3, to: Vector3, thick: number, color: Color3, clear: number) -> (), -- a long round piece
	bow: (joint: string, from: Vector3, by: Vector3, to: Vector3, count: number, thick: number, thin: number, color: Color3, clear: number) -> (), -- bends towards by, and gets thinner
}
-- What giants are made of: glowing pieces that each belong to a joint.
local function startGiant(tall: number): Builder
	local model = Instance.new("Model")
	model.Name = "Giant"
	local bones: { Bone } = {}
	local function add(joint: string, size: Vector3, place: CFrame, color: Color3, clear: number, isRound: boolean)
		local part = create(size * tall, CFrame.identity, color, clear)
		if isRound then
			local mesh = Instance.new("SpecialMesh")
			mesh.MeshType = Enum.MeshType.Sphere
			mesh.Parent = part
		end
		part.Parent = model
		table.insert(bones, { Part = part, Place = place.Rotation + place.Position * tall, Joint = joint })
	end
	local function getUp(way: Vector3): Vector3
		return if math.abs(way.Unit.Y) > 0.95 then Vector3.xAxis else UP
	end
	local function limb(joint: string, from: Vector3, to: Vector3, thick: number, color: Color3, clear: number)
		add(joint, Vector3.new(thick, thick, (to - from).Magnitude + thick * 0.8), CFrame.lookAt((from + to) / 2, to, getUp(to - from)), color, clear, true)
	end
	local function bow(joint: string, from: Vector3, by: Vector3, to: Vector3, count: number, thick: number, thin: number, color: Color3, clear: number)
		local before = from
		for index = 1, count do
			local share = index / count
			local place = from:Lerp(by, share):Lerp(by:Lerp(to, share), share)
			local wide = thick + (thin - thick) * (index - 0.5) / count
			add(joint, Vector3.new(wide, wide, (place - before).Magnitude + wide * 0.4), CFrame.lookAt((before + place) / 2, place, getUp(place - before)), color, clear, false)
			before = place
		end
	end
	return { Model = model, Bones = bones, add = add, limb = limb, bow = bow }
end

-- The head of a giant fox, all fire. Its jaw is a joint of its own.
local function buildFox(): Builder
	local giant = startGiant(1)
	-- Dark fire, or everything would glow the same and nobody could read the face.
	local DEEP, HOT, BODY = Color3.fromRGB(112, 24, 6), Color3.fromRGB(255, 226, 120), Color3.fromRGB(196, 62, 12)
	local add, bow = giant.add, giant.bow
	add("Head", Vector3.new(9, 7, 8), CFrame.new(0, 0, 1.5), BODY, 0.05, true)
	add("Head", Vector3.new(4.6, 3.2, 7.5), CFrame.new(0, -0.7, -4) * CFrame.Angles(math.rad(-10), 0, 0), FOX, 0, true)
	add("Head", Vector3.new(1.3, 0.9, 1), CFrame.new(0, 0, -7.6), Color3.fromRGB(40, 12, 10), 0, true)
	add("Jaw", Vector3.new(3.6, 1.3, 6.4), CFrame.new(0, -0.4, -3.2), BODY, 0.05, true)
	add("Jaw", Vector3.new(2, 0.6, 5), CFrame.new(0, 0.3, -3), Color3.fromRGB(150, 14, 20), 0, true)
	for _, side in { -1, 1 } do
		-- Tall ears, angry eyes and brows, whisker marks and wild fur.
		bow("Head", Vector3.new(side * 3, 2.4, 1.6), Vector3.new(side * 5, 6, 1.8), Vector3.new(side * 5.4, 11.5, 0.6), 8, 3.2, 0.2, BODY, 0)
		bow("Head", Vector3.new(side * 3.1, 3, 0.4), Vector3.new(side * 4.8, 6, 0.2), Vector3.new(side * 5.2, 9.6, -0.4), 7, 1.5, 0.1, DEEP, 0)
		add("Head", Vector3.new(3.4, 1.7, 0.6), CFrame.new(side * 2.4, 1.3, -2.1) * CFrame.Angles(0, side * math.rad(-22), side * math.rad(26)), DEEP, 0, true)
		add("Head", Vector3.new(2.7, 1.05, 0.7), CFrame.new(side * 2.3, 1.3, -2.45) * CFrame.Angles(0, side * math.rad(-22), side * math.rad(26)), HOT, 0, true)
		add("Head", Vector3.new(0.3, 0.75, 0.3), CFrame.new(side * 2.2, 1.3, -2.8) * CFrame.Angles(0, 0, side * math.rad(8)), Color3.fromRGB(60, 8, 8), 0, true)
		bow("Head", Vector3.new(side * 0.9, 1.6, -3.2), Vector3.new(side * 2.6, 2.4, -2.9), Vector3.new(side * 4.6, 4, -1.4), 4, 0.8, 0.2, DEEP, 0)
		for mark = 0, 2 do
			bow("Head", Vector3.new(side * 2.4, -0.4 - mark * 0.7, -2.6), Vector3.new(side * 4.4, -0.2 - mark * 0.8, -1.4), Vector3.new(side * 6.4, 0.3 - mark * 1.1, 0.4), 4, 0.3, 0.08, Color3.fromRGB(70, 16, 10), 0)
		end
		for tuft = 0, 4 do
			bow("Head", Vector3.new(side * 3.6, 1.6 - tuft * 1.1, 2), Vector3.new(side * 6.4, 1 - tuft * 1.5, 3), Vector3.new(side * (8.8 - tuft * 0.6), 2 - tuft * 2.4, 5.5), 6, 1.7, 0.12, if tuft % 2 == 0 then BODY else FOX, 0.05)
		end
		for tooth = 0, 2 do
			local long = if tooth == 0 then 2 else 1
			bow("Head", Vector3.new(side * (1.1 + tooth * 0.3), -1.5, -6.6 + tooth * 1.5), Vector3.new(side * (1.15 + tooth * 0.3), -1.8 - long * 0.5, -6.7 + tooth * 1.5), Vector3.new(side * (0.95 + tooth * 0.3), -1.6 - long, -6.3 + tooth * 1.5), 3, 0.6, 0.06, WHITE, 0)
			bow("Jaw", Vector3.new(side * (0.9 + tooth * 0.25), 0.1, -5.7 + tooth * 1.5), Vector3.new(side * (0.95 + tooth * 0.25), 0.6, -5.8 + tooth * 1.5), Vector3.new(side * (0.85 + tooth * 0.25), long * 0.75, -5.5 + tooth * 1.5), 3, 0.5, 0.06, WHITE, 0)
		end
	end
	for flame = -2, 2 do
		bow("Head", Vector3.new(flame * 1.2, 2.8, 2), Vector3.new(flame * 1.8, 5.6, 4), Vector3.new(flame * 2.6, 6.4 - math.abs(flame), 8), 6, 1.6, 0.1, if flame % 2 == 0 then FOX else BODY, 0.05)
	end
	return giant
end

local function addEdge(model: Model, color: Color3)
	local edge = Instance.new("Highlight") -- one clean line around it all
	edge.FillTransparency, edge.OutlineColor, edge.OutlineTransparency = 1, color, 0.15
	edge.DepthMode = Enum.HighlightDepthMode.Occluded
	edge.Adornee = model
	edge.Parent = model
end

-- It rears up behind the player, roars, and goes up in flames.
local function showFox(root: BasePart, seconds: number, size: number)
	local giant = buildFox()
	local parts: { BasePart }, clears: { number }, sizes: { Vector3 } = {}, {}, {}
	for index, bone in giant.Bones do
		parts[index], clears[index], sizes[index] = bone.Part, bone.Part.Transparency, bone.Part.Size
	end
	addEdge(giant.Model, FLAME)
	giant.Model.Parent = folder
	local began = os.clock()
	while os.clock() - began < seconds and root.Parent do
		local now = os.clock() - began
		local grown = 1 - (1 - math.min(now / 0.3, 1)) ^ 3
		local gone = math.clamp((now - seconds + 0.4) / 0.4, 0, 1)
		local big = size * (0.25 + 0.75 * grown + 0.12 * gone)
		local open = math.rad(8 + 40 * math.clamp((now - 0.1) / 0.18, 0, 1) + 3 * math.sin(now * 31)) * (1 - gone * 0.4)
		local home = CFrame.lookAlong(root.Position, (root.CFrame.LookVector * OVER).Unit)
			* CFrame.new(0, 2.5 * size + 6 * grown * size + gone * 5, 6 * size) * CFrame.Angles(math.rad(14 - 23 * grown), 0, math.rad(5) * math.sin(now * 5))
		local jaw = home * CFrame.new(Vector3.new(0, -1.9, -0.6) * big) * CFrame.Angles(-open, 0, 0)
		local places = table.create(#parts) :: { CFrame }
		for index, bone in giant.Bones do
			local place = bone.Place
			places[index] = (if bone.Joint == "Jaw" then jaw else home) * (place.Rotation + place.Position * big)
			if grown < 1 or gone > 0 then
				bone.Part.Size = sizes[index] * big
				bone.Part.Transparency = 1 - (1 - clears[index]) * grown * (1 - gone) * 0.95
			end
		end
		Workspace:BulkMoveTo(parts, places, Enum.BulkMoveMode.FireCFrameChanged)
		RunService.PreRender:Wait()
	end
	giant.Model:Destroy()
end

-- A cloak of fire with nine long tails that whip behind the player.
local TAILS = 9
EFFECTS.NineTailsRampage = function(character: Model, root: BasePart, isOn: () -> boolean, isOwn: boolean)
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	local scene = if humanoid then PowerState.getScene(humanoid) else 0
	local charge = if scene > 0 then Numbers.Bursts.NineTailsRampage else 0.2
	local clock = os.clock()
	gather(root, FOX, charge - 0.05, isOwn)
	pause(math.max(charge - (os.clock() - clock) - 0.02, 0))
	local floor = getFeet(root)
	local STONE = Color3.fromRGB(126, 104, 92)
	flash(root, FOX, 1)
	if isOwn then
		PowerScreen.impact()
		PowerScreen.rush(if scene > 0 then 0.9 else 0.6, FOX, 0.9)
	end
	task.spawn(showFox, root, if scene > 0 then 1.15 else 0.9, if scene > 0 then 1 else 0.8)
	pillar(floor.Position, 12, 130, FOX, 0.8)
	dome(root.Position, 46, FOX, 0.55)
	crater(floor.Position, 8, if isOwn then 13 else 6, STONE, 1.2)
	task.spawn(rocks, floor.Position, 10, if isOwn then 24 else 9, STONE)
	ring(floor, 66, 0.6, FOX, 1.1)
	ring(floor * CFrame.new(0, 1.2, 0), 34, 0.5, FLAME, 0.8)
	sparks(CFrame.new(root.Position), FOX, if isOwn then 80 else 26, 60, Vector2.new(180, 180))
	puff(floor, if isOwn then 40 else 14, 48, Vector2.new(88, 88))
	cracks(floor.Position, 24, if isOwn then 13 else 6, FOX)
	for blade = 1, 5 do
		crescent(floor * CFrame.new(0, 2, 0) * CFrame.Angles(random:NextNumber(-0.4, 0.4), blade * 1.26, 0), 9, 1.8, if blade % 2 == 0 then FLAME else FOX, 0.55, CFrame.Angles(0, 1.6, 0) * CFrame.new(0, 0, -8), 70)
	end

	local cloak = Instance.new("Highlight")
	cloak.FillColor, cloak.OutlineColor = FOX, FLAME
	cloak.FillTransparency, cloak.OutlineTransparency = 0.62, 0.1
	cloak.DepthMode = Enum.HighlightDepthMode.Occluded
	cloak.Adornee = character
	cloak.Parent = folder
	local fires: { ParticleEmitter } = {}
	for _, name in { "UpperTorso", "Head", "RightLowerArm", "LeftLowerArm", "RightLowerLeg", "LeftLowerLeg" } do
		local part = getLimb(character, name)
		if part then
			table.insert(fires, addFire(part, FOX, 1.9, if isOwn then 12 else 6, 4))
		end
	end
	local light = Instance.new("PointLight")
	light.Color, light.Brightness, light.Range, light.Shadows = FOX, 1.6, 16, false
	light.Parent = root

	local hub = create(Vector3.one * 0.1, root.CFrame, FOX, 1)
	hub.Parent = folder
	type Tail = { Points: { Attachment }, Beams: { Beam } }
	local tails: { Tail } = {}
	for index = 1, TAILS do
		local tail: Tail = { Points = {}, Beams = {} }
		for number = 1, 3 do
			local point = Instance.new("Attachment")
			point.Parent = hub
			tail.Points[number] = point
		end
		for number = 1, 2 do
			local beam = Instance.new("Beam")
			beam.Attachment0, beam.Attachment1 = tail.Points[number], tail.Points[number + 1]
			beam.Color = ColorSequence.new(if number == 1 then FOX else FOX:Lerp(FLAME, 0.25), if number == 1 then FOX:Lerp(FLAME, 0.25) else FLAME)
			beam.Width0, beam.Width1 = if number == 1 then 0.5 else 1.9, if number == 1 then 1.9 else 0.02
			beam.Transparency = NumberSequence.new(if isOwn then 0.4 else 0.2)
			beam.Segments, beam.FaceCamera = 14, true
			beam.LightEmission, beam.LightInfluence = 0.2, 0
			beam.Parent = hub
			tail.Beams[number] = beam
		end
		tails[index] = tail
	end
	task.spawn(ribbons, character, HANDS, FOX, 0.5, isOn)
	task.spawn(ribbons, character, FOOTS, FLAME, 0.34, isOn)

	local began, stepped, leaving = os.clock(), 0, nil :: number?
	while root.Parent and (not leaving or os.clock() - leaving < 0.35) do
		RunService.PreRender:Wait()
		local now = os.clock() - began
		if not leaving and not isOn() then
			leaving = os.clock()
			for _, fire in fires do
				fire.Enabled = false
			end
		end
		local grown = math.min(now / 0.4, 1) * (if leaving then 1 - (os.clock() - leaving) / 0.35 else 1)
		local hips = getLimb(character, "LowerTorso") or root
		local look = (root.CFrame.LookVector * OVER).Unit
		hub.CFrame = CFrame.lookAt(hips.Position - look * 0.4, hips.Position + look)
		local speed = (root.AssemblyLinearVelocity * OVER).Magnitude
		local low = math.clamp(speed / 48, 0, 1) -- running fast, they stream behind
		-- As tall as a tree in the cutscene. Later small enough to see past them.
		local filmed = if scene > 0 then 1 - math.clamp((now + charge - scene + 0.55) / 0.5, 0, 1) else 0
		local usual = if isOwn then 0.8 + 0.4 * low else 1.3
		local big = usual + (3.4 - usual) * filmed
		hub.CFrame *= CFrame.new(0, 3 * filmed, 11 * filmed) -- there they stand behind the giant fox
		for index, tail in tails do
			local side = (index - (TAILS + 1) / 2) / ((TAILS - 1) / 2) -- -1 to 1
			local wave, late = math.sin(now * 4.4 + index * 1.3), math.sin(now * 4.4 + index * 1.3 - 1.1)
			local lift = (1 - math.abs(side) * 0.55) * (1 - low * 0.62)
			local middle = Vector3.new(side * 3.2 + wave * 0.5, 0.6 + lift * 2.9 + late * 0.35, 2.7 + low * 1.8) * grown * big
			local tip = Vector3.new(side * 5.4 + late * 1.3, 1 + lift * 6.4 + wave * 0.9, 3.6 + low * 5.2) * grown * big
			local bent = CFrame.Angles(0, math.rad(-90), 0)
			tail.Points[1].CFrame = CFrame.identity * bent
			tail.Points[2].CFrame = CFrame.lookAlong(middle, tip) * bent
			tail.Points[3].CFrame = CFrame.lookAlong(tip, Vector3.new(-side * 0.4 + wave * 0.6, 1, -0.5)) * bent
			tail.Points[1].CFrame = CFrame.lookAlong(Vector3.zero, Vector3.new(side, 0.2, 1)) * bent
			for number, beam in tail.Beams do
				beam.CurveSize0, beam.CurveSize1 = 1.5 * grown * big, 1.5 * grown * big
				beam.Width0 = (if number == 1 then 0.5 else 1.9) * grown * big
				beam.Width1 = if number == 1 then 1.9 * grown * big else 0.02
			end
		end
		cloak.FillTransparency = 1 - 0.38 * math.clamp(grown, 0, 1)
		cloak.OutlineTransparency = 1 - 0.9 * math.clamp(grown, 0, 1)
		if not leaving and now - stepped > 0.12 and speed > 16 then
			stepped = now
			local ahead = getAhead(root)
			lines(root.Position + ahead * 6, -ahead, if isOwn then 7 else 2, FOX, 5, 24)
			ring(facing(root.Position + ahead * 3, ahead), 15, 0.3, FOX, 0.3)
			if isOwn then
				PowerScreen.rush(0.3, FOX, 0.6)
			end
			if root:GetAttribute("InAir") ~= true then
				puff(getFeet(root) * facing(Vector3.zero, -ahead + UP * 0.5).Rotation, 3, 13, Vector2.new(30, 40))
				ring(getFeet(root), 12, 0.32, FLAME, 0.36)
				cracks(getFeet(root).Position, 6, if isOwn then 4 else 2, FOX)
			end
		end
	end
	cloak:Destroy()
	light:Destroy()
	hub:Destroy()
	for _, fire in fires do
		task.delay(0.6, fire.Destroy, fire)
	end
	if root.Parent then
		ring(CFrame.new(root.Position), 24, 0.5, FOX, 0.5)
		sparks(CFrame.new(root.Position), FOX, 34, 28, Vector2.new(180, 180))
	end
end

-- A giant tree that shoots up out of the depths, and sinks again. It is a trunk that bends, and round leaves.
local WOOD, GREEN = Color3.fromRGB(116, 80, 52), Color3.fromRGB(104, 178, 78)
local function growTree(foot: Vector3, top: Vector3, thick: number, isOn: () -> boolean, isBare: boolean?)
	local pieces: { { Part: Part, Place: CFrame, Size: Vector3, At: number } } = {}
	local by = foot:Lerp(top, 0.55) + (top - foot):Cross(UP).Unit * random:NextNumber(-7, 7)
	local before = foot
	for index = 1, 8 do
		local share = index / 8
		local place = foot:Lerp(by, share):Lerp(by:Lerp(top, share), share)
		local wide = thick * (1 - (if isBare then 0.92 else 0.6) * share)
		local part = create(Vector3.one, CFrame.new(before), WOOD:Lerp(Color3.new(), random:NextNumber(0, 0.25)), 0, Enum.Material.Wood)
		table.insert(pieces, { Part = part, Place = CFrame.lookAt((before + place) / 2, place, Vector3.xAxis) * CFrame.Angles(0, 0, index * 0.5), Size = Vector3.new(wide, wide, (place - before).Magnitude + wide * 0.5), At = index * 0.035 })
		before = place
	end
	for index = 1, if isBare then 0 else 6 do
		local size = thick * random:NextNumber(1.8, 3)
		local part = create(Vector3.one, CFrame.new(top), if index == 6 then Color3.fromRGB(255, 160, 208) else GREEN:Lerp(LEAF, random:NextNumber()), 0, Enum.Material.Grass)
		part.Shape = Enum.PartType.Ball
		table.insert(pieces, { Part = part, Place = CFrame.new(top + random:NextUnitVector() * thick * 1.5), Size = Vector3.one * size, At = 0.26 + index * 0.02 })
	end
	for _, piece in pieces do
		piece.Part.Size, piece.Part.CFrame = piece.Size * 0.1, piece.Place - UP * 5
		piece.Part.Parent = folder
		task.delay(piece.At, tween, piece.Part, 0.3, { Size = piece.Size, CFrame = piece.Place }, Enum.EasingStyle.Back)
	end
	task.wait(0.7)
	while isOn() do
		task.wait(0.1)
	end
	for _, piece in pieces do
		tween(piece.Part, 0.7, { CFrame = piece.Place - UP * 40, Size = piece.Size * 0.4, Transparency = 1 }, Enum.EasingStyle.Quad)
		task.delay(0.75, piece.Part.Destroy, piece.Part)
	end
end

-- A backflip, and a fist into the ground: the forest answers. PowerMoves has the same moments, from Flips. The path
-- itself is in PowerRoots.
EFFECTS.DeepForest = function(character: Model, root: BasePart, isOn: () -> boolean, isOwn: boolean)
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	local scene = if humanoid then PowerState.getScene(humanoid) else 0
	local flip = if scene > 0 then Numbers.Flips.Scene else Numbers.Flips.Plain
	local clock = os.clock()
	local function waitFor(moment: number)
		pause(math.max(moment - (os.clock() - clock) - 0.02, 0))
	end
	local EARTH = Color3.fromRGB(112, 84, 60)
	local floor = getFeet(root)
	-- He pushes off, and ribbons of leaves follow his hands and feet through the air.
	waitFor(flip.Leaves)
	puff(floor, if isOwn then 14 else 6, 16, Vector2.new(80, 80))
	ring(floor, 12, 0.4, WHITE, 0.4)
	for _, name in { "RightHand", "LeftHand", "RightFoot", "LeftFoot" } do
		local part = getLimb(character, name)
		if part and isOwn then
			local top, bottom = Instance.new("Attachment"), Instance.new("Attachment")
			top.Position, bottom.Position = Vector3.new(0.22, 0, 0), Vector3.new(-0.22, 0, 0)
			local trail = Instance.new("Trail")
			trail.Attachment0, trail.Attachment1 = top, bottom
			trail.Color = ColorSequence.new(LEAF:Lerp(WHITE, 0.4), LEAF)
			trail.Transparency = NumberSequence.new(0.35, 1)
			trail.WidthScale = NumberSequence.new(1, 0)
			trail.Lifetime, trail.MinLength = 0.3, 0.05
			trail.LightEmission, trail.LightInfluence = 0.5, 0
			trail.FaceCamera = true
			top.Parent, bottom.Parent, trail.Parent = part, part, part
			task.delay(flip.Fist - flip.Leaves, function()
				trail.Enabled = false
				task.wait(0.4)
				trail:Destroy()
				top:Destroy()
				bottom:Destroy()
			end)
		end
	end
	-- The landing: heavy, but the big one is still to come.
	waitFor(flip.Lands)
	puff(floor, if isOwn then 18 else 8, 20, Vector2.new(86, 86))
	ring(floor, 15, 0.4, WHITE, 0.35)
	cracks(floor.Position, 7, if isOwn then 5 else 3, EARTH)
	local fist = getLimb(character, "RightHand")
	if fist then
		flash(fist, LEAF, flip.Fist - flip.Lands)
	end
	task.spawn(gather, root, LEAF, flip.Fist - flip.Lands - 0.1, isOwn)
	waitFor(flip.Fist)
	floor = getFeet(root) * CFrame.new(0, 0, -2.5) -- where the fist is
	if isOwn and scene == 0 then
		CameraKick.play("ForestFist", 0)
	end
	if isOwn then
		PowerScreen.impact()
		PowerScreen.rush(0.6, LEAF, 0.8)
	end
	dome(floor.Position, 44, LEAF, 0.6)
	-- Behind him, seen from the camera, so the fist can be seen: the film looks at him from the front.
	pillar((getFeet(root) * CFrame.new(0, 0, if scene > 0 then 5 else -9)).Position, 6, 90, LEAF, 0.7)
	crater(floor.Position, 8, if isOwn then 12 else 6, EARTH, 1.3)
	ring(floor, 70, 0.7, LEAF, 1.1)
	ring(floor, 38, 0.55, WHITE, 0.6)
	cracks(floor.Position, 28, if isOwn then 14 else 6, LEAF)
	puff(floor, if isOwn then 40 else 14, 44, Vector2.new(88, 88))
	for _, color in { LEAF, Color3.fromRGB(255, 160, 208) } do
		burst(floor, { Texture = TEXTURES .. "sparkles_main.dds", Color = color, Count = if isOwn then 50 else 18, Size = 1, Speed = 48, Life = 1.7, Spread = Vector2.new(65, 65), Up = -16, Glow = 0.5 })
	end
	task.spawn(rocks, floor.Position, 8, if isOwn then 22 else 8, EARTH)
	-- Roots claw out of the floor all around them, only for a moment.
	local claws = during(if scene > 0 then scene - flip.Fist - 0.3 else 0.5)
	for index = 1, if isOwn then 6 else 3 do
		local out = CFrame.Angles(0, index * math.pi / 3 + 0.5, 0).LookVector
		task.spawn(growTree, floor.Position + out * 9 - UP * 3, floor.Position + out * 4 + UP * random:NextNumber(8, 12), 2, claws, true)
	end
	-- And a forest shoots up on both sides of the path, as far as it goes.
	local player = Players:GetPlayerFromCharacter(character)
	local path = player and Workspace:FindFirstChild(`Roots{player.UserId}`)
	if not path then
		return
	end
	local side = 1
	for index = 3, Numbers.DeepForest.Pieces, if isOwn then 3 else 6 do
		local piece = path:FindFirstChild(`Root{index}`)
		local spot = piece and piece:GetAttribute("Spot")
		local ends = piece and piece:GetAttribute("Ends")
		if typeof(spot) ~= "CFrame" or type(ends) ~= "number" or ends <= time() then
			break
		end
		local place = spot.Position + spot.RightVector * side * random:NextNumber(17, 22)
		task.spawn(growTree, place - UP * 34, place + UP * random:NextNumber(13, 24) - spot.RightVector * side * 3, random:NextNumber(3.4, 4.8), isOn, false)
		ring(CFrame.new(spot.Position), 18, 0.5, LEAF, 0.4)
		side = -side
		task.wait(0.07)
	end
end

----------------------------------------------------------------------
-- The guardian: PowerGuardian has its armour. The player floats in its chest, and its hands sweep the way ahead.
----------------------------------------------------------------------
EFFECTS.PerfectSusanoo = function(character: Model, root: BasePart, isOn: () -> boolean, isOwn: boolean)
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	local scene = if humanoid then PowerState.getScene(humanoid) else 0
	local charge = if scene > 0 then Numbers.Bursts.PerfectSusanoo else 0
	local started = os.clock()
	local fires: { ParticleEmitter } = {}
	local core = create(Vector3.new(7, 1, 5), root.CFrame, GUARD, 1)
	core.Parent = folder
	table.insert(fires, addFire(core, GUARD, 5.4, if isOwn then 34 else 14, 12))
	table.insert(fires, addFire(core, GLARE, 2.4, if isOwn then 18 else 8, 15))
	if scene > 0 then
		gather(root, GUARD, charge - 0.05, isOwn)
		pause(math.max(charge - (os.clock() - started) - 0.02, 0))
	end
	local guardian = PowerGuardian.build()
	local model, bones = guardian.Model, guardian.Bones
	for _, fire in fires do
		fire.Lifetime = NumberRange.new(0.5, 0.9)
		fire.Rate *= 0.5 -- the armour has flames of its own now
	end
	-- Its edges burn: flames on the shoulders, arms, hands, helmet and robe, and a few embers that rise from them.
	for index, place in guardian.Fires do
		table.insert(fires, addFire(place.Part, if index % 2 == 0 then GUARD else GLARE, place.Size, place.Rate * (if isOwn then 1 else 0.4), 7))
		if index % 3 == 0 then
			local ember = addFire(place.Part, GLARE, 0.5, if isOwn then 5 else 2, 9)
			ember.Texture = TEXTURES .. "sparkles_main.dds"
			ember.Lifetime = NumberRange.new(0.9, 1.5)
			ember.Transparency = NumberSequence.new(0, 1)
			table.insert(fires, ember)
		end
	end
	local function addWisp(part: BasePart, from: Vector3, to: Vector3, color: Color3, seconds: number): Trail
		local wisp = Instance.new("Trail")
		local a, b = Instance.new("Attachment"), Instance.new("Attachment")
		a.Position, b.Position = from, to
		a.Parent, b.Parent = part, part
		wisp.Attachment0, wisp.Attachment1 = a, b
		wisp.Color = ColorSequence.new(color:Lerp(WHITE, 0.4), color)
		wisp.Transparency = NumberSequence.new(0.35, 1)
		wisp.WidthScale = NumberSequence.new(1, 0)
		wisp.Lifetime, wisp.MinLength = seconds, 0.1
		wisp.LightEmission, wisp.LightInfluence, wisp.FaceCamera = 0.7, 0, true
		wisp.Parent = part
		return wisp
	end
	-- Wisps stream behind the eyes, hands, shoulders and robe.
	local wisps: { Trail } = {}
	for _, eye in guardian.Eyes do
		table.insert(wisps, addWisp(eye, Vector3.new(0, 0.16, 0), Vector3.new(0, -0.16, 0), GLARE, 0.5))
	end
	for index, place in guardian.Fires do
		if index > 1 then -- not in the middle, where the player looks
			table.insert(wisps, addWisp(place.Part, Vector3.new(0, 0.3, 0), Vector3.new(0, -0.3, 0), GUARD, 0.4))
		end
	end
	local light = Instance.new("PointLight")
	light.Color, light.Brightness, light.Range, light.Shadows = GUARD, 2, 40, false
	light.Parent = root
	local parts: { BasePart } = {}
	for index, bone in bones do
		parts[index] = bone.Part
		bone.Part.Transparency = 1
	end
	local STONE = Color3.fromRGB(96, 84, 112)
	do
		local floor = getFeet(root)
		flash(root, GUARD, 1)
		dome(root.Position, 70, GUARD, 0.7)
		pillar(floor.Position, 20, 200, GUARD, 0.9)
		for number = 1, 4 do
			ring(floor * CFrame.new(0, number * 0.5, 0), 20 + number * 26, 0.55 + number * 0.12, if number % 2 == 0 then GLARE else GUARD, 1.1)
		end
		crater(floor.Position, 10, if isOwn then 15 else 7, STONE, 1.6)
		cracks(floor.Position, 34, if isOwn then 15 else 6, GUARD)
		task.spawn(rocks, floor.Position, 13, if isOwn then 30 else 11, STONE)
		lines(floor.Position, UP, if isOwn then 40 else 13, GUARD, 12, 60)
	end
	if isOwn then
		PowerScreen.impact()
		PowerScreen.rush(0.8, GUARD, 0.9)
	end

	-- What the claws and fists draw in the air while they hit.
	local claws: { { Part: Part, Trail: Trail, Joint: string } } = {}
	for _, name in { "Right", "Left" } do
		for finger = -1, 1 do
			local part = create(Vector3.one * 0.1, root.CFrame, GUARD, 1)
			local claw = addWisp(part, Vector3.new(finger * 1.7 - 0.7, -1.6, 0), Vector3.new(finger * 1.7 + 0.7, -1.6, 0), if finger == 0 then GLARE else GUARD, 0.42)
			claw.Transparency = NumberSequence.new(0.35, 1)
			part.Parent = folder
			table.insert(claws, { Part = part, Trail = claw, Joint = name .. "Tip" })
		end
	end
	-- The ribbon that the blade draws.
	local tip = create(Vector3.one * 0.1, root.CFrame, GUARD, 1)
	local trail = addWisp(tip, Vector3.zero, Vector3.zero, GUARD, 0.24)
	trail.WidthScale = NumberSequence.new(1)
	trail.FaceCamera = false
	local far, near = trail.Attachment0 :: Attachment, trail.Attachment1 :: Attachment
	tip.Parent = folder

	addEdge(model, Color3.fromRGB(196, 146, 255))
	model.Parent = folder
	local began, leaving, last = os.clock(), nil :: number?, os.clock()
	local lean, turn, place = Vector3.zero, root.CFrame.Rotation, root.Position
	local wound, landed, shownSize, hasStruck, hasEyes, stirred, passed = -1, -1, 0, false, false, 0, 0
	local struck = Numbers.Slash - charge -- when it strikes in the cutscene
	local free = if scene > 0 then scene - charge else 0 -- and when the player flies
	local built = if scene > 0 then 0.85 else 0.6 -- the seconds until all the armour is on
	local places = table.create(#bones) :: { CFrame }
	while root.Parent and (not leaving or os.clock() - leaving < 0.45) do
		RunService.PreRender:Wait()
		local clock = os.clock()
		local now, frame = clock - began, math.min(clock - last, 0.05)
		last = clock
		if not leaving and not isOn() then
			leaving = clock
			for _, fire in fires do
				fire.Enabled = false
			end
			if isOwn then
				CameraKick.pull(0, 0)
			end
		end
		local gone = if leaving then math.min((clock - leaving) / 0.45, 1) else 0
		-- A giant in the cutscene. Then it closes around the player, and gets clearer so they see the way.
		local settled = if scene > 0 then math.clamp((now - free + 0.55) / 0.55, 0, 1) else 1
		settled = settled * settled * (3 - 2 * settled)
		local big = 1.9 - 0.9 * settled
		local isFree = now >= free
		if isOwn and isFree and not leaving then
			CameraKick.pull(15, 3.5) -- again and again, because the cutscene resets it
		end
		local speed = root.CFrame:VectorToObjectSpace(root.AssemblyLinearVelocity)
		lean = lean:Lerp(Vector3.new(math.clamp(-speed.Z / 48, -1, 1), 0, math.clamp(-speed.X / 48, -1, 1)), 1 - math.exp(-frame * 3.6))
		turn = turn:Lerp(root.CFrame.Rotation, 1 - math.exp(-frame * 6))
		-- It is heavy, so it comes a little after the player, but they never leave its chest.
		place = place:Lerp(root.Position, 1 - math.exp(-frame * 16))
		local late = place - root.Position
		if late.Magnitude > 1.8 then
			place = root.Position + late.Unit * 1.8
		end
		local home = CFrame.new(place + UP * (0.3 * math.sin(now * 1.5) + 0.4 + (big - 1) * 15)) * turn * CFrame.new(0, 0, 0.8 + (big - 1) * 7) * CFrame.Angles(-lean.X * 0.24, 0, lean.Z * 0.24)

		-- In the cutscene: a roar, its stance, and the blade. That flows into one slow, heavy hit after the other.
		local flying = now - free - 0.25
		local strike: PowerGuardian.Strike, isLeft, count = PowerGuardian.getStrike(math.max(flying, 0))
		local beat = flying - count * PowerGuardian.Beat
		local raised = 0 -- how much of its blade there is
		if scene > 0 and flying < 0.75 then
			strike = PowerGuardian.join(PowerGuardian.getScene(now, struck), strike, (flying + 0.25) / 0.95)
			raised = math.clamp((now - struck + 0.7) / 0.2, 0, 1) * (1 - math.clamp((now - free + 0.45) / 0.65, 0, 1))
			if flying <= 0 then
				isLeft = false
			end
		elseif scene == 0 and now < 0.9 then
			strike = PowerGuardian.join(PowerGuardian.getScene(now, 1.6), strike, (now - 0.3) / 0.6)
		end
		local fallen = if raised > 0 and strike.Kind == "Blade" then strike.Hit else 0
		local joints = PowerGuardian.getJoints({
			Home = home, Big = big, Now = now, Lean = lean,
			Look = math.clamp(speed.X / 48, -1, 1) * -0.4,
			Strike = strike,
		})
		-- For its own player, what is in the middle of the view is the clearest, and the edges stay bright.
		local camera = Workspace.CurrentCamera
		local eye, look = Vector3.zero, Vector3.zAxis
		if camera then
			eye, look = camera.CFrame.Position, camera.CFrame.LookVector
		end
		local window = if isOwn then settled else 0
		local isSized = math.abs(shownSize - big) < 0.004
		for index, bone in bones do
			-- The armour flies together, piece by piece, from the waist up to the eyes.
			local grown = math.clamp((now - bone.When * built) / 0.24, 0, 1)
			local offset = bone.Place
			if big ~= 1 then
				offset = offset.Rotation + offset.Position * big
			end
			if grown < 1 then
				local away = 1 - grown * (2 - grown)
				offset = CFrame.new(offset.Position * (1 + away * 1.1) + UP * away * -5) * offset.Rotation * CFrame.Angles(away * 1.6, away * 1.1, 0)
			elseif gone > 0 then
				offset = CFrame.new(offset.Position * (1 + gone * 0.35) + UP * gone * 3) * offset.Rotation
			end
			local spot = joints[bone.Joint] * offset
			places[index] = spot
			if not isSized then
				bone.Part.Size = bone.Size * big
			end
			local kind = bone.Kind
			local clear = bone.Clear
			if clear < 1 then
				local flow = math.sin(now * 3.4 - bone.Flow * 3) -- light that runs up through the armour
				if kind == "Vein" then
					clear += 0.4 - 0.5 * flow
				elseif kind == "Seam" then
					clear += 0.14 - 0.14 * flow + 0.12 * math.noise(now * 7, index * 0.7) -- its edges flicker softly
				elseif kind == "Glow" then
					clear += 0.25 - 0.2 * flow + 0.3 * math.noise(now * 5, index * 0.7)
				elseif kind == "Blade" then
					clear = 1 - (1 - clear) * raised
				end
				if kind == "Core" and settled > 0 then
					clear = if isOwn or bone.Joint == "Body" then settled else 0.3 * settled -- the player is in there
				elseif kind == "Plate" and settled > 0 then
					clear = math.max(clear, (if isOwn then 0.25 else 0.4) * settled)
				end
				if window > 0 then
					local to = spot.Position - eye
					local depth = to:Dot(look)
					local aside = if depth > 0.5 then (to - look * depth).Magnitude / depth else 2
					local shown = math.clamp((aside - 0.1) / 0.36, 0, 1)
					local most = if kind == "Seam" then 0.12 + 0.74 * shown elseif kind == "Eye" then 0.9 elseif kind == "Core" then 0.03 + 0.4 * shown else 0.05 + 0.55 * shown
					-- An arm that swings past the camera must not fill the screen.
					local close = math.clamp((to.Magnitude - bone.Size.Magnitude * big * 0.5 - 4) / 10, 0, 1)
					clear = 1 - (1 - clear) * (1 - window + window * most * close)
				end
				bone.Part.Transparency = 1 - (1 - math.clamp(clear, 0, 1)) * grown * (1 - gone)
			end
		end
		if not isSized then
			shownSize = big
		end
		Workspace:BulkMoveTo(parts, places, Enum.BulkMoveMode.FireCFrameChanged)
		core.CFrame = home * CFrame.new(0, -8 * big, 1)
		tip.CFrame = joints.RightHand
		far.Position, near.Position = Vector3.new(0, 1, -28) * big, Vector3.new(0, -2.6, -9) * big
		trail.Enabled = raised > 0.5 and fallen > 0
		local isSwinging = flying > 0 and strike.Hit > 0.04 and not leaving
		for _, claw in claws do
			claw.Part.CFrame = joints[claw.Joint]
			claw.Trail.Enabled = isSwinging and (strike.Kind == "Slam" or (claw.Joint == "LeftTip") == isLeft)
		end

		local ahead = (root.CFrame.LookVector * OVER).Unit
		if not hasEyes and now > built + 0.1 then
			-- Its eyes open.
			hasEyes = true
			for _, lit in guardian.Eyes do
				ring(facing(lit.Position, ahead), 9 * big, 0.35, GLARE, 0.4)
			end
			dome(joints.Head.Position + UP * 3 * big, 22 * big, GUARD, 0.4)
			sparks(joints.Head * CFrame.new(0, 3 * big, -3 * big), GLARE, if isOwn then 40 else 12, 40, Vector2.new(180, 180))
			if isOwn and scene > 0 then
				PowerScreen.rush(0.4, GLARE, 0.7)
			end
		end
		if scene > 0 and not hasStruck and fallen >= 0.6 then
			-- The strike: a crescent that splits the sky flies over the whole course.
			hasStruck = true
			local along = CFrame.lookAlong(root.Position + ahead * 12 + UP * 12, ahead)
			for number, tilt in { 90, 78, 102 } do
				crescent(along * CFrame.Angles(0, 0, math.rad(tilt)), if number == 1 then 42 else 34, if number == 1 then 8 else 3, if number == 1 then GUARD else GLARE, 0.9, CFrame.new(0, 0, -170), 64)
			end
			dome(root.Position + ahead * 26, 60, GUARD, 0.6)
			for number = 1, 4 do
				ring(facing(root.Position + ahead * number * 26 + UP * 8, ahead), 30 + number * 12, 0.6 + number * 0.08, if number % 2 == 0 then GLARE else GUARD, 1)
			end
			lines(root.Position + ahead * 16 + UP * 6, ahead, if isOwn then 34 else 10, GUARD, 18, 90)
			if isOwn then
				PowerScreen.impact()
				PowerScreen.rush(0.5, GUARD, 1)
			end
		end
		if flying > 0 and count ~= wound and not leaving then
			-- It pulls back, and the air is sucked in.
			wound = count
			task.spawn(gather, root, GUARD, 0.7, false)
			if isOwn then
				CameraKick.play("GuardianWind", if isLeft then -1 else 1)
			end
		end
		if flying > 0 and count ~= landed and beat >= PowerGuardian.Lands and not leaving then
			-- The hit: all the air in front is thrown away.
			landed = count
			local side = if isLeft then -1 else 1
			local isSlam = strike.Kind == "Slam"
			local front = root.Position + ahead * 17
			if isOwn then
				CameraKick.play("GuardianHit", side)
				PowerScreen.rush(0.45, GUARD, 1)
				if isSlam then
					PowerScreen.impact()
				end
			end
			dome(front, 46, GUARD, 0.55)
			dome(front + ahead * 8, 28, GLARE, 0.4)
			for number = 1, 4 do
				ring(facing(front + ahead * number * 11, ahead), 22 + number * 9, 0.5 + number * 0.09, if number % 2 == 0 then GLARE else GUARD, 1.1 - number * 0.15)
			end
			lines(front, ahead, if isOwn then 34 else 9, GUARD, 12, 70)
			sparks(facing(front, ahead), GLARE, if isOwn then 60 else 16, 70, Vector2.new(60, 60))
			local along = CFrame.lookAlong(root.Position + UP * 2, ahead)
			if strike.Kind == "Rise" then -- up out of the ground
				for claw = -1, 1 do
					crescent(along * CFrame.new(claw * 4.6, -6, 0) * CFrame.Angles(0, 0, math.rad(-90 + side * claw * 7)), 27 - math.abs(claw) * 3, if claw == 0 then 4.6 else 2.8, if claw == 0 then GLARE else GUARD, 0.8, CFrame.new(0, 30, -62), 78)
				end
				lines(front, UP, if isOwn then 26 else 7, GLARE, 13, 66)
			elseif isSlam then
				for _, tilt in { 90, 74, 106 } do
					crescent(along * CFrame.new(0, 4, 0) * CFrame.Angles(0, 0, math.rad(tilt)), if tilt == 90 then 28 else 24, if tilt == 90 then 5 else 2.4, if tilt == 90 then GLARE else GUARD, 0.75, CFrame.new(0, 0, -80), 70)
				end
			else
				for claw = -1, 1 do -- three claw marks
					crescent(along * CFrame.new(0, claw * 4.6, 0) * CFrame.Angles(0, 0, math.rad(side * 22)), 26 - math.abs(claw) * 3, if claw == 0 then 4.4 else 2.8, if claw == 0 then GLARE else GUARD, 0.75, CFrame.new(0, 0, -72), 76)
				end
				lines(front, root.CFrame.RightVector * -side, if isOwn then 24 else 6, GLARE, 11, 60)
			end
			local params = RaycastParams.new()
			params.FilterDescendantsInstances = { character }
			params.RespectCanCollide = true
			local floor = Workspace:Raycast(front, UP * -44, params)
			if floor then -- and the roof below breaks open
				local wide = if isSlam then 1 else 0.6
				cracks(floor.Position, 26 * wide, if isOwn then 12 else 5, GUARD)
				crater(floor.Position, 11 * wide, if isOwn then 13 else 6, STONE, 0.9)
				task.spawn(rocks, floor.Position, 12 * wide, if isOwn then 20 else 8, STONE)
				for number = 1, 3 do
					ring(CFrame.new(floor.Position + UP * 0.3), (18 + number * 20) * wide, 0.5 + number * 0.12, if number == 2 then GLARE else GUARD, 1)
				end
				puff(CFrame.new(floor.Position), if isOwn then 26 else 9, 40, Vector2.new(70, 70))
			end
		end
		if isFree and not leaving and clock - stirred > 0.7 then
			-- Its power goes round it in slow rings.
			stirred = clock
			crescent(CFrame.new(place - UP * 6) * CFrame.Angles(0, now * 2.4, math.rad(9)), 11, 0.9, GUARD, 1, CFrame.new(0, 15, 0) * CFrame.Angles(0, math.rad(190), 0), 88)
		end
		if isFree and not leaving and lean.X > 0.5 and clock - passed > 0.24 then
			passed = clock
			ring(facing(place - ahead * 9, ahead), 24, 0.5, GUARD, 0.35)
			lines(place - ahead * 6, -ahead, if isOwn then 6 else 2, GLARE, 11, 26)
		end
	end
	model:Destroy()
	light:Destroy()
	core:Destroy()
	if isOwn then
		CameraKick.pull(0, 0)
	end
	task.delay(0.3, tip.Destroy, tip)
	for _, claw in claws do
		claw.Trail.Enabled = false
		task.delay(0.5, claw.Part.Destroy, claw.Part)
	end
	if root.Parent then
		dome(root.Position, 40, GUARD, 0.6)
		ring(CFrame.new(root.Position), 60, 0.6, GUARD, 0.9)
		sparks(CFrame.new(root.Position), GUARD, if isOwn then 70 else 24, 48, Vector2.new(180, 180))
	end
end

-- A shield that something bounced off.
EFFECTS.Bounced = function(_: Model, root: BasePart, _: () -> boolean, isOwn: boolean)
	flash(root, WHITE, 0.4)
	dome(root.Position, 14, WHITE, 0.32)
	ring(facing(root.Position, root.CFrame.RightVector), 16, 0.36, WHITE, 0.6)
	sparks(CFrame.new(root.Position), Color3.fromRGB(255, 236, 190), if isOwn then 18 else 8, 26, Vector2.new(180, 180))
end

for name, effect in EFFECTS do
	AbilityEffects.add(name, effect)
end

return true
