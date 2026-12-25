--!strict
-- For show only: what players look like while they vault, climb, run along walls, slide, roll, swing and do
-- tricks. PlayerAnimator adds it to the walking and running of Locomotion. Shared/Simulation/Parkour decides
-- which move a player does, and ParkourEffects adds the dust and light.
--
-- To change a move, edit its poses. They are drawn for the right side: the wall is on the right, and the right
-- hand leads. The other side is the mirror image. R15Pose explains the angles.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Parkour = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Simulation"):WaitForChild("Parkour")) :: any
local R15Pose = require(script.Parent:WaitForChild("R15Pose"))

local limb, body, bend, knee = R15Pose.limb, R15Pose.body, R15Pose.bend, R15Pose.knee
local smooth, mix = R15Pose.smooth, R15Pose.mix
local MOVES = Parkour.Moves

type Pose = R15Pose.Pose
type Key = { At: number, Pose: Pose }

local MIDDLE = CFrame.new(0, 0.95, 0) -- of the body, above the joint of the hips. Spins turn around it.
local CENTER = CFrame.new(0, 1.3, 0) -- of the box that bumps into things. A swing turns around it.
local GRIP = CENTER * CFrame.new(0, 2.75, 0) -- where a hand holds a line
local FADE_IN, FADE_OUT = 0.07, 0.17 -- seconds
local LATE = 0.03 -- seconds that hands and feet come after the rest
local LANDS_FROM = 5 -- studs. Coming down from this high makes dust.

----------------------------------------------------------------------
-- Poses
----------------------------------------------------------------------
-- Dives over with both hands on top, pulls the knees through between the arms, and lands feet first.
local KONG_REACH: Pose = {
	LowerTorso = body(50, 0, 0, 0, 0.12), UpperTorso = body(8), Head = body(-44),
	RightUpperArm = limb(1, 126, 9), RightLowerArm = bend(12), RightHand = bend(30),
	LeftUpperArm = limb(-1, 126, 9), LeftLowerArm = bend(12), LeftHand = bend(30),
	RightUpperLeg = limb(1, -34, 5), RightLowerLeg = knee(26), RightFoot = bend(-48),
	LeftUpperLeg = limb(-1, -8, 5), LeftLowerLeg = knee(64), LeftFoot = bend(-44),
}
local KONG_PUSH: Pose = {
	LowerTorso = body(60, 0, 0, 0, 0.34), UpperTorso = body(20), Head = body(-50),
	RightUpperArm = limb(1, 78, 7), RightLowerArm = bend(3), RightHand = bend(64),
	LeftUpperArm = limb(-1, 78, 7), LeftLowerArm = bend(3), LeftHand = bend(64),
	RightUpperLeg = limb(1, 118, 12), RightLowerLeg = knee(130), RightFoot = bend(-18),
	LeftUpperLeg = limb(-1, 108, 12), LeftLowerLeg = knee(124), LeftFoot = bend(-18),
}
local KONG_LAND: Pose = {
	LowerTorso = body(-12, 0, 0, 0, 0.16), UpperTorso = body(-6), Head = body(4),
	RightUpperArm = limb(1, -48, 20), RightLowerArm = bend(10), RightHand = bend(-16),
	LeftUpperArm = limb(-1, -48, 20), LeftLowerArm = bend(10), LeftHand = bend(-16),
	RightUpperLeg = limb(1, 100, 4), RightLowerLeg = knee(26), RightFoot = bend(12),
	LeftUpperLeg = limb(-1, 66, 5), LeftLowerLeg = knee(74), LeftFoot = bend(-6),
}
-- One hand on top, and both legs fly past on the side.
local SIDE_PLANT: Pose = {
	LowerTorso = body(14, 12, -26, 0, 0.12), UpperTorso = body(8, 12, -6), Head = body(-4, -20, 22),
	RightUpperArm = limb(1, 34, 32), RightLowerArm = bend(6), RightHand = bend(40),
	LeftUpperArm = limb(-1, 44, 62), LeftLowerArm = bend(38), LeftHand = bend(-10),
	RightUpperLeg = limb(1, -6, 2), RightLowerLeg = knee(34), RightFoot = bend(-40),
	LeftUpperLeg = limb(-1, 78, 14), LeftLowerLeg = knee(52), LeftFoot = bend(-24),
}
local SIDE_OVER: Pose = {
	LowerTorso = body(4, 16, -66, 0, 0.42), UpperTorso = body(2, 6, 10), Head = body(4, -22, 40),
	RightUpperArm = limb(1, -8, 60), RightLowerArm = bend(2), RightHand = bend(20),
	LeftUpperArm = limb(-1, 4, 104), LeftLowerArm = bend(14), LeftHand = bend(-18),
	RightUpperLeg = limb(1, 58, -12), RightLowerLeg = knee(14), RightFoot = bend(-40),
	LeftUpperLeg = limb(-1, 74, 14), LeftLowerLeg = knee(20), LeftFoot = bend(-40),
}
local SIDE_LAND: Pose = {
	LowerTorso = body(2, -10, -12, 0, 0.06), UpperTorso = body(4, -10), Head = body(-4, 14, 8),
	RightUpperArm = limb(1, -44, 34), RightLowerArm = bend(22), RightHand = bend(-16),
	LeftUpperArm = limb(-1, 52, 26), LeftLowerArm = bend(56), LeftHand = bend(-6),
	RightUpperLeg = limb(1, 86, 4), RightLowerLeg = knee(64), RightFoot = bend(4),
	LeftUpperLeg = limb(-1, -4, 6), LeftLowerLeg = knee(48), LeftFoot = bend(-24),
}
-- Feet first and almost lying down, then a push with both hands behind the back.
local FEET_FIRST: Pose = {
	LowerTorso = body(-40, 0, 0, 0, 0.16), UpperTorso = body(14), Head = body(20),
	RightUpperArm = limb(1, -20, 40), RightLowerArm = bend(24), RightHand = bend(-20),
	LeftUpperArm = limb(-1, 10, 52), LeftLowerArm = bend(30), LeftHand = bend(-20),
	RightUpperLeg = limb(1, 70, 3), RightLowerLeg = knee(12), RightFoot = bend(-30),
	LeftUpperLeg = limb(-1, 88, 4), LeftLowerLeg = knee(80), LeftFoot = bend(-20),
}
local FEET_PUSH: Pose = {
	LowerTorso = body(-58, 0, 0, 0, 0.36), UpperTorso = body(8), Head = body(34),
	RightUpperArm = limb(1, -52, 13), RightLowerArm = bend(4), RightHand = bend(-60),
	LeftUpperArm = limb(-1, -52, 13), LeftLowerArm = bend(4), LeftHand = bend(-60),
	RightUpperLeg = limb(1, 50, 4), RightLowerLeg = knee(4), RightFoot = bend(-46),
	LeftUpperLeg = limb(-1, 58, 4), LeftLowerLeg = knee(8), LeftFoot = bend(-46),
}
-- Onto something: one hand and one foot on top.
local STEP_REACH: Pose = {
	LowerTorso = body(24, 10), UpperTorso = body(10, 10), Head = body(-22, -18),
	RightUpperArm = limb(1, 84, 6), RightLowerArm = bend(18), RightHand = bend(40),
	LeftUpperArm = limb(-1, -40, 18), LeftLowerArm = bend(54), LeftHand = bend(-4),
	RightUpperLeg = limb(1, -26, 4), RightLowerLeg = knee(12), RightFoot = bend(-46),
	LeftUpperLeg = limb(-1, 118, 5), LeftLowerLeg = knee(112), LeftFoot = bend(6),
}
local STEP_PRESS: Pose = {
	LowerTorso = body(34, -8, 0, 0, -0.3), UpperTorso = body(16, -14), Head = body(-32, 18),
	RightUpperArm = limb(1, -30, 22), RightLowerArm = bend(16), RightHand = bend(-10),
	LeftUpperArm = limb(-1, 58, 14, 10), LeftLowerArm = bend(74), LeftHand = bend(2),
	RightUpperLeg = limb(1, 20, 4), RightLowerLeg = knee(96), RightFoot = bend(-26),
	LeftUpperLeg = limb(-1, 92, 4), LeftLowerLeg = knee(94), LeftFoot = bend(2),
}

