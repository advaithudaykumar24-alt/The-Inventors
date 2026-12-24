--!strict
-- How players hold the heroes they carry: the first in both arms, two in a wooden box on their back,
-- where they peek out of the doors, and the fifth on top of the box. With four or more there is one
-- under each arm. Players with a gamepass can carry more, in a tower on top of the fifth. The more
-- weight on their back, the deeper they crouch.
--
-- For show only, on every player's own device. CarryService decides who carries what, and joins the
-- heroes in a tower overhead. This moves them, and bends the body, just before each frame is drawn.
-- The body is put back before the physics runs, so walking, jumping and hitboxes stay the same.

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local HERO = "CarriedFighter" -- and a number. CarryService names them.
local JOINT = "StackJoint"
local MOST = 8
-- Carried heroes are drawn smaller, or they would hide the player and not fit in the box.
local SIZES = { 0.75, 0.41, 0.41, 0.75, 0.6, 0.52, 0.46, 0.4 }
local FEET = 2.95 -- studs from the middle of a hero of normal size to its feet
local LAP = 1.9 -- and to where it sits. Everything lower is hidden on top of the box.
local HEAD = 2.1 -- and to the top of its head, where the next one of the tower sits

-- By the number of heroes: how far the body leans forwards, in degrees, how far it sinks, and how
-- far the hips go back, in studs.
type Crouch = { Lean: number, Sink: number, Back: number }
local CROUCHES: { Crouch } = {
	{ Lean = 0, Sink = 0, Back = 0 },
	{ Lean = 16, Sink = 0.3, Back = 0.15 },
	{ Lean = 27, Sink = 0.6, Back = 0.3 },
	{ Lean = 27, Sink = 0.6, Back = 0.3 },
	{ Lean = 38, Sink = 0.9, Back = 0.45 },
}
local WIDE = 9 -- degrees that each leg goes outwards for every stud the body sinks

-- Where heroes go, seen from the torso. Their own front is -Z and their head is +Y.
-- The ones in the arms stay level when the torso leans.
local IN_ARMS = CFrame.new(0, 0, -1.35) * CFrame.Angles(0, 0, math.rad(-90)) * CFrame.Angles(0, math.rad(-90), 0)
local UNDER_ARM = CFrame.new(1.9, -0.6, -0.2) * CFrame.Angles(math.rad(-78), 0, 0) -- mirrored for the left

-- The box, seen from the torso. Its doors open at the back, where the camera usually is.
local BOX = CFrame.new(0, 0.35, 1.27)
local WIDTH, HEIGHT, DEPTH, WALL = 2.8, 2.9, 1.5, 0.14
local LID = 0.18
local BOX_FROM = 2 -- heroes
local GROW_TIME = 0.25 -- seconds for the box to pop up
local WOOD, DARK_WOOD, INSIDE = Color3.fromRGB(150, 98, 58), Color3.fromRGB(84, 50, 30), Color3.fromRGB(38, 24, 18)
local STRAP, CLOTH = Color3.fromRGB(196, 160, 104), Color3.fromRGB(44, 30, 82)

-- Degrees that the heroes in the box lean out of it, and look to the side.
local PEEK_IN, PEEK_OUT, LOOK = 16, 31, 16
local PEEK_STEP = 0.75 -- studs that they come forward for it
local PEEK_SPEED = 1.9

-- Degrees that each arm goes forwards and outwards.
local ARMS_FRONT = Vector2.new(58, -4)
local ARMS_SIDE = Vector2.new(10, 50)

local SPEED = 11 -- how fast heroes and arms get to their places
local STIFF, DAMPING = 130, 13 -- the crouch bounces a little when more weight lands on it

type Carrier = {
	Box: Model?,
	Grown: number, -- from 0 to 1
	Crouch: Vector3, -- lean, sink and back
	CrouchSpeed: Vector3,
	Arms: Vector2,
	Places: { [Model]: CFrame }, -- seen from the torso
}
type Limb = { Motor: Motor6D, Rest: CFrame }

local carriers: { [Model]: Carrier } = {}
local bent: { Limb } = {} -- what to put back after drawing

local function getMotor(torso: Instance, name: string): Motor6D?
	local motor = torso:FindFirstChild(name)
	return if motor and motor:IsA("Motor6D") then motor else nil
end

local function getOffset(motor: Motor6D): CFrame
	return motor.C0 * motor.Transform * motor.C1:Inverse()
end

-- Changing Transform this late does nothing until the next frame, but C0 works at once.
local function bend(motor: Motor6D, offset: CFrame)
	table.insert(bent, { Motor = motor, Rest = motor.C0 })
	motor.C0 = offset * motor.C1 * motor.Transform:Inverse()
end

