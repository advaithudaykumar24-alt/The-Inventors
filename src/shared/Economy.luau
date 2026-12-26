--!strict
-- What a fighter earns, and what the shop sells. The server charges and pays with these,
-- and the screen shows the same numbers.

local Config = require(script.Parent.Config)
local Fighters = require(script.Parent.Fighters)
local Levels = require(script.Parent.Levels)

export type ShopItem = {
	Id: string,
	Name: string,
	OwnedName: string, -- in the list of things the player has
	Attribute: string, -- the player attribute that shows the level they own
	Levels: { { [string]: any } }, -- the next level to buy is Levels[owned level + 1]
	Describe: (level: { [string]: any }, number: number) -> string,
}

-- The two stats of a fighter, by the place of their grade in Config.Stats, and how often they were rerolled. Only
-- fighters that were rerolled have them.
export type Stat = "Yen" | "Power"
export type Stats = { Yen: number, Power: number, Rolls: number }

-- A fighter someone owns. Relics is a list of ids from Economy.Relics. Evolved only makes it better in the
-- hero squad: see Shared/Squad. Level and XP are for Shared/Levels.
export type Owned = { Id: string, Modifier: string?, Relics: { string }?, Pet: boolean?, Ability: number?, Evolved: boolean?, Level: number?, XP: number?, Stats: Stats? }

-- One stage of a world. Level is the number of the world.
export type Stage = { Level: number, Stage: number, World: string, Price: number, Odds: { number } }

local Economy = {}

-- Every stage of every world in one row, in the order they are unlocked. A player's progress is
-- the number of the last one they own.
Economy.Stages = {} :: { Stage }
Economy.StagesPerWorld = #Config.Levels[1].Prices
for level, world in Config.Levels do
	local goal = if Config.Levels[level + 1] then Config.Levels[level + 1].Odds else Config.BestOdds
	for number, price in world.Prices do
		local odds: { number } = {}
		for index, chance in world.Odds do
			local exact = chance + (goal[index] - chance) * (number - 1) / #world.Prices
			odds[index] = math.round(exact * 100) / 100
		end
		table.insert(Economy.Stages, { Level = level, Stage = number, World = world.World, Price = price, Odds = odds })
	end
end

-- How much more Yen a player earns because of their Legacies. 1 is normal. PlayerData sets the attribute.
function Economy.getLegacyYen(player: Player): number
	local count = player:GetAttribute("Legacy")
	return 1 + Config.Legacy.Yen * (if type(count) == "number" then count else 0)
end

function Economy.getProgress(level: number, stage: number): number
	return (level - 1) * Economy.StagesPerWorld + stage
end

function Economy.getStage(level: number, stage: number): Stage
	return Economy.Stages[Economy.getProgress(level, stage)]
end

-- In the order the shop shows them.
Economy.Shop = {
	{
		Id = "House",
		Name = "Bigger house",
		OwnedName = "House",
		Attribute = "HouseSize",
		Levels = Config.Houses :: any,
		Describe = function(level: { [string]: any })
			return `{level.Spots} fighter spots`
		end,
	},
	{
		Id = "Level",
		Name = "Next stage",
		OwnedName = "Highest stage",
		Attribute = "Progress",
		Levels = Economy.Stages :: any,
		Describe = function(stage: { [string]: any })
			return `{stage.World}, Stage {stage.Stage}`
		end,
	},
	{
		Id = "Speed",
		Name = "Speed boost",
		OwnedName = "Speed boost",
		Attribute = "SpeedLevel",
		Levels = Config.SpeedBoosts :: any,
		Describe = function(level: { [string]: any })
			return `+{math.round(level.Bonus * 100)}% speed`
		end,
	},
	{
		Id = "Jump",
		Name = "Jump boost",
		OwnedName = "Jump boost",
		Attribute = "JumpLevel",
		Levels = Config.JumpBoosts :: any,
		Describe = function(level: { [string]: any })
			return `+{math.round(level.Bonus * 100)}% jump height`
		end,
	},
	{
		Id = "DeliveryBonus",
		Name = "Delivery bonus",
		OwnedName = "Delivery bonus",
		Attribute = "DeliveryLevel",
		Levels = Config.DeliveryBonuses :: any,
		Describe = function(level: { [string]: any })
			return `Deliveries pay x{level.Multiplier}`
		end,
	},
} :: { ShopItem }