-- Up over an edge.
local PULL_HANG: Pose = {
	LowerTorso = body(-4), UpperTorso = body(-4), Head = body(-30),
	RightUpperArm = limb(1, 166, 8), RightLowerArm = bend(14), RightHand = bend(-34),
	LeftUpperArm = limb(-1, 166, 8), LeftLowerArm = bend(14), LeftHand = bend(-34),
	RightUpperLeg = limb(1, 62, 6), RightLowerLeg = knee(84), RightFoot = bend(14),
	LeftUpperLeg = limb(-1, 14, 6), LeftLowerLeg = knee(40), LeftFoot = bend(-20),
}
local PULL_CHEST: Pose = {
	LowerTorso = body(24, 8), UpperTorso = body(26, 8), Head = body(-34, -14),
	RightUpperArm = limb(1, 46, 34), RightLowerArm = bend(72), RightHand = bend(40),
	LeftUpperArm = limb(-1, 40, 34), LeftLowerArm = bend(66), LeftHand = bend(40),
	RightUpperLeg = limb(1, 124, 16), RightLowerLeg = knee(120), RightFoot = bend(6),
	LeftUpperLeg = limb(-1, -20, 5), LeftLowerLeg = knee(16), LeftFoot = bend(-44),
}

-- Kicks off a wall behind them.
local WALL_KICK: Pose = {
	LowerTorso = body(26, 0, 0, 0, 0.1), UpperTorso = body(-10, 14), Head = body(-16, -10),
	RightUpperArm = limb(1, 150, 22), RightLowerArm = bend(18), RightHand = bend(-16),
	LeftUpperArm = limb(-1, 40, 84), LeftLowerArm = bend(26), LeftHand = bend(-16),
	RightUpperLeg = limb(1, -52, 6), RightLowerLeg = knee(6), RightFoot = bend(-50),
	LeftUpperLeg = limb(-1, 108, 8), LeftLowerLeg = knee(112), LeftFoot = bend(-14),
}
-- Flies: open and loose, with one knee up.
local FLY: Pose = {
	LowerTorso = body(-10, 8), UpperTorso = body(-14, 10), Head = body(14, -14),
	RightUpperArm = limb(1, -14, 96), RightLowerArm = bend(20), RightHand = bend(-20),
	LeftUpperArm = limb(-1, 34, 104), LeftLowerArm = bend(26), LeftHand = bend(-20),
	RightUpperLeg = limb(1, 78, 8), RightLowerLeg = knee(92), RightFoot = bend(-16),
	LeftUpperLeg = limb(-1, -26, 10), LeftLowerLeg = knee(34), LeftFoot = bend(-44),
}

-- Sits on one leg with the other one stretched out in front, leans back on a hand, as if on a sofa.
local SLIDE: Pose = {
	LowerTorso = body(-34, 26, 6, 0, 0.5, 0.1), UpperTorso = body(20, -6, -6), Head = body(16, -20, -2),
	RightUpperArm = limb(1, -46, 40), RightLowerArm = bend(8), RightHand = bend(-58),
	LeftUpperArm = limb(-1, 64, 24), LeftLowerArm = bend(34), LeftHand = bend(-20),
	RightUpperLeg = limb(1, 74, 34), RightLowerLeg = knee(128), RightFoot = bend(-34),
	LeftUpperLeg = limb(-1, 58, -4), LeftLowerLeg = knee(6), LeftFoot = bend(-8),
}
-- Rolled up like a ball.
local TUCK: Pose = {
	LowerTorso = body(8), UpperTorso = body(38), Head = body(32),
	RightUpperArm = limb(1, 46, 10, 6), RightLowerArm = bend(58), RightHand = bend(12),
	LeftUpperArm = limb(-1, 42, 10, 6), LeftLowerArm = bend(62), LeftHand = bend(12),
	RightUpperLeg = limb(1, 126, 6), RightLowerLeg = knee(130), RightFoot = bend(-26),
	LeftUpperLeg = limb(-1, 116, 6), LeftLowerLeg = knee(122), LeftFoot = bend(-20),
}
local ROLL_REACH: Pose = {
	LowerTorso = body(40, 0, 0, 0, 0.1), UpperTorso = body(34), Head = body(26),
	RightUpperArm = limb(1, 92, 8), RightLowerArm = bend(24), RightHand = bend(50),
	LeftUpperArm = limb(-1, 74, 14), LeftLowerArm = bend(44), LeftHand = bend(40),
	RightUpperLeg = limb(1, 92, 6), RightLowerLeg = knee(104), RightFoot = bend(4),
	LeftUpperLeg = limb(-1, 74, 6), LeftLowerLeg = knee(96), LeftFoot = bend(-14),
}
local ROLL_RISE: Pose = {
	LowerTorso = body(30, 0, 0, 0, 0.5), UpperTorso = body(18), Head = body(-24),
	RightUpperArm = limb(1, -38, 22), RightLowerArm = bend(30), RightHand = bend(-10),
	LeftUpperArm = limb(-1, 60, 14), LeftLowerArm = bend(70), LeftHand = bend(2),
	RightUpperLeg = limb(1, 104, 5), RightLowerLeg = knee(104), RightFoot = bend(2),
	LeftUpperLeg = limb(-1, 26, 5), LeftLowerLeg = knee(104), LeftFoot = bend(-20),
}

-- A bad landing: folds up, and the arms look for something to hold.
local CRASH: Pose = {
	LowerTorso = body(24, 0, 0, 0, -0.95), UpperTorso = body(46, 10), Head = body(20, 10),
	RightUpperArm = limb(1, 66, 30), RightLowerArm = bend(20), RightHand = bend(40),
	LeftUpperArm = limb(-1, -58, 40), LeftLowerArm = bend(16), LeftHand = bend(-20),
	RightUpperLeg = limb(1, 98, 12), RightLowerLeg = knee(112), RightFoot = bend(-8),
	LeftUpperLeg = limb(-1, 60, 14), LeftLowerLeg = knee(118), LeftFoot = bend(-20),
}
local REEL: Pose = {
	LowerTorso = body(16, -14, 8, 0, -0.42), UpperTorso = body(24, -18, 6), Head = body(-10, 20),
	RightUpperArm = limb(1, -30, 70), RightLowerArm = bend(24), RightHand = bend(-24),
	LeftUpperArm = limb(-1, 74, 60), LeftLowerArm = bend(20), LeftHand = bend(-24),
	RightUpperLeg = limb(1, 26, 8), RightLowerLeg = knee(74), RightFoot = bend(-20),
	LeftUpperLeg = limb(-1, 66, 8), LeftLowerLeg = knee(60), LeftFoot = bend(6),
}
-- Flat on the belly, with the feet thrown up behind.
local SPLAT: Pose = {
	LowerTorso = body(84, 0, 0, 0, 0.3, -0.5), UpperTorso = body(-14), Head = body(-34, 20),
	RightUpperArm = limb(1, 158, 28), RightLowerArm = bend(20), RightHand = bend(-10),
	LeftUpperArm = limb(-1, 146, 34), LeftLowerArm = bend(30), LeftHand = bend(-10),
	RightUpperLeg = limb(1, -26, 14), RightLowerLeg = knee(96), RightFoot = bend(-30),
	LeftUpperLeg = limb(-1, -16, 16), LeftLowerLeg = knee(78), LeftFoot = bend(-30),
}
local FLAT: Pose = {
	LowerTorso = body(87, 0, 0, 0, 0.06, -0.5), UpperTorso = body(-4), Head = body(-10, 50),
	RightUpperArm = limb(1, 150, 40), RightLowerArm = bend(40), RightHand = bend(-6),
	LeftUpperArm = limb(-1, 138, 46), LeftLowerArm = bend(50), LeftHand = bend(-6),
	RightUpperLeg = limb(1, -2, 14), RightLowerLeg = knee(6), RightFoot = bend(-60),
	LeftUpperLeg = limb(-1, 6, 18), LeftLowerLeg = knee(14), LeftFoot = bend(-60),
}
local PUSH_UP: Pose = {
	LowerTorso = body(58, 0, 0, 0, 0.5, 0.1), UpperTorso = body(10), Head = body(-30),
	RightUpperArm = limb(1, 66, 14), RightLowerArm = bend(10), RightHand = bend(60),
	LeftUpperArm = limb(-1, 66, 14), LeftLowerArm = bend(10), LeftHand = bend(60),
	RightUpperLeg = limb(1, 100, 8), RightLowerLeg = knee(96), RightFoot = bend(10),
	LeftUpperLeg = limb(-1, 12, 6), LeftLowerLeg = knee(40), LeftFoot = bend(10),
}

