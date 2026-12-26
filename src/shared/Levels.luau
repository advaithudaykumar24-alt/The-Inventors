--!strict
-- The level of a hero. It never goes down, and every one makes the hero earn more, makes its ability stronger and
-- helps the squad. Heroes get XP from runs and trips, and players can also pay Yen for the rest of a level. The
-- numbers are in Config.HeroLevels. PlayerData counts the XP, and Economy uses what a level gives.

local Config = require(script.Parent.Config)

local Numbers = Config.HeroLevels

-- Any fighter that someone owns. Without a Level it is at 1, and without XP at the start of its level.
export type Hero = { Level: number?, XP: number? }

local Levels = {}

function Levels.get(hero: Hero): number
	return math.clamp(hero.Level or 1, 1, Numbers.Most)
end

-- The XP from this level to the next one, or nothing at the highest.
function Levels.getNeeded(level: number): number?
	return if level < Numbers.Most then Numbers.First + Numbers.More * (level - 1) else nil
end

-- All the XP that a hero has ever had, with what its levels took.
function Levels.getTotal(hero: Hero): number
	local total = hero.XP or 0
	for level = 1, Levels.get(hero) - 1 do
		total += Levels.getNeeded(level) or 0
	end
	return total
end

-- Gives a hero XP, and returns how many levels it went up.
function Levels.add(hero: Hero, amount: number): number
	local before = Levels.get(hero)
	local level, xp = before, (hero.XP or 0) + math.max(amount, 0)
	local needed = Levels.getNeeded(level)
	while needed and xp >= needed do
		xp -= needed
		level += 1
		needed = Levels.getNeeded(level)
	end
	hero.Level = if level > 1 then level else nil
	hero.XP = if needed and xp > 0 then xp else nil
	return level - before
end

-- How much more a hero of this level earns. 0.5 is 50%.
function Levels.getYen(level: number): number
	return Numbers.Yen * (level - 1)
end

-- The same for its ability.
function Levels.getPower(level: number): number
	return Numbers.Power * (level - 1)
end

-- What it adds to the chance of a squad, from 0 to 1.
function Levels.getChance(level: number): number
	return Numbers.Chance * (level - 1)
end

return Levels
