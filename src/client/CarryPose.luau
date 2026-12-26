--!strict
-- How players hold the heroes they carry: the first in both arms, two in a wooden box on their back,
-- where they peek out of the doors, and the fifth on top of the box. With four or more there is one
-- under each arm. The more weight on their back, the deeper they crouch.
--
-- For show only, on every player's own device. CarryService decides who carries what, and joins the
-- heroes in a tower overhead. PlayerAnimator calls this just before each frame is drawn: it bends the
-- pose of the player, and moves the heroes and the box to where they belong. Walking, jumping and
-- hitboxes stay the same.

local Workspace = game:GetService("Workspace")

local R15Pose = require(script.Parent:WaitForChild("R15Pose"))

local limb, body, bend = R15Pose.limb, R15Pose.body, R15Pose.bend

local HERO = "CarriedFighter" -- and a number. CarryService names them.
local JOINT = "StackJoint"
local MOST = 5
-- Carried heroes are drawn smaller, or they would hide the player and not fit in the box.
local SIZES = { 0.75, 0.41, 0.41, 0.75, 0.6 }
local FEET = 2.95 -- studs from the middle of a hero of normal size to its feet
local LAP = 1.9 -- and to where it sits. Everything lower is hidden on top of the box.

-- By the number of heroes: how far the body leans forwards, in degrees, how far it sinks, and how
-- far the hips go back, in studs.
type Crouch = { Lean: number, Sink: number, Back: number }
local CROUCHES: { Crouch } = {
	{ Lean = -4, Sink = 0.06, Back = 0 },
	{ Lean = 18, Sink = 0.3, Back = 0.12 },
	{ Lean = 28, Sink = 0.5, Back = 0.22 },
	{ Lean = 28, Sink = 0.5, Back = 0.22 },
	{ Lean = 40, Sink = 0.74, Back = 0.32 },
}
local WIDE = 13 -- degrees that each leg goes outwards for every stud the body sinks
local HIPS_SHARE = 0.35 -- of the lean. The rest is in the back.
local LOOK_UP = 0.55 -- of the lean. The head looks ahead again.
local CHIN_OUT = 0.007 -- studs for each degree of the lean that the head comes forward, out of the box
local LEG = 1.85 -- studs, from the hips to the ground

-- Where heroes go, seen from the chest. Their own front is -Z and their head is +Y.
-- The ones in the arms stay level when the chest leans.
local CHEST = CFrame.new(0, 0.097, 0) -- the middle of an R6 torso, which all of these are measured from
local IN_ARMS = CFrame.new(0, 0.32, -1.42) * CFrame.Angles(0, 0, math.rad(-90)) * CFrame.Angles(0, math.rad(-90), 0)
local UNDER_ARM = CFrame.new(1.9, -0.6, -0.2) * CFrame.Angles(math.rad(-78), 0, 0) -- mirrored for the left

-- The box, seen from the chest. Its doors open at the back, where the camera usually is.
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

-- Each arm, for the right side: in front with the forearm level under the hero, or around the hero that is
-- under it.
type Arm = { Upper: Vector3, Twist: number, Elbow: number, Hand: number } -- Upper: forwards, outwards and inwards again
local ARMS_FRONT: Arm = { Upper = Vector3.new(24, 9, 10), Twist = 0, Elbow = 68, Hand = 6 }
local ARMS_SIDE: Arm = { Upper = Vector3.new(6, 52, 0), Twist = 62, Elbow = 62, Hand = 14 }

local SPEED = 11 -- how fast heroes and arms get to their places
local LET_GO_TIME = 0.36 -- seconds for the arms to come down when the heroes are gone
local STIFF, DAMPING = 130, 13 -- the crouch bounces a little when more weight lands on it

type Carrier = {
	Box: Model?,
	Grown: number, -- from 0 to 1
	Crouch: Vector3, -- lean, sink and back
	CrouchSpeed: Vector3,
	Held: number, -- from 0, the arms as they were, to 1
	Side: number, -- from 0, the arms in front, to 1, one hero under each
	Places: { [Model]: CFrame }, -- seen from the chest
	Loose: number, -- from 0 to 1 while the arms let go, after the last hero is gone
	HeldThen: number, -- how much they held when that began
}

