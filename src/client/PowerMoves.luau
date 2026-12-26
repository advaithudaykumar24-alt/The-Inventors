--!strict
-- For show only: the poses of the ten hero abilities of Shared/Simulation/Powers. It adds them to PlayerMoves,
-- which explains how a move works. PlayerAnimator starts them. PowerEffects adds the light, smoke and giants.

local PlayerMoves = require(script.Parent:WaitForChild("PlayerMoves"))
local PowerGuardian = require(script.Parent:WaitForChild("PowerGuardian"))
local R15Pose = require(script.Parent:WaitForChild("R15Pose"))

local limb, body, bend, knee = R15Pose.limb, R15Pose.body, R15Pose.bend, R15Pose.knee
local smooth = R15Pose.smooth
local getPose = PlayerMoves.getPose

type Pose = R15Pose.Pose

-- Low and far ahead, with both arms swept back.
local SPRINTER: Pose = {
	LowerTorso = body(34, 0, 0, 0, -0.25), UpperTorso = body(24, -10), Head = body(-46, 8),
	RightUpperLeg = limb(1, 78, 4), RightLowerLeg = knee(74), RightFoot = bend(-10),
	LeftUpperLeg = limb(-1, -38, 4), LeftLowerLeg = knee(14), LeftFoot = bend(-48),
	RightUpperArm = limb(1, -74, 22), RightLowerArm = bend(10), RightHand = bend(-16),
	LeftUpperArm = limb(-1, -66, 26), LeftLowerArm = bend(12), LeftHand = bend(-16),
}
local LOOSE: Pose = { -- comes up again, arms hanging
	LowerTorso = body(4), UpperTorso = body(6), Head = body(-6),
	RightUpperLeg = limb(1, 34, 5), RightLowerLeg = knee(44), RightFoot = bend(-14),
	LeftUpperLeg = limb(-1, -12, 5), LeftLowerLeg = knee(30), LeftFoot = bend(-30),
	RightUpperArm = limb(1, 14, 24), RightLowerArm = bend(26), RightHand = bend(0),
	LeftUpperArm = limb(-1, -10, 28), LeftLowerArm = bend(30), LeftHand = bend(0),
}

-- The fist far back, and then right through whatever is there.
local FIST_BACK: Pose = {
	LowerTorso = body(4, -34, 0, 0, -0.35), UpperTorso = body(2, -44), Head = body(-2, 66),
	RightUpperLeg = limb(1, -24, 14), RightLowerLeg = knee(50), RightFoot = bend(-10),
	LeftUpperLeg = limb(-1, 58, 10), LeftLowerLeg = knee(56), LeftFoot = bend(0),
	RightUpperArm = limb(1, -58, 44), RightLowerArm = bend(118), RightHand = bend(10),
	LeftUpperArm = limb(-1, 84, 6, 20), LeftLowerArm = bend(16), LeftHand = bend(-30),
}
local FIST_OUT: Pose = {
	LowerTorso = body(16, 30, 0, 0, -0.45, -0.2), UpperTorso = body(16, 44), Head = body(-22, -62),
	RightUpperLeg = limb(1, -46, 10), RightLowerLeg = knee(16), RightFoot = bend(-34),
	LeftUpperLeg = limb(-1, 86, 10), LeftLowerLeg = knee(88), LeftFoot = bend(6),
	RightUpperArm = limb(1, 92, 6, 26), RightLowerArm = bend(0), RightHand = bend(0),
	LeftUpperArm = limb(-1, -52, 34), LeftLowerArm = bend(104), LeftHand = bend(10),
}

-- One foot on the hands of the clone.
local STEP: Pose = {
	LowerTorso = body(14, 0, 0, 0, -0.5), UpperTorso = body(26), Head = body(-34),
	RightUpperLeg = limb(1, 104, 6), RightLowerLeg = knee(112), RightFoot = bend(0),
	LeftUpperLeg = limb(-1, 12, 6), LeftLowerLeg = knee(40), LeftFoot = bend(-20),
	RightUpperArm = limb(1, -48, 26), RightLowerArm = bend(30), RightHand = bend(0),
	LeftUpperArm = limb(-1, -40, 30), LeftLowerArm = bend(34), LeftHand = bend(0),
}

