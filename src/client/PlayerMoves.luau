--!strict
-- For show only: the quick moves of players, such as a dash or a double jump. They cover the steps and jumps
-- of Locomotion for a moment. PlayerAnimator starts them. AbilityEffects adds the light, lines and dust.
--
-- To change a move, edit its keys: the seconds since it started, and the pose at that moment. PoseFlow runs one
-- curve through them, so a move never stops at a key, also not when two keys have the same pose. Everything is
-- drawn for the right side, and mirrored when a move starts on the left. A Spin turns the whole body around
-- its middle, and goes on where the pose fades, so it always ends upright.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"))
local PoseFlow = require(script.Parent:WaitForChild("PoseFlow"))
local R15Pose = require(script.Parent:WaitForChild("R15Pose"))

local limb, body, bend, knee = R15Pose.limb, R15Pose.body, R15Pose.bend, R15Pose.knee
local smooth, mix = R15Pose.smooth, R15Pose.mix

type Pose = R15Pose.Pose
type Key = { At: number, Pose: Pose }

local MIDDLE = CFrame.new(0, 0.95, 0) -- of the body, above the joint of the hips. Spins turn around it.
local HURRY = 2.6 -- how much faster a spin ends once the player lands or starts another move

----------------------------------------------------------------------
-- Poses
----------------------------------------------------------------------
-- Kicks off from nothing, with the arms thrown up.
local KICK: Pose = {
	LowerTorso = body(-6),
	UpperTorso = body(-14),
	Head = body(-12),
	RightUpperLeg = limb(1, -14, 4),
	RightLowerLeg = knee(8),
	RightFoot = bend(-52),
	LeftUpperLeg = limb(-1, 26, 4),
	LeftLowerLeg = knee(52),
	LeftFoot = bend(-40),
	RightUpperArm = limb(1, 152, -16),
	RightLowerArm = bend(20),
	RightHand = bend(-10),
	LeftUpperArm = limb(-1, 140, -20),
	LeftLowerArm = bend(26),
	LeftHand = bend(-10),
}
-- Rolled up like a ball, with the hands on the shins.
local TUCK: Pose = {
	LowerTorso = body(8),
	UpperTorso = body(36),
	Head = body(28),
	RightUpperLeg = limb(1, 124, 6),
	RightLowerLeg = knee(128),
	RightFoot = bend(-26),
	LeftUpperLeg = limb(-1, 112, 6),
	LeftLowerLeg = knee(118),
	LeftFoot = bend(-20),
	RightUpperArm = limb(1, 46, 10, 6),
	RightLowerArm = bend(58),
	RightHand = bend(12),
	LeftUpperArm = limb(-1, 42, 10, 6),
	LeftLowerArm = bend(62),
	LeftHand = bend(12),
}
-- As wide as possible, like a star.
local STAR: Pose = {
	LowerTorso = body(-2),
	UpperTorso = body(-10, 8),
	Head = body(6, -10),
	RightUpperLeg = limb(1, 66, 20),
	RightLowerLeg = knee(16),
	RightFoot = bend(-46),
	LeftUpperLeg = limb(-1, -52, 18),
	LeftLowerLeg = knee(26),
	LeftFoot = bend(-50),
	RightUpperArm = limb(1, 4, 108),
	RightLowerArm = bend(12),
	RightHand = bend(-14),
	LeftUpperArm = limb(-1, 0, 96),
	LeftLowerArm = bend(20),
	LeftHand = bend(-14),
}
-- Narrow, with crossed arms, to spin fast.
local DRILL: Pose = {
	LowerTorso = body(0),
	UpperTorso = body(8),
	Head = body(4),
	RightUpperLeg = limb(1, 16, -3),
	RightLowerLeg = knee(30),
	RightFoot = bend(-48),
	LeftUpperLeg = limb(-1, -4, -3),
	LeftLowerLeg = knee(14),
	LeftFoot = bend(-52),
	RightUpperArm = limb(1, 52, -4, 34),
	RightLowerArm = bend(112),
	RightHand = bend(6),
	LeftUpperArm = limb(-1, 40, -4, 34),
	LeftLowerArm = bend(118),
	LeftHand = bend(6),
}
-- Comes out of a spin: open, loose, with one knee up.
local OPEN: Pose = {
	LowerTorso = body(-7, 8),
	UpperTorso = body(-14, 12),
	Head = body(12, -14),
	RightUpperLeg = limb(1, 68, 7),
	RightLowerLeg = knee(84),
	RightFoot = bend(-14),
	LeftUpperLeg = limb(-1, -16, 9),
	LeftLowerLeg = knee(36),
	LeftFoot = bend(-40),
	RightUpperArm = limb(1, -8, 82),
	RightLowerArm = bend(26),
	RightHand = bend(-18),
	LeftUpperArm = limb(-1, 26, 92),
	LeftLowerArm = bend(30),
	LeftHand = bend(-18),
}

