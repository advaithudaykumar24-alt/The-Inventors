--!strict
-- Poses for R15 bodies. A pose says how each part turns around its own joint, seen from the part that holds
-- it. PlayerAnimator puts poses on players, and PortalPull on the copy that flies through a portal.
--
-- Angles are in degrees, and distances in studs of a body of normal size. A body looks along -Z.

export type Pose = { [string]: CFrame } -- by the name of the part. It can leave some out.
-- Rest is where the joint is in the part that holds it, and Pivot where it is in its own part.
type Joint = { Motor: Motor6D, Rest: CFrame, Pivot: CFrame }
export type Body = {
	Joints: { [string]: Joint },
	Scale: number,
	Foot: Vector3, -- half of its size
	Ground: number, -- how far the soles are below the middle, standing straight
	Shown: Pose?, -- the pose that was put on it last
}

-- Each part, after the one that holds it.
local HOLDERS = {
	{ "LowerTorso", "HumanoidRootPart" },
	{ "UpperTorso", "LowerTorso" },
	{ "Head", "UpperTorso" },
	{ "RightUpperArm", "UpperTorso" },
	{ "RightLowerArm", "RightUpperArm" },
	{ "RightHand", "RightLowerArm" },
	{ "LeftUpperArm", "UpperTorso" },
	{ "LeftLowerArm", "LeftUpperArm" },
	{ "LeftHand", "LeftLowerArm" },
	{ "RightUpperLeg", "LowerTorso" },
	{ "RightLowerLeg", "RightUpperLeg" },
	{ "RightFoot", "RightLowerLeg" },
	{ "LeftUpperLeg", "LowerTorso" },
	{ "LeftLowerLeg", "LeftUpperLeg" },
	{ "LeftFoot", "LeftLowerLeg" },
}
local LEG = 1.748 -- studs from the hip to the ankle

local R15Pose = {}

local function resize(place: CFrame, size: number): CFrame
	return place.Rotation + place.Position * size
end

R15Pose.Hips = 2 -- studs from the joint of the hips down to the ground

function R15Pose.smooth(part: number): number
	local share = math.clamp(part, 0, 1)
	return share * share * (3 - 2 * share)
end

function R15Pose.mix(from: number, to: number, part: number): number
	return from + (to - from) * part
end

-- An upper arm or upper leg. Side is 1 for the right one and -1 for the left one. Forward: 0 hangs down, 90
-- points ahead, 180 up, and less than 0 is back. Out: away from the body. Sweep: turns a raised limb inwards,
-- across the body. Twist: around its own length, inwards.
function R15Pose.limb(side: number, forward: number, out: number?, sweep: number?, twist: number?): CFrame
	return CFrame.Angles(0, math.rad((sweep or 0) * side), 0)
		* CFrame.Angles(0, 0, math.rad((out or 0) * side))
		* CFrame.Angles(math.rad(forward), 0, 0)
		* CFrame.Angles(0, math.rad((twist or 0) * side), 0)
end

-- For hips, chest and head. Forward leans, and less than 0 is back. Turn and tilt are to the left. The rest
-- is how far it moves: sideways, up and back.
function R15Pose.body(forward: number, turn: number?, tilt: number?, x: number?, y: number?, z: number?): CFrame
	return CFrame.new(x or 0, y or 0, z or 0)
		* CFrame.Angles(0, math.rad(turn or 0), 0)
		* CFrame.Angles(math.rad(-forward), 0, math.rad(tilt or 0))
end

-- Elbows, wrists and ankles bend forwards (toes up), and knees backwards.
function R15Pose.bend(angle: number): CFrame
	return CFrame.Angles(math.rad(angle), 0, 0)
end
function R15Pose.knee(angle: number): CFrame
	return CFrame.Angles(math.rad(-angle), 0, 0)
end

local function flip(place: CFrame): CFrame
	local x, y, z, a, b, c, d, e, f, g, h, i = place:GetComponents()
	return CFrame.new(-x, y, z, a, -b, -c, -d, e, f, -g, h, i)
