--!strict
-- Every random roll: which fighter appears, and whether a delivery gets a modifier.
-- Only the server requires this. The odds are all in Shared/Config.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Fighters = require(ReplicatedStorage.Shared.Fighters)

local HeroRolls = {}

local random = Random.new()

local byLevel: { { [string]: Fighters.Fighter } } = {}
for _, fighter in Fighters do
	local group = byLevel[fighter.Level] or {}
	group[fighter.Rarity] = fighter
	byLevel[fighter.Level] = group
end

-- Picks a position in the list. A weight of 40 is twice as likely as a weight of 20.
local function pick(weights: { number }): number
	local total = 0
	for _, weight in weights do
		total += weight
	end
	local roll = random:NextNumber() * total
	for index, weight in weights do
		roll -= weight
		if roll < 0 then
			return index
		end
	end
	return 1
end

local modifierWeights: { number } = {}
for index, modifier in Config.Modifiers do
	modifierWeights[index] = modifier.Weight
end

function HeroRolls.fighter(level: number): Fighters.Fighter
	local rarity = Config.Rarities[pick(Config.Levels[level].Odds)]
	return byLevel[level][rarity.Name]
end

-- The chance of a modifier for finishing with this much of the time limit used, from 0 to 1.
function HeroRolls.modifierChance(shareUsed: number): number
	for _, row in Config.Luck do
		if shareUsed <= row.UpTo then
			return row.Chance
		end
	end
	return Config.Luck[#Config.Luck].Chance
end

-- Luck only decides whether there is a modifier, never which one.
function HeroRolls.modifier(chance: number): string?
	if random:NextNumber() >= chance then
		return nil
	end
	return Config.Modifiers[pick(modifierWeights)].Name
end

return HeroRolls