-- A dash over the ground: low and side on, with one arm in front and the other one trailing.
local LAUNCH: Pose = {
	LowerTorso = body(26, 18, 0, 0, -0.5),
	UpperTorso = body(24, 16),
	Head = body(-32, -30),
	RightUpperLeg = limb(1, 104, 2),
	RightLowerLeg = knee(112),
	RightFoot = bend(-10),
	LeftUpperLeg = limb(-1, -18, 5),
	LeftLowerLeg = knee(34),
	LeftFoot = bend(-30),
	RightUpperArm = limb(1, 44, 6, 30),
	RightLowerArm = bend(96),
	RightHand = bend(4),
	LeftUpperArm = limb(-1, -44, 16),
	LeftLowerArm = bend(40),
	LeftHand = bend(-6),
}
local STRETCH: Pose = {
	LowerTorso = body(34, 22, 0, 0, -0.62),
	UpperTorso = body(22, 26),
	Head = body(-42, -44),
	RightUpperLeg = limb(1, 88, 2),
	RightLowerLeg = knee(48),
	RightFoot = bend(2),
	LeftUpperLeg = limb(-1, -26, 6),
	LeftLowerLeg = knee(6),
	LeftFoot = bend(-48),
	RightUpperArm = limb(1, 62, 4, 52),
	RightLowerArm = bend(100),
	RightHand = bend(-8),
	LeftUpperArm = limb(-1, -58, 16),
	LeftLowerArm = bend(6),
	LeftHand = bend(-20),
}
-- Slides to a stop on the heel, leaning back, and flicks the front arm out as if it was nothing.
local BRAKE: Pose = {
	LowerTorso = body(-16, 30, 0, 0, -0.66),
	UpperTorso = body(8, 22),
	Head = body(6, -48),
	RightUpperLeg = limb(1, 58, 4),
	RightLowerLeg = knee(12),
	RightFoot = bend(24),
	LeftUpperLeg = limb(-1, 22, 8),
	LeftLowerLeg = knee(96),
	LeftFoot = bend(-34),
	RightUpperArm = limb(1, -16, 56),
	RightLowerArm = bend(12),
	RightHand = bend(-24),
	LeftUpperArm = limb(-1, 34, 26),
	LeftLowerArm = bend(54),
	LeftHand = bend(-4),
}
-- A dash through the air: flat like an arrow.
local ARROW: Pose = {
	LowerTorso = body(62),
	UpperTorso = body(12, 6),
	Head = body(-46),
	RightUpperLeg = limb(1, 26, 3),
	RightLowerLeg = knee(44),
	RightFoot = bend(-52),
	LeftUpperLeg = limb(-1, -16, 4),
	LeftLowerLeg = knee(8),
	LeftFoot = bend(-56),
	RightUpperArm = limb(1, -34, 13),
	RightLowerArm = bend(4),
	RightHand = bend(-16),
	LeftUpperArm = limb(-1, -30, 13),
	LeftLowerArm = bend(4),
	LeftHand = bend(-16),
}