-- Tricks
local LAYOUT: Pose = { -- straight, with the chest out
	LowerTorso = body(-12), UpperTorso = body(-18), Head = body(-16),
	RightUpperArm = limb(1, -10, 74), RightLowerArm = bend(12), RightHand = bend(-20),
	LeftUpperArm = limb(-1, -10, 74), LeftLowerArm = bend(12), LeftHand = bend(-20),
	RightUpperLeg = limb(1, 60, 5), RightLowerLeg = knee(18), RightFoot = bend(-50),
	LeftUpperLeg = limb(-1, -34, 7), LeftLowerLeg = knee(24), LeftFoot = bend(-50),
}
local SPLIT: Pose = { -- one leg over the head, the other one behind
	LowerTorso = body(-14), UpperTorso = body(-22, 8), Head = body(-22),
	RightUpperArm = limb(1, 20, 100), RightLowerArm = bend(8), RightHand = bend(-20),
	LeftUpperArm = limb(-1, -30, 88), LeftLowerArm = bend(12), LeftHand = bend(-20),
	RightUpperLeg = limb(1, 116, 6), RightLowerLeg = knee(4), RightFoot = bend(-50),
	LeftUpperLeg = limb(-1, -48, 8), LeftLowerLeg = knee(50), LeftFoot = bend(-50),
}
local STAR: Pose = { -- as wide as possible
	LowerTorso = body(0), UpperTorso = body(-8, 6), Head = body(6, -10),
	RightUpperArm = limb(1, 6, 100), RightLowerArm = bend(10), RightHand = bend(-14),
	LeftUpperArm = limb(-1, 0, 92), LeftLowerArm = bend(16), LeftHand = bend(-14),
	RightUpperLeg = limb(1, 64, 26), RightLowerLeg = knee(12), RightFoot = bend(-46),
	LeftUpperLeg = limb(-1, -48, 24), LeftLowerLeg = knee(20), LeftFoot = bend(-50),
}
local THREAD: Pose = { -- narrow, with crossed arms
	LowerTorso = body(0), UpperTorso = body(6), Head = body(2),
	RightUpperArm = limb(1, 56, -4, 34), RightLowerArm = bend(112), RightHand = bend(6),
	LeftUpperArm = limb(-1, 44, -4, 34), LeftLowerArm = bend(118), LeftHand = bend(6),
	RightUpperLeg = limb(1, 14, -3), RightLowerLeg = knee(28), RightFoot = bend(-48),
	LeftUpperLeg = limb(-1, -6, -3), LeftLowerLeg = knee(12), LeftFoot = bend(-52),
}
-- From seal to seal. The wall that they fly to is on the right, and the one that they come from on the left.
local SEAL_OFF: Pose = { -- pushes off with one leg
	LowerTorso = body(16, -10, -38, 0, 0.15), UpperTorso = body(-8, -14, -6), Head = body(-8, 16, 24),
	RightUpperArm = limb(1, 110, 50), RightLowerArm = bend(20), RightHand = bend(-16),
	LeftUpperArm = limb(-1, -30, 46), LeftLowerArm = bend(14), LeftHand = bend(-20),
	RightUpperLeg = limb(1, 108, 8), RightLowerLeg = knee(110), RightFoot = bend(-16),
	LeftUpperLeg = limb(-1, -14, 26), LeftLowerLeg = knee(4), LeftFoot = bend(-46),
}
local SEAL_FLY: Pose = { -- small, so it spins fast
	LowerTorso = body(12, 0, 18, 0, 0.25), UpperTorso = body(10, 10), Head = body(-12, -10, -8),
	RightUpperArm = limb(1, -36, 40), RightLowerArm = bend(30), RightHand = bend(-20),
	LeftUpperArm = limb(-1, 70, -6, 24), LeftLowerArm = bend(112), LeftHand = bend(-4),
	RightUpperLeg = limb(1, 104, 10), RightLowerLeg = knee(116), RightFoot = bend(-20),
	LeftUpperLeg = limb(-1, 62, 4), LeftLowerLeg = knee(100), LeftFoot = bend(-34),
}
-- Crouches on the wall as if it was the floor, with two fingers in front of the face.
local SEAL_PLANT: Pose = {
	LowerTorso = body(12, -12, 56, 0.15, 0.1), UpperTorso = body(18, -10, 2), Head = body(-16, 16, -32),
	RightUpperArm = limb(1, 22, 36), RightLowerArm = bend(6), RightHand = bend(54),
	LeftUpperArm = limb(-1, 66, -4, 26), LeftLowerArm = bend(122), LeftHand = bend(-6),
	RightUpperLeg = limb(1, 78, 30), RightLowerLeg = knee(106), RightFoot = bend(28),
	LeftUpperLeg = limb(-1, 40, -30), LeftLowerLeg = knee(62), LeftFoot = bend(22),
}
-- Kicks a shuriken away with the heel. It comes from the right.
local PARRY_WIND: Pose = {
	LowerTorso = body(6, 36, 0, 0, -0.12), UpperTorso = body(8, 26), Head = body(-4, -56),
	RightUpperArm = limb(1, 46, 20, 24), RightLowerArm = bend(84), RightHand = bend(0),
	LeftUpperArm = limb(-1, -44, 46), LeftLowerArm = bend(36), LeftHand = bend(-14),
	RightUpperLeg = limb(1, 100, 34), RightLowerLeg = knee(124), RightFoot = bend(-24),
	LeftUpperLeg = limb(-1, 12, 4), LeftLowerLeg = knee(26), LeftFoot = bend(14),
}
local PARRY_KICK: Pose = {
	LowerTorso = body(-6, 8, 38, 0, 0.06), UpperTorso = body(-6, -8, 14), Head = body(2, -30, -34),
	RightUpperArm = limb(1, -16, 74), RightLowerArm = bend(22), RightHand = bend(-24),
	LeftUpperArm = limb(-1, 48, 30), LeftLowerArm = bend(76), LeftHand = bend(-6),
	RightUpperLeg = limb(1, 24, 104), RightLowerLeg = knee(4), RightFoot = bend(-10),
	LeftUpperLeg = limb(-1, 4, -36), LeftLowerLeg = knee(10), LeftFoot = bend(6),
}
local TAKE_OFF: Pose = { -- throws the arms up
	LowerTorso = body(-6), UpperTorso = body(-14), Head = body(-10),
	RightUpperArm = limb(1, 156, -14), RightLowerArm = bend(18), RightHand = bend(-10),
	LeftUpperArm = limb(-1, 146, -18), LeftLowerArm = bend(24), LeftHand = bend(-10),
	RightUpperLeg = limb(1, -14, 4), RightLowerLeg = knee(8), RightFoot = bend(-52),
	LeftUpperLeg = limb(-1, 34, 4), LeftLowerLeg = knee(58), LeftFoot = bend(-36),
}

----------------------------------------------------------------------
-- Moves
----------------------------------------------------------------------
-- What there is to know about a move while it goes on.
export type Info = {
	Now: number, -- seconds since it began
	Length: number, -- how long it takes, for the ones that end by themselves
	Kind: number, -- which one of several
	Far: number, -- studs since it began
	Angle: number, -- of a swing, in radians: more than 0 is in front
	Turn: number, -- and how fast that changes
	Along: number, -- which way they move along an edge: 1 is to the right
	Clock: number, -- seconds, for slow movements that never stop
}
type Look = { Pose: Pose, Spin: CFrame? }

