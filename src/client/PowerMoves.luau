--!strict
-- For show only: the poses of the ten hero abilities of Shared/Simulation/Powers. It adds them to PlayerMoves,
-- which explains how a move works. PlayerAnimator starts them. PowerEffects adds the light, smoke and giants.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Numbers = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Simulation"):WaitForChild("Powers"):WaitForChild("Numbers"))
local PlayerMoves = require(script.Parent:WaitForChild("PlayerMoves"))
local PoseFlow = require(script.Parent:WaitForChild("PoseFlow"))
local PowerGuardian = require(script.Parent:WaitForChild("PowerGuardian"))
local R15Pose = require(script.Parent:WaitForChild("R15Pose"))

local limb, body, bend, knee = R15Pose.limb, R15Pose.body, R15Pose.bend, R15Pose.knee
local smooth = R15Pose.smooth
local mix = math.lerp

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

-- The same pose with some parts in another place.
local function with(pose: Pose, changes: Pose): Pose
	local result = table.clone(pose)
	for name, place in changes do
		result[name] = place
	end
	return result
end
-- The same pose, with the chest and head turned further.
local function twist(pose: Pose, turn: number, tip: number): Pose
	return with(pose, {
		LowerTorso = pose.LowerTorso * body(tip * 0.3, turn * 0.4),
		UpperTorso = pose.UpperTorso * body(tip, turn * 0.6),
		Head = pose.Head * body(-tip * 0.5, turn * 0.7),
	})
end

