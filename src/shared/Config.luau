--!strict
-- Settings shared by the server and every client. Tune the game here.

return {
	GameName = "Don't Drop the Anime",

	BaseWalkSpeed = 16,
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

	-- Most fighters one player can own. Drops to 50 unplaced fighters once selling exists,
	-- because until then a full inventory couldn't be emptied.
	InventoryLimit = 500,

	-- Islands on the map, one per player. Must match the server size in the place's settings.
	ServerSize = 6,

	-- Parkour levels, unlocked with Yen. MapBuilder holds the courses.
	Levels = {
		{ Price = 0 },
		{ Price = 6000 },
	},

	HouseSpots = 5, -- fighters that can earn at once

	-- Permanent. Bonus is the total at that level: 0.05 means 5% faster than BaseWalkSpeed.
	SpeedBoosts = {
		{ Bonus = 0.05, Price = 500 },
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
