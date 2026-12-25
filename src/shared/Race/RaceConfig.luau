--!strict
-- Every number of the race mode, and the one ability of every hero. RaceMath has the formulas.
-- Server/Race runs the races, and Shared/Simulation/HeroPowers does what an ability does to the
-- hero's own player, in races and on the parkours. Distances are in studs, times in seconds, and 0.2
-- means 20%.

-- What one ability does. Leave out what it doesn't do.
export type Ability = {
	Hero: string, -- the name players see
	Role: string, -- Offensive or Defensive
	Rarity: string,
	Name: string,
	Text: string, -- shown in the menu
	-- Self: only the racer. Ahead: the closest rivals ahead, or behind if there are none.
	-- Around: every rival inside Radius. Trap: a patch on the track that waits for Lasts seconds.
	Target: string,
	Range: number?, -- how far it reaches
	Radius: number?,
	Most: number?, -- rivals it can hit at once
	Warning: number?, -- time between the sign on the ground and the hit
	Lasts: number?, -- how long a trap stays
	Duration: number?, -- of everything below that has no time of its own
	-- For the racer
	Speed: number?, -- how much faster
	Warp: number?, -- jumps this far along the track
	Travel: number?, -- how long that takes
	Blocks: boolean?, -- stops one hit
	Reflect: number?, -- share of a stopped hit that goes back to the sender
	Hover: boolean?, -- can't fall into gaps
	Hidden: boolean?, -- rivals can't aim at them
	Cleanse: boolean?, -- ends every bad effect at once
	Immune: boolean?, -- no slows, stuns and pushes
	TrapProof: boolean?,
	Rescue: boolean?, -- also works while falling
	Undo: boolean?, -- the first hit or fall is undone, and a hit goes back to the sender
	-- For rivals
	Slow: number?,
	Stun: number?, -- in seconds
	Push: number?, -- knockback, in studs per second for PushTime
	Blind: boolean?, -- covers part of the screen, never all of it
	Silence: number?, -- seconds without abilities
	Fakes: number?, -- false platforms on the way
}

local RaceConfig = {}

RaceConfig.Track = {
	Length = 950, -- about. Each map in Server/Race/Maps has its own.
	TimeLimit = 150,
	EndAfterFirst = 30, -- the others have this long after the winner
	Racers = 6,
	FallDepth = 26, -- studs below the last roof they stood on
}

-- At the race portal in town
RaceConfig.Gate = {
	Least = 2, -- racers, before the countdown starts
	Countdown = 15,
	Ready = 4, -- seconds on the start line, from standing there to GO
	Results = 14, -- seconds that everyone sees the results, and the winner can pick a chest
	Bots = false, -- computer racers fill the empty places. Workspace's attribute RaceBots does it too, for testing.
}

RaceConfig.Loadout = {
	Slots = 3,
	MostOfOneRole = 2, -- so everyone has at least one of each role
}

-- Bought speed and jump boosts, cafe food, gamepasses and events don't count in a race: +25% speed alone
-- would win it by 18 seconds. Everything that checks this looks at the player attribute Racing.

-- In order. Another rarity only needs a line here, and in Config.Rarities.
-- Each one is about 30% stronger than the one before and only has to wait about 18% longer, so rarer
-- heroes are worth more in a race. Power is only for the score that players see.
RaceConfig.Rarities = {
	{ Name = "Rare", Cooldown = 14, Power = 1 },
	{ Name = "Epic", Cooldown = 17, Power = 1.1 },
	{ Name = "Legendary", Cooldown = 20, Power = 1.2 },
	{ Name = "Ascendant", Cooldown = 23, Power = 1.35 },
	{ Name = "Arcane", Cooldown = 27, Power = 1.5 },
	{ Name = "Secret", Cooldown = 32, Power = 1.65 },
}

