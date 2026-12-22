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

	RunTime = 30, -- seconds to reach the safe zone, counted from the first pickup

	-- Stacking
	MaxStack = 5,
	StackMultipliers = { 1, 1.2, 1.5, 2, 3 }, -- payout for delivering 1 to 5 fighters at once
	ExtraSlowShare = 0.4, -- fighters after the first slow the carrier by this share of their Slow

	InventoryLimit = 50, -- fighters waiting in the inventory. Ones placed in the house don't count.
	SellSeconds = 60, -- a sold fighter pays this many seconds of its income

	OfflineShare = 0.25, -- share of normal income earned while away
	OfflineHours = 8, -- the most time away that pays

	-- Islands on the map, one per player. Must match the server size in the place's settings.
	ServerSize = 6,

	-- Parkour levels, unlocked with Yen. MapBuilder holds the courses.
	Levels = {
		{ Price = 0 },
		{ Price = 6000 },
	},

	-- Each house replaces the one before. Spots is how many fighters can earn at once.
	Houses = {
		{ Spots = 5, Price = 0 },
		{ Spots = 8, Price = 2500 },
		{ Spots = 12, Price = 25000 },
		{ Spots = 16, Price = 200000 },
		{ Spots = 20, Price = 1500000 },
	},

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
}