local function createBox(): Model
	local box = Instance.new("Model")
	box.Name = "CarryBox"
	local function add(name: string, size: Vector3, at: CFrame, color: Color3, material: Enum.Material)
		local part = Instance.new("Part")
		part.Name = name
		part.Size = size
		part.CFrame = at
		part.Color = color
		part.Material = material
		part.Anchored = true
		part.CanCollide, part.CanTouch, part.CanQuery = false, false, false
		part.Parent = box
	end
	local planks, plain, fabric = Enum.Material.WoodPlanks, Enum.Material.Wood, Enum.Material.Fabric
	local x, y, z = WIDTH / 2, HEIGHT / 2, DEPTH / 2
	add("Back", Vector3.new(WIDTH, HEIGHT, WALL), CFrame.new(0, 0, -z + WALL / 2), WOOD, planks)
	add("Inside", Vector3.new(WIDTH - WALL * 2, HEIGHT, 0.04), CFrame.new(0, 0, -z + WALL + 0.02), INSIDE, plain)
	add("Floor", Vector3.new(WIDTH, WALL, DEPTH), CFrame.new(0, -y + WALL / 2, 0), DARK_WOOD, plain)
	add("Lid", Vector3.new(WIDTH + 0.3, LID, DEPTH + 0.3), CFrame.new(0, y + LID / 2, 0), DARK_WOOD, plain)
	for side = -1, 1, 2 do
		add("Side", Vector3.new(WALL, HEIGHT, DEPTH), CFrame.new(side * (x - WALL / 2), 0, 0), WOOD, planks)
		add("Post", Vector3.new(0.24, HEIGHT, 0.24), CFrame.new(side * x, 0, z - 0.04), DARK_WOOD, plain)
		local hinge = CFrame.new(side * x, 0, z + 0.06) * CFrame.Angles(0, side * math.rad(115), 0)
		add("Door", Vector3.new(x - 0.1, HEIGHT - 0.3, 0.1), hinge * CFrame.new(-side * x / 2, 0, 0), WOOD, planks)
		add("DoorBar", Vector3.new(x - 0.1, 0.22, 0.16), hinge * CFrame.new(-side * x / 2, 0, 0), DARK_WOOD, plain)
		-- Over the player's shoulder and down the chest.
		local torso = BOX:Inverse()
		add("Strap", Vector3.new(0.3, 0.08, 1.12), torso * CFrame.new(side * 0.65, 1.03, 0), STRAP, fabric)
		add("Strap", Vector3.new(0.3, 1.7, 0.08), torso * CFrame.new(side * 0.65, 0.2, -0.53), STRAP, fabric)
		-- The crossed legs of the hero on top, hidden until there is one.
		add("Leg", Vector3.new(0.95, 0.38, 0.42), CFrame.new(side * 0.36, y + LID + 0.19, -0.55) * CFrame.Angles(0, side * -0.4, 0), CLOTH, fabric)
	end
	box.WorldPivot = CFrame.identity
	return box
end

local function drop(character: Model)
	local carrier = carriers[character]
	if carrier then
		if carrier.Box then
			carrier.Box:Destroy()
		end
		carriers[character] = nil
	end
end

local function getPlace(index: number, count: number, lean: number): CFrame
	if index == 1 or index == 4 then
		if count < 4 then
			return IN_ARMS
		end
		local side = if index == 1 then -1 else 1
		return CFrame.new(UNDER_ARM.X * side, UNDER_ARM.Y, UNDER_ARM.Z) * UNDER_ARM.Rotation
	end
	if index > 5 then
		-- Straight up, however far the body leans.
		local up = 0
		for below = 5, index - 1 do
			up += HEAD * SIZES[below] + LAP * SIZES[below + 1]
		end
		return CFrame.new(getPlace(5, count, lean).Position + CFrame.Angles(lean, 0, 0):VectorToWorldSpace(Vector3.yAxis * up))
	end
	if index == 5 then
		return BOX * CFrame.new(0, HEIGHT / 2 + LID + LAP * SIZES[index], 0.1)
	end
	-- In the box they face backwards, and take turns to lean out and look around.
	local side = if count < 3 then 0 elseif index == 2 then -1 else 1
	local time = os.clock() * PEEK_SPEED + index * 2.2
	local out = math.clamp(0.5 + 0.9 * math.sin(time), 0, 1)
	local lean = math.rad(math.lerp(PEEK_IN, PEEK_OUT, out))
	local look = math.rad(LOOK) * math.sin(time * 0.7) * out
	return BOX
		* CFrame.new(side * 0.62, -HEIGHT / 2 + WALL, -0.25 + PEEK_STEP * out)
		* CFrame.Angles(lean, 0, 0)
		* CFrame.Angles(0, math.pi + look, 0)
		* CFrame.new(0, FEET * SIZES[index], 0)
end

local function getHeroes(character: Model): { Model }
	local heroes: { Model } = {}
	for index = 1, MOST do
		local hero = character:FindFirstChild(HERO .. index)
		if not hero or not hero:IsA("Model") or not hero.PrimaryPart or not hero.PrimaryPart:FindFirstChild(JOINT) then
			break
		end
		table.insert(heroes, hero)
	end
	return heroes
end

