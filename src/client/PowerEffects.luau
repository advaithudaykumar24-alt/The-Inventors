--!strict
-- For show only: the light, smoke, crows and giants of the ten hero abilities of Shared/Simulation/Powers.
-- PlayerAnimator starts them on every device, by the name of the ability. It adds them to AbilityEffects, which has the
-- tools and turns everything off in low graphics. PowerRoots draws the roots of Deep Forest Emergence.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local PowerState = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Simulation"):WaitForChild("PowerState"))
local AbilityEffects = require(script.Parent:WaitForChild("AbilityEffects"))
local ParkourEffects = require(script.Parent:WaitForChild("ParkourEffects"))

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

type Effect = (character: Model, root: BasePart, isOn: () -> boolean, isOwn: boolean) -> ()
local EFFECTS: { [string]: Effect } = {}

-- Wind that is cut in two: a pair of ribbons beside the player, and rings they shoot through.
EFFECTS.RescueRush = function(character: Model, root: BasePart, _: () -> boolean, isOwn: boolean)
	local ahead, start = getAhead(root), root.Position
	flash(root, RESCUE, 0.35)
	ring(facing(start - ahead, ahead), 10, 0.34, RESCUE, 0.3)
	puff(getFeet(root) * facing(Vector3.zero, -ahead).Rotation, if isOwn then 14 else 7, 16, Vector2.new(30, 60))
	task.spawn(ribbons, character, ALL_FOUR, RESCUE, 0.22, during(0.36))
	for number = 1, 4 do
		pause(0.055)
		ring(facing(root.Position + ahead * 1.5, ahead), 7 - number, 0.3, if number % 2 == 0 then WHITE else RESCUE, 0.18)
		lines(root.Position + ahead * 3, -ahead, if isOwn then 7 else 3, RESCUE, 2.6, 8)
	end
	sparks(facing(root.Position, ahead), RESCUE, if isOwn then 14 else 6, 14, Vector2.new(40, 40))
end

-- The air itself is hit: rings that grow far ahead, a spray of petals, and dust that is blown away.
EFFECTS.ChakraPunch = function(character: Model, root: BasePart, _: () -> boolean, isOwn: boolean)
	task.spawn(ribbons, character, { "RightHand" }, PUNCH, 0.34, during(0.4))
	pause(0.1)
	local hand = getLimb(character, "RightHand")
	local ahead = (root.CFrame.LookVector * OVER).Unit
	local from = if hand then hand.Position else root.Position + ahead * 2
	flash(root, PUNCH, 0.45)
	puff(getFeet(root) * facing(Vector3.zero, ahead).Rotation, if isOwn then 18 else 8, 30, Vector2.new(24, 60))
	sparks(facing(from, ahead), PUNCH, if isOwn then 30 else 12, 46, Vector2.new(26, 26))
	burst(facing(from, ahead), { Texture = TEXTURES .. "sparkles_main.dds", Color = Color3.fromRGB(255, 190, 220), Count = 18, Size = 0.8, Speed = 30, Life = 0.9, Spread = Vector2.new(35, 35), Glow = 0.6 })
	for number, shape in { { 2, 7, 0.6 }, { 9, 13, 0.5 }, { 19, 20, 0.45 }, { 32, 28, 0.4 } } do
		local place = from + ahead * shape[1]
		ring(facing(place, ahead), shape[2], 0.42, if number % 2 == 1 then PUNCH else WHITE, shape[3])
		lines(place, ahead, if isOwn then 8 else 3, PUNCH, shape[2] * 0.4, 14)
		pause(0.045)
	end
end

-- A dark clone under the player throws them up, and goes up in smoke.
EFFECTS.CloneBoost = function(character: Model, root: BasePart, _: () -> boolean, isOwn: boolean)
	local feet = getFeet(root)
	local turned = CFrame.new(feet.Position) * CFrame.Angles(0, math.pi, 0) * CFrame.new(-root.Position)
	local clone = copy(character, CFrame.new(0, -2.4, 0) * turned, SHADOW:Lerp(Color3.new(), 0.35))
	local smoke: any = { Texture = TEXTURES .. "smoke_main.dds", Color = Color3.fromRGB(222, 226, 244), Count = if isOwn then 16 else 8, Size = 1.9, Speed = 9, Life = 0.55, Spread = Vector2.new(180, 180), Glow = 0.3 }
	burst(feet, smoke)
	flash(root, SHADOW, 0.4)
	ring(feet, 12, 0.42, SHADOW, 0.32)
	ring(feet * CFrame.new(0, 0.8, 0), 7, 0.36, WHITE, 0.18)
	lines(feet.Position, UP, if isOwn then 12 else 5, SHADOW, 2.4, 11)
	task.spawn(ribbons, character, ALL_FOUR, SHADOW:Lerp(WHITE, 0.25), 0.2, during(0.5))
	task.wait(0.34)
	clone:Destroy()
	burst(feet * CFrame.new(0, -2.4, 0), smoke)