end

-- The same pose with right and left swapped.
function R15Pose.mirror(pose: Pose): Pose
	local other: Pose = {}
	for name, place in pose do
		local isRight, isLeft = string.sub(name, 1, 5) == "Right", string.sub(name, 1, 4) == "Left"
		local swapped = if isRight then "Left" .. string.sub(name, 6) elseif isLeft then "Right" .. string.sub(name, 5) else name
		other[swapped] = flip(place)
	end
	return other
end

-- An arm that has to go to the opposite side swings past the front of the body. The shortest way could change
-- from one frame to the next, and then the arm would jump.
local AHEAD: Pose = { RightUpperArm = R15Pose.limb(1, 90, 12), LeftUpperArm = R15Pose.limb(-1, 90, 12) }
local function swing(from: CFrame, to: CFrame, share: number, ahead: CFrame): CFrame
	local _, turn = (from:Inverse() * to):ToAxisAngle()
	local opposite = R15Pose.smooth((math.deg(math.abs(turn)) - 100) / 50)
	local straight = from:Lerp(to, share)
	if opposite == 0 then
		return straight
	end
	return straight:Lerp(from:Lerp(ahead, share):Lerp(ahead:Lerp(to, share), share), opposite)
end

-- Moves the first pose towards the second one, for the parts that the second one has.
function R15Pose.blend(base: Pose, pose: Pose, share: number)
	for name, place in pose do
		local before, ahead = base[name], AHEAD[name]
		if share >= 1 or not before then
			base[name] = place
		elseif ahead then
			base[name] = swing(before, place, share, ahead)
		else
			base[name] = before:Lerp(place, share)
		end
	end
end

-- Between two poses with the same parts.
function R15Pose.between(from: Pose, to: Pose, share: number): Pose
	local pose: Pose = {}
	for name, place in from do
		pose[name] = place:Lerp(to[name], share)
	end
	return pose
end

-- Sinks the hips by some studs. The legs bend, so the feet stay where they are.
function R15Pose.crouch(pose: Pose, depth: number)
	local angle = math.acos(math.clamp(1 - depth / LEG, -1, 1))
	pose.LowerTorso = CFrame.new(0, -depth, 0) * pose.LowerTorso
	for _, side in { "Right", "Left" } do
		pose[side .. "UpperLeg"] = CFrame.Angles(angle, 0, 0) * pose[side .. "UpperLeg"]
		pose[side .. "LowerLeg"] = CFrame.Angles(-2 * angle, 0, 0) * pose[side .. "LowerLeg"]
		pose[side .. "Foot"] = CFrame.Angles(angle, 0, 0) * pose[side .. "Foot"]
	end
end

-- Turns the hips and everything above them. The legs stay as they are.
function R15Pose.tip(pose: Pose, turn: CFrame)
	local before = pose.LowerTorso
	local after = CFrame.new(before.Position) * turn.Rotation * before.Rotation
	local back = after.Rotation:Inverse() * before.Rotation
	pose.LowerTorso = after
	pose.RightUpperLeg = back * pose.RightUpperLeg
	pose.LeftUpperLeg = back * pose.LeftUpperLeg
end

local known: { [Instance]: Body } = {}

local function isWhole(joints: { [string]: Joint }): boolean
	for _, joint in joints do
		if not joint.Motor.Parent then
			return false
		end
	end
	return true
end