local ROAR_LEFT, ROAR_RIGHT = twist(GREAT_ROAR, 26, 6), twist(GREAT_ROAR, -24, -4)
local DRAGGED_ON = with(DRAGGED, { -- the legs swim after them
	LowerTorso = body(32, 6, 6), LeftUpperArm = limb(-1, -20, 74),
	RightUpperLeg = limb(1, 22, 12), RightLowerLeg = knee(82), RightFoot = bend(-44),
	LeftUpperLeg = limb(-1, -36, 8), LeftLowerLeg = knee(34), LeftFoot = bend(-50),
})
local HEEL_DIVE = with(HEEL_DOWN, { -- falls behind the heel, with the arms torn up by the wind
	UpperTorso = body(20), Head = body(-22),
	RightUpperArm = limb(1, -52, 96), RightLowerArm = bend(30), LeftUpperArm = limb(-1, -44, 104), LeftLowerArm = bend(26),
	RightUpperLeg = limb(1, 96, 8), RightLowerLeg = knee(48),
})
local SIGN_ON = with(SIGN, { -- the hands change their sign
	UpperTorso = body(16, 8), RightUpperArm = limb(1, 74, -4, 34), RightLowerArm = bend(76), RightHand = bend(-10),
	LeftUpperArm = limb(-1, 50, 0, 32), LeftLowerArm = bend(110), LeftHand = bend(40),
})
local LIFT_HIGH = with(LIFT, { -- up on the toes, with the whole forest above the head
	LowerTorso = body(-14, 0, 0, 0, -0.05), UpperTorso = body(-34), Head = body(-22),
	RightUpperArm = limb(1, 156, 36), RightLowerArm = bend(14), RightHand = bend(-70),
	LeftUpperArm = limb(-1, 156, 36), LeftLowerArm = bend(14), LeftHand = bend(-70),
	RightUpperLeg = limb(1, 26, 20), RightLowerLeg = knee(34), RightFoot = bend(-14),
	LeftUpperLeg = limb(-1, 0, 20), LeftLowerLeg = knee(24), LeftFoot = bend(-18),
})
local BEAST_LOW = with(BEAST, { -- the weight goes back, before the leap
	LowerTorso = body(40, 0, 0, 0, -1.2, 0.7), UpperTorso = body(20), RightUpperArm = limb(1, 124, 26), LeftUpperArm = limb(-1, 134, 22),
})
local STRIKE_ON = twist(STRIKE, 24, 14)
-- An uppercut: from far below, up, and on until both fists are over the head.
local DIP: Pose = {
	LowerTorso = body(32, -34, -10, 0, -0.9), UpperTorso = body(30, -36), Head = body(-46, 60),
	RightUpperLeg = limb(1, 30, 16), RightLowerLeg = knee(96), RightFoot = bend(-24),
	LeftUpperLeg = limb(-1, 104, 16), LeftLowerLeg = knee(104), LeftFoot = bend(8),
	RightUpperArm = limb(1, -40, 24), RightLowerArm = bend(60), RightHand = bend(10),
	LeftUpperArm = limb(-1, 94, 8, 18), LeftLowerArm = bend(80), LeftHand = bend(-20),
}
local UPPER: Pose = {
	LowerTorso = body(-6, 22, 6, 0, -0.1), UpperTorso = body(-12, 32), Head = body(-4, -44),
	RightUpperLeg = limb(1, -34, 10), RightLowerLeg = knee(14), RightFoot = bend(-46),
	LeftUpperLeg = limb(-1, 88, 10), LeftLowerLeg = knee(100), LeftFoot = bend(-16),
	RightUpperArm = limb(1, 142, 4, 14), RightLowerArm = bend(30), RightHand = bend(0),
	LeftUpperArm = limb(-1, -40, 36), LeftLowerArm = bend(96), LeftHand = bend(10),
}
local UPPER_ON: Pose = {
	LowerTorso = body(-20, 10, 4), UpperTorso = body(-30, 14), Head = body(-6, -18),
	RightUpperLeg = limb(1, -40, 10), RightLowerLeg = knee(40), RightFoot = bend(-56),
	LeftUpperLeg = limb(-1, 50, 10), LeftLowerLeg = knee(92), LeftFoot = bend(-34),
	RightUpperArm = limb(1, 184, 10), RightLowerArm = bend(12), RightHand = bend(0),
	LeftUpperArm = limb(-1, 96, 40), LeftLowerArm = bend(70), LeftHand = bend(10),
}
local SLAMMED_ON = with(SLAMMED, { -- follows the fists all the way down, and tears them apart
	LowerTorso = body(52, -10, 0, 0, -0.95, -0.1), UpperTorso = body(54, -8), Head = body(-60, 10),
	RightUpperArm = limb(1, 10, 40), RightLowerArm = bend(30), LeftUpperArm = limb(-1, 34, 34), LeftLowerArm = bend(26),
})
local OPENED = with(DIP, { -- both arms on their way round, from the uppercut to over the head
	LowerTorso = body(16, 8, 4, 0, -0.5), UpperTorso = body(4, 10), Head = body(-22, -12),
	RightUpperArm = limb(1, -30, 98), RightLowerArm = bend(18), LeftUpperArm = limb(-1, -36, 84), LeftLowerArm = bend(24),
})