local SLOW = { RightLowerArm = true, RightHand = true, LeftLowerArm = true, LeftHand = true, RightFoot = true, LeftFoot = true }

local function find(keys: { Key }, now: number): (Pose, Pose, number)
	local index = 1
	while index < #keys - 1 and now >= keys[index + 1].At do
		index += 1
	end
	local from, to = keys[index], keys[index + 1]
	return from.Pose, to.Pose, smooth((now - from.At) / (to.At - from.At))
end

-- The pose between two keys. Hands and feet follow a little later.
local function getPose(keys: { Key }, now: number, late: number?): Pose
	local from, to, share = find(keys, now)
	local lateFrom, lateTo, lateShare = find(keys, now - (late or LATE))
	local pose: Pose = {}
	for name, place in to do
		if SLOW[name] then
			pose[name] = lateFrom[name]:Lerp(lateTo[name], lateShare)
		else
			pose[name] = from[name]:Lerp(place, share)
		end
	end
	return pose
end

-- Turns slowly at first, fast in the middle, and slows down as the body opens. In radians.
local function getTurn(now: number, time: number, turns: number?): number
	return 2 * math.pi * (turns or 1) * smooth(math.clamp(now / time, 0, 1) ^ 0.88)
end

local KONG: { Key } = { { At = 0, Pose = KONG_REACH }, { At = 0.45, Pose = KONG_PUSH }, { At = 1, Pose = KONG_LAND } }
local SIDE: { Key } = { { At = 0, Pose = SIDE_PLANT }, { At = 0.38, Pose = SIDE_OVER }, { At = 0.62, Pose = SIDE_OVER }, { At = 1.1, Pose = SIDE_LAND } }
local FEET: { Key } = { { At = 0, Pose = FEET_FIRST }, { At = 0.5, Pose = FEET_PUSH }, { At = 1.1, Pose = SIDE_LAND } }
local STEP: { Key } = { { At = 0, Pose = STEP_REACH }, { At = 0.4, Pose = STEP_REACH }, { At = 1, Pose = STEP_PRESS } }
local PULL: { Key } = { { At = 0, Pose = PULL_HANG }, { At = 0.48, Pose = PULL_CHEST }, { At = 1, Pose = STEP_PRESS } }
local ROLL: { Key } = { { At = 0, Pose = ROLL_REACH }, { At = 0.2, Pose = TUCK }, { At = 0.68, Pose = TUCK }, { At = 1, Pose = ROLL_RISE } }
local KICK_OFF: { Key } = { { At = 0, Pose = WALL_KICK }, { At = 0.16, Pose = WALL_KICK }, { At = 0.4, Pose = FLY } }
local LET_GO: { Key } = { { At = 0, Pose = LAYOUT }, { At = 0.3, Pose = FLY } }
local TRIP: { Key } = { { At = 0, Pose = CRASH }, { At = 0.2, Pose = CRASH }, { At = 0.62, Pose = REEL } }
local BAIL: { Key } = { { At = 0, Pose = SPLAT }, { At = 0.16, Pose = SPLAT }, { At = 0.42, Pose = FLAT }, { At = 0.72, Pose = FLAT }, { At = 1.02, Pose = PUSH_UP }, { At = 1.25, Pose = ROLL_RISE } }
local SEAL: { Key } = { { At = 0, Pose = SEAL_OFF }, { At = 0.12, Pose = SEAL_OFF }, { At = 0.32, Pose = SEAL_FLY }, { At = 0.58, Pose = SEAL_PLANT }, { At = 1, Pose = SEAL_PLANT } }
local TO_SEAL: { Key } = { { At = 0, Pose = SEAL_FLY }, { At = 0.3, Pose = SEAL_FLY }, { At = 0.58, Pose = SEAL_PLANT }, { At = 1, Pose = SEAL_PLANT } }
local PARRY: { Key } = { { At = 0, Pose = PARRY_WIND }, { At = 0.16, Pose = PARRY_KICK }, { At = 0.62, Pose = PARRY_KICK }, { At = 1, Pose = PARRY_WIND } }
-- The big leap over a gorge. The body follows the way through the air like an arrow. It rolls once on the way up, and
-- hangs there with open arms while time is slow. Then the arms close and it spins down like a drill, does one tight
-- flip, and opens for the ground. getSoarSpin below turns it.
local SOAR_OFF: Pose = {
	LowerTorso = body(-14, 0, 0, 0, 0.2), UpperTorso = body(-16, -10), Head = body(-6, 8),
	RightUpperArm = limb(1, 168, 16), RightLowerArm = bend(12), RightHand = bend(-20),
	LeftUpperArm = limb(-1, -34, 40), LeftLowerArm = bend(22), LeftHand = bend(-20),
	RightUpperLeg = limb(1, -26, 5), RightLowerLeg = knee(6), RightFoot = bend(-52),
	LeftUpperLeg = limb(-1, 116, 6), LeftLowerLeg = knee(118), LeftFoot = bend(-20),
}
local SOAR_ARROW: Pose = { -- straight, with the arms swept back like a ninja
	LowerTorso = body(0), UpperTorso = body(-6), Head = body(-18),
	RightUpperArm = limb(1, -26, 16), RightLowerArm = bend(4), RightHand = bend(-26),
	LeftUpperArm = limb(-1, -26, 16), LeftLowerArm = bend(4), LeftHand = bend(-26),
	RightUpperLeg = limb(1, -6, 2), RightLowerLeg = knee(6), RightFoot = bend(-58),
	LeftUpperLeg = limb(-1, 14, 2), LeftLowerLeg = knee(34), LeftFoot = bend(-54),
}
local SOAR_HANG: Pose = { -- chest out, as if lying on the wind
	LowerTorso = body(-8), UpperTorso = body(-20, 6), Head = body(-16, -8),
	RightUpperArm = limb(1, -16, 78), RightLowerArm = bend(18), RightHand = bend(-18),
	LeftUpperArm = limb(-1, -16, 66), LeftLowerArm = bend(26), LeftHand = bend(-18),
	RightUpperLeg = limb(1, -18, 5), RightLowerLeg = knee(14), RightFoot = bend(-56),
	LeftUpperLeg = limb(-1, 44, 6), LeftLowerLeg = knee(88), LeftFoot = bend(-44),
}
local SOAR_DRILL: Pose = { -- narrow, with crossed arms
	LowerTorso = body(0), UpperTorso = body(3), Head = body(-4),
	RightUpperArm = limb(1, 56, -4, 34), RightLowerArm = bend(112), RightHand = bend(6),
	LeftUpperArm = limb(-1, 44, -4, 34), LeftLowerArm = bend(118), LeftHand = bend(6),
	RightUpperLeg = limb(1, 4, -3), RightLowerLeg = knee(8), RightFoot = bend(-58),
	LeftUpperLeg = limb(-1, -3, -3), LeftLowerLeg = knee(5), LeftFoot = bend(-58),
}
local SOAR_OPEN: Pose = {
	LowerTorso = body(6, 0, 0, 0, 0.1), UpperTorso = body(4), Head = body(22),
	RightUpperArm = limb(1, 24, 96), RightLowerArm = bend(26), RightHand = bend(-16),
	LeftUpperArm = limb(-1, -10, 104), LeftLowerArm = bend(26), LeftHand = bend(-16),
	RightUpperLeg = limb(1, 34, 8), RightLowerLeg = knee(62), RightFoot = bend(-22),
	LeftUpperLeg = limb(-1, 78, 12), LeftLowerLeg = knee(70), LeftFoot = bend(-10),
}
-- When is the share of the way, not of the time.
local SOAR: { Key } = {
	{ At = 0, Pose = SOAR_OFF }, { At = 0.06, Pose = SOAR_OFF }, { At = 0.16, Pose = SOAR_ARROW }, { At = 0.33, Pose = SOAR_ARROW },
	{ At = 0.43, Pose = SOAR_HANG }, { At = 0.52, Pose = SOAR_HANG }, { At = 0.6, Pose = SOAR_DRILL }, { At = 0.78, Pose = SOAR_DRILL },
	{ At = 0.84, Pose = TUCK }, { At = 0.89, Pose = TUCK }, { At = 0.97, Pose = SOAR_OPEN }, { At = 1.1, Pose = SOAR_OPEN },
}
-- Without the film: one long stride.
local SOAR_PLAIN: { Key } = {
	{ At = 0, Pose = SOAR_OFF }, { At = 0.3, Pose = SOAR_OFF }, { At = 0.55, Pose = FLY }, { At = 0.75, Pose = FLY }, { At = 1, Pose = SOAR_OPEN }, { At = 1.1, Pose = SOAR_OPEN },
}
local SOAR_STEEP = 1.4 -- how steeply they leave the gate: studs up for each stud ahead

