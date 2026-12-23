--!strict
-- What a fighter earns, and what the shop sells. The server charges and pays with these,
-- and the screen shows the same numbers.

local Config = require(script.Parent.Config)
local Fighters = require(script.Parent.Fighters)

export type ShopItem = {
	Id: string,
	Name: string,
	OwnedName: string, -- in the list of things the player has
	Attribute: string, -- the player attribute that shows the level they own
	Levels: { { [string]: any } }, -- the next level to buy is Levels[owned level + 1]
	Describe: (level: { [string]: any }, number: number) -> string,
}

-- A fighter someone owns. Relics is a list of names from Config.Relics.
export type Owned = { Id: string, Modifier: string?, Relics: { string }?, Pet: boolean?, Ability: number? }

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

function Economy.getRelic(name: string): { [string]: any }?
	return findNamed(Config.Relics :: any, name)
end

-- Relics are listed from most to least common, like the rarities, so they match up.
-- Also returns the relic's place in the list, which is its place in a crate's odds.
function Economy.getRelicRarity(name: string): ({ [string]: any }?, number)
	for index, relic in Config.Relics do
		if relic.Name == name then
			return Config.Rarities[index] :: any, index
		end
	end
	return nil, 0
end

function Economy.getCrate(name: string): { [string]: any }?
	return findNamed(Config.Crates :: any, name)
end

-- Turns a random number from 0 to 1 into the relic a crate gives.
function Economy.pickRelic(crate: { [string]: any }, roll: number): string
	local left = roll * 100
	local picked = 1
	for index, chance in crate.Odds do
		if chance > 0 then
			picked = index
			left -= chance
			if left < 0 then
				break
			end
		end
	end
	return Config.Relics[picked].Name
end

-- The same name, or nil if the game no longer has that modifier. Saves can still hold old ones,
-- such as Frozen, and those heroes count as normal.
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
	for _, name in owned.Relics or {} do
		local relic = Economy.getRelic(name)
		bonus += if relic then relic.Bonus else 0
	end
	return fighter.BaseIncome
		* (if rarity then rarity.Income else 1)
		* Config.Levels[fighter.Level].Income
		* (if modifier then modifier.Income else 1)
		* (1 + bonus)
end

-- Yen for selling a fighter. Relics don't count, because the player gets them back.
function Economy.getSellPrice(owned: Owned): number
	return math.floor(Economy.getIncome({ Id = owned.Id, Modifier = owned.Modifier }) * Config.SellSeconds)
end

return Economy