-- Two fingers at the temple, and the other hand open. Unbothered.
local SEE: Pose = {
	LowerTorso = body(-3, 10), UpperTorso = body(-5, 8), Head = body(8, -16),
	RightUpperArm = limb(1, 74, 18, 44), RightLowerArm = bend(132), RightHand = bend(20),
	LeftUpperArm = limb(-1, 26, 34), LeftLowerArm = bend(34), LeftHand = bend(-50),
}

-- The arm whips out, and then the wire drags the player along by it.
local WHIP: Pose = {
	LowerTorso = body(-8, -24), UpperTorso = body(-12, -34), Head = body(6, 52),
	RightUpperArm = limb(1, 176, 30), RightLowerArm = bend(70), RightHand = bend(-30),
	LeftUpperArm = limb(-1, 70, 16), LeftLowerArm = bend(20), LeftHand = bend(0),
	RightUpperLeg = limb(1, -20, 8), RightLowerLeg = knee(30), RightFoot = bend(-10),
	LeftUpperLeg = limb(-1, 40, 8), LeftLowerLeg = knee(40), LeftFoot = bend(0),
}
local DRAGGED: Pose = {
	LowerTorso = body(38, 18), UpperTorso = body(14, 20), Head = body(-44, -24),
	RightUpperArm = limb(1, 150, 6), RightLowerArm = bend(2), RightHand = bend(0),
	LeftUpperArm = limb(-1, -40, 50), LeftLowerArm = bend(24), LeftHand = bend(-20),
	RightUpperLeg = limb(1, -34, 8), RightLowerLeg = knee(40), RightFoot = bend(-50),
	LeftUpperLeg = limb(-1, 20, 12), LeftLowerLeg = knee(84), LeftFoot = bend(-44),
}

-- A heel that goes up beside the head, and comes down like a hammer.
local HEEL_UP: Pose = {
	LowerTorso = body(-14, 0, -12), UpperTorso = body(-10, 0, 14), Head = body(20, 0, 6),
	RightUpperLeg = limb(1, 156, 16), RightLowerLeg = knee(4), RightFoot = bend(30),
	LeftUpperLeg = limb(-1, -8, 4), LeftLowerLeg = knee(6), LeftFoot = bend(-24),
	RightUpperArm = limb(1, -18, 76), RightLowerArm = bend(26), RightHand = bend(0),
	LeftUpperArm = limb(-1, 10, 96), LeftLowerArm = bend(30), LeftHand = bend(0),
}
local HEEL_DOWN: Pose = {
	LowerTorso = body(22, 0, 0, 0, -0.7), UpperTorso = body(34), Head = body(-30),
	RightUpperLeg = limb(1, 84, 8), RightLowerLeg = knee(70), RightFoot = bend(14),
	LeftUpperLeg = limb(-1, -30, 10), LeftLowerLeg = knee(78), LeftFoot = bend(-30),
	RightUpperArm = limb(1, -30, 58), RightLowerArm = bend(18), RightHand = bend(-30),
	LeftUpperArm = limb(-1, -30, 58), LeftLowerArm = bend(18), LeftHand = bend(-30),
}
local FLOATS_UP: Pose = { -- arms folded low, one knee up, straight as an arrow
	LowerTorso = body(-6), UpperTorso = body(-12), Head = body(14),
	RightUpperLeg = limb(1, 58, 4), RightLowerLeg = knee(92), RightFoot = bend(-40),
	LeftUpperLeg = limb(-1, -10, 3), LeftLowerLeg = knee(10), LeftFoot = bend(-58),
	RightUpperArm = limb(1, -14, 46), RightLowerArm = bend(20), RightHand = bend(-40),
	LeftUpperArm = limb(-1, -14, 46), LeftLowerArm = bend(20), LeftHand = bend(-40),
}

