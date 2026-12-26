--!strict
-- Every fighter in the game. Add new ones here. All designs are original.
-- Each level needs at least one fighter of each rarity. World heroes belong to their level's
-- world and appear most often.

export type Fighter = {
	Id: string,
	Name: string,
	Title: string?, -- such as "the Star Breaker"
	World: boolean, -- made for its level's world
	Retired: boolean, -- no longer appears. Players who own one keep it.
	Role: string, -- Offensive or Defensive. Players see this one.
	Class: string, -- Ninja, Swordsman, Sorcerer or Robot: its skill in a squad, and its ability if it has none of its own. Never shown.
	Ability: string, -- which ability of Config.Abilities it has
	Rarity: string, -- a name in Config.Rarities
	Level: number, -- the parkour level it appears on
	BaseIncome: number, -- Yen per second before rarity, level and modifier
	Reward: number, -- Yen for a delivery, before the level's multiplier
	Slow: number, -- 0.2 means the carrier moves 20% slower
	MainColor: Color3,
	AccentColor: Color3,
}

local Fighters: { [string]: Fighter } = {}

local RETIRED = { LeafShadow = true }

-- Heroes with an ability of their own. All others have the one of their class.
local ABILITIES: { [string]: string } = {
	MossScout = "RescueRush",
	PaperFox = "ChakraPunch",
	RookieNinja = "CloneBoost",
	BambooBlade = "ByakuganFocus",
	BeetleGuard = "WireShuriken",
	InkWitch = "HeavenlyStomp",
	NightOwl = "CrowSubstitution",
	GearGuardian = "NineTailsRampage",
	RootQueen = "DeepForest",
	MoonlitMaster = "PerfectSusanoo",
}