-- A real backflip: the arms go up, swing down and back with a deep squat, and pull the body up. The knees come to the
-- chest, the body opens, and the legs take the landing. Then the fist goes into the ground with everything behind it.
local ARMS_UP: Pose = {
	LowerTorso = body(-4, 0, 0, 0, 0.02), UpperTorso = body(-14), Head = body(-10),
	RightUpperLeg = limb(1, 2, 6), RightLowerLeg = knee(8), RightFoot = bend(2),
	LeftUpperLeg = limb(-1, 2, 6), LeftLowerLeg = knee(8), LeftFoot = bend(2),
	RightUpperArm = limb(1, 158, 12), RightLowerArm = bend(16), RightHand = bend(-8),
	LeftUpperArm = limb(-1, 158, 12), LeftLowerArm = bend(16), LeftHand = bend(-8),
}
local LOAD: Pose = {
	LowerTorso = body(36, 0, 0, 0, -0.85, 0.3), UpperTorso = body(24), Head = body(-36),
	RightUpperLeg = limb(1, 98, 9), RightLowerLeg = knee(98), RightFoot = bend(36),
	LeftUpperLeg = limb(-1, 98, 9), LeftLowerLeg = knee(98), LeftFoot = bend(36),
	RightUpperArm = limb(1, -58, 16), RightLowerArm = bend(8), RightHand = bend(-24),
	LeftUpperArm = limb(-1, -58, 16), LeftLowerArm = bend(8), LeftHand = bend(-24),
}
local EXTEND: Pose = { -- on the toes, as long as the body gets
	LowerTorso = body(-10, 0, 0, 0, 0.22), UpperTorso = body(-18), Head = body(-6),
	RightUpperLeg = limb(1, -12, 4), RightLowerLeg = knee(5), RightFoot = bend(-40),
	LeftUpperLeg = limb(-1, -12, 4), LeftLowerLeg = knee(5), LeftFoot = bend(-40),
	RightUpperArm = limb(1, 172, 7), RightLowerArm = bend(6), RightHand = bend(-10),
	LeftUpperArm = limb(-1, 172, 7), LeftLowerArm = bend(6), LeftHand = bend(-10),
}
local KNEES_UP: Pose = {
	LowerTorso = body(6), UpperTorso = body(8), Head = body(-16),
	RightUpperLeg = limb(1, 74, 6), RightLowerLeg = knee(66), RightFoot = bend(-36),
	LeftUpperLeg = limb(-1, 74, 6), LeftLowerLeg = knee(66), LeftFoot = bend(-36),
	RightUpperArm = limb(1, 126, 12), RightLowerArm = bend(22), RightHand = bend(0),
	LeftUpperArm = limb(-1, 126, 12), LeftLowerArm = bend(22), LeftHand = bend(0),
}
local TUCKED: Pose = { -- the hands hold the shins
	LowerTorso = body(18), UpperTorso = body(36), Head = body(4),
	RightUpperLeg = limb(1, 126, 13), RightLowerLeg = knee(136), RightFoot = bend(-30),
	LeftUpperLeg = limb(-1, 126, 13), LeftLowerLeg = knee(136), LeftFoot = bend(-30),
	RightUpperArm = limb(1, 62, 16), RightLowerArm = bend(48), RightHand = bend(18),
	LeftUpperArm = limb(-1, 62, 16), LeftLowerArm = bend(48), LeftHand = bend(18),
}
local REACH_DOWN: Pose = { -- opens, looks for the ground, and reaches for it
	LowerTorso = body(6), UpperTorso = body(14), Head = body(18),
	RightUpperLeg = limb(1, 58, 9), RightLowerLeg = knee(40), RightFoot = bend(4),
	LeftUpperLeg = limb(-1, 54, 9), LeftLowerLeg = knee(36), LeftFoot = bend(4),
	RightUpperArm = limb(1, 48, 58), RightLowerArm = bend(24), RightHand = bend(-14),
	LeftUpperArm = limb(-1, 48, 58), LeftLowerArm = bend(24), LeftHand = bend(-14),
}
local TOUCH: Pose = {
	LowerTorso = body(16, 0, 0, 0, -0.2), UpperTorso = body(16), Head = body(-4),
	RightUpperLeg = limb(1, 50, 12), RightLowerLeg = knee(50), RightFoot = bend(16),
	LeftUpperLeg = limb(-1, 50, 12), LeftLowerLeg = knee(50), LeftFoot = bend(16),
	RightUpperArm = limb(1, 66, 46), RightLowerArm = bend(20), RightHand = bend(-20),
	LeftUpperArm = limb(-1, 66, 46), LeftLowerArm = bend(20), LeftHand = bend(-20),
}
local ABSORB: Pose = { -- the knees give, and the right side already winds up
	LowerTorso = body(32, -14, 0, 0, -1, 0.1), UpperTorso = body(26, -18), Head = body(-34, 28),
	RightUpperLeg = limb(1, 92, 17), RightLowerLeg = knee(108), RightFoot = bend(44),
	LeftUpperLeg = limb(-1, 108, 17), LeftLowerLeg = knee(104), LeftFoot = bend(28),
	RightUpperArm = limb(1, -34, 40), RightLowerArm = bend(56), RightHand = bend(0),
	LeftUpperArm = limb(-1, 84, 12, 12), LeftLowerArm = bend(26), LeftHand = bend(-24),
}
local COCKED: Pose = { -- comes up over the ground, with the fist far behind the head
	LowerTorso = body(4, -30, -4, 0, -0.35), UpperTorso = body(-12, -40, -8), Head = body(6, 58),
	RightUpperLeg = limb(1, -2, 14), RightLowerLeg = knee(44), RightFoot = bend(24),
	LeftUpperLeg = limb(-1, 58, 14), LeftLowerLeg = knee(56), LeftFoot = bend(2),
	RightUpperArm = limb(1, 138, 42), RightLowerArm = bend(96), RightHand = bend(0),
	LeftUpperArm = limb(-1, 92, 6, 16), LeftLowerArm = bend(10), LeftHand = bend(-30),
}
local FIST_DOWN: Pose = { -- on one knee, the whole body behind the fist
	LowerTorso = body(36, 16, 0, 0, -1.05), UpperTorso = body(38, 26, 8), Head = body(-18, -34),
	RightUpperLeg = limb(1, 26, 14), RightLowerLeg = knee(85), RightFoot = bend(-4),
	LeftUpperLeg = limb(-1, 126, 20), LeftLowerLeg = knee(104), LeftFoot = bend(14),
	RightUpperArm = limb(1, 96, 2), RightLowerArm = bend(3), RightHand = bend(0),
	LeftUpperArm = limb(-1, -48, 58), LeftLowerArm = bend(30), LeftHand = bend(0),
}
local FIST_DEEP = with(FIST_DOWN, { -- and the shock goes through the shoulders
	UpperTorso = body(46, 32, 11), Head = body(10, -30),
	RightUpperArm = limb(1, 88, 6), RightLowerArm = bend(38), LeftUpperArm = limb(-1, -72, 56),
})
local FIST_LOOK = with(FIST_DOWN, { -- looks up at the forest, the fist still in the crater
	UpperTorso = body(35, 20, 6), Head = body(-58, -24),
	RightUpperArm = limb(1, 90, 4), RightLowerArm = bend(6), LeftUpperArm = limb(-1, -40, 60), LeftLowerArm = bend(44),
})