-- A sign with both hands, head down.
local SIGN: Pose = {
	LowerTorso = body(4, 0, 0, 0, -0.15), UpperTorso = body(12), Head = body(26),
	RightUpperArm = limb(1, 58, -2, 30), RightLowerArm = bend(96), RightHand = bend(24),
	LeftUpperArm = limb(-1, 58, -2, 30), LeftLowerArm = bend(96), LeftHand = bend(24),
	RightUpperLeg = limb(1, 14, 7), RightLowerLeg = knee(26), RightFoot = bend(12),
	LeftUpperLeg = limb(-1, 14, 7), LeftLowerLeg = knee(26), LeftFoot = bend(12),
}
-- On one knee with both palms on the ground.
local PALMS: Pose = {
	LowerTorso = body(38, 0, 0, 0, -1.05, 0.2), UpperTorso = body(36), Head = body(-40),
	RightUpperLeg = limb(1, 122, 10), RightLowerLeg = knee(112), RightFoot = bend(16),
	LeftUpperLeg = limb(-1, 28, 12), LeftLowerLeg = knee(112), LeftFoot = bend(-34),
	RightUpperArm = limb(1, 116, 14), RightLowerArm = bend(4), RightHand = bend(70),
	LeftUpperArm = limb(-1, 116, 14), LeftLowerArm = bend(4), LeftHand = bend(70),
}
-- Curled up, and then thrown open: the cloak breaks out.
local CURL: Pose = {
	LowerTorso = body(26, 0, 0, 0, -0.8), UpperTorso = body(34), Head = body(-52),
	RightUpperLeg = limb(1, 84, 14), RightLowerLeg = knee(104), RightFoot = bend(18),
	LeftUpperLeg = limb(-1, 74, 14), LeftLowerLeg = knee(100), LeftFoot = bend(20),
	RightUpperArm = limb(1, 60, 0, 34), RightLowerArm = bend(112), RightHand = bend(20),
	LeftUpperArm = limb(-1, 60, 0, 34), LeftLowerArm = bend(112), LeftHand = bend(20),
}
local ROAR: Pose = {
	LowerTorso = body(-12, 0, 0, 0, -0.5), UpperTorso = body(-34), Head = body(-36),
	RightUpperLeg = limb(1, 46, 24), RightLowerLeg = knee(64), RightFoot = bend(12),
	LeftUpperLeg = limb(-1, 20, 24), LeftLowerLeg = knee(62), LeftFoot = bend(14),
	RightUpperArm = limb(1, -36, 66), RightLowerArm = bend(46), RightHand = bend(-40),
	LeftUpperArm = limb(-1, -36, 66), LeftLowerArm = bend(46), LeftHand = bend(-40),
}

