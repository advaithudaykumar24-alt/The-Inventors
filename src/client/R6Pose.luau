--!strict
-- Poses for R6 bodies, shared by AbilityPoses and CarriedIdles. Every limb turns around its own
-- joint, and the body around its middle. Angles are in degrees.

export type Pose = {
	Body: CFrame,
	Head: CFrame,
	RightArm: CFrame,
	LeftArm: CFrame,
	RightLeg: CFrame,
	LeftLeg: CFrame,
}

-- The limb that each joint moves.
local LIMBS: { [string]: string } = {
	RootJoint = "Body",
	Neck = "Head",
	["Right Shoulder"] = "RightArm",
	["Left Shoulder"] = "LeftArm",
	["Right Hip"] = "RightLeg",
	["Left Hip"] = "LeftLeg",
}

local R6Pose = {}

function R6Pose.smooth(part: number): number
	local share = math.clamp(part, 0, 1)
	return share * share * (3 - 2 * share)
end

function R6Pose.mix(from: number, to: number, part: number): number
	return from + (to - from) * part
end

-- Forward: 0 hangs down, 90 points ahead, 180 up. Out: turns the arm or leg to the hero's right, and
-- negative to the left (the other way round when it points up). Sweep: turns a raised limb
-- sideways, positive to the left.
function R6Pose.limb(forward: number, out: number?, sweep: number?): CFrame
	return CFrame.Angles(0, math.rad(sweep or 0), 0)
		* CFrame.Angles(0, 0, math.rad(out or 0))
		* CFrame.Angles(math.rad(forward), 0, 0)
end

-- For the body and the head. Lean: negative is forward. Turn and tilt: positive is to the left.
function R6Pose.body(lean: number, turn: number?, tilt: number?, up: number?): CFrame
	return CFrame.new(0, up or 0, 0)
		* CFrame.Angles(0, math.rad(turn or 0), 0)
		* CFrame.Angles(math.rad(lean), 0, math.rad(tilt or 0))
end

-- The six joints of this body, or nil while some haven't arrived yet.
function R6Pose.getJoints(root: Instance): { Motor6D }?
	local waist = root:FindFirstChild("RootJoint")
	local torso = if waist and waist:IsA("Motor6D") then waist.Part1 else nil
	local joints: { Motor6D } = {}
	for name in LIMBS do
		-- Only from this body: carried heroes have joints with the same names.
		local joint = root:FindFirstChild(name) or (torso and torso:FindFirstChild(name))
		if not joint or not joint:IsA("Motor6D") then
			return nil
		end
		table.insert(joints, joint)
	end
	return joints
end

-- Where a pose puts the limb of this joint. usual is the joint's own C0, and size the scale of the
-- body.
function R6Pose.getPlace(pose: Pose, joint: Motor6D, usual: CFrame, size: number): CFrame
	local limb = (pose :: any)[LIMBS[joint.Name]] :: CFrame
	return CFrame.new(usual.Position + limb.Position * size) * limb.Rotation * usual.Rotation
end

return R6Pose