type Key = PoseFlow.Key
-- PoseFlow runs a curve through these. The same pose twice doesn't stop: there the body coils deeper, or follows through.
local RUSH: { Key } = { { At = 0, Pose = SPRINTER }, { At = 0.26, Pose = SPRINTER }, { At = 0.42, Pose = SKID }, { At = 0.56, Pose = SKID }, { At = 0.92, Pose = LOOSE } }
local PUNCH: { Key } = { { At = 0, Pose = FIST_BACK }, { At = 0.08, Pose = FIST_BACK }, { At = 0.15, Pose = FIST_OUT }, { At = 0.27, Pose = FIST_THROUGH }, { At = 0.5, Pose = FIST_THROUGH }, { At = 1, Pose = ON_GUARD } }
local BOOST: { Key } = { { At = 0, Pose = STEP }, { At = 0.08, Pose = STEP }, { At = 0.18, Pose = DRILL }, { At = 0.42, Pose = DRILL }, { At = 0.62, Pose = STAR }, { At = 0.82, Pose = STAR }, { At = 1.25, Pose = FLOATS_UP } }
local EYES: { Key } = { { At = 0, Pose = CROSSED }, { At = 0.16, Pose = CROSSED }, { At = 0.27, Pose = WIDE_EYED }, { At = 0.54, Pose = WIDE_EYED }, { At = 0.84, Pose = SEE }, { At = 1.5, Pose = SEE } }
local WIRE: { Key } = { { At = 0, Pose = WHIP }, { At = 0.06, Pose = WHIP }, { At = 0.18, Pose = DRAGGED }, { At = 0.46, Pose = DRAGGED_ON }, { At = 0.8, Pose = DRAGGED }, { At = 1.2, Pose = DRAGGED_ON } }
local STOMP: { Key } = { { At = 0, Pose = STEP }, { At = 0.09, Pose = HEEL_UP }, { At = 0.2, Pose = HEEL_UP }, { At = 0.28, Pose = HEEL_DOWN }, { At = 0.62, Pose = HEEL_DIVE }, { At = 1.05, Pose = HEEL_DOWN }, { At = 1.6, Pose = HEEL_DIVE } }
local LAUNCH: { Key } = { { At = 0, Pose = HEEL_DOWN }, { At = 0.08, Pose = HEEL_DOWN }, { At = 0.2, Pose = DRILL }, { At = 0.54, Pose = DRILL }, { At = 0.76, Pose = STAR }, { At = 0.94, Pose = STAR }, { At = 1.3, Pose = FLOATS_UP }, { At = 1.7, Pose = FLOATS_UP } }
local BREAK_OUT: { Key } = { { At = 0, Pose = CURL }, { At = 0.16, Pose = CURL }, { At = 0.27, Pose = GREAT_ROAR }, { At = 0.5, Pose = ROAR_LEFT }, { At = 0.76, Pose = ROAR_RIGHT }, { At = 1.05, Pose = SPRINTER } }
local APPEAR: { Key } = { { At = 0, Pose = HERO }, { At = 0.22, Pose = HERO }, { At = 0.55, Pose = ON_GUARD }, { At = 1, Pose = LOOSE } }
-- A sign, curled up around it, and then burst apart into crows.
local VANISH: { Key } = { { At = 0, Pose = SIGN }, { At = 0.14, Pose = CURL }, { At = 0.32, Pose = STAR }, { At = 0.7, Pose = CURL } }
-- For the cutscenes. Their moments are in the Numbers of Simulation/Powers.
local FOX_SCENE: { Key } = {
	{ At = 0, Pose = LOOSE }, { At = 0.2, Pose = CURL }, { At = 0.54, Pose = CURL }, { At = 0.65, Pose = GREAT_ROAR }, { At = 0.92, Pose = ROAR_LEFT }, { At = 1.22, Pose = ROAR_RIGHT },
	{ At = 1.46, Pose = ROAR }, { At = 1.72, Pose = BEAST }, { At = 2.02, Pose = BEAST_LOW }, { At = 2.4, Pose = SPRINTER },
}
-- The flip and the fist of Deep Forest Emergence. begins is what comes before it, and ends what comes after.
type Flip = { Leaves: number, Lands: number, High: number, Fist: number }
local function getForest(flip: Flip, begins: { Key }, ends: { Key }): { Key }
	local leaves, air, fist = flip.Leaves, flip.Lands - flip.Leaves, flip.Fist
	local keys = table.clone(begins)
	for _, key in {
		{ At = leaves - 0.22 * air, Pose = LOAD }, { At = leaves - 0.12 * air, Pose = LOAD }, { At = leaves + 0.02 * air, Pose = EXTEND },
		{ At = leaves + 0.2 * air, Pose = KNEES_UP }, { At = leaves + 0.38 * air, Pose = TUCKED }, { At = leaves + 0.64 * air, Pose = TUCKED },
		{ At = leaves + 0.85 * air, Pose = REACH_DOWN }, { At = flip.Lands, Pose = TOUCH }, { At = mix(flip.Lands, fist, 0.36), Pose = ABSORB },
		{ At = mix(flip.Lands, fist, 0.66), Pose = COCKED }, { At = fist - 0.02, Pose = FIST_DOWN }, { At = fist + 0.12, Pose = FIST_DEEP }, { At = fist + 0.5, Pose = FIST_LOOK },
	} :: { Key } do
		table.insert(keys, key)
	end
	for _, key in ends do
		table.insert(keys, { At = fist + key.At, Pose = key.Pose })
	end
	return keys