-- Comes out of the rush sideways, low, with one hand on the floor.
local SKID: Pose = {
	LowerTorso = body(20, 52, 8, 0, -1.05), UpperTorso = body(22, 16, 6), Head = body(-20, -58),
	RightUpperLeg = limb(1, 96, 24), RightLowerLeg = knee(116), RightFoot = bend(18),
	LeftUpperLeg = limb(-1, 34, 58), LeftLowerLeg = knee(12), LeftFoot = bend(-10),
	RightUpperArm = limb(1, 62, 30), RightLowerArm = bend(8), RightHand = bend(50),
	LeftUpperArm = limb(-1, -52, 78), LeftLowerArm = bend(16), LeftHand = bend(-30),
}
-- The punch pulls the whole body after it.
local FIST_THROUGH: Pose = {
	LowerTorso = body(26, 46, 0, 0, -0.7, -0.5), UpperTorso = body(24, 52), Head = body(-30, -84),
	RightUpperLeg = limb(1, -56, 14), RightLowerLeg = knee(6), RightFoot = bend(-44),
	LeftUpperLeg = limb(-1, 98, 14), LeftLowerLeg = knee(100), LeftFoot = bend(10),
	RightUpperArm = limb(1, 98, 2, 34), RightLowerArm = bend(0), RightHand = bend(0),
	LeftUpperArm = limb(-1, -78, 48), LeftLowerArm = bend(70), LeftHand = bend(10),
}
-- Arms and legs thrown wide in the air.
local STAR: Pose = {
	LowerTorso = body(-16), UpperTorso = body(-28), Head = body(-24),
	RightUpperLeg = limb(1, 4, 44), RightLowerLeg = knee(18), RightFoot = bend(-50),
	LeftUpperLeg = limb(-1, 58, 26), LeftLowerLeg = knee(100), LeftFoot = bend(-40),
	RightUpperArm = limb(1, 24, 128), RightLowerArm = bend(8), RightHand = bend(-10),
	LeftUpperArm = limb(-1, 24, 128), LeftLowerArm = bend(8), LeftHand = bend(-10),
}
-- Arms crossed before the face, and then thrown apart: the eyes open.
local CROSSED: Pose = {
	LowerTorso = body(12, 0, 0, 0, -0.3), UpperTorso = body(26), Head = body(24),
	RightUpperArm = limb(1, 104, -6, 40), RightLowerArm = bend(88), RightHand = bend(10),
	LeftUpperArm = limb(-1, 98, -6, 40), LeftLowerArm = bend(88), LeftHand = bend(10),
}
local WIDE_EYED: Pose = {
	LowerTorso = body(-8, 0, 0, 0, -0.2), UpperTorso = body(-24), Head = body(16),
	RightUpperArm = limb(1, -14, 88), RightLowerArm = bend(24), RightHand = bend(-60),
	LeftUpperArm = limb(-1, -14, 88), LeftLowerArm = bend(24), LeftHand = bend(-60),
}
-- Both fists to the chest and one knee up, for a spin that shoots into the sky.
local DRILL: Pose = {
	LowerTorso = body(-4), UpperTorso = body(-4), Head = body(-16),
	RightUpperLeg = limb(1, 12, 1), RightLowerLeg = knee(26), RightFoot = bend(-60),
	LeftUpperLeg = limb(-1, 2, 1), LeftLowerLeg = knee(8), LeftFoot = bend(-60),
	RightUpperArm = limb(1, 172, 6), RightLowerArm = bend(14), RightHand = bend(0),
	LeftUpperArm = limb(-1, 172, 6), LeftLowerArm = bend(14), LeftHand = bend(0),
}
-- Down on one knee with a fist on the floor, the other arm swept back.
local HERO: Pose = {
	LowerTorso = body(26, -16, 0, 0, -1.15), UpperTorso = body(34, -20), Head = body(-34, 30),
	RightUpperLeg = limb(1, 26, 18), RightLowerLeg = knee(116), RightFoot = bend(-30),
	LeftUpperLeg = limb(-1, 116, 22), LeftLowerLeg = knee(112), LeftFoot = bend(10),
	RightUpperArm = limb(1, 88, 10), RightLowerArm = bend(6), RightHand = bend(0),
	LeftUpperArm = limb(-1, -86, 46), LeftLowerArm = bend(8), LeftHand = bend(-20),
}
-- The roar of the fox: the chest burst open to the sky.
local GREAT_ROAR: Pose = {
	LowerTorso = body(-18, 0, 0, 0, -0.75), UpperTorso = body(-46), Head = body(-44),
	RightUpperLeg = limb(1, 58, 36), RightLowerLeg = knee(84), RightFoot = bend(14),
	LeftUpperLeg = limb(-1, 30, 36), LeftLowerLeg = knee(82), LeftFoot = bend(16),
	RightUpperArm = limb(1, -48, 84), RightLowerArm = bend(52), RightHand = bend(-60),
	LeftUpperArm = limb(-1, -48, 84), LeftLowerArm = bend(52), LeftHand = bend(-60),
}
-- On all fours like a beast, about to leap.
local BEAST: Pose = {
	LowerTorso = body(46, 0, 0, 0, -1, 0.3), UpperTorso = body(14), Head = body(-74),
	RightUpperLeg = limb(1, 116, 24), RightLowerLeg = knee(120), RightFoot = bend(24),
	LeftUpperLeg = limb(-1, 66, 26), LeftLowerLeg = knee(104), LeftFoot = bend(-24),
	RightUpperArm = limb(1, 96, 28), RightLowerArm = bend(10), RightHand = bend(60),
	LeftUpperArm = limb(-1, 112, 24), LeftLowerArm = bend(10), LeftHand = bend(60),
}
-- Both hands high above the head, before they strike the ground.
local RAISED: Pose = {
	LowerTorso = body(-14), UpperTorso = body(-28), Head = body(-18),
	RightUpperLeg = limb(1, -8, 10), RightLowerLeg = knee(16), RightFoot = bend(-24),
	LeftUpperLeg = limb(-1, 18, 10), LeftLowerLeg = knee(24), LeftFoot = bend(2),
	RightUpperArm = limb(1, 168, 4, 6), RightLowerArm = bend(26), RightHand = bend(20),
	LeftUpperArm = limb(-1, 168, 4, 6), LeftLowerArm = bend(26), LeftHand = bend(20),
}
-- Lifts the forest out of the ground.
local LIFT: Pose = {
	LowerTorso = body(-10, 0, 0, 0, -0.35), UpperTorso = body(-26), Head = body(-10),
	RightUpperLeg = limb(1, 42, 22), RightLowerLeg = knee(56), RightFoot = bend(12),
	LeftUpperLeg = limb(-1, 12, 22), LeftLowerLeg = knee(44), LeftFoot = bend(10),
	RightUpperArm = limb(1, 118, 58), RightLowerArm = bend(34), RightHand = bend(-50),
	LeftUpperArm = limb(-1, 118, 58), LeftLowerArm = bend(34), LeftHand = bend(-50),
}
-- Kneels with the head down, and then stands with open arms while the guardian rises.
local BOWED: Pose = { -- on one knee, coiled, and glaring up
	LowerTorso = body(10, 0, 0, 0, -1.1), UpperTorso = body(30, -14), Head = body(-34, 12),
	RightUpperLeg = limb(1, 12, 8), RightLowerLeg = knee(102), RightFoot = bend(-34),
	LeftUpperLeg = limb(-1, 104, 10), LeftLowerLeg = knee(98), LeftFoot = bend(0),
	RightUpperArm = limb(1, 20, 14), RightLowerArm = bend(22), RightHand = bend(0),
	LeftUpperArm = limb(-1, 58, 6, 16), LeftLowerArm = bend(60), LeftHand = bend(0),
}
local RISEN: Pose = {
	LowerTorso = body(-8), UpperTorso = body(-20), Head = body(4),
	RightUpperLeg = limb(1, 14, 12), RightLowerLeg = knee(16), RightFoot = bend(-10),
	LeftUpperLeg = limb(-1, -8, 12), LeftLowerLeg = knee(10), LeftFoot = bend(-16),
	RightUpperArm = limb(1, 8, 70), RightLowerArm = bend(26), RightHand = bend(-50),
	LeftUpperArm = limb(-1, 8, 70), LeftLowerArm = bend(26), LeftHand = bend(-50),
}
-- The guardian does what they do: one arm high, and then right through.
local COMMAND: Pose = {
	LowerTorso = body(-10, -24), UpperTorso = body(-22, -26), Head = body(8, 44),
	RightUpperLeg = limb(1, -26, 12), RightLowerLeg = knee(20), RightFoot = bend(-20),
	LeftUpperLeg = limb(-1, 40, 10), LeftLowerLeg = knee(44), LeftFoot = bend(4),
	RightUpperArm = limb(1, 186, 16), RightLowerArm = bend(20), RightHand = bend(0),
	LeftUpperArm = limb(-1, 44, 40), LeftLowerArm = bend(40), LeftHand = bend(0),
}
local STRIKE: Pose = {
	LowerTorso = body(26, 30, 0, 0, -0.6, -0.3), UpperTorso = body(30, 34), Head = body(-36, -52),
	RightUpperLeg = limb(1, -44, 12), RightLowerLeg = knee(14), RightFoot = bend(-36),
	LeftUpperLeg = limb(-1, 92, 12), LeftLowerLeg = knee(94), LeftFoot = bend(4),
	RightUpperArm = limb(1, 48, 8, 20), RightLowerArm = bend(0), RightHand = bend(0),
	LeftUpperArm = limb(-1, -60, 44), LeftLowerArm = bend(40), LeftHand = bend(0),
}

