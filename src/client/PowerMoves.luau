--!strict
-- For show only: the poses of the ten hero abilities of Shared/Simulation/Powers. It adds them to PlayerMoves,
-- which explains how a move works. PlayerAnimator starts them. PowerEffects adds the light, smoke and giants.

local PlayerMoves = require(script.Parent:WaitForChild("PlayerMoves"))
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

-- One foot on the hands of the clone, then stretched to the sky with a fist.
local STEP: Pose = {
	LowerTorso = body(14, 0, 0, 0, -0.5), UpperTorso = body(26), Head = body(-34),
	RightUpperLeg = limb(1, 104, 6), RightLowerLeg = knee(112), RightFoot = bend(0),
	LeftUpperLeg = limb(-1, 12, 6), LeftLowerLeg = knee(40), LeftFoot = bend(-20),
	RightUpperArm = limb(1, -48, 26), RightLowerArm = bend(30), RightHand = bend(0),
	LeftUpperArm = limb(-1, -40, 30), LeftLowerArm = bend(34), LeftHand = bend(0),
}
local SKYWARD: Pose = {
	LowerTorso = body(-10, 14), UpperTorso = body(-16, 12), Head = body(-22, -14),
	RightUpperLeg = limb(1, -16, 4), RightLowerLeg = knee(12), RightFoot = bend(-56),
	LeftUpperLeg = limb(-1, 74, 6), LeftLowerLeg = knee(104), LeftFoot = bend(-30),
	RightUpperArm = limb(1, 172, 4), RightLowerArm = bend(6), RightHand = bend(0),
	LeftUpperArm = limb(-1, -26, 40), LeftLowerArm = bend(62), LeftHand = bend(0),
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
	LowerTorso = body(26, 0, 0, 0, -0.8), UpperTorso = body(40), Head = body(30),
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

type Key = { At: number, Pose: Pose }
local RUSH: { Key } = { { At = 0, Pose = SPRINTER }, { At = 0.26, Pose = SPRINTER }, { At = 0.42, Pose = LOOSE } }
local PUNCH: { Key } = { { At = 0, Pose = FIST_BACK }, { At = 0.09, Pose = FIST_BACK }, { At = 0.16, Pose = FIST_OUT }, { At = 0.5, Pose = FIST_OUT } }
local BOOST: { Key } = { { At = 0, Pose = STEP }, { At = 0.08, Pose = STEP }, { At = 0.2, Pose = SKYWARD }, { At = 0.55, Pose = SKYWARD } }
local WIRE: { Key } = { { At = 0, Pose = WHIP }, { At = 0.05, Pose = WHIP }, { At = 0.15, Pose = DRAGGED } }
local STOMP: { Key } = { { At = 0, Pose = SIGN }, { At = 0.14, Pose = HEEL_UP }, { At = 0.2, Pose = HEEL_UP }, { At = 0.3, Pose = HEEL_DOWN } }
local LAUNCH: { Key } = { { At = 0, Pose = HEEL_DOWN }, { At = 0.1, Pose = HEEL_DOWN }, { At = 0.32, Pose = FLOATS_UP }, { At = 0.95, Pose = FLOATS_UP } }
local EMERGE: { Key } = { { At = 0, Pose = SIGN }, { At = 0.2, Pose = SIGN }, { At = 0.32, Pose = PALMS }, { At = 0.8, Pose = PALMS } }
local BREAK_OUT: { Key } = { { At = 0, Pose = CURL }, { At = 0.18, Pose = CURL }, { At = 0.3, Pose = ROAR }, { At = 0.7, Pose = ROAR } }
local APPEAR: { Key } = { { At = 0, Pose = PALMS }, { At = 0.16, Pose = PALMS }, { At = 0.42, Pose = LOOSE } }

local function add(name: string, time: number, fadeIn: number, fadeOut: number, keys: { Key })
	PlayerMoves.add(name, {
		Time = time,
		FadeIn = fadeIn,
		FadeOut = fadeOut,
		Look = function(now)
			return { Pose = getPose(keys, now) }
		end,
	})
end

add("RescueRush", 0.5, 0.03, 0.2, RUSH)
add("ChakraPunch", 0.66, 0.04, 0.24, PUNCH)
add("WireShuriken", 1.2, 0.03, 0.16, WIRE)
add("HeavenlyStomp", 1.6, 0.05, 0.1, STOMP)
add("StompLaunch", 1.2, 0.02, 0.3, LAUNCH)
add("DeepForest", 1.05, 0.08, 0.28, EMERGE)
add("NineTailsRampage", 0.85, 0.06, 0.26, BREAK_OUT)
add("CrowsBack", 0.55, 0.01, 0.24, APPEAR)
PlayerMoves.add("ByakuganFocus", {
	Time = 0.8,
	FadeIn = 0.12,
	FadeOut = 0.3,
	Look = function()
		return { Pose = SEE }
	end,
})
-- Straight up with a slow turn around their own length.
PlayerMoves.add("CloneBoost", {
	Time = 0.75,
	FadeIn = 0.03,
	FadeOut = 0.26,
	Look = function(now)
		return { Pose = getPose(BOOST, now), Spin = CFrame.Angles(0, -2 * math.pi * smooth((now - 0.1) / 0.45), 0) }
	end,
})
-- In the heart of the guardian: they stand on the air with folded arms, and drift a little.
PlayerMoves.add("PerfectSusanoo", {
	Time = 60, -- until PlayerAnimator stops it
	FadeIn = 0.3,
	FadeOut = 0.35,
	Look = function(now)
		local drift, late = math.sin(now * 2.2), math.sin(now * 2.2 - 0.8)
		return {
			Pose = {
				LowerTorso = body(6 + 2 * late, 3 * drift, 0, 0, 0.12 * drift), UpperTorso = body(-4, 3 * late), Head = body(4 + 3 * late, -4 * drift),
				RightUpperArm = limb(1, 52, 8, 40), RightLowerArm = bend(98), RightHand = bend(0),
				LeftUpperArm = limb(-1, 44, 8, 40), LeftLowerArm = bend(98), LeftHand = bend(0),
				RightUpperLeg = limb(1, 26 + 4 * late, 4), RightLowerLeg = knee(48 + 5 * drift), RightFoot = bend(-40),
				LeftUpperLeg = limb(-1, -4 - 4 * late, 4), LeftLowerLeg = knee(16 + 5 * late), LeftFoot = bend(-50),
			},
		}
	end,
})

return true
