--!strict
-- For show only: how every player moves when they use an ability. Ninjas flip, swordsmen lunge and
-- slash, sorcerers twirl and float, and robots heave when they pick up a hero.
--
-- The pose only exists while a frame is drawn. It is added to the joints just before drawing, and
-- taken away before the next physics step, so it never changes what a player bumps into. Joint
-- Transforms can't do that: the Animator sets those again in every step.
--
-- CarryPose does the same for players who carry heroes. This one has to start before it and end
-- after it. Then CarryPose adds its own pose on top, so the heroes stay in the arms and the box on
-- the back, and both follow the move. The other way round, a pose could get stuck.
--
-- To change a move, edit its function in MOVES. Angles are in degrees.

local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"))

local DRAW_DISTANCE = 200
local LONGEST_FRAME = 1 / 20 -- a slow frame moves a pose this many seconds at most
local STEP = "AbilityPoses"

-- Each limb turns around its own joint, and the body around its middle.
type Pose = {
	Body: CFrame,
	Head: CFrame,
	RightArm: CFrame,
	LeftArm: CFrame,
	RightLeg: CFrame,
	LeftLeg: CFrame,
}
type Move = {
	Time: number, -- seconds, with the fades
	FadeIn: number,
	FadeOut: number,
	Pose: (now: number) -> Pose,
}

-- The limb that each joint of an R6 character moves.
local JOINTS: { [string]: string } = {
	RootJoint = "Body",
	Neck = "Head",
	["Right Shoulder"] = "RightArm",
	["Left Shoulder"] = "LeftArm",
	["Right Hip"] = "RightLeg",
	["Left Hip"] = "LeftLeg",
}

local function smooth(part: number): number
	local share = math.clamp(part, 0, 1)
	return share * share * (3 - 2 * share)
end

-- Fast at first, then slower.
local function rush(part: number): number
	return 1 - (1 - math.clamp(part, 0, 1)) ^ 3
end

local function mix(from: number, to: number, part: number): number
	return from + (to - from) * part
end

-- Forward: 0 hangs down, 90 points ahead, 180 up. Out: to the player's right, negative to the left.
-- Sweep: turns a raised limb sideways, positive to the left.
local function limb(forward: number, out: number?, sweep: number?): CFrame
	return CFrame.Angles(0, math.rad(sweep or 0), 0)
		* CFrame.Angles(0, 0, math.rad(out or 0))
		* CFrame.Angles(math.rad(forward), 0, 0)
end

-- Lean: negative is forward. Turn: positive is to the left.
local function body(lean: number, turn: number?, tilt: number?, up: number?): CFrame
	return CFrame.new(0, up or 0, 0)
		* CFrame.Angles(0, math.rad(turn or 0), 0)
		* CFrame.Angles(math.rad(lean), 0, math.rad(tilt or 0))
end

local MOVES: { [string]: Move } = {
	-- A front flip in a tight ball, that opens with the arms thrown back.
	Ninja = {
		Time = 0.62,
		FadeIn = 0.06,
		FadeOut = 0.2,
		Pose = function(now)
			local turned = rush(now / 0.46)
			local open = smooth((now - 0.24) / 0.2)
			return {
				Body = body(-360 * turned - 12 * open),
				Head = body(mix(-25, 8, open)),
				RightArm = limb(mix(75, -50, open), mix(-20, 22, open)),
				LeftArm = limb(mix(75, -50, open), mix(20, -22, open)),
				RightLeg = limb(mix(115, 48, open)),
				LeftLeg = limb(mix(100, -28, open)),
			}
		end,
	},

	-- A low lunge. The right arm cuts from the left hip all the way round, and holds.
	Swordsman = {
		Time = 0.58,
		FadeIn = 0.04,
		FadeOut = 0.22,
		Pose = function(now)
			local cut = rush((now - 0.03) / 0.22)
			return {
				Body = body(-38, mix(32, -28, cut), 0, -0.35),
				Head = body(24, mix(-28, 24, cut)),
				RightArm = limb(mix(70, 88, cut), 0, mix(75, -100, cut)),
				LeftArm = limb(mix(35, -60, cut), -18),
				RightLeg = limb(mix(70, 82, cut), 6),
				LeftLeg = limb(-42, -6),
			}
		end,
	},

	-- One twirl, then floating on the wind with wide arms and the legs behind.
	Sorcerer = {
		Time = Config.Abilities.Sorcerer.Time + 0.25,
		FadeIn = 0.14,
		FadeOut = 0.25,
		Pose = function(now)
			local settled = smooth((now - 0.2) / 0.35)
			local slow, late = math.sin(now * 5), math.sin(now * 5 - 0.9)
			return {
				Body = body(-24 * settled, 360 * rush(now / 0.55), 7 * slow, 0.12 * late),
				Head = body(16 * settled, 0, -5 * slow),
				RightArm = limb(-14 * settled, mix(150, 96, settled) + 13 * late),
				LeftArm = limb(-14 * settled, -mix(150, 96, settled) - 13 * late),
				RightLeg = limb(mix(8, -34, settled) + 7 * late, 5),
				LeftLeg = limb(mix(30, -10, settled) - 7 * late, -5),
			}
		end,
	},

	-- Sinks under the weight and shakes, then heaves it up with a little hop.
	Robot = {
		Time = 0.95,
		FadeIn = 0.1,
		FadeOut = 0.25,
		Pose = function(now)
			local heave = smooth((now - 0.34) / 0.16)
			local hop = math.sin(math.clamp((now - 0.36) / 0.34, 0, 1) * math.pi)
			local shake = math.sin(now * 55) * 2.5 * (1 - heave)
			local lean, wide = mix(-10, 8, heave), mix(40, 8, heave)
			return {
				Body = body(lean, 0, shake, mix(-0.5, 0, heave) + 0.35 * hop),
				Head = body(mix(-14, 12, heave)),
				RightArm = limb(mix(128, 176, heave), 10 + shake),
				LeftArm = limb(mix(128, 176, heave), -10 + shake),
				RightLeg = limb(-lean, wide),
				LeftLeg = limb(-lean, -wide),
			}
		end,
	},
}
local PRESSED = { "Ninja", "Swordsman", "Sorcerer" }

