--!strict
-- Every random roll: which fighter appears, and whether a delivery gets a modifier.
-- Only the server requires this. The odds are all in Shared/Config.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Economy = require(ReplicatedStorage.Shared.Economy)
local Fighters = require(ReplicatedStorage.Shared.Fighters)

local HeroRolls = {}

local random = Random.new()

-- For each level and rarity: the heroes made for that world, and the others.
type Group = { World: { Fighters.Fighter }, Other: { Fighters.Fighter } }
local byLevel: { { [string]: Group } } = {}
for _, fighter in Fighters do
	if fighter.Retired then
		continue
	end
	local group = byLevel[fighter.Level] or {}
	local heroes = group[fighter.Rarity] or { World = {}, Other = {} }
	table.insert(if fighter.World then heroes.World else heroes.Other, fighter)
	group[fighter.Rarity] = heroes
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

-- A hero of this rarity. level is the number of the world.
function HeroRolls.ofRarity(level: number, rarity: string): Fighters.Fighter
	local heroes = byLevel[level][rarity]
	local isWorld = #heroes.Other == 0 or random:NextNumber() < Config.WorldHeroShare
	local list = if isWorld and #heroes.World > 0 then heroes.World else heroes.Other
	return list[random:NextInteger(1, #list)]
end

-- odds has a weight for every rarity, in the order of Config.Rarities.
function HeroRolls.withOdds(level: number, odds: { number }): Fighters.Fighter
	return HeroRolls.ofRarity(level, Config.Rarities[pick(odds)].Name)
end

function HeroRolls.fighter(level: number, stage: number): Fighters.Fighter
	return HeroRolls.ofRarity(level, Config.Rarities[pick(Economy.getStage(level, stage).Odds)].Name)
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
