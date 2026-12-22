--!strict
-- What a fighter earns, and what the shop sells. The server charges and pays with these,
-- and the screen shows the same numbers.

local Config = require(script.Parent.Config)
local Fighters = require(script.Parent.Fighters)

export type ShopItem = {
	Id: string,
	Name: string,
	Attribute: string, -- the player attribute that shows the level they own
	Levels: { { [string]: any } }, -- the next level to buy is Levels[owned level + 1]
	Describe: (level: { [string]: any }, number: number) -> string,
}

local Economy = {}

-- In the order the shop shows them.
Economy.Shop = {
	{
		Id = "House",
		Name = "Bigger house",
		Attribute = "HouseSize",
		Levels = Config.Houses :: any,
		Describe = function(level: { [string]: any })
			return `{level.Spots} fighter spots`
		end,
	},
	{
		Id = "Level",
		Name = "New level",
		Attribute = "HighestLevel",
		Levels = Config.Levels :: any,
		Describe = function(_, number: number)
			return `Unlocks Level {number}`
		end,
	},
	{
		Id = "Speed",
		Name = "Speed boost",
		Attribute = "SpeedLevel",
		Levels = Config.SpeedBoosts :: any,
		Describe = function(level: { [string]: any })
			return `+{math.round(level.Bonus * 100)}% speed`
		end,
	},
	{
		Id = "Jump",
		Name = "Jump boost",
		Attribute = "JumpLevel",
		Levels = Config.JumpBoosts :: any,
		Describe = function(level: { [string]: any })
			return `+{math.round(level.Bonus * 100)}% jump height`
		end,
	},
	{
		Id = "DeliveryBonus",
		Name = "Delivery bonus",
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

-- Finds the entry with this name in Config.Rarities or Config.Modifiers.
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

-- Yen per second while placed in a house: base x rarity x level x modifier. Relics join in later.
function Economy.getIncome(owned: { Id: string, Modifier: string? }): number
	local fighter = Fighters[owned.Id]
	if not fighter then
		return 0
	end
	local rarity = Economy.getRarity(owned.Id)
	local modifier = findNamed(Config.Modifiers :: any, owned.Modifier)
	return fighter.BaseIncome
		* (if rarity then rarity.Income else 1)
		* Config.Levels[fighter.Level].Income
		* (if modifier then modifier.Income else 1)
end

-- Yen for selling a fighter.
function Economy.getSellPrice(owned: { Id: string, Modifier: string? }): number
	return math.floor(Economy.getIncome(owned) * Config.SellSeconds)
end

return Economy
