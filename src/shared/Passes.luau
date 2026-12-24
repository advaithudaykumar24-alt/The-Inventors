--!strict
-- The gamepasses in the Shop menu. The names, prices and sales are set on the Creator Dashboard, under
-- Monetization and then Passes. Id is the number of the pass there.
-- Ready says that the game really gives what the pass promises. Without it the shop shows "Soon" and
-- never sells the pass, even if it is for sale on the dashboard.

export type Pass = { Key: string, Id: number, Name: string, About: string, Sign: string, Color: Color3, Ready: boolean, Stack: number? }

local Passes = {}

local List: { Pass } = {
	{
		Key = "Capacity",
		Id = 2130613658,
		Name = "+3 Carry Capacity",
		About = "Carry up to 8 heroes at once, forever!",
		Sign = "力",
		Color = Color3.fromRGB(255, 208, 64),
		Ready = true,
		Stack = 3, -- added to Config.MaxStack
	},
	{
		Key = "VIP",
		Id = 2129747608,
		Name = "VIP",
		About = "Coming soon",
		Sign = "王",
		Color = Color3.fromRGB(200, 120, 255),
		Ready = false,
	},
	{
		Key = "AutoCollect",
		Id = 2130625450,
		Name = "Auto Collect",
		About = "Coming soon",
		Sign = "集",
		Color = Color3.fromRGB(110, 255, 225),
		Ready = false,
	},
}
Passes.List = List

-- The player's attribute that says they have the pass. A display copy, set by the server's PassService.
function Passes.getAttribute(pass: Pass): string
	return `Pass{pass.Key}`
end

return Passes