local function pose(character: Model, deltaTime: number)
	local root = character:FindFirstChild("HumanoidRootPart")
	local torso = character:FindFirstChild("Torso")
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	if not root or not root:IsA("BasePart") or not torso or not humanoid or humanoid.Health <= 0 then
		drop(character)
		return
	end
	local heroes = getHeroes(character)
	local count = #heroes
	local carrier = carriers[character]
	if count == 0 then
		drop(character)
		return
	end
	local waist = getMotor(root, "RootJoint")
	local leftLeg, rightLeg = getMotor(torso, "Left Hip"), getMotor(torso, "Right Hip")
	local leftArm, rightArm = getMotor(torso, "Left Shoulder"), getMotor(torso, "Right Shoulder")
	if not waist or not leftLeg or not rightLeg or not leftArm or not rightArm then
		drop(character)
		return
	end
	if not carrier then
		carrier = { Box = nil, Grown = 0, Crouch = Vector3.zero, CrouchSpeed = Vector3.zero, Arms = Vector2.zero, Places = {} }
		carriers[character] = carrier
	end

	-- Move everything a little closer to where it should be.
	local step = math.min(deltaTime, 1 / 30)
	local goal = CROUCHES[math.min(count, #CROUCHES)]
	local push = (Vector3.new(math.rad(goal.Lean), goal.Sink, goal.Back) - carrier.Crouch) * STIFF - carrier.CrouchSpeed * DAMPING
	carrier.CrouchSpeed += push * step
	carrier.Crouch += carrier.CrouchSpeed * step
	local lean, sink, back = carrier.Crouch.X, math.max(carrier.Crouch.Y, 0), carrier.Crouch.Z
	local closer = 1 - math.exp(-SPEED * deltaTime)
	carrier.Arms = carrier.Arms:Lerp(if count < 4 then ARMS_FRONT else ARMS_SIDE, closer)

	-- The torso leans from the hips. The legs keep walking on the floor, a bit wider apart.
	local upright = getOffset(waist)
	local body = CFrame.new(0, -1 - sink, back) * CFrame.Angles(-lean, 0, 0) * CFrame.new(0, 1, 0) * upright
	for side, motor in { [-1] = leftLeg, [1] = rightLeg } do
		local leg = upright * getOffset(motor)
		local foot = CFrame.new(side * 0.5, -3, 0)
		local tilt = CFrame.Angles(back / 2, 0, 0) * CFrame.Angles(0, 0, side * math.rad(WIDE) * sink)
		leg = CFrame.new(side * 0.3 * sink, 0, 0) * foot * tilt * foot:Inverse() * leg
		bend(motor, body:Inverse() * leg)
	end
	for side, motor in { [-1] = leftArm, [1] = rightArm } do
		local turn = CFrame.Angles(0, 0, side * math.rad(carrier.Arms.Y)) * CFrame.Angles(math.rad(carrier.Arms.X), 0, 0)
		bend(motor, CFrame.new(side * 1.5, 0.5, 0) * turn * CFrame.new(0, -0.5, 0))
	end
	bend(waist, body)

	if count >= BOX_FROM then
		local box = carrier.Box
		if not box then
			box = createBox()
			box.Parent = Workspace
			carrier.Box = box
		end
		if carrier.Grown < 1 then
			carrier.Grown = math.min(carrier.Grown + deltaTime / GROW_TIME, 1)
			box:ScaleTo(math.max(carrier.Grown, 0.1))
		end
		for _, part in box:GetChildren() do
			if part.Name == "Leg" then
				(part :: BasePart).Transparency = if count >= 5 then 0 else 1
			end
		end
		box:PivotTo(root.CFrame * body * BOX)
	end

	-- Each hero is joined to the one before it, and the first to the root.
	local before = CFrame.identity
	local tower = CFrame.identity
	for index, hero in heroes do
		local joint = (hero.PrimaryPart :: BasePart):FindFirstChild(JOINT) :: Weld
		local place = carrier.Places[hero]
		if not place then
			place = body:Inverse() * tower * joint.C0 -- where CarryService put it
			if index >= 5 then
				local middle = (hero.PrimaryPart :: BasePart).CFrame
				for _, part in hero:GetChildren() do
					if part:IsA("BasePart") and middle:PointToObjectSpace(part.Position).Y < -LAP then
						part.Transparency = 1
					end
				end
			end
			hero:ScaleTo(SIZES[index])
		end
		tower = tower * joint.C0
		place = place:Lerp(getPlace(index, count, lean), closer)
		carrier.Places[hero] = place
		local level = if index == 1 or index == 4 or index > 5 then CFrame.Angles(lean, 0, 0) else CFrame.identity
		local at = body * CFrame.new(place.Position) * level * place.Rotation
		joint.C0 = before:Inverse() * at
		before = at
	end
end

RunService.PreRender:Connect(function(deltaTime)
	for _, player in Players:GetPlayers() do
		if player.Character then
			pose(player.Character, deltaTime)
		end
	end
	for character in carriers do
		if not character.Parent then
			drop(character)
		end
	end
end)

RunService.PreAnimation:Connect(function()
	for _, limb in bent do
		limb.Motor.C0 = limb.Rest
	end
	table.clear(bent)
end)
