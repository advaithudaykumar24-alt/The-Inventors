--!strict
-- Every fighter in the game. Add new ones here. All designs are original.
-- Each level needs one fighter of each rarity.

export type Fighter = {
	Id: string,
	Name: string,
	Class: string, -- Ninja, Swordsman, Sorcerer or Robot
	Rarity: string, -- a name in Config.Rarities
	Level: number, -- the parkour level it appears on
	BaseIncome: number, -- Yen per second before rarity, level and modifier
	Reward: number, -- Yen for a delivery, before the level's multiplier
	Slow: number, -- 0.2 means the carrier moves 20% slower
	MainColor: Color3,
	AccentColor: Color3,
}

local Fighters: { [string]: Fighter } = {}

local function add(level: number, rarity: string, class: string, id: string, name: string, main: Color3, accent: Color3)
	Fighters[id] = {
		Id = id,
		Name = name,
		Class = class,
		Rarity = rarity,
		Level = level,
		BaseIncome = 1,
		Reward = 25,
		Slow = 0.2,
		MainColor = main,
		AccentColor = accent,
	}
end

local rgb = Color3.fromRGB

-- Ids are saved with each player's fighters, so never change or remove one.
add(1, "Rare", "Ninja", "RookieNinja", "Rookie Ninja", rgb(45, 55, 95), rgb(255, 95, 70))
add(1, "Epic", "Swordsman", "BambooBlade", "Bamboo Blade", rgb(70, 140, 80), rgb(235, 225, 150))
add(1, "Legendary", "Sorcerer", "InkWitch", "Ink Witch", rgb(50, 45, 60), rgb(120, 220, 230))
add(1, "Ascendant", "Robot", "GearGuardian", "Gear Guardian", rgb(150, 110, 70), rgb(255, 200, 80))
add(1, "Arcane", "Ninja", "MoonlitMaster", "Moonlit Master", rgb(225, 230, 250), rgb(110, 130, 255))

add(2, "Rare", "Swordsman", "DuskSquire", "Dusk Squire", rgb(110, 85, 150), rgb(240, 180, 200))
add(2, "Epic", "Sorcerer", "PetalMage", "Petal Mage", rgb(245, 150, 190), rgb(120, 200, 120))
add(2, "Legendary", "Robot", "ClockworkRonin", "Clockwork Ronin", rgb(130, 70, 60), rgb(230, 190, 110))
add(2, "Ascendant", "Ninja", "VioletViper", "Violet Viper", rgb(90, 40, 140), rgb(170, 255, 90))
add(2, "Arcane", "Swordsman", "TwilightEdge", "Twilight Edge", rgb(40, 30, 80), rgb(255, 130, 220))

add(3, "Rare", "Sorcerer", "CloudAcolyte", "Cloud Acolyte", rgb(200, 225, 245), rgb(90, 160, 230))
add(3, "Epic", "Robot", "KiteDrone", "Kite Drone", rgb(240, 120, 70), rgb(250, 240, 230))
add(3, "Legendary", "Ninja", "GaleRunner", "Gale Runner", rgb(40, 150, 150), rgb(230, 255, 240))
add(3, "Ascendant", "Swordsman", "HorizonKnight", "Horizon Knight", rgb(50, 90, 190), rgb(255, 170, 60))
add(3, "Arcane", "Sorcerer", "CometSage", "Comet Sage", rgb(30, 50, 120), rgb(140, 255, 255))

add(4, "Rare", "Robot", "ScrapBot", "Scrap Bot", rgb(140, 140, 150), rgb(230, 110, 50))
add(4, "Epic", "Ninja", "EmberShade", "Ember Shade", rgb(70, 35, 35), rgb(255, 120, 40))
add(4, "Legendary", "Swordsman", "MagmaDuelist", "Magma Duelist", rgb(180, 50, 35), rgb(255, 210, 90))
add(4, "Ascendant", "Sorcerer", "CinderOracle", "Cinder Oracle", rgb(90, 80, 85), rgb(255, 80, 120))
add(4, "Arcane", "Robot", "TitanZero", "Titan Zero", rgb(35, 35, 45), rgb(255, 60, 60))

add(5, "Rare", "Ninja", "VoidStepper", "Void Stepper", rgb(45, 30, 70), rgb(180, 120, 255))
add(5, "Epic", "Swordsman", "StarlitFencer", "Starlit Fencer", rgb(60, 70, 130), rgb(255, 240, 170))
add(5, "Legendary", "Sorcerer", "NebulaSeer", "Nebula Seer", rgb(150, 60, 160), rgb(110, 230, 255))
add(5, "Ascendant", "Robot", "OrbitSentinel", "Orbit Sentinel", rgb(220, 225, 235), rgb(90, 110, 255))
add(5, "Arcane", "Ninja", "EclipsePhantom", "Eclipse Phantom", rgb(20, 18, 28), rgb(255, 215, 110))

return Fighters