RaceConfig.Relics = {
	PerUpgrade = 0.15, -- each upgrade multiplies the relic's Yen and Power by 1.15, so five of them double it. No limit.
	-- Keep it below PriceGrowth: then the next upgrade always takes longer to pay back than the last one.
	PriceGrowth = 1.25, -- each upgrade costs this much more than the one before
	Prices = { Common = 500, Uncommon = 1500, Rare = 5000, Fabled = 20000, Divine = 60000 }, -- the first one, times the Income of the player's highest world
	Half = 1.5, -- higher means that more of what relics can give comes from later upgrades. See RaceMath.getShare.
	-- What endless Power gets close to and never reaches. With these, the best heroes with three Divine ★★★
	-- relics at +20 are level with a runner without relics who is 30% faster. Higher numbers make collecting
	-- count more, and lower ones practice.
	Most = { Cooldown = -0.6, Duration = 0.6, Percent = 0.65, Range = 0.45, Radius = 0.3, Force = 0.3, Warp = 0.35 },
}

RaceConfig.Limits = { -- whatever the abilities and relics say
	Stun = 1.5,
	Slow = 0.55, -- nobody gets slower than 45% of their speed
	Speed = 0.6,
	WarpShare = 0.05, -- of the track, for one use
	Cooldown = 0.4, -- the shortest, as a share of the normal one, with relics and catching up together
	Rest = 2, -- seconds between the end of an ability and its next use, so that no effect lasts forever
}

RaceConfig.Hits = {
	PushTime = 0.25, -- a Push of 40 is about 10 studs
	Lift = 18, -- upwards, like the shurikens
	ShieldAfterHit = 2.5, -- from the end of a stun, push or slow
	ShieldAfterFall = 3, -- from standing on the track again
	RespawnTime = 1,
	GritTime = 12, -- every hit in this time makes the next one shorter
	Grit = 0.7,
	GritLeast = 0.4,
	SameTarget = 8, -- one racer can't hit the same rival again within this time
	SafeStart = 5, -- no attacks this long after GO
	SafeFinish = 40, -- no attacks on anyone this close to the finish
	-- Every rival you hit makes you faster for a moment, and a second one adds to the time. Without this,
	-- an attack would help the other four racers as much as the one who made it.
	Reward = { Speed = 0.35, Time = 3, Longest = 9 },
}

RaceConfig.CatchUp = { Most = 0.2, Gap = 150 } -- cooldowns run up to 20% faster for who is this far behind the leader

RaceConfig.Trophies = { 30, 20, 12, 5, -5, -10 } -- by place. The total never goes below 0.
RaceConfig.Ranks = { -- by trophies, from the lowest. More can be added at any time: only the trophies are saved.
	{ Name = "Rookie", From = 0, Color = Color3.fromRGB(176, 184, 204) },
	{ Name = "Bronze", From = 100, Color = Color3.fromRGB(222, 142, 84) },
	{ Name = "Silver", From = 300, Color = Color3.fromRGB(196, 214, 232) },
	{ Name = "Gold", From = 600, Color = Color3.fromRGB(255, 204, 72) },
	{ Name = "Platinum", From = 1000, Color = Color3.fromRGB(110, 232, 214) },
	{ Name = "Diamond", From = 1600, Color = Color3.fromRGB(120, 176, 255) },
	{ Name = "Legend", From = 2500, Color = Color3.fromRGB(255, 110, 150) },
}
RaceConfig.Yen = { 300, 200, 150, 100, 75, 50 } -- by place, times the Income of the player's highest world

-- The winner picks one of this many chests. Each one is rolled by itself, with these chances in percent.
-- The chests are the ones of the race's world.
RaceConfig.Chests = { Choices = 3, Odds = { Wooden = 72, Silver = 26, Golden = 2 } }

-- A hero without an ability of its own below uses the one of its role, so new heroes always work.
RaceConfig.Basics = {
	Offensive = {
		Hero = "", Role = "Offensive", Rarity = "Rare", Name = "Shove",
		Text = "Push everyone who is close to you, and run on.",
		Target = "Around", Radius = 22, Most = 3, Warning = 0.4, Duration = 3, Push = 34, Speed = 0.14,
	},
	Defensive = {
		Hero = "", Role = "Defensive", Rarity = "Rare", Name = "Second Wind",
		Text = "Catch your breath and run faster.",
		Target = "Self", Duration = 4, Speed = 0.2,
	},
} :: { [string]: Ability }

