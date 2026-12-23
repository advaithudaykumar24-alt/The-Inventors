--!strict
-- For show only: how everyone looks while they sprint in town. They lean forward with long strides,
-- pumping arms and a small hop in every step. Simulation/Sprint decides who sprints.
--
-- Like AbilityPoses, the pose only exists while a frame is drawn, so it never changes what a player
-- bumps into. It starts before AbilityPoses, so an ability used while sprinting shows on top.

local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local R6Pose = require(script.Parent:WaitForChild("R6Pose"))

local limb, body, smooth = R6Pose.limb, R6Pose.body, R6Pose.smooth

local DRAW_DISTANCE = 200
local STRIDE = 11.5 -- studs for a step with each leg
local FADE = 0.18 -- seconds to get into the pose, and out of it
local SLOWEST = 5 -- studs a second. Slower is running into a wall.
local JUMPING = 14 -- studs a second up or down. Then Roblox's own jump and fall show.
local LEAN = 24 -- degrees
local LEGS, ARMS = 66, 92 -- degrees that they swing each way
local TWIST = 14 -- degrees that the shoulders turn with the arms
local HOP = 0.32 -- studs

type Runner = {
	Joints: { Motor6D },
	Usual: { [Motor6D]: CFrame }, -- their own C0
	Phase: number,
	Share: number, -- how much of the pose shows, from 0 to 1
}

local runners: { [BasePart]: Runner } = {}
local posed: { [Motor6D]: CFrame } = {}

-- swing goes from -1 to 1 and back: 1 is the right leg in front.
local function getPose(swing: number): R6Pose.Pose
	return {
		Body = body(-LEAN, TWIST * swing, 0, HOP * swing * swing - 0.06),
		Head = body(LEAN - 5, -TWIST * swing),
		RightArm = limb(LEAN - ARMS * swing, 7, 12 * math.max(-swing, 0)),
		LeftArm = limb(LEAN + ARMS * swing, -7, -12 * math.max(swing, 0)),
		RightLeg = limb(LEAN + 4 + LEGS * swing, 1),
		LeftLeg = limb(LEAN + 4 - LEGS * swing, -1),
	}
end

local function putBack()
	for joint, usual in posed do
		joint.C0 = usual
	end
end

local function meet(root: BasePart): Runner?
	local joints = R6Pose.getJoints(root)
	if not joints then
		return nil
	end
	local usual: { [Motor6D]: CFrame } = {}
	for _, joint in joints do
		usual[joint] = joint.C0
	end
	return { Joints = joints, Usual = usual, Phase = 0, Share = 0 }
end

local function update(root: BasePart, deltaTime: number, isShown: boolean)
	local isSprinting = isShown and root:GetAttribute("Sprinting") == true
	local runner = runners[root]
	if not runner then
		runner = if isSprinting then meet(root) else nil
		if not runner then
			return
		end
		runners[root] = runner
	end
	local velocity = root.AssemblyLinearVelocity
	local speed = (velocity * Vector3.new(1, 0, 1)).Magnitude
	local isRunning = isSprinting and speed >= SLOWEST and math.abs(velocity.Y) < JUMPING
	runner.Share = math.clamp(runner.Share + (if isRunning then deltaTime else -deltaTime) / FADE, 0, 1)
	if runner.Share == 0 then
		runners[root] = nil
		return
	end
	runner.Phase = (runner.Phase + speed * deltaTime / STRIDE * 2 * math.pi) % (2 * math.pi)
	local pose, share = getPose(math.sin(runner.Phase)), smooth(runner.Share)
	for _, joint in runner.Joints do
		if joint.Parent then
			local usual = runner.Usual[joint]
			local place = (usual * joint.Transform):Lerp(R6Pose.getPlace(pose, joint, usual, 1), share)
			posed[joint] = usual
			joint.C0 = place * joint.Transform:Inverse()
		end
	end
end

-- The list is only emptied before drawing. AbilityPoses may put this pose back after it was taken
-- away here, and then it goes at the next frame.
RunService.PreSimulation:Connect(putBack)
RunService:BindToRenderStep("SprintPose", Enum.RenderPriority.Character.Value - 1, function(deltaTime)
	putBack()
	table.clear(posed)
	for root in runners do
		if not root:IsDescendantOf(Workspace) then
			runners[root] = nil
		end
	end
	local camera = Workspace.CurrentCamera
	local calm = GuiService.ReducedMotionEnabled
	for _, player in Players:GetPlayers() do
		local character = player.Character
		local root = character and character:FindFirstChild("HumanoidRootPart")
		if root and root:IsA("BasePart") and root:IsDescendantOf(Workspace) then
			local isNear = camera ~= nil and (camera.CFrame.Position - root.Position).Magnitude <= DRAW_DISTANCE
			update(root, deltaTime, isNear and not calm)
		end
	end
end)