type Key = { At: number, Pose: Pose }
local RUSH: { Key } = { { At = 0, Pose = SPRINTER }, { At = 0.24, Pose = SPRINTER }, { At = 0.36, Pose = SKID }, { At = 0.62, Pose = SKID } }
local PUNCH: { Key } = { { At = 0, Pose = FIST_BACK }, { At = 0.08, Pose = FIST_BACK }, { At = 0.14, Pose = FIST_OUT }, { At = 0.24, Pose = FIST_THROUGH }, { At = 0.62, Pose = FIST_THROUGH } }
local BOOST: { Key } = { { At = 0, Pose = STEP }, { At = 0.08, Pose = STEP }, { At = 0.16, Pose = DRILL }, { At = 0.46, Pose = DRILL }, { At = 0.6, Pose = STAR }, { At = 0.95, Pose = STAR } }
local EYES: { Key } = { { At = 0, Pose = CROSSED }, { At = 0.16, Pose = CROSSED }, { At = 0.26, Pose = WIDE_EYED }, { At = 0.6, Pose = WIDE_EYED }, { At = 0.82, Pose = SEE }, { At = 1.2, Pose = SEE } }
local WIRE: { Key } = { { At = 0, Pose = WHIP }, { At = 0.06, Pose = WHIP }, { At = 0.16, Pose = DRAGGED } }
local STOMP: { Key } = { { At = 0, Pose = STEP }, { At = 0.08, Pose = HEEL_UP }, { At = 0.2, Pose = HEEL_UP }, { At = 0.27, Pose = HEEL_DOWN } }
local LAUNCH: { Key } = { { At = 0, Pose = HEEL_DOWN }, { At = 0.08, Pose = HEEL_DOWN }, { At = 0.18, Pose = DRILL }, { At = 0.6, Pose = DRILL }, { At = 0.76, Pose = STAR }, { At = 1, Pose = STAR }, { At = 1.2, Pose = FLOATS_UP } }
local EMERGE: { Key } = { { At = 0, Pose = RAISED }, { At = 0.18, Pose = RAISED }, { At = 0.28, Pose = PALMS }, { At = 0.6, Pose = PALMS }, { At = 0.8, Pose = LIFT }, { At = 1.1, Pose = LIFT } }
local BREAK_OUT: { Key } = { { At = 0, Pose = CURL }, { At = 0.16, Pose = CURL }, { At = 0.26, Pose = GREAT_ROAR }, { At = 0.8, Pose = GREAT_ROAR } }
local APPEAR: { Key } = { { At = 0, Pose = HERO }, { At = 0.3, Pose = HERO }, { At = 0.55, Pose = LOOSE } }
-- For the cutscenes. Their moments are in the Numbers of Simulation/Powers.
local FOX_SCENE: { Key } = { { At = 0, Pose = LOOSE }, { At = 0.18, Pose = CURL }, { At = 0.54, Pose = CURL }, { At = 0.64, Pose = GREAT_ROAR }, { At = 1.45, Pose = ROAR }, { At = 1.7, Pose = BEAST }, { At = 2.3, Pose = BEAST } }
local FOREST_SCENE: { Key } = { { At = 0, Pose = SIGN }, { At = 0.3, Pose = SIGN }, { At = 0.44, Pose = RAISED }, { At = 0.54, Pose = RAISED }, { At = 0.62, Pose = PALMS }, { At = 1.05, Pose = PALMS }, { At = 1.3, Pose = LIFT }, { At = 2, Pose = LIFT }, { At = 2.4, Pose = LOOSE } }
-- Low, coiled, one hand in front and the other pulled back: ready to strike.
local ON_GUARD: Pose = {
	LowerTorso = body(14, -26, 0, 0, -0.45), UpperTorso = body(16, -24), Head = body(-22, 46),
	RightUpperLeg = limb(1, -26, 20), RightLowerLeg = knee(54), RightFoot = bend(-22),
	LeftUpperLeg = limb(-1, 74, 18), LeftLowerLeg = knee(82), LeftFoot = bend(6),
	RightUpperArm = limb(1, -46, 44), RightLowerArm = bend(112), RightHand = bend(-24),
	LeftUpperArm = limb(-1, 82, 10, 14), LeftLowerArm = bend(52), LeftHand = bend(-46),
}
local SLAMMED: Pose = {
	LowerTorso = body(40, 0, 0, 0, -0.8, -0.2), UpperTorso = body(46), Head = body(-52),
	RightUpperLeg = limb(1, 96, 16), RightLowerLeg = knee(108), RightFoot = bend(10),
	LeftUpperLeg = limb(-1, -36, 14), LeftLowerLeg = knee(40), LeftFoot = bend(-40),
	RightUpperArm = limb(1, 58, 8, 14), RightLowerArm = bend(4), RightHand = bend(20),
	LeftUpperArm = limb(-1, 58, 8, 14), LeftLowerArm = bend(4), LeftHand = bend(20),
}

