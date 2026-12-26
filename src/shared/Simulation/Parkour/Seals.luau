--!strict
-- The quick time event of the Ninja Village: at the edge of the roof before some seals, a player presses the keys of
-- all of them, one after the other. Then they turn into lightning and shoot from seal to seal, up between two houses.
-- Shared/VillageRoutes says where the seals are, Server/VillageRoofs builds them,
-- and Client/QuickPrompts shows the keys.
--
-- The order of the keys follows from the player and from how many chains they did before, so their device and the
-- server always agree on it.

local Seals = {}

-- The keys, in the order of their numbers. The first stages only use the first two.
Seals.KEYS = { "Jump", "Dash", "Trick", "Roll" }

-- The keys of a whole chain. done is how many the player did before this one.
function Seals.getKeys(player: Player, done: number, count: number, kinds: number): { number }
	local random = Random.new(player.UserId % 100000 * 100 + done)
	local keys = {}
	for number = 1, count do
		local key = random:NextInteger(1, kinds)
		if number > 2 and key == keys[number - 1] and key == keys[number - 2] then
			key = key % kinds + 1 -- never three times the same
		end
		keys[number] = key
	end
	return keys
end

return Seals