type Playing = { Name: string, Now: number, Stopped: number? }
type Someone = {
	Joints: { Motor6D },
	Ready: { [string]: number },
	Stack: number,
	Moves: { Playing }, -- the newest last
}

local people: { [BasePart]: Someone } = {}
local posed: { [Motor6D]: CFrame } = {} -- the joints that are changed right now, with their own C0

local function getNumber(item: Instance, name: string): number
	local value = item:GetAttribute(name)
	return if type(value) == "number" then value else 0
end

local function meet(player: Player, character: Model, root: BasePart): Someone?
	local torso = character:FindFirstChild("Torso")
	local joints: { Motor6D } = {}
	for name in JOINTS do
		-- Only the player's own. Carried heroes can have joints with the same names.
		local joint = root:FindFirstChild(name) or (torso and torso:FindFirstChild(name))
		if joint and joint:IsA("Motor6D") then
			table.insert(joints, joint)
		end
	end
	if #joints < 6 then
		return nil -- still arriving
	end
	local ready: { [string]: number } = {}
	for _, class in PRESSED do
		ready[class] = getNumber(root, `{class}Ready`)
	end
	return { Joints = joints, Ready = ready, Stack = getNumber(player, "StackCount"), Moves = {} }
end

local function hasRobot(player: Player): boolean
	for slot = 1, Config.AbilitySlots do
		if player:GetAttribute(`Ability{slot}`) == "Robot" then
			return true
		end
	end
	return false
end

local function start(someone: Someone, name: string)
	for _, playing in someone.Moves do
		playing.Stopped = playing.Stopped or playing.Now
	end
	table.insert(someone.Moves, { Name = name, Now = 0 })
end

local function listen(player: Player, root: BasePart, someone: Someone)
	for _, class in PRESSED do
		local ready = getNumber(root, `{class}Ready`)
		-- The server can correct the time a little, which isn't a new use.
		if ready > someone.Ready[class] + 1 then
			start(someone, class)
			someone.Ready[class] = ready
		end
	end
	local stack = getNumber(player, "StackCount")
	if stack > someone.Stack and hasRobot(player) then
		start(someone, "Robot")
	end
	someone.Stack = stack
end

-- How much of a move shows: it fades in and out, and is gone at 0.
local function getShare(playing: Playing, move: Move): number
	local fadesAt = math.min(move.Time - move.FadeOut, playing.Stopped or math.huge)
	return smooth(playing.Now / move.FadeIn) * (1 - smooth((playing.Now - fadesAt) / move.FadeOut))
end

local function pose(root: BasePart, someone: Someone, deltaTime: number)
	local shown: { { Share: number, Pose: Pose } } = {}
	for index = #someone.Moves, 1, -1 do
		local playing = someone.Moves[index]
		local move = MOVES[playing.Name]
		playing.Now += deltaTime
		-- Landing ends a glide early.
		if playing.Name == "Sorcerer" and not playing.Stopped and getNumber(root, "GlideEnds") == 0 then
			playing.Stopped = playing.Now
		end
		if playing.Now >= math.min(move.Time, (playing.Stopped or math.huge) + move.FadeOut) then
			table.remove(someone.Moves, index)
		else
			table.insert(shown, 1, { Share = getShare(playing, move), Pose = move.Pose(playing.Now) })
		end
	end
	if #shown == 0 then
		return
	end
	for _, joint in someone.Joints do
		if not joint.Parent then
			continue
		end
		local usual = joint.C0
		local place = usual * joint.Transform
		for _, one in shown do
			local wanted = CFrame.new(usual.Position) * (one.Pose :: any)[JOINTS[joint.Name]] * usual.Rotation
			place = place:Lerp(wanted, one.Share)
		end
		posed[joint] = usual
		joint.C0 = place * joint.Transform:Inverse()
	end
end

local function clear()
	for joint, usual in posed do
		joint.C0 = usual
	end
	table.clear(posed)
end

-- CarryPose works from PreRender to PreAnimation, so this comes before and after it.
RunService.PreSimulation:Connect(clear)
RunService:BindToRenderStep(STEP, Enum.RenderPriority.Character.Value, function(deltaTime)
	clear()
	for root in people do
		if not root:IsDescendantOf(Workspace) then
			people[root] = nil
		end
	end
	local camera = Workspace.CurrentCamera
	local calm = GuiService.ReducedMotionEnabled
	for _, player in Players:GetPlayers() do
		local character = player.Character
		local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
		if not character or not root or not root:IsDescendantOf(Workspace) then
			continue
		end
		local someone = people[root] or meet(player, character, root)
		if not someone then
			continue
		end
		people[root] = someone
		listen(player, root, someone)
		if calm or not camera or (camera.CFrame.Position - root.Position).Magnitude > DRAW_DISTANCE then
			table.clear(someone.Moves)
		elseif #someone.Moves > 0 then
			pose(root, someone, math.min(deltaTime, LONGEST_FRAME))
		end
	end
end)
