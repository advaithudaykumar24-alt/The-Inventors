--!strict
-- For show only: how players stand, walk, run and sprint. Locomotion asks for a pose in every frame.
--
-- There are no keys or clips here, only curves that go round and round, so nothing ever snaps or stops:
-- * The feet come first. Each one stands on the ground and goes back exactly as fast as the player goes ahead, so it
--   never slides. Then it swings forward. The legs are worked out from the hips and the feet.
-- * The hips lead, the chest turns against them, and the arms and hands come a little later. The head stays calm.
-- * Every speed has its own mix of the numbers in GAITS. So a walk grows into a run, and a run into a sprint.
--
-- Angles are in degrees, and distances in studs of a body of normal size, like in R15Pose.

local R15Pose = require(script.Parent:WaitForChild("R15Pose"))

local limb, body, bend = R15Pose.limb, R15Pose.body, R15Pose.bend
local sin, cos, rad = math.sin, math.cos, math.rad
local TURN = 2 * math.pi

type Pose = R15Pose.Pose

local SCALE = 1.06 -- studs of the world in a stud of a body of normal size
local HIP = 0.5 -- from the middle to each hip
local THIGH, SHIN = 0.822, 0.9267
local LEG = THIGH + SHIN
local BALL_AHEAD, SOLE, HEEL = 0.24, 0.252, 0.6 -- from the ankle to the ball of the foot, down to the sole, and from the ball to the heel
local STRAIGHT = 0.975 -- of the leg. From here on it stretches less and less, so a knee never locks

export type Gait = {
	Speed: number, -- in studs a second
	Cycle: number, -- studs that they go in one step with each leg
	Stance: number, -- studs of it that a foot stands on the ground
	Ahead: number, -- where a foot comes down, before the hips
	Wide: number, -- from the middle to each foot
	Lift: number, -- how high a foot swings
	Kick: number, -- how much it still goes back after it left the ground
	Strike: number, -- how far the toes are up when it comes down
	Push: number, -- and how far down when it leaves
	Low: number, -- how far the hips sink
	Bob: number, -- how far they go up and down. Walking they are highest over the foot, and running lowest (less than 0)
	Shift: number, -- and to the side, over the foot that stands
	Drop: number, -- how far the hips tilt
	Twist: number, -- and turn
	Pitch: number, -- and lean
	Lean: number, -- of the chest
	Counter: number, -- how far the chest turns against the hips
	Nod: number, -- how much the chest gives with every step
	Arms: number, -- how far they swing to each side of ArmsAt
	ArmsAt: number,
	Out: number, -- how far they are from the body
	In: number, -- how far they come in front of the chest
	Elbow: number, -- how far the elbows bend, more when the arm is ahead
	Whip: number,
}
local GAITS: { Gait } = {
	{
		Speed = 5.5, Cycle = 4.3, Stance = 2.28, Ahead = 1.05, Wide = 0.47, Lift = 0.17, Kick = 0.6, Strike = 14, Push = 41,
		Low = 0.2, Bob = 0.06, Shift = 0.1, Drop = 3.2, Twist = 8, Pitch = 1.5,
		Lean = 3, Counter = 11, Nod = 1.2, Arms = 27, ArmsAt = 3, Out = 8, In = 5, Elbow = 24, Whip = 12,
	},
	{
		Speed = 16, Cycle = 8.8, Stance = 2.05, Ahead = 0.88, Wide = 0.45, Lift = 0.33, Kick = 0.16, Strike = 7, Push = 45,
		Low = 0.17, Bob = -0.12, Shift = 0.06, Drop = 4, Twist = 10, Pitch = 6,
		Lean = 13, Counter = 19, Nod = 2.6, Arms = 47, ArmsAt = 6, Out = 11, In = 12, Elbow = 80, Whip = 20,
	},
	{
		Speed = 26, Cycle = 11.4, Stance = 2.15, Ahead = 0.84, Wide = 0.45, Lift = 0.48, Kick = 0.13, Strike = 5, Push = 50,
		Low = 0.19, Bob = -0.12, Shift = 0.04, Drop = 4.5, Twist = 12, Pitch = 8,
		Lean = 22, Counter = 22, Nod = 3, Arms = 60, ArmsAt = 10, Out = 12, In = 15, Elbow = 88, Whip = 20,
	},
}
local LONGER = 0.65 -- faster than a sprint the steps get longer by this power, so the legs don't blur
local ARMS_LATE, ELBOWS_LATE, HANDS_LATE, HEAD_LATE = 0.035, 0.085, 0.14, 0.05 -- of a cycle

-- Standing still. Breathing, moving the weight from one leg to the other and looking around take different times, so
-- it never repeats exactly.
local BREATH, WEIGHT, LOOK = 3.7, 7.9, 11.3 -- seconds
local FEET = { Right = { Ahead = -0.1, Wide = 0.55, Out = 15 }, Left = { Ahead = 0.16, Wide = 0.53, Out = 9 } }

local Gait = {}

