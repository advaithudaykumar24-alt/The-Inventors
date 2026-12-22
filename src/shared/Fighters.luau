--!strict
-- Every fighter in the game. Add new ones here.

export type Fighter = {
	Id: string,
	Name: string,
	Class: string,
	Reward: number, -- Yen for a delivery
	Slow: number, -- 0.2 means the carrier moves 20% slower
	MainColor: Color3,
	AccentColor: Color3,
}

local Fighters: { [string]: Fighter } = {
	RookieNinja = {
		Id = "RookieNinja",
		Name = "Rookie Ninja",
		Class = "Ninja",
		Reward = 25,
		Slow = 0.2,
		MainColor = Color3.fromRGB(45, 55, 95),
		AccentColor = Color3.fromRGB(255, 95, 70),
	},
}

return Fighters