-- How far the body is turned at a share of the way. Time is slow in the middle of it, so the turns are slow there too.
local function getSoarSpin(way: number): CFrame
	-- Along the way through the air: up at first, level at the top, then down with the head first.
	local lean = (math.pi / 2 - math.atan(SOAR_STEEP * (1 - 2 * way))) * smooth(way / 0.14)
	lean = mix(lean, 2 * math.pi, smooth((way - 0.78) / 0.17)) -- and the flip that brings the feet down
	-- Around its own length: most of a turn, until the chest looks at the camera, slowly on while it hangs there, and
	-- two fast ones on the way down.
	local turns = 0.42 * smooth((way - 0.04) / 0.32) + 0.6 * math.clamp((way - 0.3) / 0.28, 0, 1) + 1.98 * smooth((way - 0.53) / 0.27)
	return CFrame.Angles(-lean, 0, 0) * CFrame.Angles(0, 2 * math.pi * turns, 0)
end
-- The landing: one knee and one hand on the roof, the other arm thrown up behind. It holds that, looks up, and runs on.
-- The angles are worked out so that the knee, the foot and the hand just touch the roof.
local HERO_HIT: Pose = {
	LowerTorso = body(38, 0, 0, 0, -0.95), UpperTorso = body(34), Head = body(20),
	RightUpperArm = limb(1, 94, 8), RightLowerArm = bend(6), RightHand = bend(58),
	LeftUpperArm = limb(-1, -84, 34), LeftLowerArm = bend(6), LeftHand = bend(-26),
	RightUpperLeg = limb(1, 84, 10), RightLowerLeg = knee(138), RightFoot = bend(14),
	LeftUpperLeg = limb(-1, 143, 18), LeftLowerLeg = knee(109), LeftFoot = bend(4),
}
local HERO_HOLD: Pose = table.clone(HERO_HIT)
HERO_HOLD.LowerTorso, HERO_HOLD.UpperTorso, HERO_HOLD.Head = body(34, 0, 0, 0, -0.85), body(33), body(8)
HERO_HOLD.RightUpperArm = limb(1, 62, 8)
HERO_HOLD.RightUpperLeg, HERO_HOLD.RightLowerLeg = limb(1, 69, 10), knee(127)
HERO_HOLD.LeftUpperLeg, HERO_HOLD.LeftLowerLeg = limb(-1, 131, 18), knee(101)
local HERO_LOOK: Pose = table.clone(HERO_HOLD)
HERO_LOOK.Head = body(-46)
local HERO_RISE: Pose = { -- pushes off with the front foot, like a sprinter
	LowerTorso = body(34, 0, 0, 0, -0.2), UpperTorso = body(12), Head = body(-30),
	RightUpperArm = limb(1, -46, 20), RightLowerArm = bend(50), RightHand = bend(-8),
	LeftUpperArm = limb(-1, 62, 12), LeftLowerArm = bend(84), LeftHand = bend(4),
	RightUpperLeg = limb(1, 40, 5), RightLowerLeg = knee(92), RightFoot = bend(-30),
	LeftUpperLeg = limb(-1, 74, 5), LeftLowerLeg = knee(58), LeftFoot = bend(18),
}
local HERO: { Key } = {
	{ At = 0, Pose = HERO_HIT }, { At = 0.06, Pose = HERO_HIT }, { At = 0.16, Pose = HERO_HOLD }, { At = 0.34, Pose = HERO_HOLD },
	{ At = 0.44, Pose = HERO_LOOK }, { At = 0.56, Pose = HERO_LOOK }, { At = 0.86, Pose = HERO_RISE }, { At = 1, Pose = HERO_RISE },
}
local function trick(pose: Pose): { Key }
	return { { At = 0, Pose = TAKE_OFF }, { At = 0.24, Pose = pose }, { At = 0.7, Pose = pose }, { At = 1, Pose = FLY } }
end
local TUCKED, LAID_OUT, WIDE, NARROW, KICKED = trick(TUCK), trick(LAYOUT), trick(STAR), trick(THREAD), trick(SPLIT)
local THROWN: { Key } = { { At = 0, Pose = SEAL_OFF }, { At = 0.22, Pose = STAR }, { At = 0.62, Pose = STAR }, { At = 0.86, Pose = TUCK }, { At = 1.1, Pose = KONG_LAND } }

type Show = {
	Look: (info: Info) -> Look,
	Least: number?, -- seconds that it shows, also when the move is over sooner
	Hands: number, -- how many hands it needs. Carried heroes stay in the others.
	Stands: boolean?, -- on the ground, so a foot has to touch it
}