function Economy.getShopItem(id: string): ShopItem?
	for _, item in Economy.Shop do
		if item.Id == id then
			return item
		end
	end
	return nil
end

-- How many fighters can earn at once in this size of house.
function Economy.getHouseSpots(houseSize: number): number
	return Config.Houses[math.clamp(houseSize, 1, #Config.Houses)].Spots
end

-- Finds the entry with this name in a list from Config.
local function findNamed(list: { { [string]: any } }, name: string?): { [string]: any }?
	for _, entry in list do
		if entry.Name == name then
			return entry
		end
	end
	return nil
end

function Economy.getRarity(fighterId: string): { [string]: any }?
	local fighter = Fighters[fighterId]
	return if fighter then findNamed(Config.Rarities :: any, fighter.Rarity) else nil
end

-- One relic with its stars. Id is what saves and requests use, such as "Stray Scroll|2".
export type Relic = {
	Id: string,
	Name: string,
	Star: number,
	Title: string, -- the name with its stars
	Level: number, -- the number of its world
	Rarity: { Name: string, Color: Color3, [string]: any },
	Yen: number,
	Power: number,
}

-- Every relic with every number of stars, from the weakest to the strongest.
Economy.Relics = {} :: { Relic }
local relicsById: { [string]: Relic } = {}
for _, rarity in Config.RelicRarities do
	for star, bonus in rarity.Stars do
		for _, relic in Config.Relics do
			if relic.Rarity == rarity.Name then
				local entry: Relic = {
					Id = `{relic.Name}|{star}`,
					Name = relic.Name,
					Star = star,
					Title = `{relic.Name} {string.rep("★", star)}`,
					Level = relic.Level,
					Rarity = rarity :: any,
					Yen = bonus.Yen,
					Power = bonus.Power,
				}
				table.insert(Economy.Relics, entry)
				relicsById[entry.Id] = entry
			end
		end
	end
end

function Economy.getRelic(id: string): Relic?
	return relicsById[id]
end

function Economy.getCrate(name: string): { [string]: any }?
	return findNamed(Config.Crates :: any, name)
end

-- Turns a random number from 0 to 1 into a place in a list of chances. A chance of 0 never wins.
local function pickPlace(chances: { number }, roll: number): number
	local total = 0
	for _, chance in chances do
		total += chance
	end
	local left = roll * total
	local picked = 1
	for index, chance in chances do
		if chance > 0 then
			picked = index
			left -= chance
			if left < 0 then
				break
			end
		end
	end
	return picked
end

local function getRelicsOf(level: number, rarity: string): { string }
	local names = {}
	for _, relic in Config.Relics do
		if relic.Level == level and relic.Rarity == rarity then
			table.insert(names, relic.Name)
		end
	end
	return names
end

-- The id of the relic a chest gives, from three random numbers from 0 to 1: for the rarity, for
-- which relic it is, and for its stars.
function Economy.pickRelic(crate: { [string]: any }, first: number, second: number, third: number): string
	local kind = (Config.ChestKinds :: any)[crate.Kind]
	local rarity = Config.RelicRarities[pickPlace(kind.Odds, first)]
	local names = getRelicsOf(crate.Level, rarity.Name)
	local name = names[math.min(math.floor(second * #names) + 1, #names)]
	return `{name}|{pickPlace(kind.Stars, third)}`
end

-- The percent chance that a chest gives exactly this relic with these stars.
function Economy.getRelicChance(crate: { [string]: any }, relic: Relic): number
	local kind = (Config.ChestKinds :: any)[crate.Kind]
	for index, rarity in Config.RelicRarities do
		if rarity.Name == relic.Rarity.Name then
			return kind.Odds[index] / #getRelicsOf(relic.Level, rarity.Name) * kind.Stars[relic.Star] / 100
		end
	end
	return 0
end

-- The same name, or nil if the game no longer has that modifier. Saves can still hold old ones,
-- such as Frozen, and those heroes count as normal.
function Economy.getModifier(name: string?): string?
	return if findNamed(Config.Modifiers :: any, name) then name else nil
end

-- The place of a stat's grade in Config.Stats. 1 is the lowest.
function Economy.getGrade(owned: Owned, stat: Stat): number
	local stats = owned.Stats
	return if not stats then 1 elseif stat == "Yen" then stats.Yen else stats.Power
end

function Economy.getRolls(owned: Owned): number
	return if owned.Stats then owned.Stats.Rolls else 0
end

-- Whether a fighter has a stat above the lowest grade.
function Economy.hasStats(owned: Owned): boolean
	return Economy.getGrade(owned, "Yen") > 1 or Economy.getGrade(owned, "Power") > 1
end

-- Yen for rerolling one stat of this fighter.
function Economy.getRollPrice(fighterId: string): number
	return math.floor(Config.Stats.Price * Economy.getIncome({ Id = fighterId }))
end

-- Yen for the rest of this fighter's level, or nothing at the highest one.
function Economy.getLevelPrice(owned: Owned): number?
	local needed = Levels.getNeeded(Levels.get(owned))
	return if needed then math.max(math.ceil((needed - (owned.XP or 0)) * Config.HeroLevels.Price * Economy.getIncome({ Id = owned.Id })), 1) else nil
end

-- The grade that a random number from 0 to 1 gives.
function Economy.pickGrade(roll: number): number
	local odds: { number } = {}
	for place, grade in Config.Stats.Grades do
		odds[place] = grade.Odds
	end
	return pickPlace(odds, roll)
end

-- Yen per second while placed in a house:
-- base x rarity x level x modifier x (1 + its relic bonuses) x (1 + its Money stat).
function Economy.getIncome(owned: Owned): number
	local fighter = Fighters[owned.Id]
	if not fighter then
		return 0
	end
	local rarity = Economy.getRarity(owned.Id)
	local modifier = findNamed(Config.Modifiers :: any, owned.Modifier)
	local bonus = 0
	for _, id in owned.Relics or {} do
		local relic = Economy.getRelic(id)
		bonus += if relic then relic.Yen else 0
	end
	return fighter.BaseIncome
		* (if rarity then rarity.Income else 1)
		* Config.Levels[fighter.Level].Income
		* (if modifier then modifier.Income else 1)
		* (1 + bonus)
		* (1 + Config.Stats.Grades[Economy.getGrade(owned, "Yen")].Yen)
		* (1 + Levels.getYen(Levels.get(owned)))
end

-- Whether a relic's Power counts for this fighter: only for heroes of the relic's own world.
function Economy.hasPower(fighterId: string, relic: Relic): boolean
	local fighter = Fighters[fighterId]
	return fighter ~= nil and fighter.Level == relic.Level
end

-- The Power of all its relics together. 0.5 is 50%.
function Economy.getRelicPower(owned: Owned): number
	local power = 0
	for _, id in owned.Relics or {} do
		local relic = Economy.getRelic(id)
		power += if relic and Economy.hasPower(owned.Id, relic) then relic.Power else 0
	end
	return power
end

-- How strong a fighter's ability is, from its rarity, its relics, its Power stat and its level. 1 is normal.
function Economy.getAbilityPower(owned: Owned): number
	local fighter = Fighters[owned.Id]
	if not fighter then
		return 1
	end
	local power = Economy.getRelicPower(owned) + Config.Stats.Grades[Economy.getGrade(owned, "Power")].Power + Levels.getPower(Levels.get(owned))
	return math.min((Config.AbilityPower :: any)[fighter.Rarity] * (1 + power), Config.MaxAbilityPower)
end

-- The name of its model in ReplicatedStorage.FighterPictures. Evolved heroes have another look.
function Economy.getPicture(owned: Owned): string
	return (if owned.Modifier then `{owned.Id}/{owned.Modifier}` else owned.Id) .. (if owned.Evolved then "+" else "")
end

-- Yen for selling a fighter. Relics don't count, because the player gets them back. Stats and levels don't either.
function Economy.getSellPrice(owned: Owned): number
	return math.floor(Economy.getIncome({ Id = owned.Id, Modifier = owned.Modifier }) * Config.SellSeconds)
end

return Economy