-- The joints of a player's body, or nil while some haven't arrived yet. Characters makes them. The first call
-- has to come before anyone puts a pose on it.
function R15Pose.getBody(character: Instance): Body?
	local before = known[character]
	if before and isWhole(before.Joints) then
		return before
	end
	local joints: { [string]: Joint } = {}
	for _, link in HOLDERS do
		local part = character:FindFirstChild(link[1])
		local motor = part and part:FindFirstChildOfClass("Motor6D")
		if not motor then
			return nil
		end
		joints[link[1]] = { Motor = motor, Rest = motor.C0, Pivot = motor.C1 }
	end
	local knee, ankle = joints.RightLowerLeg, joints.RightFoot
	local leg = joints.RightUpperLeg.Pivot.Y - knee.Rest.Y + knee.Pivot.Y - ankle.Rest.Y
	local foot = character:FindFirstChild("RightFoot") :: BasePart
	local new: Body = { Joints = joints, Scale = leg / LEG, Foot = foot.Size / 2, Ground = 0, Shown = nil }
	new.Ground = -R15Pose.getSole(new, {})
	known[character] = new
	return new
end

-- For a character who has left.
function R15Pose.forget(character: Instance)
	known[character] = nil
end

-- The same body in a copy of the character.
function R15Pose.copyBody(body: Body, copy: Instance): Body?
	local joints: { [string]: Joint } = {}
	for name, joint in body.Joints do
		local part = copy:FindFirstChild(name)
		local motor = part and part:FindFirstChildOfClass("Motor6D")
		if not motor then
			return nil
		end
		joints[name] = { Motor = motor, Rest = joint.Rest, Pivot = joint.Pivot }
	end
	return { Joints = joints, Scale = body.Scale, Foot = body.Foot, Ground = body.Ground, Shown = nil }
end

-- The pose that Roblox's own animations have now.
function R15Pose.read(body: Body): Pose
	local pose: Pose = {}
	for name, joint in body.Joints do
		pose[name] = resize(joint.Motor.Transform, 1 / body.Scale)
	end
	return pose
end

-- Puts a player in this pose. Changing Transform this late does nothing, but C0 works at once. Size is for a
-- body that was made smaller or bigger with ScaleTo.
function R15Pose.put(body: Body, pose: Pose, size: number?)
	for name, place in pose do
		local joint = body.Joints[name]
		if joint.Motor.Parent then
			joint.Motor.C0 = resize(joint.Rest * resize(place, body.Scale), size or 1) * joint.Motor.Transform:Inverse()
		end
	end
	body.Shown = pose
end

function R15Pose.putBack(body: Body)
	for _, joint in body.Joints do
		if joint.Motor.Parent then
			joint.Motor.C0 = joint.Rest
		end
	end
end

-- Where every part of a body in this pose is. Size makes the whole body smaller or bigger.
function R15Pose.solve(body: Body, pose: Pose, root: CFrame, size: number?): Pose
	local scale = size or 1
	local places: Pose = { HumanoidRootPart = root }
	for _, link in HOLDERS do
		local name = link[1]
		local joint = body.Joints[name]
		local turn = resize(pose[name] or CFrame.identity, body.Scale * scale)
		places[name] = places[link[2]] * resize(joint.Rest, scale) * turn * resize(joint.Pivot, scale):Inverse()
	end
	return places
end

-- How high the lowest corner of a box is. Half is half of its size.
function R15Pose.getBottom(place: CFrame, half: Vector3): number
	return place.Y - math.abs(place.RightVector.Y) * half.X - math.abs(place.UpVector.Y) * half.Y - math.abs(place.LookVector.Y) * half.Z
end

-- How high the lower sole is, seen from the middle of the player.
function R15Pose.getSole(body: Body, pose: Pose): number
	local places = R15Pose.solve(body, pose, CFrame.identity)
	return math.min(R15Pose.getBottom(places.RightFoot, body.Foot), R15Pose.getBottom(places.LeftFoot, body.Foot))
end

-- How far a pose has to go up, or down, until the lower foot stands on the ground.
function R15Pose.getLift(body: Body, pose: Pose): number
	return (-body.Ground - R15Pose.getSole(body, pose)) / body.Scale
end

-- Moves it there.
function R15Pose.plant(body: Body, pose: Pose, share: number)
	pose.LowerTorso = CFrame.new(0, R15Pose.getLift(body, pose) * share, 0) * pose.LowerTorso
end

return R15Pose