-- A Thunder Dash: one arm points the way like a spear, the other one is tight across the chest.
local SPEAR: Pose = {
	LowerTorso = body(0),
	UpperTorso = body(-6, 12),
	Head = body(-22, -8),
	RightUpperLeg = limb(1, 22, -2),
	RightLowerLeg = knee(46),
	RightFoot = bend(-54),
	LeftUpperLeg = limb(-1, -10, -2),
	LeftLowerLeg = knee(10),
	LeftFoot = bend(-58),
	RightUpperArm = limb(1, 172, 3),
	RightLowerArm = bend(4),
	RightHand = bend(-6),
	LeftUpperArm = limb(-1, 44, -4, 34),
	LeftLowerArm = bend(118),
	LeftHand = bend(6),
}
-- The start of a Speed Rush: winds up, then throws the arms behind the back.
local WIND_UP: Pose = {
	UpperTorso = body(-6, -10),
	Head = body(4, 8),
	RightUpperArm = limb(1, 54, 12, 16),
	RightLowerArm = bend(98),
	RightHand = bend(4),
	LeftUpperArm = limb(-1, 44, 12, 16),
	LeftLowerArm = bend(98),
	LeftHand = bend(4),
}
local THROW_BACK: Pose = {
	UpperTorso = body(36),
	Head = body(-30),
	RightUpperArm = limb(1, -66, 18),
	RightLowerArm = bend(6),
	RightHand = bend(-20),
	LeftUpperArm = limb(-1, -66, 18),
	LeftLowerArm = bend(6),
	LeftHand = bend(-20),
}
-- A robot's strength: dips under the weight and rolls it up through the back. CarryPose has the arms.
local BRACE: Pose = { UpperTorso = body(24), Head = body(4) }
local HEAVE: Pose = { UpperTorso = body(-12), Head = body(-10) }

----------------------------------------------------------------------
-- Moves
----------------------------------------------------------------------
-- What a move looks like at some moment: a pose, a turn of the whole body, and how far the hips sink. Floats is 1 while
-- no foot has to be on the ground: then Spin also says how high they are.
type Look = { Pose: Pose, Spin: CFrame?, Sink: number?, Floats: number? }
export type Move = {
	Time: number, -- seconds, with the fades
	FadeIn: number,
	FadeOut: number,
	Turns: boolean?, -- all the way round
	Hands: number?, -- how many hands it needs of someone who carries heroes: 1 is the right one
	Look: (now: number) -> Look,
}

local getPose = PoseFlow.get

-- A turn starts slowly, is fast in the middle, and slows down as the body opens.
local function getTurn(now: number, time: number): number
	return 2 * math.pi * smooth(math.clamp(now / time, 0, 1) ^ 0.88)
end

local FLIP_TIME = 0.46 -- a double jump takes about as long to come down again
local function flip(pose: Pose): { Key }
	return { { At = 0, Pose = KICK }, { At = 0.12, Pose = pose }, { At = 0.3, Pose = pose }, { At = FLIP_TIME, Pose = OPEN } }
end
local FRONT_FLIP, SIDE_WHEEL, SPIN = flip(TUCK), flip(STAR), flip(DRILL)
local DASH: { Key } = { { At = 0, Pose = LAUNCH }, { At = 0.08, Pose = STRETCH }, { At = 0.22, Pose = STRETCH }, { At = 0.34, Pose = BRAKE }, { At = 0.7, Pose = BRAKE } }
local DASH_ON: { Key } = { { At = 0, Pose = LAUNCH }, { At = 0.1, Pose = STRETCH }, { At = 0.46, Pose = STRETCH } } -- and runs on
local AIR_DASH: { Key } = { { At = 0, Pose = LAUNCH }, { At = 0.07, Pose = ARROW }, { At = 0.26, Pose = ARROW }, { At = 0.4, Pose = OPEN } }
local THUNDER: { Key } = { { At = 0, Pose = LAUNCH }, { At = 0.07, Pose = SPEAR }, { At = 0.36, Pose = SPEAR }, { At = 0.52, Pose = OPEN } }
local RUSH: { Key } = { { At = 0, Pose = WIND_UP }, { At = 0.12, Pose = WIND_UP }, { At = 0.24, Pose = THROW_BACK }, { At = 0.55, Pose = THROW_BACK } }
local LIFT: { Key } = { { At = 0, Pose = BRACE }, { At = 0.2, Pose = BRACE }, { At = 0.46, Pose = HEAVE }, { At = 0.95, Pose = HEAVE } }

