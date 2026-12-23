--!strict
-- What the Last Drop Cafe in town sells. Each food helps for a while, and isn't saved.
-- Tune the cafe here.
--
-- For each food the server sets a player attribute, Food followed by its Id, such as FoodSpeed. It
-- is when that food wears off, in Workspace:GetServerTimeNow() time.

export type Item = { Id: string, Name: string, About: string, Sign: string, Color: Color3, Bonus: number, Price: number }

local Food = {}

Food.Seconds = 300 -- that one helping lasts
Food.MostHelpings = 2 -- of the same food at once. The second adds its time to the first.

-- Bonus is a share: 0.1 is 10% more. Price is for players in the first world, and goes up with
-- the Income of the highest world they have unlocked, because their deliveries pay that much more.
Food.List = {
	{ Id = "Speed", Name = "Spicy noodles", About = "Run 10% faster", Sign = "麺", Color = Color3.fromRGB(255, 96, 70), Bonus = 0.1, Price = 100 },
	{ Id = "Jump", Name = "Bouncy dumplings", About = "Jump 10% higher", Sign = "餃", Color = Color3.fromRGB(120, 220, 120), Bonus = 0.1, Price = 100 },
	{ Id = "Luck", Name = "Lucky ramen", About = "50% more modifier luck", Sign = "運", Color = Color3.fromRGB(110, 190, 255), Bonus = 0.5, Price = 200 },
	{ Id = "Yen", Name = "Golden tea", About = "Deliveries pay 25% more", Sign = "茶", Color = Color3.fromRGB(255, 208, 64), Bonus = 0.25, Price = 150 },
} :: { Item }

function Food.get(id: string): Item?
	for _, item in Food.List do
		if item.Id == id then
			return item
		end
	end
	return nil
end

return Food
