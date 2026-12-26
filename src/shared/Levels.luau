--!strict
-- The level of a player. It never goes down, and every one gives a little more Yen for good. The numbers are in
-- Config.PlayerLevels. PlayerData counts the XP, and Client/LevelBar shows it.

local Config = require(script.Parent.Config)

local Numbers = Config.PlayerLevels

local Levels = {}

-- The XP from this level to the next one, or nothing at the highest.
function Levels.getNeeded(level: number): number?
	return if level < Numbers.Most then Numbers.First + Numbers.More * (level - 1) else nil
end

-- Adds XP, and returns the new level and the XP in it.
function Levels.add(level: number, xp: number, more: number): (number, number)
	xp += more
	local needed = Levels.getNeeded(level)
	while needed and xp >= needed do
		xp -= needed
		level += 1
		needed = Levels.getNeeded(level)
	end
	return level, if needed then xp else 0
end

-- What everything that pays Yen is multiplied by at this level. 1 is normal.
function Levels.getYen(level: number): number
	return 1 + Numbers.Yen * (math.clamp(level, 1, Numbers.Most) - 1)
end

-- How many golden boxes the levels after `from`, up to `to`, give.
function Levels.countGolden(from: number, to: number): number
	return to // Numbers.GoldenEvery - from // Numbers.GoldenEvery
end

-- A value that PlayerData keeps on the player. Attributes have no room left: all of a player's together have to
-- fit in 1,024 bytes.
local function getValue(player: Player, folder: string, name: string): number?
	local values = player:FindFirstChild(folder)
	local value = values and values:FindFirstChild(name)
	return if value and value:IsA("IntValue") then value.Value else nil
end

-- 1 until the save has loaded.
function Levels.get(player: Player): number
	return math.max(getValue(player, "leaderstats", "Level") or 1, 1)
end

function Levels.getXP(player: Player): number
	return getValue(player, "Progress", "XP") or 0
end

return Levels
