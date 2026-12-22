--!strict
-- Every sound in the game, listed once. Other scripts use the name, never the asset ID.
-- Only free audio from Roblox's Creator Store, or audio Crisp1237 made.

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
} :: { [string]: Sound }

-- Songs for the home island and Town. Players can choose one in the Music menu.
Sounds.Lobby = { "RisingHero", "MoonlitSakura", "Bubbles" }

-- Songs for a run, by level. Crisp1237 picks them. A level without any has quiet runs.
-- To add one, list it above and put its name under its level.
Sounds.Run = {
	[1] = { "MedievalNinjaNocturne", "Silhouette" },
} :: { [number]: { string } }

return Sounds
