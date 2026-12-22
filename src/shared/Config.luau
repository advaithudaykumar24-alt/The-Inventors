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

	RunTime = 60, -- seconds to reach the safe zone, counted from the first pickup

	-- Stacking
	MaxStack = 5,
	StackMultipliers = { 1, 1.2, 1.5, 2, 3 }, -- payout for delivering 1 to 5 fighters at once
	ExtraSlowShare = 0.4, -- fighters after the first slow the carrier by this share of their Slow

	-- Wobble runs from 0 (steady) to 1 (topples). A single fighter never topples.
	WalkWobble = { 0, 0.04, 0.08, 0.13, 0.19 }, -- per second at full speed, by stack size
	TurnWobble = 0.06, -- per radian turned, for each fighter above the first
	AirWobble = 0.12, -- per second in the air, for each fighter above the first
	SteadyRate = 0.5, -- lost per second while standing still
	WobbleWarning = 0.6, -- the player is told to stop above this

	-- Most fighters one player can own. Drops to 50 unplaced fighters once selling exists,
	-- because until then a full inventory couldn't be emptied.
	InventoryLimit = 500,

	HouseSpots = 5, -- fighters that can earn at once

	-- Permanent. Bonus is the total at that level: 0.05 means 5% faster than BaseWalkSpeed.
	SpeedBoosts = {
		{ Bonus = 0.05, Price = 500 },
	},
}