local CarryPose = {}

local carriers: { [Model]: Carrier } = {}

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
		local chest = BOX:Inverse()
		add("Strap", Vector3.new(0.3, 0.08, 1.16), chest * CFrame.new(side * 0.65, 0.8, 0), STRAP, fabric)
		add("Strap", Vector3.new(0.3, 1.5, 0.08), chest * CFrame.new(side * 0.65, 0.06, -0.56), STRAP, fabric)
		-- The crossed legs of the hero on top, hidden until there is one.
		add("Leg", Vector3.new(0.95, 0.38, 0.42), CFrame.new(side * 0.36, y + LID + 0.19, -0.55) * CFrame.Angles(0, side * -0.4, 0), CLOTH, fabric)
	end
	box.WorldPivot = CFrame.identity
	return box
end

-- For someone who doesn't carry heroes any more, or who left.
function CarryPose.drop(character: Model)
	local carrier = carriers[character]
	if carrier then
		if carrier.Box then
			carrier.Box:Destroy()
		end
		carriers[character] = nil
	end
end


local function getPlace(index: number, count: number): CFrame
	if index == 1 or index == 4 then
		if count < 4 then
			return IN_ARMS
		end
		local side = if index == 1 then -1 else 1
		return CFrame.new(UNDER_ARM.X * side, UNDER_ARM.Y, UNDER_ARM.Z) * UNDER_ARM.Rotation
	end
	if index == 5 then
		return BOX * CFrame.new(0, HEIGHT / 2 + LID + LAP * SIZES[index], 0.1)
	end
	-- In the box they face backwards, and take turns to lean out and look around.
	local side = if count < 3 then 0 elseif index == 2 then -1 else 1
	local time = os.clock() * PEEK_SPEED + index * 2.2
	local out = R15Pose.smooth(math.clamp(0.5 + 0.9 * math.sin(time), 0, 1))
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

-- The box on their back. It isn't a part of the character.
function CarryPose.getBox(character: Model): Model?
	local carrier = carriers[character]
	return if carrier then carrier.Box else nil
end

function CarryPose.isCarrying(character: Model): boolean
	return character:FindFirstChild(HERO .. 1) ~= nil
end

local function getArm(arm: Arm, side: number): { CFrame }
	return { limb(side, arm.Upper.X, arm.Upper.Y, arm.Upper.Z, arm.Twist), bend(arm.Elbow), bend(arm.Hand) }
end

-- Bends the body under the weight. The legs keep walking on the floor, a bit wider apart. A parkour move needs
-- some of that for itself, and none, the right one or both of the hands.
local function stoop(carrier: Carrier, pose: R15Pose.Pose, moves: number, hands: number)
	local weight = 1 - moves
	local lean, sink, back = carrier.Crouch.X * weight, math.max(carrier.Crouch.Y, 0) * weight, carrier.Crouch.Z * weight
	R15Pose.crouch(pose, sink)
	R15Pose.tip(pose, body(lean * HIPS_SHARE))
	pose.LowerTorso = CFrame.new(0, 0, back) * pose.LowerTorso
	pose.UpperTorso = body(lean * (1 - HIPS_SHARE)) * pose.UpperTorso
	pose.Head = body(-lean * LOOK_UP, 0, 0, 0, 0, -lean * CHIN_OUT) * pose.Head
	local forward = math.asin(math.clamp(back / LEG, -1, 1))
	for _, side in { 1, -1 } do
		local name = if side == 1 then "Right" else "Left"
		local out = math.rad(WIDE * sink * side)
		pose[name .. "UpperLeg"] = CFrame.Angles(forward, 0, out) * pose[name .. "UpperLeg"]
		pose[name .. "Foot"] *= CFrame.Angles(-forward, 0, -out)
		local front, under = getArm(ARMS_FRONT, side), getArm(ARMS_SIDE, side)
		local isFree = hands == 2 or (hands == 1 and side == 1)
		for index, part in { "UpperArm", "LowerArm", "Hand" } do
			local held = front[index]:Lerp(under[index], carrier.Side)
			pose[name .. part] = pose[name .. part]:Lerp(held, carrier.Held * (if isFree then weight else 1))
		end
	end
