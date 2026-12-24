--!strict
-- What a hero earns and how likely it is, for any number of worlds. Worlds 1 to 5 give the same numbers as
-- Config does now. A new world needs nothing here: its numbers follow from the formulas.
-- A world only changes money and chances, never how strong a hero is in a race.

local WorldScaling = {}

-- In order, with Secret as the new one.
WorldScaling.Rarities = { "Rare", "Epic", "Legendary", "Ascendant", "Arcane", "Secret" }

-- Yen per second of a Rare is 1. Each rarity earns about 2.5 times as much as the one before.
local INCOME = { 1, 2.5, 6, 15, 40, 100 }
local INCOME_GROWTH = 2.5 -- for rarities after these
local WORLD_GROWTH = 3 -- each world earns 3 times as much as the one before
local STAGES = 10

-- Percent, on the first stage of each world.
local ODDS = {
	{ 70, 22, 6.5, 1.4, 0.1, 0 },
	{ 62.98, 25, 9, 2.6, 0.4, 0.02 },
	{ 55.96, 28, 11.5, 3.8, 0.7, 0.04 },
	{ 47.93, 30, 14.7, 6, 1.3, 0.07 },
	{ 39.9, 32, 18, 8, 2, 0.1 },
	{ 31.85, 34, 21.3, 10, 2.7, 0.15 }, -- BestOdds, and world 6 one day
}
-- Every world after these gets a quarter closer to this, so chances never run away.
local LAST_ODDS = { 20, 33, 28, 14, 4.5, 0.5 }
local CLOSER = 0.25

function WorldScaling.getRarityIncome(rarity: number): number
	return INCOME[rarity] or INCOME[#INCOME] * INCOME_GROWTH ^ (rarity - #INCOME)
end

function WorldScaling.getWorldIncome(world: number): number
	return WORLD_GROWTH ^ (world - 1)
end

-- Yen per second of a hero without relics.
function WorldScaling.getIncome(rarity: number, world: number): number
	return WorldScaling.getRarityIncome(rarity) * WorldScaling.getWorldIncome(world)
end

local function getFirstOdds(world: number): { number }
	if ODDS[world] then
		return ODDS[world]
	end
	local share = 1 - (1 - CLOSER) ^ (world - #ODDS)
	local odds = {}
	for rarity, chance in ODDS[#ODDS] do
		odds[rarity] = chance + (LAST_ODDS[rarity] - chance) * share
	end
	return odds
end

-- The percent chance of each rarity on a stage. hasRarity[6] is whether this world has a Secret hero, and so
-- on: the chance of a rarity without heroes goes to Rare, or the game would roll a hero that doesn't exist.
function WorldScaling.getOdds(world: number, stage: number, hasRarity: { boolean }): { number }
	local from, to = getFirstOdds(world), getFirstOdds(world + 1)
	local odds, rest = {}, 100
	for rarity = 2, #from do
		local exact = if hasRarity[rarity] then from[rarity] + (to[rarity] - from[rarity]) * (stage - 1) / STAGES else 0
		odds[rarity] = math.round(exact * 1000) / 1000
		rest -= odds[rarity]
	end
	odds[1] = math.round(rest * 1000) / 1000
	return odds
end

return WorldScaling
