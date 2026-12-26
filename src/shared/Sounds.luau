--!strict
-- Every sound in the game, listed once. Other scripts use the name, never the asset ID.
-- Only free audio from Roblox's Creator Store, CC0 sounds that Crisp1237 uploaded, or audio they made.

-- The recordings are not equally loud, so each volume evens its song out with the others and
-- keeps it quieter than the pickup sound.
export type Sound = { Title: string, Asset: string, Volume: number, Creator: string }

local Sounds = {}

Sounds.List = {
	RisingHero = {
		Title = "Rising Hero",
		Asset = "rbxassetid://88242894767674",
		Volume = 0.2,
		Creator = "Bocah Nusa (DistroKid)",
	},
	MoonlitSakura = {
		Title = "Moonlit Sakura",
		Asset = "rbxassetid://138958856219635",
		Volume = 0.11,
		Creator = "Apex Melody Lofi (DistroKid)",
	},
	Bubbles = {
		Title = "Bubbles",
		Asset = "rbxassetid://97577644721875",
		Volume = 0.24,
		Creator = "Soundtrack Vault (DistroKid)",
	},
	MedievalNinjaNocturne = {
		Title = "Medieval Ninja Nocturne",
		Asset = "rbxassetid://122450504693929",
		Volume = 0.18,
		Creator = "DistroKid",
	},
	-- A real anime opening, listed free by DistroKid. AsianPo should agree to it before publishing.
	Silhouette = {
		Title = "Silhouette",
		Asset = "rbxassetid://101378252555105",
		Volume = 0.14,
		Creator = "DistroKid",
	},
	-- For Client/QuickFocus, which changes their speed while they play.
	TimeSlow = {
		Title = "Space Ship Pass By Fast Deep Humming Whir 11",
		Asset = "rbxassetid://9119418093",
		Volume = 0.45,
		Creator = "ProSoundEffects",
	},
	TimeWhoosh = {
		Title = "Slow Whoosh Beefy Airy Pass By 4",
		Asset = "rbxassetid://9119227910",
		Volume = 0.5,
		Creator = "ProSoundEffects",
	},
	-- For Client/LightningSounds: a Thunder Dash, and the quick time event at the seals.
	LightningDash = {
		Title = "Lightning Flashes Quick Electrical Bursts 11 (SFX)",
		Asset = "rbxassetid://9116276051",
		Volume = 0.6,
		Creator = "ProSoundEffects",
	},
	LightningCharge = {
		Title = "Lightning Flashes Quick Electrical Bursts 57 (SFX)",
		Asset = "rbxassetid://9116279763",
		Volume = 0.22,
		Creator = "ProSoundEffects",
	},
	LightningKey = {
		Title = "Electric Zaps 12 (SFX)",
		Asset = "rbxassetid://9114277757",
		Volume = 0.9,
		Creator = "ProSoundEffects",
	},
	LightningStrike = {
		Title = "Lightning Flashes Quick Electrical Bursts 10 (SFX)",
		Asset = "rbxassetid://9116275766",
		Volume = 0.65,
		Creator = "ProSoundEffects",
	},
	LightningRush = {
		Title = "Lightning Flashes Quick Electrical Bursts 55 (SFX)",
		Asset = "rbxassetid://9116279561",
		Volume = 0.55,
		Creator = "ProSoundEffects",
	},
	LightningFizzle = {
		Title = "Electric Zaps 8 (SFX)",
		Asset = "rbxassetid://9114277623",
		Volume = 0.8,
		Creator = "ProSoundEffects",
	},
	-- For Client/PowerSounds: the ten hero abilities. Some play faster or slower than they were recorded.
	PowerRush = {
		Title = "Whoosh Fast Swish By 1 (SFX)",
		Asset = "rbxassetid://9120718279",
		Volume = 0.6,
		Creator = "ProSoundEffects",
	},
	PowerPunch = {
		Title = "Heavy Punch Impact SFX (CC0)",
		Asset = "rbxassetid://91731770085593",
		Volume = 0.7,
		Creator = "sfxmint",
	},
	PowerFocus = {
		Title = "Sparkle Bell Tree Wind Chimes 1 (SFX)",
		Asset = "rbxassetid://9119447936",
		Volume = 0.35,
		Creator = "ProSoundEffects",
	},
	PowerWire = {
		Title = "Shrapnel Whiz 4 (SFX)",
		Asset = "rbxassetid://9119122925",
		Volume = 0.55,
		Creator = "ProSoundEffects",
	},
	PowerBoom = {
		Title = "Deep Gaia Rolling Impact 1",
		Asset = "rbxassetid://1841354529",
		Volume = 0.7,
		Creator = "APMOfficial",
	},
	PowerCrow = {
		Title = "Raven 13 (SFX)",
		Asset = "rbxassetid://9118067220",
		Volume = 0.6,
		Creator = "ProSoundEffects",
	},
	PowerWings = {
		Title = "Wing Flaps 2 (SFX)",
		Asset = "rbxassetid://9120769674",
		Volume = 0.7,
		Creator = "ProSoundEffects",
	},
	PowerGrowl = {
		Title = "Rumbly Growls Descending Short Bursts Rumbly (SFX)",
		Asset = "rbxassetid://9125889693",
		Volume = 0.6,
		Creator = "ProSoundEffects",
	},
	PowerRoots = {
		Title = "Wood Splinter 1 (SFX)",
		Asset = "rbxassetid://9120963881",
		Volume = 0.6,
		Creator = "ProSoundEffects",
	},
	PowerBlock = {
		Title = "Key Dings Metal Clinking 9 (SFX)",
		Asset = "rbxassetid://9116163448",
		Volume = 0.6,
		Creator = "ProSoundEffects",
	},
	-- For Client/PortalSounds.
	PortalShimmer = {
		Title = "Portal Shimmer",
		Asset = "rbxassetid://84660398679666",
		Volume = 0.15,
		Creator = "SFXMint (CC0)",
	},
	PortalPull = {
		Title = "Portal Pull",
		Asset = "rbxassetid://99639412616819",
		Volume = 0.4,
		Creator = "SFXMint (CC0)",
	},
	PortalTravel = {
		Title = "Portal Travel",
		Asset = "rbxassetid://75556053286900",
		Volume = 0.7,
		Creator = "SFXMint (CC0)",
	},
	-- For Client/SoundEffects. All from official Creator Store accounts.
	Deliver = {
		Title = "Get Up And Go - Hit",
		Asset = "rbxassetid://9043151109",
		Volume = 0.35,
		Creator = "APMOfficial",
	},
	Splash = {
		Title = "Water Splash Big Water Splash Dive In 1 (SFX)",
		Asset = "rbxassetid://9120585252",
		Volume = 0.9,
		Creator = "ProSoundEffects",
	},
	-- Falling off in Level 1: a hard landing on debris.
	FallThud = {
		Title = "Body Impact 3 (SFX)",
		Asset = "rbxassetid://9113524242",
		Volume = 1,
		Creator = "ProSoundEffects",
	},
	FallWood = {
		Title = "Wood Drop Various Pieces Falling To Concrete (SFX)",
		Asset = "rbxassetid://9126260819",
		Volume = 0.6,
		Creator = "ProSoundEffects",
	},
	BoneCrack1 = {
		Title = "Bone Cracks 21 (SFX)",
		Asset = "rbxassetid://9113544113",
		Volume = 2,
		Creator = "ProSoundEffects",
	},
	BoneCrack2 = {
		Title = "Bone Cracks 4 (SFX)",
		Asset = "rbxassetid://9113538757",
		Volume = 1.8,
		Creator = "ProSoundEffects",
	},
	-- Falling in Level 2: into deep sand.
	FallSand = {
		Title = "Sand Impacts 3 (SFX)",
		Asset = "rbxassetid://9118767941",
		Volume = 1.6,
		Creator = "ProSoundEffects",
	},
	FallSandSpray = {
		Title = "Sand Impacts 4 (SFX)",
		Asset = "rbxassetid://9118768256",
		Volume = 1.2,
		Creator = "ProSoundEffects",
	},
	-- The giants of World 2: the light in their mouth grows, and then the beam, with FallThud under it.
	GiantCharge = {
		Title = "Spaceship Blast High Pitch Energy Charge Up 1 (SFX)",
		Asset = "rbxassetid://9125973882",
		Volume = 0.45,
		Creator = "ProSoundEffects",
	},
	GiantBeam = {
		Title = "Laser Zap",
		Asset = "rbxassetid://115842676995967",
		Volume = 1,
		Creator = "DailySoundsFX",
	},
	HurryTick = {
		Title = "Roblox_UI_Bright_Click",
		Asset = "rbxassetid://15675059323",
		Volume = 0.5,
		Creator = "Roblox",
	},
	TimeUp = {
		Title = "Nasa Transmission Beep 1 (SFX)",
		Asset = "rbxassetid://9117060347",
		Volume = 1.8, -- a quiet recording
		Creator = "ProSoundEffects",
	},
	Buy = {
		Title = "Candy Machine Coin Drops Insert Vending 7 (SFX)",
		Asset = "rbxassetid://9113704271",
		Volume = 1,
		Creator = "ProSoundEffects",
	},
	Sell = {
		Title = "Cash Register 2 (SFX)",
		Asset = "rbxassetid://9113728049",
		Volume = 1,
		Creator = "ProSoundEffects",
	},
	CrateSplinter = {
		Title = "Wood Creak Intense Cracking Splintering 2 (SFX)",
		Asset = "rbxassetid://9120831677",
		Volume = 0.8, -- at its loudest, just before the crate opens
		Creator = "ProSoundEffects",
	},
	CrateCrack1 = {
		Title = "Wood Cracks Multiple Variations 3 (SFX)",
		Asset = "rbxassetid://9120826764",
		Volume = 0.2,
		Creator = "ProSoundEffects",
	},
	CrateCrack2 = {
		Title = "Wood Splinter Destroying A Cello Cracks 4 (SFX)",
		Asset = "rbxassetid://9120965777",
		Volume = 0.4,
		Creator = "ProSoundEffects",
	},
	CrateCrack3 = {
		Title = "Wood Cracks Multiple Variations 4 (SFX)",
		Asset = "rbxassetid://9120826936",
		Volume = 0.35,
		Creator = "ProSoundEffects",
	},
	CrateSmash = {
		Title = "Wood Crate Smash Crunching Cracking Splinter (SFX)",
		Asset = "rbxassetid://9126242477",
		Volume = 0.6,
		Creator = "ProSoundEffects",
	},
	CrateCrash = {
		Title = "Crash Cymbal Metal Hit Various Hits 1 (SFX)",
		Asset = "rbxassetid://9113966034",
		Volume = 0.9,
		Creator = "ProSoundEffects",
	},
	RelicShimmer = {
		Title = "Beautiful Shimmer",
		Asset = "rbxassetid://1841209502",
		Volume = 0.45,
		Creator = "APMOfficial",
	},
	RelicTaDah = {
		Title = "Ta Dah",
		Asset = "rbxassetid://1845399641",
		Volume = 0.57,
		Creator = "APMOfficial",
	},
	RelicOrchestra = {
		Title = "Epic Visions",
		Asset = "rbxassetid://1845441324",
		Volume = 0.7,
		Creator = "APMOfficial",
	},
	RelicGong = {
		Title = "Gong Hit Resonant Trail 1 (SFX)",
		Asset = "rbxassetid://9114630316",
		Volume = 0.8,
		Creator = "ProSoundEffects",
	},
	RelicAngels = {
		Title = "Heavenly sting",
		Asset = "rbxassetid://1839901317",
		Volume = 0.9,
		Creator = "APMOfficial",
	},
	Refused = {
		Title = "Roblox_UI_Whistle_Low",
		Asset = "rbxassetid://15675062723",
		Volume = 0.4,
		Creator = "Roblox",
	},
	Tap = {
		Title = "Roblox_UI_Cute_Pop",
		Asset = "rbxassetid://15675055424",
		Volume = 0.25,
		Creator = "Roblox",
	},
	-- For Client/FootSounds, which also uses Splash. Grass is only rustling, without thuds.
	GrassRustle1 = {
		Title = "Foliage Movement 1 (SFX)",
		Asset = "rbxassetid://9114518077",
		Volume = 0.7,
		Creator = "ProSoundEffects",
	},
	GrassRustle2 = {
		Title = "Foliage Movement 2 (SFX)",
		Asset = "rbxassetid://9114518070",
		Volume = 0.21,
		Creator = "ProSoundEffects",
	},
	GrassRustle3 = {
		Title = "Foliage Movement 3 (SFX)",
		Asset = "rbxassetid://9114518245",
		Volume = 0.18,
		Creator = "ProSoundEffects",
	},
	-- The giant toad of World 1, for Client/ToadScene. Only the first croak of the recording is played.
	ToadCroak = {
		Title = "Kenyan Frogs Cu Deep Throaty Croaking Insect (SFX)",
		Asset = "rbxassetid://9125615458",
		Volume = 1.2,
		Creator = "ProSoundEffects",
	},
	ToadGulp = {
		Title = "Swallow Gulping SFX",
		Asset = "rbxassetid://133988388434763",
		Volume = 1.2,
		Creator = "Baby_Starscream79",
	},
	ToadSpit = {
		Title = "Spit Landing On Ground 1 (SFX)",
		Asset = "rbxassetid://9119472875",
		Volume = 1.3,
		Creator = "ProSoundEffects",
	},
	WaterStep1 = {
		Title = "Puddle Stomps Small Water Splashes 20 (SFX)",
		Asset = "rbxassetid://9117948326",
		Volume = 2,
		Creator = "ProSoundEffects",
	},
	WaterStep2 = {
		Title = "Puddle Stomps Small Water Splashes 26 (SFX)",
		Asset = "rbxassetid://9117948637",
		Volume = 2,
		Creator = "ProSoundEffects",
	},
} :: { [string]: Sound }

-- Songs for the home island and Town. Players can choose one in the Music menu.
Sounds.Lobby = { "RisingHero", "MoonlitSakura", "Bubbles" }

-- Songs for a run, by level. Crisp1237 picks them. A level without any has quiet runs.
-- To add one, list it above and put its name under its level.
Sounds.Run = {
	[1] = { "MedievalNinjaNocturne", "Silhouette" },
} :: { [number]: { string } }

-- What plays when a crate reveals a relic, by rarity, on top of the crash. The rarer, the grander.
-- Rare isn't here, because it only gets the crash.
Sounds.Relics = {
	Uncommon = { "RelicShimmer" },
	Rare = { "RelicTaDah" },
	Fabled = { "RelicOrchestra" },
	Divine = { "RelicGong", "RelicAngels" },
} :: { [string]: { string } }

return Sounds
