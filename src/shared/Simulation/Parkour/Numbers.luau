--!strict
-- Every number of the parkour. Distances are in studs, times in seconds, speeds in studs a second, and heights
-- are seen from the middle of the player, which is 3.3 studs above the floor when they stand.

return {
	-- The body. The box that bumps into things starts above the legs, so low things don't stop anyone.
	Feet = 3.3, -- from the middle to the floor
	BoxLow = 1.3, -- from the middle down to the bottom of the box
	BoxHigh = 2.2, -- and up to its top
	SteepestWall = 0.3, -- how much a wall may lean: 0 is straight up
	FlattestTop = 0.68, -- how flat a top has to be to stand on it: 1 is level

	-- Holding jump makes it higher: this share of gravity is gone for a moment.
	JumpHold = { Time = 0.16, Lift = 0.22 },
	Coyote = 0.12, -- a jump that comes this late after an edge still counts as one from the ground

	-- Heroes make players slower, and moves with them. Pace is this power of how much slower they walk.
	PacePower = 0.55,
	PaceLeast = 0.62,
	PaceMost = 1.3,

	Vault = {
		Low = -1.25, High = 1.35, -- the heights of a top that players jump over or onto
		Touch = 0.95, -- players who are slower than that climb over what they push against, if it is this close
		Lead = 0.115, -- how early it starts, in seconds of running
		FromSpeed = 8,
		Speed = 20, -- at least this fast while it lasts
		Rise = 34,
		Clear = 1.62, -- the middle passes this far above the top
		Deepest = 4.6, -- anything longer is a place to land on
		Boost = 1.05,
	},
	PullUp = { Rise = 17, Speed = 15 },

	Climb = {
		Speed = 24, -- upwards at the start
		LeastSpeed = 13,
		Slows = 38, -- a second, each second
		Away = 0.95, -- from the wall
		Reach = 1.75,
		Facing = 0.72, -- how much the player has to go straight at it: 1 is exactly
	},
	Hang = {
		Low = 0.7, High = 2.95, -- the heights of an edge that hands can reach
		Under = 2.35, -- the middle hangs this far below the edge
		Shimmy = 5.5,
		PullAfter = 0.12,
	},
	WallRun = {
		FromSpeed = 9,
		Speed = 22,
		MostSpeed = 31,
		Time = 2.1, -- long enough for the walls in VillageRoutes, with a jump at the end
		Up = 6.5, -- upwards at the start
		Falls = 9, -- a second, each second
		Away = 1.15,
		Reach = 2,
		Facing = 0.55, -- how much the player has to go along the wall
		After = 0.07, -- seconds in the air before it can start
		Clear = 1.5, Soon = 0.12, -- not this close above a roof, or this many seconds before landing on it
	},
	-- RunOut is for a jump off a wall run with nothing on the other side: far away from the wall.
	-- Across and Arrive: from a wall run to a wall that is this close on the other side, they fly level and get there this
	-- much higher.
	WallJump = { Out = 20, RunOut = 26, Up = 50, Along = 0.9, Reach = 1.95, Across = 14, Arrive = -1 },
	Launch = { Time = 1.1, Control = 30, Free = 0.1 }, -- after a wall jump or a swing the player steers only slowly

	Slide = {
		FromSpeed = 8,
		Speed = 25,
		Slows = 13,
		LeastSpeed = 9.5,
		Time = 0.95,
		LeastTime = 0.28,
		Height = 1.42, -- the middle is this far above the floor
		Slope = 60, -- gains this much going down a slope, a second each second
	},
	Roll = {
		Speed = 22,
		Time = 0.46,
		Height = 1.6,
		FromDrop = 9,
		Early = 0.42, -- the key counts this long before landing
		JumpAfter = 0.16, -- seconds until they can jump out of it
		Perfect = 0.2,
	},
	Landing = { HardDrop = 21, BailDrop = 44, Stumble = 0.62, StumbleSpeed = 0.34, Bail = 1.25 },

	Swing = {
		Long = 2.75, -- from the bar to the middle of the player
		Reach = 3.2,
		Hands = 2.6,
		Falling = -12, Body = { 0.5, -1.5 }, -- from this speed on, bars are also caught this far above the middle
		Gravity = 118,
		Pump = 26,
		LeastTurn = 6.6, -- radians a second at the start
		MostTurn = 11.2,
		Widest = 1.75, -- radians
		LeastOut = 26, Out = 31, -- how fast players fly off, at any moment and at the best one
		LeastUp = 40, Up = 46,
		-- Jumps that would go over a bar get flatter, so that they end at it.
		Aim = {
			Far = 20, -- studs to the bar
			Catch = 1.5, -- this far before the bar they catch it
			Over = 1, -- how much too high is fine
			Meant = 6, -- a second jump that goes higher than this over it is meant to
			Press = 520, -- how fast it changes: studs a second, each second
		},
	},
	Zip = { Reach = 3, Under = 2.75, Speed = 38, Least = 16, Gain = 34, Up = 40, End = 2.4 },
	-- Drums throw players onto the next roof or drum. It is looked for this Far ahead, and from Above to Below the drum.
	-- They land at least Inside from its edges.
	Bounce = { Power = 74, Far = 26, Above = 13.5, Below = 6, Inside = 1.5 },

	-- The quick time events. A key that comes in the last moments before the ring closes is perfect.
	Seals = {
		-- It starts on the roof, this many studs before the first seal and this far beside the middle. The seal is 6
		-- studs behind the edge.
		Before = 8,
		Side = 5.5,
		Heading = 0.6, -- how much the player has to run towards them: 1 is exactly
		Reach = 8.5, -- studs from the first seal, for someone who has already jumped
		Toward = 0.25, -- and how much they have to go towards it
		First = 0.7, -- seconds for all keys together
		Each = 0.75, -- and for each key this much of the time that VillageRoutes gives a seal
		Deaf = 0.22, -- seconds at the start in which no key counts, so a jump at the edge does no harm
		Perfect = 0.5, -- the share of the time in which all keys have to be done
		Skid = 0.8, -- studs that runners still slide on, at most
		Leg = 0.08, -- seconds from one seal to the next, as lightning
		LastArc = 1.2, -- studs that the last bit goes up, over the edge of the roof
		Out = 24, -- the speed after it
		-- A wrong key throws them back on the roof, and then they stumble. Studs per second and seconds.
		Shock = 12,
		Hop = 20,
		ShockTime = 0.25,
		Stumble = 0.65,
	},
	-- The big leap from a gate over a gorge. The key to land well counts at the end of it.
	Soar = {
		Before = 3, After = 7, -- studs before the gate and behind it, where it takes players
		High = 8, Low = -5, -- and above and below the middle of someone who stands there
		FromSpeed = 4,
		Slow = 0.6, -- how much time slows down at the top, from 0 to 1: they really are slower there
		Early = 0.95,
		Perfect = 0.24,
		Plain = { Time = 0.55, High = 0.7 }, -- without the film: so many times as long and as high, and nothing slows down
	},
	-- The landing after it: skids from one speed down to another, and gets up to a third one. Plain is how long it is
	-- without the film: they just run on.
	HeroLand = { Time = 1, Skid = 0.5, From = 20, Low = 3, Out = 17, Plain = 0.1 },
	-- Early is how long before the hit the key counts, and Hits when the kick meets the shuriken. Shurikens hit from
	-- 0.04 seconds before the middle of the player.
	Parry = { Early = 0.36, Perfect = 0.18, Hits = 0.085, Wide = 4.2, High = 4.6 },

	-- Tricks. Landing before this share of one is done goes wrong.
	TrickDone = 0.7,
	TrickSlip = 0.5,
	TrickLift = 5, -- studs a second upwards, for a little more time in the air

	-- Flow goes from 0 to 100. It makes players faster, and fills with every move.
	Flow = {
		Speed = 0.45, -- faster at 100
		ByRunning = 35, -- running alone gets this far
		RunGain = 16, -- a second
		RunFrom = 11,
		Loses = 5, -- a second
		LosesStanding = 34,
		KeepsFor = 1.6, -- after a move
		Burst = 4, -- seconds that a full bar lasts after a dash
		BurstSpeed = 0.2, -- faster on top of that
	},
	Combo = { Time = 2.6, Most = 20, Each = 0.15, Repeat = 0.5 },
	-- How stylish a run was. A delivery pays this much more.
	Ranks = {
		{ Name = "D", Points = 0, Bonus = 0 },
		{ Name = "C", Points = 350, Bonus = 0.1 },
		{ Name = "B", Points = 900, Bonus = 0.2 },
		{ Name = "A", Points = 1800, Bonus = 0.35 },
		{ Name = "S", Points = 3200, Bonus = 0.5 },
	},
}