-- The same pose with left and right swapped.
local function mirror(pose: Pose): Pose
	local result: Pose = {}
	for name, place in pose do
		local x, y, z, a, b, c, d, e, f, g, h, i = place:GetComponents()
		local other = if name:sub(1, 5) == "Right" then "Left" .. name:sub(6) elseif name:sub(1, 4) == "Left" then "Right" .. name:sub(5) else name
		result[other] = CFrame.new(-x, y, z, a, -b, -c, -d, e, f, -g, h, i)
	end
	return result
end

local GUARDIAN_SCENE: { Key } = { { At = 0, Pose = BOWED }, { At = 0.6, Pose = BOWED }, { At = 0.8, Pose = RISEN }, { At = 1.6, Pose = RISEN }, { At = 1.95, Pose = ON_GUARD }, { At = 2.1, Pose = ON_GUARD }, { At = 2.5, Pose = COMMAND }, { At = 2.7, Pose = COMMAND }, { At = 2.9, Pose = STRIKE }, { At = 3.45, Pose = STRIKE }, { At = 4, Pose = ON_GUARD }, { At = 4.4, Pose = ON_GUARD } }
-- What they do during each hit of the guardian.
local function getHits(back: Pose, through: Pose): { Key }
	return { { At = 0, Pose = ON_GUARD }, { At = 0.55, Pose = back }, { At = 0.95, Pose = back }, { At = 1.16, Pose = through }, { At = 1.62, Pose = through }, { At = PowerGuardian.Beat, Pose = ON_GUARD } }