-- By the id of the hero in Shared/Fighters. Rarity decides the cooldown.
RaceConfig.Abilities = {} :: { [string]: Ability }
local abilities = RaceConfig.Abilities

-- World 1: Ninja Village
abilities.MossScout = {
	Hero = "Misunderstood Ninja", Role = "Defensive", Rarity = "Rare", Name = "Personal Space",
	Text = "A bubble that stops one hit. You run faster inside it.",
	Target = "Self", Duration = 5, Speed = 0.12, Blocks = true,
}
abilities.PaperFox = {
	Hero = "Pink Ninja", Role = "Offensive", Rarity = "Rare", Name = "Sticky Gum",
	Text = "Drop a patch of pink gum and hop away. Whoever steps in it sticks to the floor.",
	Target = "Trap", Range = 40, Radius = 12, Most = 3, Lasts = 8, Duration = 3, Slow = 0.5, Speed = 0.12,
}
abilities.RookieNinja = {
	Hero = "The Chosen Ninja", Role = "Offensive", Rarity = "Rare", Name = "Main Character",
	Text = "Strike a pose. A shockwave pushes everyone close by, and you run on like a hero.",
	Target = "Around", Radius = 25, Most = 3, Warning = 0.4, Duration = 3, Push = 36, Speed = 0.15,
}
abilities.BambooBlade = {
	Hero = "Shy Ninja", Role = "Defensive", Rarity = "Epic", Name = "Don't Look!",
	Text = "Turn invisible and run. Nobody can aim at you.",
	Target = "Self", Duration = 4, Speed = 0.22, Hidden = true,
}
abilities.BeetleGuard = {
	Hero = "Depressed Ninja", Role = "Defensive", Rarity = "Epic", Name = "Can't Get Worse",
	Text = "Shake off everything bad. Slows, stuns and pushes don't work on you.",
	Target = "Self", Duration = 4, Speed = 0.1, Cleanse = true, Immune = true,
}
abilities.InkWitch = {
	Hero = "Zuna", Role = "Defensive", Rarity = "Legendary", Name = "Ink Ribbon",
	Text = "Paint a ribbon of ink under your feet and run over every gap.",
	Target = "Self", Duration = 3.5, Speed = 0.3, Hover = true, TrapProof = true,
}
abilities.NightOwl = {
	Hero = "Crow Ninja", Role = "Offensive", Rarity = "Legendary", Name = "Shiny Thing!",
	Text = "Crows steal the abilities of the rivals ahead for a moment and flap in their way.",
	Target = "Ahead", Range = 120, Most = 3, Warning = 0.8, Duration = 4, Slow = 0.4, Silence = 5,
}
abilities.GearGuardian = {
	Hero = "Raging Fox Ninja", Role = "Offensive", Rarity = "Ascendant", Name = "Tantrum",
	Text = "Stomp with every tail. Everyone around you is thrown back, and you race off in a rage.",
	Target = "Around", Radius = 45, Most = 5, Warning = 0.6, Duration = 4.5, Slow = 0.4, Push = 50, Speed = 0.31,
}
abilities.RootQueen = {
	Hero = "Wood Ninja", Role = "Defensive", Rarity = "Ascendant", Name = "Branch Launch",
	Text = "A branch grows under you and throws you forward.",
	Target = "Self", Warp = 25, Travel = 0.6, Blocks = true, Duration = 3,
}
abilities.MoonlitMaster = {
	Hero = "Ancient Ninja", Role = "Offensive", Rarity = "Arcane", Name = "Weight of Ages",
	Text = "The rivals ahead feel a thousand years on their shoulders. You feel young again.",
	Target = "Ahead", Range = 220, Most = 5, Warning = 1.2, Duration = 5, Slow = 0.5, Speed = 0.17,
}

