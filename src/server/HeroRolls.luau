--!strict
-- Every random roll: which fighter appears.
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

-- level is the number of the world.
function HeroRolls.fighter(level: number, stage: number): Fighters.Fighter
	local rarity = Config.Rarities[pick(Economy.getStage(level, stage).Odds)]
	local heroes = byLevel[level][rarity.Name]
	local isWorld = #heroes.Other == 0 or random:NextNumber() < Config.WorldHeroShare
	local list = if isWorld and #heroes.World > 0 then heroes.World else heroes.Other
	return list[random:NextInteger(1, #list)]
end

return HeroRolls
