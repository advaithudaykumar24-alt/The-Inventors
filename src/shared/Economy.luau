--!strict
-- What a fighter earns, and what the shop sells. The server charges and pays with these,
-- and the screen shows the same numbers.

local Config = require(script.Parent.Config)
local Fighters = require(script.Parent.Fighters)
local RaceConfig = require(script.Parent.Race.RaceConfig)
local RaceMath = require(script.Parent.Race.RaceMath)

export type ShopItem = {
	Id: string,
	Name: string,
	OwnedName: string, -- in the list of things the player has
	Attribute: string, -- the player attribute that shows the level they own
	Levels: { { [string]: any } }, -- the next level to buy is Levels[owned level + 1]
	Describe: (level: { [string]: any }, number: number) -> string,
}

-- A fighter someone owns. Relics is a list of ids from Economy.Relics.
export type Owned = { Id: string, Modifier: string?, Relics: { string }?, Pet: boolean?, Ability: number? }

-- One stage of a world. Level is the number of the world.
export type Stage = { Level: number, Stage: number, World: string, Price: number, Odds: { number } }

local Economy = {}

-- Every stage of every world in one row, in the order they are unlocked. A player's progress is
-- the number of the last one they own.
Economy.Stages = {} :: { Stage }
Economy.StagesPerWorld = #Config.Levels[1].Prices

local function hasHero(level: number, rarity: string): boolean
	for _, fighter in Fighters do
		if fighter.Level == level and fighter.Rarity == rarity and not fighter.Retired then
			return true
		end
	end
	return false
end

for level, world in Config.Levels do
	local goal = if Config.Levels[level + 1] then Config.Levels[level + 1].Odds else Config.BestOdds
	for number, price in world.Prices do
		local odds: { number } = {}
		local rest = 100
		for index = 2, #Config.Rarities do
			local chance = world.Odds[index]
			local exact = chance + (goal[index] - chance) * (number - 1) / #world.Prices
			odds[index] = if hasHero(level, Config.Rarities[index].Name) then math.round(exact * 1000) / 1000 else 0
			rest -= odds[index]
		end
		odds[1] = math.round(rest * 1000) / 1000
		table.insert(Economy.Stages, { Level = level, Stage = number, World = world.World, Price = price, Odds = odds })
	end
end

function Economy.getProgress(level: number, stage: number): number
	return (level - 1) * Economy.StagesPerWorld + stage
end

function Economy.getStage(level: number, stage: number): Stage
	return Economy.Stages[Economy.getProgress(level, stage)]
end

-- The percent chance of each rarity on a stand. With luck, Legendary and everything above it is twice
-- as likely. Epic is too, as far as there is room, and Rare is what is left.
function Economy.getOdds(level: number, stage: number, isLucky: boolean): { number }
	local odds = table.clone(Economy.getStage(level, stage).Odds)
	if isLucky then
		local left = 100
		for index = #odds, 2, -1 do
			odds[index] = math.min(odds[index] * 2, left)
			left = math.round((left - odds[index]) * 100) / 100
		end
		odds[1] = left
	end
	return odds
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
	Upgrades: number, -- as many as the owner pays for
	Title: string, -- the name with its stars and upgrades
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
					Upgrades = 0,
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

-- An upgraded relic is saved as "Stray Scroll|2|14". Without the last number it has no upgrades.
function Economy.getRelic(id: string): Relic?
	local parts = id:split("|")
	local relic = relicsById[`{parts[1]}|{parts[2]}`]
	if not relic or #parts == 2 then
		return relic
	end
	local upgrades = tonumber(parts[3])
	if #parts > 3 or not upgrades or upgrades < 1 or upgrades % 1 ~= 0 or upgrades > 1e6 then
		return nil
	end
	local upgraded = table.clone(relic)
	local growth = 1 + RaceConfig.Relics.PerUpgrade * upgrades
	upgraded.Id, upgraded.Upgrades = id, upgrades
	upgraded.Title = `{relic.Title} +{upgrades}`
	upgraded.Yen, upgraded.Power = relic.Yen * growth, relic.Power * growth
	return upgraded
end

function Economy.getCrate(name: string): { [string]: any }?
	return findNamed(Config.Crates :: any, name)
end

-- The name of a world's chest, such as the "Golden" one. A world without its own has the ones of the
-- first world.
function Economy.findCrate(level: number, kind: string): string?
	local first: string? = nil
	for _, crate in Config.Crates :: { any } do
		if crate.Kind == kind then
			if crate.Level == level then
				return crate.Name
			end
			first = first or crate.Name
		end
	end
	return first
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
-- and those heroes count as normal.
function Economy.getModifier(name: string?): string?
	return if findNamed(Config.Modifiers :: any, name) then name else nil
end

-- Yen per second while placed in a house:
-- base x rarity x level x modifier x (1 + its relic bonuses).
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
end

-- Whether a relic's Power counts for this fighter: only for heroes of the relic's own world.
function Economy.hasPower(fighterId: string, relic: Relic): boolean
	local fighter = Fighters[fighterId]
	return fighter ~= nil and fighter.Level == relic.Level
end

-- The Power of a fighter's relics together. It has no limit, but every bit helps a little less: see
-- RaceMath.getAbility.
function Economy.getAbilityPower(owned: Owned): number
	local power = 0
	for _, id in owned.Relics or {} do
		local relic = Economy.getRelic(id)
		power += if relic and Economy.hasPower(owned.Id, relic) then relic.Power else 0
	end
	return power
end

-- An upgrade's price in Yen, and the id of the relic after it. level is the player's highest world.
function Economy.getUpgrade(relic: Relic, level: number): (number, string)
	local income = Config.Levels[math.clamp(level, 1, #Config.Levels)].Income
	return RaceMath.getUpgradePrice(relic.Rarity.Name, relic.Upgrades, income), `{relic.Name}|{relic.Star}|{relic.Upgrades + 1}`
end

-- Yen for selling a fighter. Relics don't count, because the player gets them back.
function Economy.getSellPrice(owned: Owned): number
	return math.floor(Economy.getIncome({ Id = owned.Id, Modifier = owned.Modifier }) * Config.SellSeconds)
end

return Economy