-- By their number in Parkour.Moves. Numbers from 100 on are only looks.
local SWING_OFF, WALL_KICKED, PARRIED, TRICKS = 101, 102, 103, 200
local PARRY_TIME = 0.42
local SHOWS: { [number]: Show } = {
	[MOVES.Vault] = {
		Least = 0.4,
		Hands = 1,
		Look = function(info)
			local share = info.Now / math.max(info.Length, 0.34)
			if info.Kind == 0 then
				return { Pose = getPose(STEP, share) }
			elseif info.Kind == 1 then
				return { Pose = getPose(KONG, share) }
			elseif info.Kind == 2 then
				return { Pose = getPose(SIDE, share) }
			elseif info.Kind == 3 then
				return { Pose = getPose(SIDE, share), Spin = CFrame.Angles(0, getTurn(share, 1.05), 0) }
			end
			return { Pose = getPose(FEET, share) }
		end,
	},
	[MOVES.PullUp] = {
		Least = 0.34,
		Hands = 2,
		Look = function(info)
			return { Pose = getPose(PULL, info.Now / math.max(info.Length, 0.3)) }
		end,
	},

	-- Runs straight up, with fast high steps, and looks at the edge.
	[MOVES.Climb] = {
		Hands = 1,
		Look = function(info)
			local step = info.Far * 2 * math.pi / 5.4
			local swing, late = math.sin(step), math.sin(step - 0.8)
			return {
				Pose = {
					LowerTorso = body(-14, 7 * swing, 0, 0, 0.1, 0.3),
					UpperTorso = body(2, -14 * swing),
					Head = body(-34, 6 * swing),
					RightUpperLeg = limb(1, 84 + 44 * swing, 5),
					RightLowerLeg = knee(84 + 40 * late),
					RightFoot = bend(24),
					LeftUpperLeg = limb(-1, 84 - 44 * swing, 5),
					LeftLowerLeg = knee(84 - 40 * late),
					LeftFoot = bend(24),
					RightUpperArm = limb(1, 122 - 44 * swing, 12),
					RightLowerArm = bend(42 + 24 * late),
					RightHand = bend(-28),
					LeftUpperArm = limb(-1, 122 + 44 * swing, 12),
					LeftLowerArm = bend(42 - 24 * late),
					LeftHand = bend(-28),
				},
			}
		end,
	},

	-- Hangs on one arm as if it was nothing, and looks around. Along the edge it takes both.
	[MOVES.Hang] = {
		Hands = 1,
		Look = function(info)
			local fall = math.exp(-info.Now * 3.2) * math.cos(info.Now * 8.5) -- still swings from the jump
			local calm, late = math.sin(info.Clock * 1.7), math.sin(info.Clock * 1.7 - 0.8)
			local climbs = math.min(math.abs(info.Along), 1)
			local hand = math.sin(info.Clock * 13) * climbs
			local loose: Pose = {
				LowerTorso = body(4 + 24 * fall, 12 + 4 * calm, 6 + 2 * calm, -0.26, 0.05),
				UpperTorso = body(-4, -4, 6),
				Head = body(-6, 26 + 16 * late, -8),
				RightUpperArm = limb(1, 176, -4),
				RightLowerArm = bend(4),
				RightHand = bend(-40),
				LeftUpperArm = limb(-1, 6 + 16 * fall + 4 * late, 14),
				LeftLowerArm = bend(16 + 5 * late),
				LeftHand = bend(-10),
				RightUpperLeg = limb(1, 34 + 22 * fall, 5),
				RightLowerLeg = knee(58 + 6 * calm),
				RightFoot = bend(-16),
				LeftUpperLeg = limb(-1, 2 + 26 * fall - 3 * late, 5),
				LeftLowerLeg = knee(14 + 6 * late),
				LeftFoot = bend(-42),
			}
			if climbs > 0.01 then
				R15Pose.blend(loose, {
					LowerTorso = body(4, 0, -12 * info.Along, 0, 0.05),
					UpperTorso = body(-2, 0, -4 * info.Along),
					Head = body(-20, -34 * info.Along),
					RightUpperArm = limb(1, 172, 12 + 12 * hand),
					LeftUpperArm = limb(-1, 172, 12 - 12 * hand),
					LeftLowerArm = bend(8),
					LeftHand = bend(-40),
				}, climbs)
			end
			return { Pose = loose }
		end,
	},

	-- Leans away from the wall, with the arms thrown back like a ninja. The hand beside the wall brushes it.
	[MOVES.WallRun] = {
		Hands = 0,
		Look = function(info)
			local step = info.Far * 2 * math.pi / 9.4
			local swing = math.sin(step)
			local function leg(side: number): (CFrame, CFrame, CFrame)
				local own = step + (if side == 1 then 0 else math.pi)
				return limb(side, 26 + 58 * math.sin(own), 3), knee(62 - 50 * math.cos(own - 0.5)), bend(-14 - 22 * math.cos(own))
			end
			local rightThigh, rightShin, rightFoot = leg(1)
			local leftThigh, leftShin, leftFoot = leg(-1)
			return {
				Pose = {
					LowerTorso = body(16, 6 * swing, 30, 0.2, 0.16 + 0.08 * math.cos(step * 2)),
					UpperTorso = body(20, -10 * swing, 2),
					Head = body(-26, 4 * swing, -22),
					RightUpperArm = limb(1, -26 + 5 * swing, 66),
					RightLowerArm = bend(12),
					RightHand = bend(-44),
					LeftUpperArm = limb(-1, -60 + 6 * swing, 20),
					LeftLowerArm = bend(6),
					LeftHand = bend(-18),
					RightUpperLeg = rightThigh, RightLowerLeg = rightShin, RightFoot = rightFoot,
					LeftUpperLeg = leftThigh, LeftLowerLeg = leftShin, LeftFoot = leftFoot,
				},
			}
		end,
	},
	[WALL_KICKED] = {
		Least = 0.42,
		Hands = 0,
		Look = function(info)
			return { Pose = getPose(KICK_OFF, info.Now), Spin = CFrame.Angles(0, getTurn(info.Now, 0.4), 0) }
		end,
	},
	[SWING_OFF] = {
		Least = 0.34,
		Hands = 0,
		Look = function(info)
			return { Pose = getPose(LET_GO, info.Now) }
		end,
	},

	[MOVES.Slide] = {
		Least = 0.2,
		Hands = 0,
		Look = function(info)
			local shake = math.sin(info.Clock * 38) * 1.4
			local pose = table.clone(SLIDE)
			pose.UpperTorso *= body(shake, 3 * math.sin(info.Clock * 7))
			pose.LeftUpperArm *= bend(6 * math.sin(info.Clock * 7 - 0.6))
			return { Pose = pose }
		end,
	},
	[MOVES.Roll] = {
		Least = 0.46,
		Hands = 0,
		Look = function(info)
			local share = info.Now / 0.46
			local over = CFrame.Angles(0, math.rad(-24), 0) -- over one shoulder
			return { Pose = getPose(ROLL, share), Spin = over * CFrame.Angles(-getTurn(share, 0.86), 0, 0) * over:Inverse() }
		end,
	},

	-- The body hangs straight down from the bar. The legs come later, and kick up in front.
	[MOVES.Swing] = {
		Hands = 2,
		Look = function(info)
			local drive = math.clamp(info.Turn / 7, -1, 1)
			local kick = smooth((info.Angle * drive + 0.7) / 1.5)
			local thigh = if drive > 0 then mix(-34, 74, kick) else mix(30, -30, kick)
			local shin = if drive > 0 then mix(46, 8, kick) else mix(12, 54, kick)
			local look: Pose = {
				LowerTorso = CENTER * CFrame.Angles(info.Angle, 0, 0) * CENTER:Inverse() * body(-8 * drive, 0, 0, 0, 0.3),
				UpperTorso = body(-10 * drive),
				Head = body(-10 + math.deg(info.Angle) * 0.5),
				-- The arms take back what the torso bends, so the hands stay on the bar.
				RightUpperArm = limb(1, 176 - 18 * drive, 5), RightLowerArm = bend(3), RightHand = bend(-20),
				LeftUpperArm = limb(-1, 176 - 18 * drive, 5), LeftLowerArm = bend(3), LeftHand = bend(-20),
				RightUpperLeg = limb(1, thigh + 8, 4), RightLowerLeg = knee(shin), RightFoot = bend(-46),
				LeftUpperLeg = limb(-1, thigh - 8, 4), LeftLowerLeg = knee(shin + 14), LeftFoot = bend(-46),
			}
			return { Pose = look }
		end,
	},
	-- One hand on the line, and the rest just hangs there.
	[MOVES.Zip] = {
		Hands = 1,
		Look = function(info)
			local sway, late = math.sin(info.Clock * 3.1), math.sin(info.Clock * 3.1 - 0.9)
			local start = math.exp(-info.Now * 3)
			return {
				Pose = {
					LowerTorso = GRIP * CFrame.Angles(math.rad(16 - 40 * start + 4 * late), 0, math.rad(5 * sway)) * GRIP:Inverse() * body(0, 18, 6, -0.45, 0.3),
					UpperTorso = body(-6, 6, 4),
					Head = body(8, -20, -6),
					RightUpperArm = limb(1, 176, -14), RightLowerArm = bend(3), RightHand = bend(-24),
					LeftUpperArm = limb(-1, -18 + 8 * late, 34), LeftLowerArm = bend(20 + 6 * sway), LeftHand = bend(-18),
					RightUpperLeg = limb(1, 58 + 6 * sway, 4), RightLowerLeg = knee(74 + 6 * late), RightFoot = bend(-18),
					LeftUpperLeg = limb(-1, 14 + 8 * late, 5), LeftLowerLeg = knee(30 + 6 * sway), LeftFoot = bend(-44),
				},
			}
		end,
	},

	-- Spins over to the next seal and sticks to the wall. Kind 0 comes from a jump, 1 and 2 are two ways to spin,
	-- and 3 is the last one, onto the roof.
	[MOVES.Seals] = {
		Hands = 1,
		Look = function(info)
			local share = info.Now / math.max(info.Length, 0.3)
			if info.Kind == 3 then
				return { Pose = getPose(THROWN, share), Spin = CFrame.Angles(-getTurn(share, 0.95), 0, 0) * CFrame.Angles(0, -getTurn(share, 0.95), 0) }
			end
			local pose = getPose(if info.Kind == 0 then TO_SEAL else SEAL, share)
			local sticks = smooth((share - 0.58) / 0.42) -- slips down a little while they wait
			pose.LowerTorso = CFrame.new(0, -0.22 * sticks, 0) * pose.LowerTorso
			local turn = -getTurn(share, 0.54)
			local spin = if info.Kind == 1 then CFrame.Angles(0, turn, 0) elseif info.Kind == 2 then CFrame.Angles(0, 0, turn) else nil
			return { Pose = pose, Spin = spin }
		end,
	},
	[MOVES.Soar] = {
		Hands = 0,
		Look = function(info)
			local share = math.min(info.Now / math.max(info.Length, 0.3), 1)
			if info.Kind == 1 then
				return { Pose = getPose(SOAR_PLAIN, share) }
			end
			local way = Parkour.getSoarWay(share, Parkour.Numbers.Soar.Slow)
			return { Pose = getPose(SOAR, way, 0.012), Spin = getSoarSpin(way) }
		end,
	},
	[MOVES.HeroLand] = {
		Hands = 1,
		Stands = true,
		Look = function(info)
			return { Pose = getPose(HERO, info.Now, 0) }
		end,
	},
	[PARRIED] = {
		Least = PARRY_TIME,
		Hands = 0,
		Stands = true,
		Look = function(info)
			local share = info.Now / PARRY_TIME
			return { Pose = getPose(PARRY, share), Spin = CFrame.Angles(0, -getTurn(share, 0.9), 0) }
		end,
	},

	[MOVES.Stumble] = {
		Hands = 0,
		Stands = true,
		Look = function(info)
			local wild = math.sin(info.Now * 24) * math.exp(-info.Now * 4)
			local pose = getPose(TRIP, info.Now)
			pose.RightUpperArm = CFrame.Angles(math.rad(30 * wild), 0, 0) * pose.RightUpperArm
			pose.LeftUpperArm = CFrame.Angles(math.rad(-30 * wild), 0, 0) * pose.LeftUpperArm
			return { Pose = pose }
		end,
	},
	[MOVES.Bail] = {
		Hands = 0,
		Look = function(info)
			return { Pose = getPose(BAIL, info.Now) }
		end,
	},

	-- Tricks, in the order of Style.Rewards. Now goes from 0 to 1 here.
	[TRICKS + 1] = { Hands = 0, Look = function(info)
		return { Pose = getPose(TUCKED, info.Now, 0.05), Spin = CFrame.Angles(-getTurn(info.Now, 0.96), 0, 0) }
	end },
	[TRICKS + 2] = { Hands = 0, Look = function(info)
		return { Pose = getPose(LAID_OUT, info.Now, 0.05), Spin = CFrame.Angles(getTurn(info.Now, 0.96), 0, 0) }
	end },
	[TRICKS + 3] = { Hands = 0, Look = function(info)
		return { Pose = getPose(WIDE, info.Now, 0.05), Spin = CFrame.Angles(0, 0, -getTurn(info.Now, 0.96)) }
	end },
	[TRICKS + 4] = { Hands = 0, Look = function(info) -- flat, around its own length
		local lean = math.rad(76) * math.sin(math.clamp(info.Now / 0.96, 0, 1) * math.pi) ^ 0.6
		return { Pose = getPose(NARROW, info.Now, 0.05), Spin = CFrame.Angles(-lean, 0, 0) * CFrame.Angles(0, getTurn(info.Now, 0.96, 2), 0) }
	end },
	[TRICKS + 5] = { Hands = 0, Look = function(info)
		return { Pose = getPose(TUCKED, info.Now, 0.05), Spin = CFrame.Angles(-getTurn(info.Now, 0.96, 2), 0, 0) }
	end },
	[TRICKS + 6] = { Hands = 0, Look = function(info)
		return { Pose = getPose(KICKED, info.Now, 0.05), Spin = CFrame.Angles(getTurn(info.Now, 0.96), 0, 0) * CFrame.Angles(0, getTurn(info.Now, 0.96), 0) }
	end },
	[TRICKS + 7] = { Hands = 0, Look = function(info) -- around a leaning axis
		local lean = CFrame.Angles(0, 0, math.rad(48) * math.sin(math.clamp(info.Now / 0.96, 0, 1) * math.pi))
		return { Pose = getPose(NARROW, info.Now, 0.05), Spin = lean * CFrame.Angles(getTurn(info.Now, 0.96), 0, 0) * CFrame.Angles(0, getTurn(info.Now, 0.96, 2), 0) }
	end },
	[TRICKS + 8] = { Hands = 0, Look = function(info) -- lies flat in the air and spins like a throwing star
		local lean = math.rad(82) * math.sin(math.clamp(info.Now / 0.96, 0, 1) * math.pi) ^ 0.5
		return { Pose = getPose(WIDE, info.Now, 0.05), Spin = CFrame.Angles(0, getTurn(info.Now, 0.96, 3), 0) * CFrame.Angles(-lean, 0, 0) }
	end },
}