-- World 2: Spirit Realm. The ids are the ones of the grey dummies in Workspace.HeroModels.
abilities.DuskSquire = {
	Hero = "Snow Blade Reaper", Role = "Defensive", Rarity = "Rare", Name = "First Snow",
	Text = "Skate on your own ice. Traps on the ground don't work on you.",
	Target = "Self", Duration = 3, Speed = 0.27, TrapProof = true,
}
abilities.DuneRunner = {
	Hero = "Iron Fist Fighter", Role = "Offensive", Rarity = "Rare", Name = "Knock Knock",
	Text = "Punch the ground. A bump runs along the track and trips the next two rivals.",
	Target = "Ahead", Range = 80, Most = 2, Warning = 0.5, Stun = 1.4,
}
abilities.ChimeMonk = {
	Hero = "Shield Maiden", Role = "Defensive", Rarity = "Rare", Name = "Return to Sender",
	Text = "Your shield stops one hit and sends half of it back.",
	Target = "Self", Duration = 5, Speed = 0.06, Blocks = true, Reflect = 0.5,
}
abilities.GlassLancer = {
	Hero = "Spirit Archer", Role = "Offensive", Rarity = "Epic", Name = "Tether Shot",
	Text = "Tie yourself to the next rival. They slow down, and you are pulled along.",
	Target = "Ahead", Range = 90, Most = 1, Warning = 0.6, Duration = 3, Slow = 0.35, Speed = 0.25,
}
abilities.PetalMage = {
	Hero = "Red Serpent Reaper", Role = "Defensive", Rarity = "Epic", Name = "Snake Grab",
	Text = "A red spirit snake pulls you forward. It also catches you while you fall.",
	Target = "Self", Warp = 21, Travel = 0.5, Rescue = true,
}
abilities.ClockworkRonin = {
	Hero = "Petal Blade Captain", Role = "Offensive", Rarity = "Legendary", Name = "Slippery Season",
	Text = "Cover the track in petals, as slippery as ice. The wind carries you away from it.",
	Target = "Trap", Range = 60, Radius = 24, Most = 5, Lasts = 10, Duration = 4, Slow = 0.5, Speed = 0.12,
}
abilities.BuriedEngine = {
	Hero = "Eyepatch Berserker", Role = "Defensive", Rarity = "Legendary", Name = "Too Angry to Stop",
	Text = "Charge ahead. Nothing can slow, stun or push you.",
	Target = "Self", Duration = 4, Speed = 0.22, Immune = true,
}
abilities.VioletViper = {
	Hero = "Masked Hollow", Role = "Offensive", Rarity = "Ascendant", Name = "Wear My Mask",
	Text = "Put masks on the rivals ahead. They only see through two small holes.",
	Target = "Ahead", Range = 150, Most = 4, Warning = 0.8, Duration = 6, Slow = 0.4, Blind = true,
}
abilities.MirageDancer = {
	Hero = "White Wolf", Role = "Defensive", Rarity = "Ascendant", Name = "Run with the Pack",
	Text = "Spirit wolves run beside you. One of them takes a hit for you.",
	Target = "Self", Duration = 4, Speed = 0.35, Blocks = true,
}
abilities.TwilightEdge = {
	Hero = "Illusion Master", Role = "Offensive", Rarity = "Arcane", Name = "False Road",
	Text = "The rivals ahead see platforms that aren't there. They shimmer a little. You know the real way.",
	Target = "Ahead", Range = 200, Most = 5, Warning = 1, Duration = 7, Slow = 0.3, Fakes = 3, Speed = 0.08,
}
abilities.LastBell = {
	Hero = "The All-Seeing", Role = "Defensive", Rarity = "Secret", Name = "Saw That Coming",
	Text = "Run faster. The first hit or fall is undone, and a hit goes back to its sender.",
	Target = "Self", Duration = 6, Speed = 0.28, Undo = true, TrapProof = true,
}

return RaceConfig