-- The numbers for this speed.
local function getNumbers(speed: number): Gait
	local index = 1
	while index < #GAITS - 1 and speed >= GAITS[index + 1].Speed do
		index += 1
	end
	local from, to = GAITS[index] :: any, GAITS[index + 1] :: any
	local share = math.clamp((speed - from.Speed) / (to.Speed - from.Speed), 0, 1)
	local result = {}
	for name, value in from do
		result[name] = value + (to[name] - value) * share
	end
	local fastest = GAITS[#GAITS]
	if speed > fastest.Speed then
		result.Cycle = fastest.Cycle * (speed / fastest.Speed) ^ LONGER
	end
	return result :: any
end

-- How many studs one step with each leg takes at this speed.
function Gait.getCycle(speed: number): number
	return getNumbers(speed).Cycle
end

-- Puts a foot at a place under the player: to the right, how high the ankle is above the ground, and ahead. The foot
-- keeps the turn that it is given.
local function setLeg(pose: Pose, name: string, side: number, x: number, height: number, ahead: number, foot: CFrame)
	local hips = pose.LowerTorso
	local joint = hips * Vector3.new(HIP * side, 0, 0)
	local way = Vector3.new(x, height - R15Pose.Hips, -ahead) - joint
	local long = way.Magnitude / LEG
	if long > STRAIGHT then
		local room = 0.998 - STRAIGHT
		long = STRAIGHT + room * (1 - math.exp(-(long - STRAIGHT) / room))
	end
	long *= LEG
	local knee = math.pi - math.acos(math.clamp((THIGH * THIGH + SHIN * SHIN - long * long) / (2 * THIGH * SHIN), -1, 1))
	local more = math.acos(math.clamp((THIGH * THIGH + long * long - SHIN * SHIN) / (2 * THIGH * long), -1, 1))
	local out = math.atan2(way.X, -way.Y)
	local forward = math.atan2(-way.Z, math.sqrt(way.X * way.X + way.Y * way.Y)) + more
	local upper = CFrame.Angles(0, 0, out) * CFrame.Angles(forward, 0, 0)
	local lower = CFrame.Angles(-knee, 0, 0)
	pose[name .. "UpperLeg"] = hips.Rotation:Inverse() * upper
	pose[name .. "LowerLeg"] = lower
	pose[name .. "Foot"] = (upper * lower):Inverse() * foot
end

-- From one value to another in the time from 0 to 1, with this speed at both ends.
local function glide(from: number, to: number, speed: number, t: number): number
	local t2 = t * t
	local t3 = t2 * t
	local share = t3 * (10 - 15 * t + 6 * t2)
	-- The two speeds are the same, so their curves add up.
	return from + (to - from) * share + speed * (t - 6 * t3 + 8 * t3 * t - 3 * t3 * t2) + speed * (-4 * t3 + 7 * t3 * t - 3 * t3 * t2)
end

-- A round curve through some values that starts again after 1. It never goes past them.
local function getRound(times: { number }, values: { number }, at: number): number
	local count = #times
	local function get(index: number): (number, number)
		local turns = (index - 1) // count
		local inside = (index - 1) % count + 1
		return times[inside] + turns, values[inside]
	end
	local function getSlope(index: number): number
		local t0, v0 = get(index - 1)
		local t1, v1 = get(index)
		local t2, v2 = get(index + 1)
		local before, after = (v1 - v0) / (t1 - t0), (v2 - v1) / (t2 - t1)
		return if before * after <= 0 then 0 else 2 * before * after / (before + after)
	end
	local index = count
	while index > 1 and times[index] > at do
		index -= 1
	end
	local t1, v1 = get(index)
	local t2, v2 = get(index + 1)
	local gap = t2 - t1
	local w = (at - t1) / gap
	local w2, w3 = w * w, w * w * w
	return (2 * w3 - 3 * w2 + 1) * v1 + (w3 - 2 * w2 + w) * gap * getSlope(index) + (3 * w2 - 2 * w3) * v2 + (w3 - w2) * gap * getSlope(index + 1)
end

local function setStep(pose: Pose, gait: Gait, name: string, side: number, phase: number)
	local stance = gait.Stance / SCALE
	local stands = gait.Stance / gait.Cycle
	local swings = 1 - stands
	-- Where the ball of the foot is.
	local ahead, height = 0, 0
	if phase < stands then
		ahead = gait.Ahead - stance * phase / stands
	else
		local share = (phase - stands) / swings
		-- It leaves the ground a bit slower than the ground goes by, or it would swing far too wide.
		ahead = glide(gait.Ahead - stance, gait.Ahead, -stance * swings / stands * gait.Kick, share)
		height = gait.Lift * 28.9 * share * share * (1 - share) ^ 3
	end
	-- How far its toes are up.
	local toes = getRound(
		{ 0, stands * 0.22, stands * 0.55, stands, stands + swings * 0.2, stands + swings * 0.66, stands + swings * 0.92 },
		{ gait.Strike * 0.8, 0, 0, -gait.Push * 0.8, -gait.Push, -gait.Push * 0.12, gait.Strike },
		phase
	)
	local turn = rad(toes)
	local up, over = sin(turn), cos(turn)
	if toes > 0 then
		height += HEEL * up -- it stands on the heel
	end
	setLeg(pose, name, side, gait.Wide * side, height - BALL_AHEAD * up + SOLE * over, ahead - BALL_AHEAD * over - SOLE * up, CFrame.Angles(turn, 0, 0))
end

-- A player on the move. phase goes from 0 to 1: the right foot comes down at 0, and the left one at 0.5.
function Gait.move(speed: number, phase: number): Pose
	local gait = getNumbers(speed)
	local middle = gait.Stance / gait.Cycle / 2 -- when the right foot is under the hips
	local step, stood = phase * TURN, (phase - middle) * TURN
	local pose: Pose = {}

	-- The right hip goes ahead with the right leg, and the weight is over the foot that stands.
	local twist = gait.Twist * cos(step)
	local over = cos(stood)
	local rise = cos(2 * stood)
	pose.LowerTorso = body(gait.Pitch, twist, gait.Drop * over, gait.Shift * over, gait.Bob * rise - gait.Low)
	local counter = -(gait.Counter + gait.Twist) * cos(step - 0.03 * TURN)
	local nod = gait.Nod * cos(2 * (stood - 0.05 * TURN))
	-- A chest that leans and turns also tilts, so it tilts back. The shoulders stay level.
	local tilt = -gait.Drop * 1.35 * over + sin(rad(gait.Lean)) * (gait.Counter * cos(step)) * 0.6
	pose.UpperTorso = body(gait.Lean + nod, counter, tilt)
	-- The eyes stay on the way.
	local late = step - HEAD_LATE * TURN
	pose.Head = body(-(gait.Lean + gait.Pitch) * 0.82 - nod * 0.7, gait.Counter * 0.86 * cos(late), gait.Drop * 0.3 * cos(late - middle * TURN))

	for _, side in { 1, -1 } do
		local name = if side == 1 then "Right" else "Left"
		setStep(pose, gait, name, side, if side == 1 then phase % 1 else (phase + 0.5) % 1)
		-- Each arm goes against the leg on its side.
		local swing = -side * cos(step - ARMS_LATE * TURN)
		local bends = -side * cos(step - ELBOWS_LATE * TURN)
		local drag = side * sin(step - HANDS_LATE * TURN)
		pose[name .. "UpperArm"] = limb(side, gait.ArmsAt + gait.Arms * swing, gait.Out - 3 * swing, gait.In * (0.5 + 0.5 * swing))
		pose[name .. "LowerArm"] = bend(gait.Elbow + gait.Whip * bends)
		pose[name .. "Hand"] = bend(-4 + 9 * drag)
	end
	return pose
end

-- A player who stands still, relaxed. time is in seconds.
function Gait.stand(time: number): Pose
	-- In goes faster than out.
	local at = time / BREATH * TURN
	local breath = sin(at + 0.35 * sin(at))
	local late = sin(at - 0.55 + 0.35 * sin(at - 0.55))
	-- The weight stays on a leg for a while, and then rolls over to the other one.
	local function getWeight(moment: number): number
		local turn = moment / WEIGHT * TURN
		return sin(turn) * 1.12 + sin(3 * turn) * 0.13
	end
	local weight, chest, arms = getWeight(time), getWeight(time - 0.28), getWeight(time - 0.62)
	local look = 0.7 * sin(time / LOOK * TURN) + 0.4 * sin(time / LOOK * 2.7 * TURN + 1.3)

	local pose: Pose = {}
	pose.LowerTorso = body(0.5, -5 + 2.5 * weight, 3 * weight, 0.1 * weight, -0.035 - 0.016 * weight * weight + 0.012 * breath)
	pose.UpperTorso = body(2 - 3.4 * breath, 3 - 2.5 * chest + 1.5 * look, -4.2 * chest)
	pose.Head = body(-1 + 2.3 * late + 1.5 * look, 2 + 9 * look, 1.6 * arms)
	for _, side in { 1, -1 } do
		local name = if side == 1 then "Right" else "Left"
		local foot = (FEET :: any)[name]
		local turn = rad(foot.Out)
		setLeg(pose, name, side, foot.Wide * side, SOLE, foot.Ahead, CFrame.Angles(0, -turn * side, 0))
		-- The arms hang, and swing a little after the body.
		local swing = 2.4 * late + 1.2 * late * side + 2.6 * arms
		pose[name .. "UpperArm"] = CFrame.new(0, 0.018 * breath, 0) * limb(side, 1 + swing + (if side == 1 then 3 else -2), 5 + 1.2 * late + 1.2 * arms * side, 0, 8)
		pose[name .. "LowerArm"] = bend(15 + 4.5 * late + (if side == 1 then 4 else 0) + 2.5 * arms * side)
		pose[name .. "Hand"] = bend(5 - 3 * late)
	end
	return pose
end

return Gait
