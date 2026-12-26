--!strict
-- Every number of the hero abilities, apart from their Time and Cooldown, which are in Config.Abilities. Studs,
-- seconds, and studs per second.

return {
	-- Relics with Power make an ability this much stronger, at most: longer, farther or higher.
	Relics = 0.4,

	RescueRush = { Speed = 54, Rise = 5, After = 22, Safe = 0.15 }, -- After: the speed it ends with. Safe: this much longer nothing hits them
	ChakraPunch = { Reach = 48, Speed = 30, Lunge = 0.12, Guard = 1.4 },
	CloneBoost = { High = 1.45 }, -- times a normal jump
	WireShuriken = {
		Near = 4, Far = 38, FromRoof = 11, -- how far away the ledge can be. From a roof it has to be another one
		Above = 14, Below = 20,
		Angles = { 0, 14, -14, 28, -28, 45, -45, 65, -65 }, -- degrees from where the player steers
		Speed = 62, Least = 0.28, Most = 0.75,
		Inside = 1.4, -- studs of floor that have to be around the place
	},
	HeavenlyStomp = {
		Reach = 60,
		High = 21,
		Raise = 0.2, -- before the foot comes down
		Dive = 125, Deepest = 45, Longest = 0.9, -- from the air they shoot down first
		Guard = 1.1,
	},
	CrowSubstitution = { Time = 0.62, Moves = 0.3, Least = 5 },
	NineTailsRampage = { Speed = 3, Jump = 2, Control = 240 },
	DeepForest = {
		Pieces = 26, Long = 6, Wide = 5.4, Thick = 1.2,
		Grow = 0.035, -- seconds between two pieces
		High = 5, -- above the way it goes
		Clear = 3, -- and above everything that stands there
		Steep = 3.9, -- up or down, for each piece
		Ahead = 26, -- how far away the next roof has to be, at least
		Bends = { 0, -13, 13, -24, 24 }, -- it takes the one with the least in its way
	},
	PerfectSusanoo = {
		Speed = 48, Up = 32,
		Quick = 5, -- how fast the speed changes
		High = 48, -- above where it began
		Sees = 16, -- studs ahead: it rises over a wall that is this close
		Hover = 5, Float = 7, -- studs from the feet to a roof below, and how fast it gets back up there. Trap doors catch who is lower than 3
		Reach = 34, Sweep = 0.3, -- the arms clear the way ahead, this often
		Cancel = 0.7, -- pressing it again after this ends it
	},
	-- The seconds of the cutscene before the ability begins. Its time only starts to count after that. Client/PowerScene
	-- films it. Players who turned cutscenes off skip it.
	Scenes = { NineTailsRampage = 2.1, DeepForest = 4.1, PerfectSusanoo = 4.1 },
	Bursts = { NineTailsRampage = 0.6, PerfectSusanoo = 0.75 }, -- into it, when the power breaks out
	Slash = 2.7, -- and when the guardian strikes
	-- The backflip before the fist hits the ground, with and without the cutscene: when the feet leave the ground and come
	-- down again, how high it goes, and the fist. For show, but the roots wait for the fist.
	Flips = { Scene = { Leaves = 1, Lands = 2, High = 2.7, Fist = 2.6 }, Plain = { Leaves = 0.36, Lands = 1.08, High = 2.2, Fist = 1.46 } },
	Bounced = 4, -- seconds that a spinning bar stays away
}