local function add(level: number, rarity: string, role: string, class: string, id: string, name: string, main: Color3, accent: Color3, title: string?, world: boolean?)
	Fighters[id] = {
		Id = id,
		Name = name,
		Title = title,
		World = world or title ~= nil,
		Retired = RETIRED[id] == true,
		Role = role,
		Class = class,
		Ability = ABILITIES[id] or class,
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

-- Ids are saved with each player's fighters, so never change or remove one. Add it to RETIRED instead.
add(1, "Rare", "Offensive", "Ninja", "RookieNinja", "The Chosen Ninja", rgb(45, 55, 95), rgb(255, 95, 70))
add(1, "Epic", "Defensive", "Swordsman", "BambooBlade", "Shy Ninja", rgb(70, 140, 80), rgb(235, 225, 150))
add(1, "Legendary", "Defensive", "Sorcerer", "InkWitch", "Zuna", rgb(50, 45, 60), rgb(120, 220, 230))
add(1, "Ascendant", "Offensive", "Robot", "GearGuardian", "Raging Fox Ninja", rgb(150, 110, 70), rgb(255, 200, 80))
add(1, "Arcane", "Offensive", "Ninja", "MoonlitMaster", "Ancient Ninja", rgb(225, 230, 250), rgb(110, 130, 255))

add(2, "Rare", "Defensive", "Swordsman", "DuskSquire", "Dusk Squire", rgb(110, 85, 150), rgb(240, 180, 200))
add(2, "Epic", "Defensive", "Sorcerer", "PetalMage", "Petal Mage", rgb(245, 150, 190), rgb(120, 200, 120))
add(2, "Legendary", "Offensive", "Robot", "ClockworkRonin", "Clockwork Ronin", rgb(130, 70, 60), rgb(230, 190, 110))
add(2, "Ascendant", "Offensive", "Ninja", "VioletViper", "Violet Viper", rgb(90, 40, 140), rgb(170, 255, 90))
add(2, "Arcane", "Offensive", "Swordsman", "TwilightEdge", "Twilight Edge", rgb(40, 30, 80), rgb(255, 130, 220))

add(3, "Rare", "Defensive", "Sorcerer", "CloudAcolyte", "Cloud Acolyte", rgb(200, 225, 245), rgb(90, 160, 230))
add(3, "Epic", "Offensive", "Robot", "KiteDrone", "Kite Drone", rgb(240, 120, 70), rgb(250, 240, 230))
add(3, "Legendary", "Offensive", "Ninja", "GaleRunner", "Gale Runner", rgb(40, 150, 150), rgb(230, 255, 240))
add(3, "Ascendant", "Defensive", "Swordsman", "HorizonKnight", "Horizon Knight", rgb(50, 90, 190), rgb(255, 170, 60))
add(3, "Arcane", "Offensive", "Sorcerer", "CometSage", "Comet Sage", rgb(30, 50, 120), rgb(140, 255, 255))

add(4, "Rare", "Defensive", "Robot", "ScrapBot", "Scrap Bot", rgb(140, 140, 150), rgb(230, 110, 50))
add(4, "Epic", "Offensive", "Ninja", "EmberShade", "Ember Shade", rgb(70, 35, 35), rgb(255, 120, 40))
add(4, "Legendary", "Offensive", "Swordsman", "MagmaDuelist", "Magma Duelist", rgb(180, 50, 35), rgb(255, 210, 90))
add(4, "Ascendant", "Defensive", "Sorcerer", "CinderOracle", "Cinder Oracle", rgb(90, 80, 85), rgb(255, 80, 120))
add(4, "Arcane", "Defensive", "Robot", "TitanZero", "Titan Zero", rgb(35, 35, 45), rgb(255, 60, 60))

add(5, "Rare", "Offensive", "Ninja", "VoidStepper", "Void Stepper", rgb(45, 30, 70), rgb(180, 120, 255))
add(5, "Epic", "Offensive", "Swordsman", "StarlitFencer", "Starlit Fencer", rgb(60, 70, 130), rgb(255, 240, 170))
add(5, "Legendary", "Defensive", "Sorcerer", "NebulaSeer", "Nebula Seer", rgb(150, 60, 160), rgb(110, 230, 255))
add(5, "Ascendant", "Defensive", "Robot", "OrbitSentinel", "Orbit Sentinel", rgb(220, 225, 235), rgb(90, 110, 255))
add(5, "Arcane", "Offensive", "Ninja", "EclipsePhantom", "Eclipse Phantom", rgb(20, 18, 28), rgb(255, 215, 110))

-- World heroes. They have a title, or true at the end if their name says enough.
-- Ninja Village
add(1, "Rare", "Defensive", "Ninja", "MossScout", "Misunderstood Ninja", rgb(120, 95, 65), rgb(110, 180, 75), nil, true)
add(1, "Rare", "Offensive", "Sorcerer", "PaperFox", "Pink Ninja", rgb(245, 240, 228), rgb(225, 85, 65), nil, true)
add(1, "Epic", "Defensive", "Swordsman", "BeetleGuard", "Depressed Ninja", rgb(40, 95, 85), rgb(150, 255, 150), nil, true)
add(1, "Legendary", "Offensive", "Ninja", "NightOwl", "Crow Ninja", rgb(95, 80, 125), rgb(255, 190, 80), nil, true)
add(1, "Ascendant", "Defensive", "Sorcerer", "RootQueen", "Wood Ninja", rgb(110, 75, 55), rgb(255, 130, 190), nil, true)
add(1, "Arcane", "Offensive", "Ninja", "LeafShadow", "Kaede", rgb(45, 105, 70), rgb(255, 130, 50), "the Thousand-Leaf Shadow")
-- Bellfall Dunes
add(2, "Rare", "Offensive", "Ninja", "DuneRunner", "Sefu", rgb(215, 165, 100), rgb(60, 150, 170), "the Dune Runner")
add(2, "Rare", "Defensive", "Sorcerer", "ChimeMonk", "Old Bao", rgb(200, 110, 60), rgb(250, 225, 170), "the Chime Monk")
add(2, "Epic", "Offensive", "Swordsman", "GlassLancer", "Isolde", rgb(90, 205, 215), rgb(245, 160, 195), "the Glass Lancer")
add(2, "Legendary", "Defensive", "Robot", "BuriedEngine", "Khepra-9", rgb(45, 110, 125), rgb(110, 240, 230), "the Buried Engine")
add(2, "Ascendant", "Defensive", "Sorcerer", "MirageDancer", "Zahira", rgb(170, 50, 110), rgb(255, 140, 200), "the Mirage Dancer")
add(2, "Arcane", "Offensive", "Swordsman", "LastBell", "Shiro", rgb(225, 225, 240), rgb(120, 245, 215), "the Last Bell of the Dead")
-- Shardmoon
add(3, "Rare", "Defensive", "Robot", "SporeCadet", "Button", rgb(210, 80, 120), rgb(255, 235, 150), "the Spore Cadet")
add(3, "Rare", "Offensive", "Ninja", "CraterBoxer", "Bram", rgb(130, 175, 160), rgb(255, 170, 70), "the Crater Boxer")
add(3, "Epic", "Defensive", "Sorcerer", "TidePilot", "Luma", rgb(90, 150, 230), rgb(255, 160, 230), "the Drifting Pilot")
add(3, "Legendary", "Offensive", "Ninja", "PrismHunter", "Ixa", rgb(75, 50, 110), rgb(110, 255, 210), "the Prism Hunter")
add(3, "Ascendant", "Defensive", "Sorcerer", "GravityDuke", "Lord Umbrel", rgb(60, 35, 100), rgb(200, 110, 255), "the Gravity Duke")
add(3, "Arcane", "Offensive", "Swordsman", "StarBreaker", "Vorr", rgb(110, 80, 165), rgb(120, 240, 255), "the Star Breaker")
-- Oddwick
add(4, "Rare", "Offensive", "Ninja", "NewsRunner", "Extra", rgb(90, 120, 95), rgb(205, 80, 70), "the News Runner")
add(4, "Rare", "Defensive", "Sorcerer", "LampKeeper", "Wick", rgb(55, 75, 95), rgb(255, 215, 120), "the Lamp Keeper")
add(4, "Epic", "Defensive", "Swordsman", "TeacupKnight", "Sir Crumb", rgb(245, 245, 250), rgb(65, 110, 215), "the Teacup Knight")
add(4, "Legendary", "Offensive", "Robot", "SnackTitan", "Mister Clunk", rgb(215, 65, 80), rgb(130, 255, 200), "the Snack Titan")
add(4, "Ascendant", "Defensive", "Sorcerer", "MirrorTwin", "Vera and Arev", rgb(45, 45, 75), rgb(255, 120, 175), "the Mirror Twin")
add(4, "Arcane", "Offensive", "Swordsman", "MidnightTailor", "Dante Vex", rgb(50, 35, 75), rgb(255, 80, 150), "the Midnight Tailor")
-- Tidewall
add(5, "Rare", "Offensive", "Ninja", "HarborGull", "Skip", rgb(240, 242, 248), rgb(250, 165, 60), "the Harbor Gull")
add(5, "Rare", "Defensive", "Robot", "BuoyBot", "Bob", rgb(220, 70, 60), rgb(255, 230, 110), "the Brave Buoy")
add(5, "Epic", "Offensive", "Swordsman", "PearlFencer", "Marisol", rgb(60, 120, 135), rgb(250, 175, 190), "the Pearl Fencer")
add(5, "Legendary", "Defensive", "Sorcerer", "LighthouseWarden", "Halden", rgb(195, 60, 65), rgb(255, 235, 140), "the Lighthouse Warden")
add(5, "Ascendant", "Offensive", "Sorcerer", "KrakenAdmiral", "Admiral Inkwell", rgb(85, 50, 130), rgb(110, 255, 215), "the Kraken of Tidewall")
add(5, "Arcane", "Offensive", "Swordsman", "StormTyrant", "Captain Marrow", rgb(40, 50, 95), rgb(130, 220, 255), "the Storm Tyrant")

return Fighters
