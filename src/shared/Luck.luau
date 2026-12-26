--!strict
-- The 2x Luck server buff: whether it is on, and the chances of the stands with it. The server's
-- BuffService turns it on. While it is on, Workspace has the attribute LuckEndsAt, in server time.
-- Chests in town are not affected.

local Workspace = game:GetService("Workspace")

local Config = require(script.Parent.Config)
local Economy = require(script.Parent.Economy)
local Fighters = require(script.Parent.Fighters)

local ATTRIBUTE = "LuckEndsAt"

local Luck = {}

function Luck.isOn(): boolean
	return type(Workspace:GetAttribute(ATTRIBUTE)) == "number"
end

-- Seconds.
function Luck.getLeft(): number
	local endsAt = Workspace:GetAttribute(ATTRIBUTE)
	return if type(endsAt) == "number" then math.max(endsAt - Workspace:GetServerTimeNow(), 0) else 0
end

function Luck.onChanged(callback: () -> ()): RBXScriptConnection
	return Workspace:GetAttributeChangedSignal(ATTRIBUTE):Connect(callback)
end

-- The percent chance of each rarity on a stand right now.
function Luck.getOdds(level: number, stage: number): { number }
	return Economy.getOdds(level, stage, Luck.isOn())
end

-- For each world and rarity: the heroes made for that world, and the others.
export type Group = { World: { Fighters.Fighter }, Other: { Fighters.Fighter } }
Luck.Groups = {} :: { { [string]: Group } }
for _, fighter in Fighters do
	if fighter.Retired then
		continue
	end
	local group = Luck.Groups[fighter.Level] or {}
	local heroes = group[fighter.Rarity] or { World = {}, Other = {} }
	table.insert(if fighter.World then heroes.World else heroes.Other, fighter)
	group[fighter.Rarity] = heroes
	Luck.Groups[fighter.Level] = group
end

-- The percent chance of every hero that can be on this stand, the most common rarity first.
function Luck.getHeroes(level: number, stage: number, isLucky: boolean): { { Id: string, Rarity: number, Chance: number } }
	local odds = Economy.getOdds(level, stage, isLucky)
	local list = {}
	for index, rarity in Config.Rarities do
		local heroes = Luck.Groups[level][rarity.Name]
		local share = if #heroes.Other == 0 then 1 elseif #heroes.World == 0 then 0 else Config.WorldHeroShare
		for _, fighter in heroes.World do
			table.insert(list, { Id = fighter.Id, Rarity = index, Chance = odds[index] * share / #heroes.World })
		end
		for _, fighter in heroes.Other do
			table.insert(list, { Id = fighter.Id, Rarity = index, Chance = odds[index] * (1 - share) / #heroes.Other })
		end
	end
	table.sort(list, function(a, b)
		if a.Rarity ~= b.Rarity then
			return a.Rarity < b.Rarity
		elseif a.Chance ~= b.Chance then
			return a.Chance > b.Chance
		end
		return a.Id < b.Id
	end)
	return list
end

return Luck