local MOVES: { [string]: Move } = {
	-- Three ways to jump again in the air: a tucked flip, a wheel to the side, and a fast spin.
	Flip = {
		Time = 0.68,
		FadeIn = 0.08,
		FadeOut = 0.22,
		Turns = true,
		Look = function(now)
			return { Pose = getPose(FRONT_FLIP, now), Spin = CFrame.Angles(-getTurn(now, FLIP_TIME), 0, 0) }
		end,
	},
	Wheel = {
		Time = 0.68,
		FadeIn = 0.08,
		FadeOut = 0.22,
		Turns = true,
		Look = function(now)
			local turn = getTurn(now, FLIP_TIME)
			local lean = math.sin(turn / 2)
			return { Pose = getPose(SIDE_WHEEL, now), Spin = CFrame.Angles(math.rad(-16 * lean), 0, 0) * CFrame.Angles(0, 0, -turn) }
		end,
	},
	Drill = {
		Time = 0.68,
		FadeIn = 0.08,
		FadeOut = 0.22,
		Turns = true,
		Look = function(now)
			local turn = getTurn(now, FLIP_TIME)
			local lean = math.sin(turn / 2)
			return { Pose = getPose(SPIN, now), Spin = CFrame.Angles(math.rad(-52 * lean), 0, 0) * CFrame.Angles(0, -2 * turn, 0) }
		end,
	},

	-- A dash of a player who stops after it. Slide ends sooner, for one who runs on.
	Dash = {
		Time = 0.66,
		FadeIn = 0.04,
		FadeOut = 0.24,
		Look = function(now)
			return { Pose = getPose(DASH, now) }
		end,
	},
	Slide = {
		Time = 0.46,
		FadeIn = 0.05,
		FadeOut = 0.26,
		Look = function(now)
			return { Pose = getPose(DASH_ON, now) }
		end,
	},
	AirDash = {
		Time = 0.6,
		FadeIn = 0.04,
		FadeOut = 0.2,
		Turns = true,
		Look = function(now)
			return { Pose = getPose(AIR_DASH, now), Spin = CFrame.Angles(0, 0, -getTurn(now, 0.32)) }
		end,
	},

	-- Stands on the air: hands open and low, one knee up, and a slow drift from side to side. The hands and
	-- feet drift later than the body.
	Sorcerer = {
		Time = Config.Abilities.Sorcerer.Time + 0.3,
		FadeIn = 0.24,
		FadeOut = 0.3,
		Look = function(now)
			local drift, late, last = math.sin(now * 3.4), math.sin(now * 3.4 - 0.7), math.sin(now * 3.4 - 1.4)
			return {
				Pose = {
					LowerTorso = body(-6 + 4 * late, 12 * drift, 9 * drift, 0, 0.2 * late),
					UpperTorso = body(-5 + 5 * last, 10 * late, 7 * late),
					Head = body(13 - 2 * late, -9 * drift, -5 * last),
					RightUpperArm = limb(1, 10 + 9 * drift, 48 + 14 * late),
					RightLowerArm = bend(22 + 6 * last),
					RightHand = bend(-24 + 12 * last),
					LeftUpperArm = limb(-1, 14 - 9 * drift, 46 + 14 * late),
					LeftLowerArm = bend(26 + 6 * last),
					LeftHand = bend(-24 + 12 * last),
					RightUpperLeg = limb(1, 62 + 10 * late, 5),
					RightLowerLeg = knee(98 + 6 * last),
					RightFoot = bend(-34),
					LeftUpperLeg = limb(-1, -4 - 10 * late, 5),
					LeftLowerLeg = knee(20 + 6 * last),
					LeftFoot = bend(-46),
				},
			}
		end,
	},

	-- Lies along the way through the air, and spins around its own length three times.
	Ninja = {
		Time = 0.72,
		FadeIn = 0.04,
		FadeOut = 0.2,
		Turns = true,
		Look = function(now)
			local lies = math.sin(math.clamp(now / FLIP_TIME, 0, 1) * math.pi) ^ 0.3
			return { Pose = getPose(THUNDER, now), Spin = CFrame.Angles(math.rad(-84 * lies), 0, 0) * CFrame.Angles(0, -3 * getTurn(now, FLIP_TIME), 0) }
		end,
	},
	Swordsman = {
		Time = 0.5,
		FadeIn = 0.07,
		FadeOut = 0.2,
		Look = function(now)
			local sink = if now < 0.2 then smooth(now / 0.2) else 1 - smooth((now - 0.2) / 0.2)
			return { Pose = getPose(RUSH, now), Sink = 0.4 * sink }
		end,
	},
	Robot = {
		Time = 0.9,
		FadeIn = 0.12,
		FadeOut = 0.3,
		Look = function(now)
			local rise = smooth((now - 0.2) / 0.28)
			return {
				Pose = getPose(LIFT, now),
				Spin = CFrame.Angles(0, 0, math.rad(6) * math.sin(math.clamp(now / 0.7, 0, 1) * 2 * math.pi)),
				Sink = mix(0.7, 0, rise),
			}
		end,
	},
}
local JUMPS = { "Flip", "Wheel", "Flip", "Drill" }

