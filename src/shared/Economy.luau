--!strict
-- What a fighter earns. The server pays with this, and the screen shows the same number.

local Fighters = require(script.Parent.Fighters)

local Economy = {}

-- Yen per second while placed in a house. Rarity, level, modifiers and relics join in later.
function Economy.getIncome(fighterId: string): number
	local fighter = Fighters[fighterId]
	if not fighter then
		return 0
	end
	return (fighter :: any).BaseIncome or 1
end

return Economy