end

-- A pulse from the eyes over the whole course. Only the player sees what it shows: PowerFocus.
EFFECTS.ByakuganFocus = function(character: Model, root: BasePart, isOn: () -> boolean, isOwn: boolean)
	pause(0.12)
	local head = getLimb(character, "Head")
	local place = CFrame.new(if head then head.Position else root.Position)
	flash(root, SIGHT, 0.6)
	for number = 1, 3 do
		ring(place, 16 + number * 22, 0.7 + number * 0.14, if number == 2 then WHITE else SIGHT, 0.34)
		pause(0.09)
	end
	sparks(place, SIGHT, if isOwn then 14 else 7, 9, Vector2.new(180, 180))
	while isOn() and root.Parent do -- a slow halo while it lasts
		if head then
			ring(CFrame.new(head.Position), 5, 0.8, SIGHT, 0.1)
		end
		task.wait(0.6)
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
		local part = create(Vector3.new(0.16, 0.6, 1.8), CFrame.Angles(0, 0, 0) * CFrame.Angles(math.rad(45 * blade), 0, 0), WIRE:Lerp(WHITE, 0.4))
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
	for number, wide in { 0.09, 0.3 } do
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
	task.spawn(ribbons, character, FOOTS, WIRE, 0.14, during(0.6))
	while os.clock() - began < 1 and root.Parent and (PowerState.getDo(humanoid) == PowerState.Does.Wire or os.clock() - began < 0.12) do
		RunService.PreRender:Wait()
		local share = math.min((os.clock() - began) / 0.09, 1)
		local place = from:Lerp(target, share)
		local way = target - from
		star:PivotTo(CFrame.lookAt(place, place + way) * CFrame.Angles(if share < 1 then os.clock() * 40 else 0.6, 0, 0))
		tipPart.CFrame, gripPart.CFrame = CFrame.new(place), CFrame.new(hand.Position)
		local slack = if share < 1 then 0 else math.max(0, 0.3 - (os.clock() - began)) * 3
		for _, wire in wires do
			wire.CurveSize0, wire.CurveSize1 = slack, -slack
		end
		if share == 1 and not hasHit then
			hasHit = true
			ring(CFrame.new(place), 7, 0.35, WIRE, 0.24)
			sparks(CFrame.new(place), WIRE, if isOwn then 16 else 7, 16, Vector2.new(80, 80))
			lines(root.Position, way.Unit, if isOwn then 9 else 4, WIRE, 2.4, 12)
		end
	end
	star:Destroy()
	tipPart:Destroy()
	gripPart:Destroy()
	ring(getFeet(root), 6, 0.35, WIRE, 0.2)
	puff(getFeet(root), 6, 7, Vector2.new(85, 85))
end

-- Gold gathers in the heel and streaks down with it.
EFFECTS.HeavenlyStomp = function(character: Model, root: BasePart, isOn: () -> boolean, isOwn: boolean)
	flash(root, HEAVEN, 0.4)
	task.spawn(ribbons, character, { "RightFoot" }, HEAVEN, 0.45, isOn)
	pause(0.12)
	local foot = getLimb(character, "RightFoot")
	if foot then
		ring(CFrame.new(foot.Position), 5, 0.24, HEAVEN, 0.3)
		sparks(CFrame.new(foot.Position), HEAVEN, if isOwn then 12 else 5, 8, Vector2.new(180, 180))
	end
	while isOn() and root.Parent do
		lines(root.Position, UP, if isOwn then 3 else 1, HEAVEN, 2.6, 10)
		pause(0.05)
	end
end

