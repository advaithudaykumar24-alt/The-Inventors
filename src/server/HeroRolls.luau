--!strict
-- Every random roll: which fighter appears, and whether a delivery gets a modifier.
-- Only the server requires this. The odds are all in Shared/Config.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Economy = require(ReplicatedStorage.Shared.Economy)
local Fighters = require(ReplicatedStorage.Shared.Fighters)
local Luck = require(ReplicatedStorage.Shared.Luck)

local HeroRolls = {}

local random = Random.new()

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

-- level is the number of the world. Also returns whether it was rolled with the 2x Luck buff.
function HeroRolls.fighter(level: number, stage: number): (Fighters.Fighter, boolean)
	local isLucky = Luck.isOn()
	local rarity = Config.Rarities[pick(Economy.getOdds(level, stage, isLucky))]
	local heroes = Luck.Groups[level][rarity.Name]
	local isWorld = #heroes.Other == 0 or random:NextNumber() < Config.WorldHeroShare
	local list = if isWorld and #heroes.World > 0 then heroes.World else heroes.Other
	return list[random:NextInteger(1, #list)], isLucky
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