----------------------------------------------------------------------
-- Showing them
----------------------------------------------------------------------
export type Showing = {
	Move: number, -- the last one of Parkour.Moves that was seen, and when it began
	At: number,
	Trick: number, -- when the last trick began
	Burst: number, -- when the last burst of speed ends
	Quick: number, -- when the last quick time event was answered
	Worth: number, -- when they last got points
	Highest: number?, -- while they are in the air
	Look: number, -- of SHOWS, or 0
	Info: Info,
	Side: number,
	Ends: boolean, -- the move is over, but it still shows
	Share: number, -- how much of it shows, from 0 to 1
	Last: Pose?, -- the last pose, and the one from before this look
	Before: Pose?,
	BeforeSpin: CFrame,
	LastSpin: CFrame,
}

local ParkourPoses = {}

local function createInfo(): Info
	return { Now = 0, Length = 0, Kind = 0, Far = 0, Angle = 0, Turn = 0, Along = 0, Clock = 0 }
end

function ParkourPoses.create(): Showing
	return {
		Move = 0, At = 0, Trick = 0, Burst = 0, Quick = 0, Worth = 0, Highest = nil, Look = 0, Info = createInfo(), Side = 1, Ends = false, Share = 0, Last = nil, Before = nil,
		BeforeSpin = CFrame.identity, LastSpin = CFrame.identity,
	}
end

local function start(showing: Showing, look: number, side: number?, kind: number?, length: number?)
	local clock = showing.Info.Clock
	showing.Before = if showing.Share > 0.05 then showing.Last else nil
	showing.BeforeSpin = showing.LastSpin
	showing.Look, showing.Side, showing.Ends = look, side or 1, false
	showing.Info = createInfo()
	showing.Info.Clock, showing.Info.Kind, showing.Info.Length = clock, kind or 0, length or 0
end

-- One of several looks. It goes by the moment, so everyone sees the same one.
local function pick(at: number, count: number): (number, number)
	local number = math.floor(at * 60 + 0.5)
	return number % count + 1, if number // count % 2 == 0 then 1 else -1
end

-- What there is to see when these give points. By their number in Style.Rewards.
local WORTH: { [number]: string } = { [16] = "SealChain", [17] = "PerfectChain", [18] = "Parry", [19] = "PerfectParry", [30] = "PerfectLeap" }