-- The heel hits: the floor breaks, everything is blown off, and the player shoots into the sky.
EFFECTS.StompLaunch = function(character: Model, root: BasePart, _: () -> boolean, isOwn: boolean)
	local floor = getFeet(root)
	flash(root, HEAVEN, 0.8)
	task.spawn(rocks, floor.Position, 7, if isOwn then 16 else 8, Color3.fromRGB(126, 116, 108))
	cracks(floor.Position, 15, if isOwn then 9 else 5, HEAVEN)
	ring(floor * CFrame.new(0, 0.3, 0), 22, 0.4, WHITE, 0.6)
	ring(floor * CFrame.new(0, 0.6, 0), 44, 0.62, HEAVEN, 0.7)
	burst(floor, { Texture = TEXTURES .. "smoke_main.dds", Color = Color3.fromRGB(226, 212, 190), Count = if isOwn then 34 else 14, Size = 2.6, Speed = 38, Life = 0.9, Spread = Vector2.new(88, 88), Glow = 0.1 })
	lines(floor.Position, UP, if isOwn then 18 else 7, HEAVEN, 3.4, 20)
	task.spawn(ribbons, character, ALL_FOUR, HEAVEN, 0.24, during(0.8))
	pause(0.1)
	ring(floor * CFrame.new(0, 0.2, 0), 60, 0.7, HEAVEN, 0.36)
	for _ = 1, 3 do
		ring(getFeet(root), 8, 0.4, if random:NextNumber() < 0.5 then HEAVEN else WHITE, 0.22)
		pause(0.1)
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
	local feathers: any = { Texture = TEXTURES .. "smoke_main.dds", Color = FEATHER, Count = if isOwn then 26 else 12, Size = 1.4, Speed = 14, Life = 0.7, Spread = Vector2.new(180, 180), Glow = 0 }
	burst(CFrame.new(from), feathers)
	ring(CFrame.new(from), 11, 0.4, BLOOD, 0.26)
	local crows: { Crow } = {}
	for index = 1, if isOwn then 20 else 10 do
		local size = random:NextNumber(0.75, 1.25)
		local crow: Crow = {
			Body = create(Vector3.new(0.34, 0.34, 1.3) * size, CFrame.new(from), FEATHER, 0, Enum.Material.SmoothPlastic),
			Wings = {},
			From = from + random:NextUnitVector() * 1.8,
			By = (from + to) / 2 + UP * 9 + random:NextUnitVector() * 9,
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
				place = crow.To + (crow.To - to).Unit * left * 26 + UP * left * 14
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
			ring(CFrame.new(to - UP * 3), 12, 0.45, BLOOD, 0.3)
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

-- A cloak of fire with nine long tails that whip behind the player.
local TAILS = 9
EFFECTS.NineTailsRampage = function(character: Model, root: BasePart, isOn: () -> boolean, isOwn: boolean)
	pause(0.2)
	local floor = getFeet(root)
	flash(root, FOX, 0.8)
	ring(floor, 26, 0.5, FOX, 0.6)
	ring(floor * CFrame.new(0, 1.2, 0), 14, 0.4, FLAME, 0.36)
	sparks(CFrame.new(root.Position), FOX, if isOwn then 36 else 14, 30, Vector2.new(180, 180))
	puff(floor, if isOwn then 20 else 8, 26, Vector2.new(88, 88))
	cracks(floor.Position, 9, if isOwn then 7 else 4, FOX)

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
			table.insert(fires, addFire(part, FOX, 1.3, if isOwn then 9 else 5, 3))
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
			beam.Color = ColorSequence.new(if number == 1 then FOX else FOX:Lerp(FLAME, 0.4), if number == 1 then FOX:Lerp(FLAME, 0.4) else FLAME:Lerp(WHITE, 0.4))
			beam.Width0, beam.Width1 = if number == 1 then 0.35 else 1.15, if number == 1 then 1.15 else 0.02
			beam.Transparency = NumberSequence.new(0.18)
			beam.Segments, beam.FaceCamera = 14, true
			beam.LightEmission, beam.LightInfluence = 0.55, 0
			beam.Parent = hub
			tail.Beams[number] = beam
		end
		tails[index] = tail
	end
	task.spawn(ribbons, character, HANDS, FOX, 0.24, isOn)
	task.spawn(ribbons, character, FOOTS, FLAME, 0.16, isOn)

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
		for index, tail in tails do
			local side = (index - (TAILS + 1) / 2) / ((TAILS - 1) / 2) -- -1 to 1
			local wave, late = math.sin(now * 4.4 + index * 1.3), math.sin(now * 4.4 + index * 1.3 - 1.1)
			local lift = (1 - math.abs(side) * 0.55) * (1 - low * 0.62)
			local middle = Vector3.new(side * 3.2 + wave * 0.5, 0.6 + lift * 2.9 + late * 0.35, 2.7 + low * 1.8) * grown
			local tip = Vector3.new(side * 5.4 + late * 1.3, 1 + lift * 6.4 + wave * 0.9, 3.6 + low * 5.2) * grown
			local bent = CFrame.Angles(0, math.rad(-90), 0)
			tail.Points[1].CFrame = CFrame.identity * bent
			tail.Points[2].CFrame = CFrame.lookAlong(middle, tip) * bent
			tail.Points[3].CFrame = CFrame.lookAlong(tip, Vector3.new(-side * 0.4 + wave * 0.6, 1, -0.5)) * bent
			tail.Points[1].CFrame = CFrame.lookAlong(Vector3.zero, Vector3.new(side, 0.2, 1)) * bent
			for number, beam in tail.Beams do
				beam.CurveSize0, beam.CurveSize1 = 1.5 * grown, 1.5 * grown
				beam.Width0 = (if number == 1 then 0.35 else 1.15) * grown
			end
		end
		cloak.FillTransparency = 1 - 0.38 * math.clamp(grown, 0, 1)
		cloak.OutlineTransparency = 1 - 0.9 * math.clamp(grown, 0, 1)
		if not leaving and now - stepped > 0.12 and speed > 16 then
			stepped = now
			local ahead = getAhead(root)
			lines(root.Position + ahead * 4, -ahead, if isOwn then 4 else 1, FOX, 4, 14)
			if root:GetAttribute("InAir") ~= true then
				puff(getFeet(root) * facing(Vector3.zero, -ahead + UP * 0.5).Rotation, 3, 13, Vector2.new(30, 40))
				ring(getFeet(root), 5, 0.26, FLAME, 0.2)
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
		sparks(CFrame.new(root.Position), FOX, 14, 14, Vector2.new(180, 180))
	end
end

-- Both palms on the ground, and the forest answers. The path itself is in PowerRoots.
EFFECTS.DeepForest = function(_: Model, root: BasePart, _: () -> boolean, isOwn: boolean)
	flash(root, LEAF, 0.7)
	ring(getFeet(root), 7, 0.3, LEAF, 0.26)
	pause(0.3)
	local floor = getFeet(root)
	ring(floor, 30, 0.6, LEAF, 0.6)
	ring(floor, 16, 0.45, WHITE, 0.3)
	cracks(floor.Position, 12, if isOwn then 9 else 5, LEAF)
	puff(floor, if isOwn then 20 else 8, 24, Vector2.new(88, 88))
	for _, color in { LEAF, Color3.fromRGB(255, 160, 208) } do
		burst(floor, { Texture = TEXTURES .. "sparkles_main.dds", Color = color, Count = if isOwn then 22 else 9, Size = 0.7, Speed = 26, Life = 1.3, Spread = Vector2.new(60, 60), Up = -14, Glow = 0.5 })
	end
	task.spawn(rocks, floor.Position, 4, if isOwn then 9 else 4, Color3.fromRGB(112, 84, 60))
end

----------------------------------------------------------------------
-- The guardian: a tall warrior of violet light with a horned mask and long wide sleeves, around the player. Its
-- arms sweep the way ahead. Our own design.
----------------------------------------------------------------------
type Bone = { Part: BasePart, Place: CFrame, Joint: string }
local TALL = 1.15
local function buildGuardian(): (Model, { Bone })
	local model = Instance.new("Model")
	model.Name = "Guardian"
	local bones: { Bone } = {}
	local DARK, MID, LIGHT = Color3.fromRGB(74, 28, 170), Color3.fromRGB(116, 48, 236), Color3.fromRGB(146, 84, 255)
	local EYE = Color3.fromRGB(255, 226, 96)
	local function add(joint: string, size: Vector3, place: CFrame, color: Color3, clear: number, isRound: boolean)
		local part = create(size * TALL, CFrame.identity, color, clear)
		if isRound then
			local mesh = Instance.new("SpecialMesh")
			mesh.MeshType = Enum.MeshType.Sphere
			mesh.Parent = part
		end
		part.Parent = model
		table.insert(bones, { Part = part, Place = place.Rotation + place.Position * TALL, Joint = joint })
	end
	local function getUp(way: Vector3): Vector3
		return if math.abs(way.Unit.Y) > 0.95 then Vector3.xAxis else UP
	end
	-- A long round piece between two places.
	local function limb(joint: string, from: Vector3, to: Vector3, thick: number, color: Color3, clear: number)
		add(joint, Vector3.new(thick, thick, (to - from).Magnitude + thick * 0.8), CFrame.lookAt((from + to) / 2, to, getUp(to - from)), color, clear, true)
	end
	-- A bow that bends towards by, and gets thinner.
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

	-- Ribs, open in the front and the back, so the player and the way stay in view.
	for number = 0, 3 do
		local y, wide = 5.6 - number * 2.4, 5.4 - number * 0.55
		for _, side in { -1, 1 } do
			bow("Body", Vector3.new(side * wide * 0.45, y + 1.1, 3), Vector3.new(side * wide * 1.5, y + 0.5, 1.2), Vector3.new(side * wide * 0.55, y - 1.1, -3), 6, 0.5, 0.2, LIGHT, 0.15)
		end
	end
	-- Chest and back, above the player's head.
	add("Body", Vector3.new(10.5, 4.6, 5.4), CFrame.new(0, 7.4, 0.8), DARK, 0.62, true)
	bow("Body", Vector3.new(-4.6, 9, -1.2), Vector3.new(0, 4.6, -3.6), Vector3.new(4.6, 9, -1.2), 8, 0.42, 0.42, LIGHT, 0.1)
	-- Shoulders like three roofs.
	for _, side in { -1, 1 } do
		for layer = 0, 2 do
			local x, y = side * (6.2 + layer * 1.2), 8.6 - layer * 1.5
			add("Body", Vector3.new(5.4 - layer * 0.6, 1.5, 5.6 - layer * 0.4), CFrame.new(x, y, 0.4) * CFrame.Angles(0, 0, -side * math.rad(18 + layer * 16)), if layer == 1 then MID else DARK, 0.45, true)
			bow("Body", Vector3.new(x + side * 0.9, y - 0.6, -2.7), Vector3.new(x + side * 3.4, y - 1.4, 0.4), Vector3.new(x + side * 0.9, y - 0.6, 3.3), 6, 0.3, 0.3, LIGHT, 0.05)
		end
		bow("Body", Vector3.new(side * 6.4, 9.4, 0.8), Vector3.new(side * 9, 11, 1.4), Vector3.new(side * 9.6, 14, 2.4), 4, 0.8, 0.12, LIGHT, 0.1)
	end
	-- The head: a long mask in a hood, with two pairs of horns and a mane.
	add("Head", Vector3.new(5, 5.4, 5), CFrame.new(0, 2.6, 0.5), DARK, 0.4, true)
	add("Head", Vector3.new(3.3, 4.6, 1.6), CFrame.new(0, 2.1, -1.7) * CFrame.Angles(math.rad(-8), 0, 0), LIGHT, 0.2, true)
	add("Head", Vector3.new(1.5, 1, 1.2), CFrame.new(0, 0.3, -2.1), LIGHT, 0.2, true)
	for _, side in { -1, 1 } do
		add("Head", Vector3.new(1.3, 0.42, 0.4), CFrame.new(side * 0.82, 2.4, -2.42) * CFrame.Angles(0, 0, side * math.rad(24)), EYE, 0, true)
		bow("Head", Vector3.new(side * 1.5, 4.2, -0.6), Vector3.new(side * 5.2, 5.4, -1.2), Vector3.new(side * 3.4, 10, 0.4), 7, 0.95, 0.12, LIGHT, 0.05)
		bow("Head", Vector3.new(side * 2, 1.6, -0.4), Vector3.new(side * 4.4, 1, -0.4), Vector3.new(side * 4.8, 3.6, -1.2), 4, 0.6, 0.1, LIGHT, 0.1)
		bow("Head", Vector3.new(side * 0.6, 0.6, -2.5), Vector3.new(side * 1, 0.4, -3), Vector3.new(side * 0.9, 1.7, -3), 3, 0.32, 0.06, WHITE, 0)
	end
	for number = -3, 3 do
		bow("Head", Vector3.new(number * 0.6, 4.6 - math.abs(number) * 0.4, 1.4), Vector3.new(number * 1.2, 4, 5.4), Vector3.new(number * 1.9, -1.5, 5 + math.abs(number) * 0.3), 5, 0.9, 0.14, MID, 0.3)
	end
	-- Arms, with wide sleeves and long claws.
	for _, side in { -1, 1 } do
		local arm, fore = if side > 0 then "RightArm" else "LeftArm", if side > 0 then "RightFore" else "LeftFore"
		limb(arm, Vector3.zero, Vector3.new(0, -7, 0), 3.2, MID, 0.45)
		limb(fore, Vector3.new(0, 0.4, 0), Vector3.new(0, -6.6, 0), 3.6, DARK, 0.42)
		for ringed = 0, 2 do
			local y = -2 - ringed * 2
			for _, half in { -1, 1 } do
				bow(fore, Vector3.new(0, y, 1.9), Vector3.new(half * 3.4, y - 0.2, 0), Vector3.new(0, y, -1.9), 4, 0.26, 0.26, LIGHT, 0.05)
			end
		end
		add(fore, Vector3.new(3.8, 3.2, 1.9), CFrame.new(0, -8, 0), MID, 0.25, true)
		for finger = 0, 3 do
			local x = (finger - 1.5) * 0.95
			bow(fore, Vector3.new(x, -8.8, 0), Vector3.new(x * 1.6, -11.4, 0.2), Vector3.new(x * 1.3, -13, -2), 4, 0.8, 0.1, LIGHT, 0.05)
		end
	end
	-- Below, it is only a torn robe that waves.
	for number = 0, 7 do
		local angle = number / 8 * 2 * math.pi + 0.39
		local out = Vector3.new(math.sin(angle), 0, math.cos(angle))
		bow("Robe", out * Vector3.new(3, 0, 2.4) - UP * 3, out * 4.6 - UP * 6, out * Vector3.new(3.2, 0, 3.6) - UP * (9 + number % 3) + Vector3.zAxis * 2, 4, 1.1, 0.1, if number % 2 == 0 then MID else DARK, 0.4)
	end
	return model, bones
end

-- Quick across, slow back.
local function getSwing(share: number): number
	local out = if share < 0.34 then share / 0.34 else 1 - (share - 0.34) / 0.66
	return out * out * (3 - 2 * out)
end

EFFECTS.PerfectSusanoo = function(character: Model, root: BasePart, isOn: () -> boolean, isOwn: boolean)
	local model, bones = buildGuardian()
	local core = create(Vector3.new(7, 1, 5), root.CFrame, GUARD, 1)
	core.Parent = model
	local fires = { addFire(core, GUARD, 4.6, if isOwn then 26 else 12, 9), addFire(core, GLARE, 2, if isOwn then 14 else 6, 12) }
	for _, fire in fires do
		fire.Lifetime = NumberRange.new(0.5, 0.9)
		fire.EmissionDirection = Enum.NormalId.Bottom
		fire.Acceleration = UP * -4
	end
	local light = Instance.new("PointLight")
	light.Color, light.Brightness, light.Range, light.Shadows = GUARD, 2, 34, false
	light.Parent = root
	local parts, clears = {}, {}
	for index, bone in bones do
		parts[index], clears[index] = bone.Part, bone.Part.Transparency
	end
	local floor = getFeet(root)
	flash(root, GUARD, 1)
	for number = 1, 3 do
		ring(floor * CFrame.new(0, number * 0.4, 0), 14 + number * 13, 0.5 + number * 0.1, if number == 2 then GLARE else GUARD, 0.6)
	end
	cracks(floor.Position, 16, if isOwn then 9 else 5, GUARD)
	task.spawn(rocks, floor.Position, 7, if isOwn then 12 else 6, Color3.fromRGB(96, 84, 112))
	lines(floor.Position, UP, if isOwn then 22 else 8, GUARD, 7, 26)

	local edge = Instance.new("Highlight") -- one clean line around it all
	edge.FillTransparency, edge.OutlineColor, edge.OutlineTransparency = 1, Color3.fromRGB(196, 146, 255), 0.15
	edge.DepthMode = Enum.HighlightDepthMode.Occluded
	edge.Adornee = model
	edge.Parent = model
	model.Parent = folder
	local began, leaving, last = os.clock(), nil :: number?, os.clock()
	local lean, turn = Vector3.zero, root.CFrame.Rotation
	local swept = -1
	while root.Parent and (not leaving or os.clock() - leaving < 0.4) do
		RunService.PreRender:Wait()
		local clock = os.clock()
		local now, frame = clock - began, math.min(clock - last, 0.05)
		last = clock
		if not leaving and not isOn() then
			leaving = clock
			for _, fire in fires do
				fire.Enabled = false
			end
		end
		local gone = if leaving then math.min((clock - leaving) / 0.4, 1) else 0
		local grown = 1 - (1 - math.min(now / 0.55, 1)) ^ 3
		local speed = root.CFrame:VectorToObjectSpace(root.AssemblyLinearVelocity)
		lean = lean:Lerp(Vector3.new(math.clamp(speed.Z / 48, -1, 1), 0, math.clamp(-speed.X / 48, -1, 1)), 1 - math.exp(-frame * 5))
		turn = turn:Lerp(root.CFrame.Rotation, 1 - math.exp(-frame * 9))
		local breath = math.sin(now * 2)
		-- A little behind the player, so the chest is around them and the way ahead is free.
		local home = CFrame.new(root.Position + UP * (breath * 0.25 + 1.2 - (1 - grown) * 9)) * turn * CFrame.new(0, 0, 1.4) * CFrame.Angles(lean.X * 0.34, 0, lean.Z * 0.3)

		-- One arm after the other sweeps across, from the outside to the middle.
		local beat = now / 0.75
		local isRight, share = math.floor(beat) % 2 == 0, beat % 1
		local swing = getSwing(share)
		local joints: { [string]: CFrame } = { Body = home }
		joints.Robe = home * CFrame.Angles(math.rad(5) * math.sin(now * 3.1) - lean.X * 0.7, 0, math.rad(5) * math.sin(now * 2.6 + 1) + lean.Z * 0.5)
		joints.Head = home * CFrame.new(0, 8.6 * TALL, -0.6) * CFrame.Angles(math.rad(-6 + 3 * breath) - lean.X * 0.2, math.rad(5) * math.sin(now * 1.3), 0)
		for _, side in { -1, 1 } do
			local moves = if (side > 0) == isRight then swing else 0
			local shoulder = home * CFrame.new(side * 7.4 * TALL, 7 * TALL, 0)
			local upper = shoulder * CFrame.Angles(0, side * math.rad(-34 + 62 * moves), 0) * CFrame.Angles(math.rad(38 + 34 * moves + 3 * breath), 0, side * math.rad(30 - 14 * moves))
			joints[if side > 0 then "RightArm" else "LeftArm"] = upper
			joints[if side > 0 then "RightFore" else "LeftFore"] = upper * CFrame.new(0, -7 * TALL, 0) * CFrame.Angles(math.rad(46 - 26 * moves), 0, side * math.rad(-10))
		end
		local places: { CFrame } = table.create(#bones)
		for index, bone in bones do
			places[index] = joints[bone.Joint] * bone.Place
			bone.Part.Transparency = 1 - (1 - clears[index]) * grown * (1 - gone) * (if isOwn then 0.5 else 0.95)
		end
		Workspace:BulkMoveTo(parts, places, Enum.BulkMoveMode.FireCFrameChanged)
		core.CFrame = home * CFrame.new(0, -5.5, 1)
		if math.floor(beat) ~= swept and share > 0.35 and not leaving then
			swept = math.floor(beat)
			local side = if isRight then 1 else -1
			local ahead = (root.CFrame.LookVector * OVER).Unit
			local place = root.Position + ahead * 13 + UP * 2
			lines(place, root.CFrame.RightVector * -side, if isOwn then 9 else 3, GUARD, 4, 18)
			ring(facing(place + ahead * 6, ahead), 20, 0.4, GUARD, 0.3)
		end
	end
	model:Destroy()
	light:Destroy()
	if root.Parent then
		ring(CFrame.new(root.Position), 24, 0.5, GUARD, 0.4)
		sparks(CFrame.new(root.Position), GUARD, if isOwn then 30 else 12, 24, Vector2.new(180, 180))
	end
end

-- A shield that something bounced off.
EFFECTS.Bounced = function(_: Model, root: BasePart, _: () -> boolean, isOwn: boolean)
	flash(root, WHITE, 0.3)
	ring(facing(root.Position, root.CFrame.RightVector), 8, 0.3, WHITE, 0.4)
	sparks(CFrame.new(root.Position), Color3.fromRGB(255, 236, 190), if isOwn then 18 else 8, 26, Vector2.new(180, 180))
end

for name, effect in EFFECTS do
	AbilityEffects.add(name, effect)
end

return true