export type Playing = {
	Name: string,
	Now: number,
	Side: number, -- 1, or -1 for the mirrored move
	Turn: number, -- degrees to the left that the whole body turns away from where it looks
	Stopped: number?, -- when it started to fade
	Over: boolean,
}

local PlayerMoves = {}

-- PowerMoves adds its moves with this.
function PlayerMoves.add(name: string, move: Move)
	MOVES[name] = move
end

-- Which double jump, and to which side. It goes by the moment, so everyone sees the same one.
function PlayerMoves.pickJump(at: number): (string, number)
	local number = math.floor(at * 60 + 0.5)
	return JUMPS[number % #JUMPS + 1], if number // #JUMPS % 2 == 0 then 1 else -1
end

function PlayerMoves.start(moves: { Playing }, name: string, side: number?, turn: number?): Playing
	for _, playing in moves do
		playing.Stopped = playing.Stopped or playing.Now
	end
	local playing: Playing = { Name = name, Now = 0, Side = side or 1, Turn = turn or 0, Stopped = nil, Over = false }
	if MOVES[name] then
		table.insert(moves, playing)
	else -- without this, every move of every player would stop
		playing.Over = true
		warn(`PlayerMoves has no move called {name}`)
	end
	return playing
end

function PlayerMoves.stop(moves: { Playing }, name: string)
	for _, playing in moves do
		if playing.Name == name then
			playing.Stopped = playing.Stopped or playing.Now
		end
	end
end

function PlayerMoves.clear(moves: { Playing })
	for _, playing in moves do
		playing.Over = true
	end
	table.clear(moves)
end

-- How much of a move shows, from 0 to 1.
local function getShare(playing: Playing): number
	local move = MOVES[playing.Name]
	local fadesAt = math.min(move.Time - move.FadeOut, playing.Stopped or math.huge)
	return smooth(playing.Now / move.FadeIn) * (1 - smooth((playing.Now - fadesAt) / move.FadeOut))
end

-- For CarryPose: how much a move that needs hands shows, and how many it needs.
function PlayerMoves.getHands(moves: { Playing }): (number, number)
	local most, hands = 0, 0
	for _, playing in moves do
		local needs = MOVES[playing.Name].Hands
		if needs then
			most, hands = math.max(most, getShare(playing)), math.max(hands, needs)
		end
	end
	return most, hands
end

-- Adds the moves that are going on to a pose, and removes the ones that are over. Planted says how much the
-- pose needs a foot on the ground, from 0 to 1. Returns the same for the pose with the moves.
function PlayerMoves.apply(moves: { Playing }, pose: Pose, deltaTime: number, inAir: boolean, planted: number): number
	for index = #moves, 1, -1 do
		local playing = moves[index]
		local move = MOVES[playing.Name]
		local isLate = playing.Stopped ~= nil or (not inAir and playing.Now > 0.1)
		playing.Now += deltaTime * (if isLate and move.Turns then HURRY else 1)
		local fades = if playing.Stopped then playing.Stopped + move.FadeOut else math.huge
		if playing.Now >= move.Time or playing.Now >= math.max(fades, if move.Turns then FLIP_TIME else 0) then
			playing.Over = true
			table.remove(moves, index)
		end
	end
	local grounded = planted
	local turned = CFrame.identity
	for _, playing in moves do
		local move = MOVES[playing.Name]
		local look = move.Look(playing.Now)
		local share = getShare(playing)
		R15Pose.blend(pose, if playing.Side > 0 then look.Pose else R15Pose.mirror(look.Pose), share)
		if look.Sink and not inAir then
			R15Pose.crouch(pose, look.Sink * share)
		end
		if move.Turns then
			grounded = if playing.Now < FLIP_TIME then 0 else mix(grounded, 0, share) -- the feet can be on top
		else
			grounded = mix(grounded, 1 - (look.Floats or 0), share)
		end
		local spin = look.Spin or CFrame.identity
		if playing.Side < 0 then
			spin = R15Pose.mirror({ Body = spin }).Body
		end
		turned = CFrame.Angles(0, math.rad(playing.Turn * share), 0) * spin * turned
	end
	-- Last, because a blend with a body that is halfway round would take the shortest way back.
	pose.LowerTorso = MIDDLE * turned * MIDDLE:Inverse() * pose.LowerTorso
	return if inAir then 0 else grounded
end

return PlayerMoves