end
local HITS = { Right = getHits(FIST_BACK, FIST_OUT), Left = getHits(mirror(FIST_BACK), mirror(FIST_OUT)), Slam = getHits(RAISED, SLAMMED) }

-- spin: how they turn as a whole at a moment.
local function add(name: string, time: number, fadeIn: number, fadeOut: number, keys: { Key }, spin: ((number) -> CFrame)?)
	PlayerMoves.add(name, {
		Time = time,
		FadeIn = fadeIn,
		FadeOut = fadeOut,
		Look = function(now)
			return { Pose = getPose(keys, now), Spin = if spin then spin(now) else nil }
		end,
	})
end
local FULL = 2 * math.pi

add("RescueRush", 0.74, 0.03, 0.2, RUSH)
-- A whole turn into the punch.
add("ChakraPunch", 0.86, 0.03, 0.26, PUNCH, function(now)
	return CFrame.Angles(0, FULL * smooth(now / 0.15), 0)
end)
-- Three turns around their own length, and then wide open.
add("CloneBoost", 1.05, 0.03, 0.3, BOOST, function(now)
	return CFrame.Angles(0, -3 * FULL * smooth((now - 0.08) / 0.5), 0)
end)
add("ByakuganFocus", 1.3, 0.06, 0.3, EYES)
-- The wire swings them around it once.
add("WireShuriken", 1.2, 0.03, 0.16, WIRE, function(now)
	return CFrame.Angles(0, 0, FULL * smooth((now - 0.12) / 0.34))
end)
-- A somersault, and the heel comes down with it.
add("HeavenlyStomp", 1.6, 0.03, 0.06, STOMP, function(now)
	return CFrame.Angles(-FULL * smooth(now / 0.2), 0, 0)
end)
add("StompLaunch", 1.5, 0.02, 0.3, LAUNCH, function(now)
	return CFrame.Angles(0, -4 * FULL * smooth((now - 0.1) / 0.62), 0)
end)
add("DeepForest", 1.3, 0.05, 0.28, EMERGE)
add("NineTailsRampage", 0.95, 0.05, 0.26, BREAK_OUT)
add("CrowsBack", 0.75, 0.01, 0.26, APPEAR)
add("NineTailsRampageScene", 2.3, 0.08, 0.2, FOX_SCENE)
add("DeepForestScene", 2.45, 0.08, 0.28, FOREST_SCENE)
add("PerfectSusanooScene", 4.4, 0.12, 0.3, GUARDIAN_SCENE)
-- In the heart of the guardian: they fight in the air, and it does the same.
PlayerMoves.add("PerfectSusanoo", {
	Time = 60, -- until PlayerAnimator stops it
	FadeIn = 0.25,
	FadeOut = 0.35,
	Look = function(now)
		local flying = now - 0.25 -- as in PowerEffects
		local strike, isLeft, count = PowerGuardian.getStrike(flying)
		local keys = if strike.Kind == "Slam" then HITS.Slam elseif isLeft then HITS.Left else HITS.Right
		return {
			Pose = getPose(keys, math.max(flying - count * PowerGuardian.Beat, 0)),
			Spin = CFrame.Angles(math.rad(3) * math.sin(now * 2.2), math.rad(4) * math.sin(now * 1.7), 0),
		}
	end,
})

return true
