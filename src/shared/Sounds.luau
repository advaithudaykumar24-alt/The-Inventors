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
	LoseStack = {
		Title = "Sliding Trombone (a)",
		Asset = "rbxassetid://1841185078",
		Volume = 0.45,
		Creator = "APMOfficial",
	},
	HurryTick = {
		Title = "Roblox_UI_Bright_Click",
		Asset = "rbxassetid://15675059323",
		Volume = 0.5,
		Creator = "Roblox",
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
} :: { [string]: Sound }

-- Songs for the home island and Town. Players can choose one in the Music menu.
Sounds.Lobby = { "RisingHero", "MoonlitSakura", "Bubbles" }

-- Songs for a run, by level. Crisp1237 picks them. A level without any has quiet runs.
-- To add one, list it above and put its name under its level.
Sounds.Run = {
	[1] = { "MedievalNinjaNocturne", "Silhouette" },
} :: { [number]: { string } }

return Sounds
