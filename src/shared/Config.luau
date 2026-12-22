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
}
