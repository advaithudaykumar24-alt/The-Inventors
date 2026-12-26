--!strict
-- What the Shop menu sells for Robux: the gamepasses, and the server buff. The names, prices and sales
-- are set on the Creator Dashboard, under Monetization. Id is the number there.
-- Ready says that the game really gives what the pass promises. Without it the shop shows "Soon" and
-- never sells the pass, even if it is for sale on the dashboard.

export type Pass = {
	Key: string,
	Id: number,
	Name: string,
	About: string,
	Icon: string, -- see UiStyle.icon
	Sign: string,
	Light: string, -- the rarity whose colours are behind the icon
	Ready: boolean,
	Stack: number?, -- added to Config.MaxStack
	Slots: number?, -- added to Config.AbilitySlots
	Yen: number?, -- multiplies the income of the house, and what deliveries pay
}

local Passes = {}

local List: { Pass } = {
	{
		Key = "Capacity",
		Id = 2130613658,
		Name = "+3 Carry Capacity",
		About = "Carry up to 8 heroes at once!",
		Icon = "backpack",
		Sign = "力",
		Light = "Legendary",
		Ready = true,
		Stack = 3,
	},
	{
		Key = "Abilities",
		Id = 2133212525,
		Name = "+2 Hero Ability",
		About = "5 ability slots instead of 3!",
		Icon = "lightning-bolt",
		Sign = "技",
		Light = "Rare",
		Ready = true,
		Slots = 2,
	},
	{
		Key = "VIP",
		Id = 2129747608,
		Name = "VIP",
		About = "1.5x Yen and a gold VIP tag!",
		Icon = "crown",
		Sign = "王",
		Light = "Ascendant",
		Ready = true,
		Yen = 1.5,
	},
	{
		Key = "AutoCollect",
		Id = 2130625450,
		Name = "Auto Collect",
		About = "Coming soon",
		Icon = "piggy-bank",
		Sign = "集",
		Light = "Epic",
		Ready = false, -- there is nothing to collect yet
	},
}
Passes.List = List

-- The developer product for everyone in the server. Shared/Luck has what it does.
Passes.Luck = {
	Id = 3751428109,
	Name = "2x Luck",
	About = "For everyone in this server, for 10 minutes!",
	Seconds = 600,
}

-- The player's attribute that says they have the pass. A display copy, set by the server's PassService.
function Passes.getAttribute(pass: Pass): string
	return `Pass{pass.Key}`
end

-- What a player's Yen is multiplied by, from the display copies. Only for showing numbers.
function Passes.getShownYen(player: Player): number
	local total = 1
	for _, pass in List do
		if pass.Ready and pass.Yen and player:GetAttribute(Passes.getAttribute(pass)) == true then
			total *= pass.Yen
		end
	end
	return total
end

return Passes
