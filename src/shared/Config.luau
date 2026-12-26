--!strict
-- Settings shared by the server and every client. Tune the game here.

return {
	GameName = "Don't Drop the Anime",

	BaseWalkSpeed = 16,
	BaseJumpHeight = 7.2, -- studs
	MinCarrySpeed = 6,

	PickupDistance = 10, -- studs
	PickupCooldown = 0.5, -- seconds between pickup attempts per player

	-- Anyone below this height has fallen off and is returned to the start.
	FallHeight = 35,

	-- Stacking
	MaxStack = 5,
	StackMultipliers = { 1, 1.2, 1.5, 2, 3 }, -- payout for delivering 1 to 5 fighters at once
	ExtraSlowShare = 0.4, -- fighters after the first slow the carrier by this share of their Slow

	MaxPets = 5, -- small copies of owned fighters that follow the player
	InventoryLimit = 50, -- fighters waiting in the inventory. Ones placed in the house don't count.
	SellSeconds = 60, -- a sold fighter pays this many seconds of its income
	AutoSell = { "Rare", "Epic", "Legendary", "Ascendant" }, -- rarities that players can let sell by themselves. Not Arcane.

	OfflineShare = 0.25, -- share of normal income earned while away
	OfflineHours = 8, -- the most time away that pays

	-- Islands on the map, one per player. Must match the server size in the place's settings.
	ServerSize = 6,

	-- The worlds. The code calls a world a level. Each has ten stages, unlocked one by one with
	-- Yen, and the last stage leads to the next world. CourseLayouts has their parkours.
	-- RunTime is the seconds to reach the safe zone, counted from the first pickup.
	-- Income multiplies what the world's fighters earn and pay on delivery.
	-- Prices has one for each stage. Odds are the percent chance of each rarity on the first
	-- stage, in the same order as Rarities. Every stage gets a tenth closer to the next world's
	-- odds (see Economy.Stages), and the last world gets closer to BestOdds.
	BestOdds = { 32, 34, 21.3, 10, 2.7 },
	Levels = {
		{ World = "Ninja Village", RunTime = 140, Income = 1, Odds = { 70, 22, 6.5, 1.4, 0.1 }, Prices = { 0, 1000, 1400, 1900, 2600, 3500, 4900, 6700, 9000, 12000 } },
		{ World = "Bellfall Dunes", RunTime = 55, Income = 3, Odds = { 63, 25, 9, 2.6, 0.4 }, Prices = { 17000, 19000, 22000, 27000, 33000, 40000, 48000, 58000, 68000, 80000 } },
		{ World = "Shardmoon", RunTime = 60, Income = 9, Odds = { 56, 28, 11.5, 3.8, 0.7 }, Prices = { 105000, 130000, 160000, 200000, 250000, 310000, 380000, 470000, 580000, 710000 } },
		{ World = "Oddwick", RunTime = 65, Income = 27, Odds = { 48, 30, 14.7, 6, 1.3 }, Prices = { 810000, 1000000, 1200000, 1500000, 1900000, 2300000, 2800000, 3400000, 4200000, 5200000 } },
		{ World = "Tidewall", RunTime = 75, Income = 81, Odds = { 40, 32, 18, 8, 2 }, Prices = { 6500000, 8000000, 9500000, 11500000, 14000000, 16500000, 20000000, 24000000, 29000000, 35000000 } },
	},

	-- Chance that a hero on the stand is one made for its level's world, once its rarity is picked.
	WorldHeroShare = 0.75,

	-- Lowest to highest. Income multiplies what a placed fighter earns.
	Rarities = {
		{ Name = "Rare", Income = 1, Color = Color3.fromRGB(90, 180, 255) },
		{ Name = "Epic", Income = 2.5, Color = Color3.fromRGB(200, 120, 255) },
		{ Name = "Legendary", Income = 6, Color = Color3.fromRGB(255, 200, 60) },
		{ Name = "Ascendant", Income = 15, Color = Color3.fromRGB(255, 100, 110) },
		{ Name = "Arcane", Income = 40, Color = Color3.fromRGB(110, 255, 225) },
	},

	-- What every player can do, without any hero. Simulation/BasicMoves uses these.
	Moves = {
		DoubleJump = { Strength = 0.85 }, -- share of a normal jump, once in the air
		Dash = { Speed = 38, Time = 0.2, Cooldown = 2.5 }, -- studs per second, and seconds
	},

	-- One for each Class in Fighters. Only heroes the player owns give them: each of the AbilitySlots
	-- holds one owned hero, and two heroes of the same class can't be equipped together.
	-- Cooldown and Time are in seconds. The robot's works by itself and has no cooldown.
	AbilitySlots = 3,
	Abilities = {
		-- Speed forward and Rise upwards, in studs per second, for as long as Time. Strength: how much more for each point of power above 1.
		Ninja = { Name = "Thunder Dash", Sign = "雷", Hint = "Burst up and forward in a spin", Strength = 0.25, Speed = 46, Rise = 24, Time = 0.3, Cooldown = 6 },
		Swordsman = { Name = "Speed Rush", Sign = "速", Hint = "Run much faster for 5 seconds", Strength = 0.35, Time = 5, Cooldown = 12 }, -- how much faster
		Sorcerer = { Name = "Glide", Sign = "風", Hint = "Float down slowly", Strength = 14, Time = 1.6, Cooldown = 6 }, -- fastest fall, studs per second
		Robot = { Name = "Heavy Lifter", Sign = "力", Hint = "Stacks slow you less", Strength = 0.4, Time = 0, Cooldown = 0 }, -- share of the slowdown removed

		-- The ten heroes of the Ninja Village have one of their own (AsianPo's list), named by Ability in Fighters.
		-- Simulation/Powers makes them, and has the other numbers. Time is what it lasts for that hero without relics.
		RescueRush = { Power = true, Rarity = "Rare", Name = "Rescue Rush", Sign = "救", Hint = "A short dash over small gaps and past hazards", Time = 0.28, Cooldown = 5 },
		ChakraPunch = { Power = true, Rarity = "Rare", Name = "Chakra Punch", Sign = "拳", Hint = "Punches hazards out of your way", Time = 0.45, Cooldown = 7 },
		CloneBoost = { Power = true, Rarity = "Rare", Name = "Clone Boost", Sign = "影", Hint = "A shadow clone throws you up, even in the air", Time = 0.4, Cooldown = 7 },
		ByakuganFocus = { Power = true, Rarity = "Epic", Name = "Byakugan Focus", Sign = "白", Hint = "Shows where you land and what is coming", Time = 5, Cooldown = 12 },
		WireShuriken = { Power = true, Rarity = "Epic", Name = "Wire Shuriken", Sign = "糸", Hint = "Pulls you to a ledge nearby, also after a missed jump", Time = 0.5, Cooldown = 9 },
		HeavenlyStomp = { Power = true, Rarity = "Legendary", Name = "Heavenly Stomp", Sign = "天", Hint = "Blasts hazards away and throws you high up", Time = 0.8, Cooldown = 15 },
		CrowSubstitution = { Power = true, Rarity = "Legendary", Name = "Crow Substitution", Sign = "鴉", Hint = "Takes you back to your last safe place", Time = 0.62, Cooldown = 20 },
		NineTailsRampage = { Power = true, Rarity = "Ascendant", Name = "Nine-Tails Rampage", Sign = "尾", Hint = "Run three times as fast and jump twice as high", Time = 8, Cooldown = 30 },
		DeepForest = { Power = true, Rarity = "Ascendant", Name = "Deep Forest Emergence", Sign = "森", Hint = "Roots grow into a path to the next big roof", Time = 10, Cooldown = 30 },
		PerfectSusanoo = { Power = true, Rarity = "Arcane", Name = "Perfect Susanoo", Sign = "須", Hint = "Fly in a giant guardian. Jump goes up, slide goes down", Time = 10, Cooldown = 45 },
	},
	AbilityPower = { Rare = 1, Epic = 1.1, Legendary = 1.2, Ascendant = 1.35, Arcane = 1.5 },

	-- Chance of a modifier for each delivered fighter, by share of the time limit used.
	Luck = {
		{ UpTo = 0.4, Chance = 0.3 },
		{ UpTo = 0.5, Chance = 0.2 },
		{ UpTo = 0.65, Chance = 0.12 },
		{ UpTo = 0.8, Chance = 0.08 },
		{ UpTo = 1, Chance = 0.05 },
	},

	-- The hero squad: heroes run a stage for the player. Shared/Squad has more about it.
	Squad = {
		On = true, -- false turns the whole feature off. Trips and boxes stay in the saves
		Size = 3, -- heroes
		Level = 1, -- the world they run. Only this one works, because they need the routes in VillageRoutes
		-- A trip takes as long as the player's own best time on that stage, but at least LeastTime. On a stage
		-- without a best time it takes TripTime.
		TripTime = 120, -- seconds
		LeastTime = 20,
		RestTime = 12, -- seconds on each of the five wide roofs at most. On short trips they rest less
		-- The boxes for 1 to 5 stages in a row, with one hero in each. After every stage the player can take them
		-- (Bank), or send the squad on to the next stage (Push). A fall drops the ones they had.
		Rows = { 2, 3, 4, 6, 10 },
		PushTime = 25, -- seconds to choose. Without an answer they are banked
		MostBoxes = 40, -- with this many unopened, no new trip starts
		OpenAtOnce = 5, -- boxes. More cards don't fit on a phone
		-- The chance to clear a stage: Chance, and what each hero adds, less StageChance for every stage after the
		-- first. Always between LeastChance and BestChance.
		Chance = 0.55,
		RarityChance = { Rare = 0, Epic = 0.04, Legendary = 0.08, Ascendant = 0.12, Arcane = 0.15 },
		RelicChance = 0.035, -- for relics with a Power of 1 together
		EvolvedChance = 0.04,
		-- Every level of training adds TrainingChance. The prices are in Yen, one for each level.
		TrainingChance = 0.005,
		TrainingPrices = { 100, 250, 600, 1500, 3500, 8000, 18000, 40000, 90000, 200000 },
		StageChance = 0.05,
		LeastChance = 0.05,
		BestChance = 0.95,
		-- How many of the same hero it takes to evolve one, with that one itself.
		Copies = { Rare = 10, Epic = 8, Legendary = 5, Ascendant = 3, Arcane = 2 },
		-- What each Class in Fighters does for the whole squad. The second one comes on top once the hero has
		-- evolved. Two heroes with the same skill count once, so a mixed squad is better.
		SkillNames = { Ninja = "Trailblazer", Swordsman = "Quick March", Sorcerer = "Safe Landing", Robot = "Heavy Lifter" },
		Skills = {
			Ninja = { "Later stages are easier", "Saves the squad from one fall" },
			Swordsman = { "Trips are 15% shorter", "Sometimes brings boxes from a free trip" },
			Sorcerer = { "+5% chance", "Catches one box after a fall" },
			Robot = { "+1 box", "+3 boxes" },
		},
		Gaps = 0.01, -- Ninja: how much less StageChance is
		Shorter = 0.15, -- Swordsman: the share of a trip's time that they save
		FreeTrip = 0.25, -- and the chance of the boxes of one more stage when they come home
		GlideChance = 0.05, -- Sorcerer
		MoreBoxes = { 1, 3 }, -- Robot, before and after evolving
		Promise = 1000, -- the most boxes until an Arcane hero
		-- Boxes that the heroes find while the player is away: one every FindTime seconds, FindMost at most. Players
		-- need enough heroes for a squad.
		FindTime = 900,
		FindMost = 32, -- 8 hours
		-- Every day: a golden box with better odds (the rarities in the order of Config.Rarities), double Yen for the
		-- first deliveries, and three missions. Shared/Daily picks two from Squad and one from Play. SquadService
		-- counts each Kind.
		GoldenOdds = { 0, 70, 24, 5.5, 0.5 },
		DoubleDeliveries = 5,
		MissionBoxes = 2,
		Missions = {
			Squad = {
				{ Id = "Send3", Text = "Send your squad 3 times", Kind = "Sent", Goal = 3, Icon = "person-running", Sign = "走" },
				{ Id = "Open6", Text = "Open 6 boxes", Kind = "Opened", Goal = 6, Icon = "gift-box", Sign = "箱" },
				{ Id = "Clear4", Text = "Clear 4 stages with your squad", Kind = "Cleared", Goal = 4, Icon = "crown", Sign = "勝" },
				{ Id = "Train2", Text = "Train heroes 2 times", Kind = "Trained", Goal = 2, Icon = "lightning-bolt", Sign = "力" },
				{ Id = "Bank5", Text = "Bring home 5 boxes", Kind = "Banked", Goal = 5, Icon = "house", Sign = "家" },
			},
			Play = {
				{ Id = "Deliver3", Text = "Deliver 3 heroes yourself", Kind = "Heroes", Goal = 3, Icon = "star", Sign = "星" },
				{ Id = "Pair1", Text = "Deliver 2 heroes in one run", Kind = "Pairs", Goal = 1, Icon = "backpack", Sign = "双" },
				{ Id = "Runs2", Text = "Make 2 deliveries", Kind = "Runs", Goal = 2, Icon = "star", Sign = "星" },
			},
		},
		-- The heroes of the week, in turn. FeaturedShare of the heroes of the same rarity in boxes are this one.
		-- So a hero that is the only one of its rarity makes no sense here.
		Featured = { "BambooBlade", "InkWitch", "GearGuardian", "BeetleGuard", "NightOwl", "RootQueen" },
		FeaturedShare = 0.8,
		OfferTime = 15, -- seconds to choose "Save them!"
		LeastRescueTime = 25, -- seconds. Usually it is the run time of the world, for the part that is left
		BoxSlow = 0.12, -- like Slow in Fighters, for each box in a rescue
		MostCarried = 3, -- boxes in a rescue. With more, each one stands for several
		Gift = { "RookieNinja", "MossScout", "PaperFox" }, -- once, for players without any heroes
	},

	-- The Lantern Maw: a giant paper lantern that chases players over the last stage of the Ninja Village while
	-- they carry heroes. Server/BossChase decides where it is, and Client/BossClient draws it.
	Boss = {
		On = true, -- false turns it off
		Level = 1,
		Stage = 10,
		Behind = 60, -- studs. It is never farther behind the player than this
		Speed = 5.5, -- studs per second, slower than five heroes. So it only catches players who stop too long
		Reach = 6, -- how close it has to come
		StopBefore = 24, -- studs before the end platform, where it gives up
	},

	-- Every hero has two stats: Money, how much more it earns, and Power, how much stronger its ability is. New heroes
	-- start with the lowest grade of both, and players reroll one at a time for Yen. Odds are in percent, 100 together,
	-- and the screen shows them. The Power of stats and relics is added up, and MaxAbilityPower is still the limit.
	-- Only for Yen: selling rolls for Robux would bring in Roblox's paid random item rules.
	Stats = {
		Price = 100, -- Yen for a roll of a Rare hero of the first world. Others cost as many times more as they earn
		Grades = {
			{ Name = "D", Odds = 40, Yen = 0, Power = 0, Color = Color3.fromRGB(176, 182, 198) },
			{ Name = "C", Odds = 28, Yen = 0.1, Power = 0.03, Color = Color3.fromRGB(112, 224, 128) },
			{ Name = "B", Odds = 18, Yen = 0.2, Power = 0.06, Color = Color3.fromRGB(92, 172, 255) },
			{ Name = "A", Odds = 9, Yen = 0.35, Power = 0.1, Color = Color3.fromRGB(208, 122, 255) },
			{ Name = "S", Odds = 4, Yen = 0.6, Power = 0.16, Color = Color3.fromRGB(255, 200, 64) },
			{ Name = "SS", Odds = 1, Yen = 1, Power = 0.25, Color = Color3.fromRGB(255, 92, 122) },
		},
	},

	-- The level of a player. Shared/Levels has the rules. The first one takes First XP, and each one after it More
	-- than the one before.
	PlayerLevels = {
		Most = 100,
		First = 100,
		More = 40,
		Yen = 0.01, -- more Yen for each level, from everything that heroes and deliveries earn
		GoldenEvery = 5, -- levels until the next golden box
		-- For a run, and for each hero in it. The other names are kinds that PlayerData.countDaily counts.
		XP = { Run = 20, Hero = 20, Cleared = 15, Opened = 5, Mission = 40 },
		NewHero = { Rare = 25, Epic = 50, Legendary = 100, Ascendant = 200, Arcane = 500 }, -- the first one of each
	},

	-- Legacy: with every stage of every world unlocked, players can start the worlds and their Yen again. They keep
	-- everything else, and earn more for good.
	Legacy = {
		On = true, -- false hides it. Players keep what they have
		Yen = 0.25, -- more Yen for each Legacy, from everything that heroes and deliveries earn
		Most = 10,
	},

	-- One event at a time, the same for everyone on the server. EventService runs them.
	-- Times are in seconds. Reward and Luck multiply deliveries and the modifier chance.
	Events = {
		Every = 180, -- from the start of one to the start of the next
		Warning = 10, -- the countdown before it starts
		Length = 40,
		List = {
			{ Name = "Gravity Surge", About = "Jump higher and farther!", Color = Color3.fromRGB(150, 95, 255), Reward = 1, Luck = 1, Lift = 0.4 }, -- share of gravity taken away
			{ Name = "Spirit Storm", About = "Double modifier luck!", Color = Color3.fromRGB(40, 190, 170), Reward = 1, Luck = 2 },
			{ Name = "Slippery Course", About = "Icy platforms, x1.5 Yen!", Color = Color3.fromRGB(60, 165, 245), Reward = 1.5, Luck = 1, Slide = 0.16 }, -- seconds to change direction
		},
	},

	-- Which modifier it is. A Weight of 40 is twice as likely as 20.
	Modifiers = {
		{ Name = "Blazing", Weight = 25, Income = 2 },
		{ Name = "Shadow", Weight = 16, Income = 2.5 },
		{ Name = "Golden", Weight = 10, Income = 3 },
		{ Name = "Storm", Weight = 6, Income = 4 },
		{ Name = "Cosmic", Weight = 3, Income = 6 },
	},

	-- Each house replaces the one before. Spots is how many fighters can earn at once.
	Houses = {
		{ Spots = 5, Price = 0 },
		{ Spots = 8, Price = 2500 },
		{ Spots = 12, Price = 25000 },
		{ Spots = 16, Price = 200000 },
		{ Spots = 20, Price = 1500000 },
	},

	-- The big leaps of the Ninja Village. A perfect landing with heroes can turn up a golden box. It counts once it is
	-- at the end of the course.
	Leap = { BoxChance = 0.06 },

	-- Permanent. Bonus is the total at that level: 0.05 means 5% faster than BaseWalkSpeed.
	SpeedBoosts = {
		{ Bonus = 0.05, Price = 500 },
		{ Bonus = 0.1, Price = 3000 },
		{ Bonus = 0.15, Price = 20000 },
		{ Bonus = 0.2, Price = 150000 },
		{ Bonus = 0.25, Price = 1000000 },
	},

	-- Permanent, and sold separately from speed. Bonus is the total at that level.
	JumpBoosts = {
		{ Bonus = 0.05, Price = 500 },
		{ Bonus = 0.1, Price = 3000 },
		{ Bonus = 0.15, Price = 20000 },
		{ Bonus = 0.2, Price = 150000 },
		{ Bonus = 0.25, Price = 1000000 },
	},

	-- Permanent. Multiplier is the total at that level: 1.25 means deliveries pay 25% more.
	DeliveryBonuses = {
		{ Multiplier = 1.25, Price = 750 },
		{ Multiplier = 1.5, Price = 4000 },
		{ Multiplier = 2, Price = 30000 },
		{ Multiplier = 2.5, Price = 200000 },
		{ Multiplier = 3, Price = 1200000 },
	},

	-- Relics raise what their wearer earns (Yen), and how strong its ability is (Power). Power only
	-- counts for heroes of the relic's own world. Each has one to three stars, and Stars has one
	-- entry for each. 0.1 means +10%.
	RelicsPerFighter = 3,
	MaxAbilityPower = 2, -- rarity and relics together, or players would fly over the parkour
	RelicRarities = {
		{ Name = "Common", Color = Color3.fromRGB(190, 196, 208), Stars = { { Yen = 0.1, Power = 0.03 }, { Yen = 0.2, Power = 0.06 }, { Yen = 0.3, Power = 0.09 } } },
		{ Name = "Uncommon", Color = Color3.fromRGB(104, 222, 122), Stars = { { Yen = 0.4, Power = 0.13 }, { Yen = 0.5, Power = 0.16 }, { Yen = 0.6, Power = 0.19 } } },
		{ Name = "Rare", Color = Color3.fromRGB(84, 168, 255), Stars = { { Yen = 0.7, Power = 0.23 }, { Yen = 0.8, Power = 0.26 }, { Yen = 0.9, Power = 0.29 } } },
		{ Name = "Fabled", Color = Color3.fromRGB(206, 112, 255), Stars = { { Yen = 1, Power = 0.33 }, { Yen = 1.1, Power = 0.36 }, { Yen = 1.2, Power = 0.39 } } },
		{ Name = "Divine", Color = Color3.fromRGB(255, 204, 72), Stars = { { Yen = 1.3, Power = 0.43 }, { Yen = 1.4, Power = 0.46 }, { Yen = 1.5, Power = 0.49 } } },
	},

	-- Level is the number of the relic's world. A world needs at least one relic of each rarity
	-- before it can have chests, and RelicModels needs a design for each relic and chest.
	Relics = {
		{ Name = "Initiate's Bandana", Level = 1, Rarity = "Common" },
		{ Name = "Stray Scroll", Level = 1, Rarity = "Common" },
		{ Name = "Tarnished Steel", Level = 1, Rarity = "Common" },
		{ Name = "Silent Clog", Level = 1, Rarity = "Uncommon" },
		{ Name = "Amber Vial", Level = 1, Rarity = "Uncommon" },
		{ Name = "Paper Talisman", Level = 1, Rarity = "Uncommon" },
		{ Name = "Woven Vest", Level = 1, Rarity = "Rare" },
		{ Name = "Crimson Fan", Level = 1, Rarity = "Rare" },
		{ Name = "Silver Flute", Level = 1, Rarity = "Rare" },
		{ Name = "The Hungry Blade", Level = 1, Rarity = "Fabled" },
		{ Name = "Amber Gourd", Level = 1, Rarity = "Fabled" },
		{ Name = "The Ninth Seal", Level = 1, Rarity = "Fabled" },
		{ Name = "The Sage's Eye", Level = 1, Rarity = "Divine" },
		{ Name = "Twin Dawn Rings", Level = 1, Rarity = "Divine" },
		{ Name = "The First Fruit", Level = 1, Rarity = "Divine" },
	},

	-- Percent chance of each relic rarity, in the same order as RelicRarities, and then of one, two
	-- or three stars. The relics of one rarity are equally likely. The shop shows these. Selling
	-- chests for Robux would bring in Roblox's paid random item rules.
	ChestKinds = {
		Wooden = { Odds = { 60, 27, 10, 2.7, 0.3 }, Stars = { 70, 25, 5 } },
		Silver = { Odds = { 25, 35, 27, 11.5, 1.5 }, Stars = { 50, 35, 15 } },
		Golden = { Odds = { 0, 15, 45, 32, 8 }, Stars = { 25, 45, 30 } },
	},
	-- Each world has its own chests, which only hold relics of that world.
	Crates = {
		{ Name = "Ninja Wooden Chest", Level = 1, Kind = "Wooden", Price = 250 },
		{ Name = "Ninja Silver Chest", Level = 1, Kind = "Silver", Price = 5000 },
		{ Name = "Ninja Golden Chest", Level = 1, Kind = "Golden", Price = 100000 },
	},
}