end
local FOREST_SCENE = getForest(Numbers.Flips.Scene, { { At = 0, Pose = SIGN }, { At = 0.2, Pose = SIGN_ON }, { At = 0.48, Pose = ARMS_UP } }, { { At = 1, Pose = LIFT }, { At = 1.35, Pose = LIFT_HIGH }, { At = 2, Pose = LOOSE } })
local EMERGE = getForest(Numbers.Flips.Plain, { { At = 0, Pose = with(ARMS_UP, { RightUpperArm = limb(1, 78, 16), LeftUpperArm = limb(-1, 78, 16) }) } }, { { At = 0.8, Pose = ON_GUARD }, { At = 1.2, Pose = LOOSE } })

-- How far round a backflip is, from 0 to 1 of the time in the air. A long body turns slowly, and a tucked one fast.
local ROUND_AT: { number } = { 0 }
do
	local STEPS, sum = 48, 0
	for step = 1, STEPS do
		local u = (step - 0.5) / STEPS
		sum += 0.42 + 0.58 * smooth((u - 0.06) / 0.3) * (1 - smooth((u - 0.66) / 0.26))
		ROUND_AT[step + 1] = sum
	end
	for index, value in ROUND_AT do
		ROUND_AT[index] = value / sum
	end
end
local FROM, TO = math.rad(9), math.rad(344) -- leans back as it leaves, and lands with the chest still forward
local function getFlip(flip: Flip, now: number): (CFrame, number)
	local air = (now - flip.Leaves) / (flip.Lands - flip.Leaves)
	local u = math.clamp(air, 0, 1)
	local at = u * (#ROUND_AT - 1)
	local index = math.min(math.floor(at) + 1, #ROUND_AT - 1)
	local turn = mix(FROM, TO, mix(ROUND_AT[index], ROUND_AT[index + 1], at - index + 1))
	if air < 0 then
		turn = FROM * smooth((now - flip.Leaves + 0.16) / 0.16)
	elseif air > 1 then
		turn = mix(TO, 2 * math.pi, smooth((now - flip.Lands) / 0.26))
	end
	-- It drifts back a little, and the punch brings him forward again.
	local back = 1.1 * smooth(air) * (1 - smooth((now - mix(flip.Lands, flip.Fist, 0.5)) / (0.5 * (flip.Fist - flip.Lands))))
	return CFrame.new(0, flip.High * 4 * u * (1 - u), back) * CFrame.Angles(turn, 0, 0), smooth((now - flip.Leaves + 0.04) / 0.08) * (1 - smooth((now - flip.Lands + 0.04) / 0.08))
end
local GUARDIAN_SCENE: { Key } = {
	{ At = 0, Pose = BOWED }, { At = 0.56, Pose = BOWED }, { At = 0.84, Pose = RISEN }, { At = 1.3, Pose = twist(RISEN, 22, -8) }, { At = 1.8, Pose = ON_GUARD }, { At = 2.56, Pose = COMMAND },
	{ At = 2.7, Pose = COMMAND }, { At = 2.9, Pose = STRIKE }, { At = 3.3, Pose = STRIKE_ON }, { At = 4.1, Pose = ON_GUARD }, { At = 5, Pose = FIST_BACK },
}
-- The same chain of hits as the guardian, at the same moments: one flows into the next.
local CHAIN: { Key } = {}
do
	local HITS: { [string]: { Pose } } = { Claw = { FIST_BACK, FIST_OUT, FIST_THROUGH }, Rise = { DIP, UPPER, UPPER_ON }, Slam = { OPENED, RAISED, SLAMMED, SLAMMED_ON } }
	local moments, slam = { PowerGuardian.Winds, PowerGuardian.Lands, PowerGuardian.Passes }, { PowerGuardian.Opens, PowerGuardian.Opened, PowerGuardian.Lands, PowerGuardian.Passes }
	for number, hit in PowerGuardian.Chain do
		for index, pose in HITS[hit.Kind] do
			table.insert(CHAIN, { At = (number - 1) * PowerGuardian.Beat + (if hit.Kind == "Slam" then slam else moments)[index], Pose = if hit.IsLeft then R15Pose.mirror(pose) else pose })
		end
	end
end
local ROUND = PowerGuardian.Beat * #PowerGuardian.Chain

-- spin: how they turn as a whole at a moment.
local function add(name: string, time: number, fadeIn: number, fadeOut: number, keys: { Key }, spin: ((number) -> CFrame)?, hands: number?)
	PlayerMoves.add(name, {
		Time = time,
		FadeIn = fadeIn,
		FadeOut = fadeOut,
		Hands = hands,
		Look = function(now)
			local pose = PoseFlow.get(keys, now)
			PoseFlow.liven(pose, now, 0.7)
			return { Pose = pose, Spin = if spin then spin(now) else nil }
		end,
	})
end
local FULL = 2 * math.pi

add("RescueRush", 0.92, 0.06, 0.36, RUSH)
-- A whole turn into the punch.
add("ChakraPunch", 1, 0.06, 0.4, PUNCH, function(now)
	return CFrame.Angles(0, FULL * smooth(now / 0.19), 0)
end, 1)
-- Three turns around their own length, and then wide open.
add("CloneBoost", 1.25, 0.06, 0.4, BOOST, function(now)
	return CFrame.Angles(0, -3 * FULL * smooth((now - 0.08) / 0.5), 0)
end)
add("ByakuganFocus", 1.5, 0.08, 0.45, EYES)
-- The wire swings them around it once.
add("WireShuriken", 1.2, 0.06, 0.26, WIRE, function(now)
	return CFrame.Angles(0, 0, FULL * smooth((now - 0.12) / 0.34))
end)
-- A somersault, and the heel comes down with it.
add("HeavenlyStomp", 1.6, 0.06, 0.1, STOMP, function(now)
	return CFrame.Angles(-FULL * smooth(now / 0.2), 0, 0)
end)
add("StompLaunch", 1.7, 0.04, 0.45, LAUNCH, function(now)
	return CFrame.Angles(0, -4 * FULL * smooth((now - 0.1) / 0.62), 0)
end)
for name, flip in { DeepForest = Numbers.Flips.Plain, DeepForestScene = Numbers.Flips.Scene } :: { [string]: Flip } do
	local isScene = name == "DeepForestScene"
	local keys = if isScene then FOREST_SCENE else EMERGE
	PlayerMoves.add(name, {
		Time = flip.Fist + (if isScene then 2 else 1.1),
		FadeIn = if isScene then 0.12 else 0.08,
		FadeOut = 0.45,
		Hands = 1, -- the fist
		Look = function(now)
			local spin, floats = getFlip(flip, now)
			local pose = PoseFlow.get(keys, now)
			PoseFlow.liven(pose, now, 0.4)
			return { Pose = pose, Spin = spin, Floats = floats }
		end,
	})
end
add("NineTailsRampage", 1.05, 0.08, 0.3, BREAK_OUT)
add("CrowSubstitution", 0.75, 0.05, 0.12, VANISH)
add("CrowsBack", 0.95, 0.01, 0.4, APPEAR)
add("NineTailsRampageScene", 2.4, 0.12, 0.28, FOX_SCENE)
add("PerfectSusanooScene", 4.7, 0.14, 0.5, GUARDIAN_SCENE)
-- In the heart of the guardian: they fight in the air, and it does the same.
PlayerMoves.add("PerfectSusanoo", {
	Time = 60, -- until PlayerAnimator stops it
	FadeIn = 0.45,
	FadeOut = 0.45,
	Look = function(now)
		local pose = PoseFlow.get(CHAIN, now - 0.25, 0.09, ROUND) -- 0.25 as in PowerEffects
		PoseFlow.liven(pose, now, 0.6)
		return { Pose = pose, Spin = CFrame.Angles(math.rad(3) * math.sin(now * 2.2), math.rad(4) * math.sin(now * 1.7), 0) }
	end,
})

return true