end

-- After the last hero is gone, such as in the safe zone, the arms come down and the body straightens up.
local function letGo(character: Model, carrier: Carrier, pose: R15Pose.Pose, deltaTime: number, moves: number, hands: number)
	if carrier.Loose == 0 then
		carrier.HeldThen = carrier.Held
		if carrier.Box then
			carrier.Box:Destroy()
			carrier.Box, carrier.Grown = nil, 0
		end
		table.clear(carrier.Places)
	end
	carrier.Loose = math.min(carrier.Loose + deltaTime / LET_GO_TIME, 1)
	if carrier.Loose >= 1 then
		CarryPose.drop(character)
		return
	end
	local left = 1 - R15Pose.smooth(carrier.Loose)
	carrier.Held = carrier.HeldThen * left
	local crouch = carrier.Crouch
	carrier.Crouch *= left
	stoop(carrier, pose, moves, hands)
	carrier.Crouch = crouch
end

-- For a player who carries heroes: bends the pose, and puts the heroes and the box in place. Moves says how much
-- of a parkour move shows, from 0 to 1, and hands how many hands it needs.
function CarryPose.apply(character: Model, root: BasePart, person: R15Pose.Body, pose: R15Pose.Pose, deltaTime: number, moves: number?, hands: number?)
	local heroes = getHeroes(character)
	local count = #heroes
	local carrier = carriers[character]
	if count == 0 then
		if carrier then
			letGo(character, carrier, pose, deltaTime, moves or 0, hands or 0)
		end
		return
	end
	if not carrier then
		carrier = { Box = nil, Grown = 0, Crouch = Vector3.zero, CrouchSpeed = Vector3.zero, Held = 0, Side = 0, Places = {}, Loose = 0, HeldThen = 0 }
		carriers[character] = carrier
	end

	carrier.Loose = 0

	-- Move everything a little closer to where it should be.
	local step = math.min(deltaTime, 1 / 30)
	local goal = CROUCHES[count]
	local push = (Vector3.new(goal.Lean, goal.Sink, goal.Back) - carrier.Crouch) * STIFF - carrier.CrouchSpeed * DAMPING
	carrier.CrouchSpeed += push * step
	carrier.Crouch += carrier.CrouchSpeed * step
	local closer = 1 - math.exp(-SPEED * deltaTime)
	carrier.Held = math.lerp(carrier.Held, 1, closer)
	carrier.Side = math.lerp(carrier.Side, if count < 4 then 0 else 1, closer)
	stoop(carrier, pose, moves or 0, hands or 0)
	local chest = R15Pose.solve(person, pose, CFrame.identity).UpperTorso * CHEST -- seen from the root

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
		box:PivotTo(root.CFrame * chest * BOX)
	elseif carrier.Box then
		carrier.Box:Destroy() -- a shuriken took the others
		carrier.Box, carrier.Grown = nil, 0
	end

	-- Each hero is joined to the one before it, and the first to the root.
	local lean = math.rad(carrier.Crouch.X * (1 - (moves or 0)))
	local before = CFrame.identity
	local tower = CFrame.identity
	for index, hero in heroes do
		local joint = (hero.PrimaryPart :: BasePart):FindFirstChild(JOINT) :: Weld
		local place = carrier.Places[hero]
		if not place then
			place = chest:Inverse() * tower * joint.C0 -- where CarryService put it
			if index == 5 then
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
		place = place:Lerp(getPlace(index, count), closer)
		carrier.Places[hero] = place
		local level = if index == 1 or index == 4 then CFrame.Angles(lean, 0, 0) else CFrame.identity
		local at = chest * CFrame.new(place.Position) * level * place.Rotation
		joint.C0 = before:Inverse() * at
		before = at
	end
end

return CarryPose