-- What is new since the last frame. Returns what has just begun, for ParkourEffects. Someone who carries heroes
-- always uses the right hand, because the other arm holds one.
local function watch(showing: Showing, state: any, root: BasePart, carries: boolean): { string }
	local began: string? = nil
	local more: { string } = {}
	local move, at = state.Move, state.At
	local isNew = move ~= showing.Move or math.abs(at - showing.At) > 0.1
	local came = showing.Move
	local right = root.CFrame.RightVector
	if isNew then
		showing.Move, showing.At = move, at
		if move == MOVES.Vault then
			local kind, side = pick(at, 4)
			if state.D.Z < 0 then
				kind = 0 -- it ends on top
			end
			start(showing, move, if carries then 1 else side, kind, state.D.X + state.D.Y)
			began = if kind == 0 then "StepUp" else "Vault"
		elseif move == MOVES.PullUp then
			start(showing, move, 1, 0, state.D.X + state.D.Y)
			began = "PullUp"
		elseif move == MOVES.WallRun then
			start(showing, move, if state.A:Dot(right) < 0 then 1 else -1)
			began = "WallRun"
		elseif move == MOVES.Seals then
			local number, isLast = state.C.X, state.C.Y == 0
			local kind = if number == 1 then 0 elseif isLast then 3 else 1 + number % 2
			start(showing, move, if (state.B - state.A):Dot(right) < 0 then -1 else 1, kind, state.D.X)
			began = if isLast then "SealThrow" elseif number > 1 then "SealKick" else nil
		elseif move == MOVES.Soar then
			local isPlain = state.D.Y == 0
			start(showing, move, 1, if isPlain then 1 else 0, state.D.X)
			began = if isPlain then "Bounce" else "Soar"
		elseif move == MOVES.HeroLand and state.B.Y == 1 then
			showing.Ends = true -- they just run on
			began = "Land"
		elseif move == MOVES.Launch then
			local wall = state.Wall
			if math.abs(wall.Z - at) < 0.05 and state.Last == MOVES.Launch then
				local _, side = pick(at, 1)
				start(showing, WALL_KICKED, side)
				began = "WallJump"
			elseif came == MOVES.Swing or came == MOVES.Zip then
				start(showing, SWING_OFF, 1)
				began = "LetGo"
			else
				showing.Ends = true
				began = if state.Last == 14 then "Bounce" elseif state.Last == 15 then "SlideJump" else nil
			end
		elseif SHOWS[move] then
			local _, side = pick(at, 1)
			start(showing, move, if move == MOVES.Swing or carries then 1 else side)
			for name, number in MOVES do
				if number == move then
					began = name
				end
			end
		else
			showing.Ends = true
		end
	end
	-- Tricks happen on top of a jump.
	if state.Trick.X ~= 0 and math.abs(state.Trick.Y - showing.Trick) > 0.1 then
		showing.Trick = state.Trick.Y
		local id = math.abs(state.Trick.X)
		start(showing, TRICKS + id, math.sign(state.Trick.X), 0, Parkour.TrickTimes[id])
		began = "Trick"
	end
	-- The answer in a quick time event.
	if state.Quick.X > showing.Quick + 0.05 then
		local how, results = state.Quick.Y, Parkour.Results
		if how > results.Parry then
			local from = root:GetAttribute("ShurikenFrom")
			if (move == 0 or move == MOVES.Launch) and state.Trick.X == 0 then
				start(showing, PARRIED, if typeof(from) == "Vector3" and (from - root.Position):Dot(right) < 0 then -1 else 1)
				showing.Ends = true
				began = nil
			end
		elseif move ~= MOVES.Soar and state.Last ~= 29 and state.Last ~= 30 then
			table.insert(more, if how == results.Perfect then "SealPerfect" elseif how == results.Good then "SealGood" else "SealMiss")
		end
	end
	showing.Quick = state.Quick.X
	if state.Combo.Y > showing.Worth + 0.02 and WORTH[state.Last] then
		table.insert(more, WORTH[state.Last])
	end
	showing.Worth = math.max(state.Combo.Y, showing.Worth)
	if began then
		table.insert(more, began)
	end
	if state.Flow.Z > showing.Burst + 0.1 then
		table.insert(more, "Burst")
	end
	showing.Burst = state.Flow.Z
	-- Coming down without anything special.
	if state.Air.X > 0 then
		showing.Highest = state.Air.Y
	elseif showing.Highest then
		if move == 0 and showing.Highest - root.Position.Y > LANDS_FROM then
			table.insert(more, "Land")
		end
		showing.Highest = nil
	end
	return more
end

export type Shown = {
	Share: number, -- how much of a move shows, from 0 to 1
	Hands: number, -- how many hands it needs
	Stands: boolean, -- on the ground
	Began: { string }, -- what has just begun, for ParkourEffects
}

-- Adds the move that goes on to a pose. Calm shows it without spinning.
function ParkourPoses.apply(showing: Showing, humanoid: Humanoid, root: BasePart, pose: Pose, deltaTime: number, isCalm: boolean, carries: boolean): Shown
	local state = Parkour.look(humanoid)
	local began = watch(showing, state, root, carries)
	local info = showing.Info
	info.Clock += deltaTime
	if showing.Look == 0 then
		return { Share = 0, Hands = 0, Stands = false, Began = began }
	end

	local show = SHOWS[showing.Look]
	local isTrick = showing.Look > TRICKS
	local pace = if isTrick then 1 / info.Length else 1
	info.Now += deltaTime * pace
	info.Far += root.AssemblyLinearVelocity.Magnitude * deltaTime
	if showing.Move == MOVES.Swing then
		-- From where they are drawn, so the hands stay on the bar.
		local away = root.Position - state.A
		info.Angle = math.atan2(away:Dot(state.B), -away.Y)
		info.Turn += (state.C.Y - info.Turn) * (1 - math.exp(-deltaTime * 40))
	elseif showing.Move == MOVES.Hang then
		local along = root.CFrame.RightVector:Dot(root.AssemblyLinearVelocity)
		info.Along += (math.clamp(along / 4, -1, 1) - info.Along) * (1 - math.exp(-deltaTime * 14))
	end

	local isOver: boolean
	if isTrick then
		isOver = info.Now >= 1 or (state.Trick.X == 0 and state.Air.X == 0) -- landed too soon
	elseif showing.Look == WALL_KICKED or showing.Look == SWING_OFF then
		isOver = info.Now >= (show.Least :: number) or state.Air.X == 0
	else
		isOver = showing.Ends and info.Now >= (show.Least or 0)
	end
	showing.Share = math.clamp(showing.Share + (if isOver then -deltaTime / FADE_OUT else deltaTime / FADE_IN), 0, 1)
	if isOver and showing.Share == 0 then
		showing.Look, showing.Last, showing.Before = 0, nil, nil
		showing.LastSpin = CFrame.identity
		return { Share = 0, Hands = 0, Stands = false, Began = began }
	end

	local look = show.Look(info)
	local shown = if showing.Side > 0 then table.clone(look.Pose) else R15Pose.mirror(look.Pose)
	local spin = if isCalm then CFrame.identity else look.Spin or CFrame.identity
	if showing.Side < 0 then
		spin = R15Pose.mirror({ Body = spin }).Body
	end
	-- From the look before this one.
	local before = showing.Before
	local seconds = info.Now / pace
	if before and seconds < FADE_IN then
		local share = smooth(seconds / FADE_IN)
		local both = table.clone(before)
		R15Pose.blend(both, shown, share)
		shown = both
		spin = showing.BeforeSpin:Lerp(spin, share)
	end
	showing.Last, showing.LastSpin = table.clone(shown), spin

	local share = smooth(showing.Share)
	R15Pose.blend(pose, shown, share)
	-- Last, because a blend with a body that is halfway round would take the shortest way back.
	pose.LowerTorso = MIDDLE * (if isOver then spin:Lerp(CFrame.identity, 1 - share) else spin) * MIDDLE:Inverse() * pose.LowerTorso
	return { Share = share, Hands = show.Hands, Stands = show.Stands == true, Began = began }
end

-- For looking at one move without a game: the pose at some moment. Tricks are numbers from 201.
function ParkourPoses.preview(look: number, info: { [string]: number }, side: number?): Pose
	local all: any = createInfo()
	for name, value in info do
		all[name] = value
	end
	local shown = SHOWS[look].Look(all)
	local pose, spin = table.clone(shown.Pose), shown.Spin or CFrame.identity
	if side == -1 then
		pose, spin = R15Pose.mirror(pose), R15Pose.mirror({ Body = spin }).Body
	end
	pose.LowerTorso = MIDDLE * spin * MIDDLE:Inverse() * pose.LowerTorso
	return pose
end

return ParkourPoses
