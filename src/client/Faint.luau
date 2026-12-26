--!strict
-- For show only: how a player goes down when they die or reset. The game never takes their body apart, so without
-- this they stood there stiffly until they were back. PlayerAnimator uses it. The heroes they carry fall with them,
-- until the server takes them away a moment later.

local Workspace = game:GetService("Workspace")

local PoseFlow = require(script.Parent:WaitForChild("PoseFlow"))
local R15Pose = require(script.Parent:WaitForChild("R15Pose"))

local limb, body, bend, knee = R15Pose.limb, R15Pose.body, R15Pose.bend, R15Pose.knee

type Pose = R15Pose.Pose
type Key = { At: number, Pose: Pose }

-- Thrown back, with the arms flying up.
local HIT: Pose = {
	LowerTorso = body(-14, 0, 0, 0, 0, 0.1), UpperTorso = body(-26, 8), Head = body(-30, -10),
	RightUpperArm = limb(1, 96, 58), RightLowerArm = bend(30), RightHand = bend(-30),
	LeftUpperArm = limb(-1, 70, 72), LeftLowerArm = bend(22), LeftHand = bend(-30),
	RightUpperLeg = limb(1, 18, 8), RightLowerLeg = knee(36), RightFoot = bend(4),
	LeftUpperLeg = limb(-1, -8, 8), LeftLowerLeg = knee(20), LeftFoot = bend(6),
}
-- The knees give way.
local BUCKLE: Pose = {
	LowerTorso = body(12, -6, 0, 0, 0, -0.1), UpperTorso = body(24, -8), Head = body(26, 8),
	RightUpperArm = limb(1, 10, 34), RightLowerArm = bend(36), RightHand = bend(20),
	LeftUpperArm = limb(-1, -20, 40), LeftLowerArm = bend(30), LeftHand = bend(20),
	RightUpperLeg = limb(1, 22, 10), RightLowerLeg = knee(100), RightFoot = bend(-46),
	LeftUpperLeg = limb(-1, 8, 12), LeftLowerLeg = knee(92), LeftFoot = bend(-46),
}
-- Flat on the belly. The feet fly up behind, and come down last.
local SPLAT: Pose = {
	LowerTorso = body(86, 0, 0, 0, 0, -0.6), UpperTorso = body(-12), Head = body(-28, 20),
	RightUpperArm = limb(1, 156, 30), RightLowerArm = bend(20), RightHand = bend(-10),
	LeftUpperArm = limb(-1, 144, 36), LeftLowerArm = bend(30), LeftHand = bend(-10),
	RightUpperLeg = limb(1, -14, 12), RightLowerLeg = knee(84), RightFoot = bend(-40),
	LeftUpperLeg = limb(-1, -8, 14), LeftLowerLeg = knee(62), LeftFoot = bend(-40),
}
local FLAT: Pose = {
	LowerTorso = body(88, 0, 0, 0, 0, -0.6), UpperTorso = body(-2), Head = body(-4, 52),
	RightUpperArm = limb(1, 150, 40), RightLowerArm = bend(38), RightHand = bend(-6),
	LeftUpperArm = limb(-1, 136, 46), LeftLowerArm = bend(48), LeftHand = bend(-6),
	RightUpperLeg = limb(1, -2, 14), RightLowerLeg = knee(5), RightFoot = bend(-60),
	LeftUpperLeg = limb(-1, 3, 18), LeftLowerLeg = knee(10), LeftFoot = bend(-60),
}
local KEYS: { Key } = {
	{ At = 0, Pose = HIT }, { At = 0.1, Pose = HIT }, { At = 0.32, Pose = BUCKLE }, { At = 0.58, Pose = SPLAT }, { At = 0.86, Pose = FLAT }, { At = 1.4, Pose = FLAT },
}
local FADE_IN = 0.1 -- seconds
local ABOVE, BELOW = 2.5, 8 -- studs from the middle of the real character to look for the floor

local overFloor = RaycastParams.new()
overFloor.RespectCanCollide = true

local Faint = {}

-- Adds it to a pose. Now is the seconds since they died.
function Faint.apply(pose: Pose, now: number)
	local fall = PoseFlow.get(KEYS, math.min(now, 1.4))
	PoseFlow.liven(fall, now, 0.3)
	R15Pose.blend(pose, fall, R15Pose.smooth(now / FADE_IN))
end

-- Where the middle of the player would be if they still stood on the floor below. Someone who dies in the middle of
-- an ability isn't held up any more, so the real character sinks into the floor or tips over.
function Faint.getHome(root: BasePart, person: R15Pose.Body, facing: Vector3): CFrame
	overFloor.CollisionGroup = root.CollisionGroup
	local hit = Workspace:Raycast(root.Position + Vector3.new(0, ABOVE, 0), Vector3.new(0, -ABOVE - BELOW, 0), overFloor)
	local place = root.Position
	if hit then
		place = Vector3.new(place.X, hit.Position.Y + person.Ground, place.Z)
	end
	return CFrame.lookAlong(place, facing)
end

-- Moves the body until its lowest part lies on the floor of home.
function Faint.lay(character: Model, root: BasePart, person: R15Pose.Body, pose: Pose, home: CFrame)
	local places = R15Pose.solve(person, pose, CFrame.identity)
	local lowest = math.huge
	for name, place in places do
		local part = character:FindFirstChild(name)
		if name ~= "HumanoidRootPart" and part and part:IsA("BasePart") then
			lowest = math.min(lowest, R15Pose.getBottom(place, part.Size / 2))
		end
	end
	if lowest == math.huge then
		return
	end
	local joint = person.Joints.LowerTorso
	local wanted = root.CFrame:ToObjectSpace(home) * CFrame.new(0, -person.Ground - lowest, 0) * places.LowerTorso
	local turn = joint.Rest:Inverse() * wanted * joint.Pivot
	pose.LowerTorso = turn.Rotation + turn.Position / person.Scale
end

return Faint
