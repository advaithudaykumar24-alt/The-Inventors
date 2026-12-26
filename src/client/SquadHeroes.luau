--!strict
-- The left side of the pages in the Squad menu: the player's heroes as cards, the strongest ones for a squad first.
-- Heroes that are the same share a card.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Economy = require(Shared:WaitForChild("Economy"))
local Fighters = require(Shared:WaitForChild("Fighters"))
local Squad = require(Shared:WaitForChild("Squad"))
local UiStyle = require(Shared:WaitForChild("UiStyle"))
local HeroCards = require(script.Parent:WaitForChild("HeroCards"))
local Widgets = require(script.Parent:WaitForChild("Widgets"))

local GAP = 7
local LIST = HeroCards.Size * 3 + GAP * 2 + 18 -- three cards, and the bar to scroll

export type List = {
	-- keys are the ones that are picked. describe gives the words in the corner of a card.
	update: (owned: { Squad.OwnedHero }, keys: { string }, describe: (hero: Squad.Hero) -> string) -> (),
	onTap: (run: (keys: { string }) -> ()) -> (), -- the keys of all heroes on that card
}
type Group = { Hero: Squad.OwnedHero, Keys: { string }, Share: number }

local SquadHeroes = {}

SquadHeroes.Side = LIST + 14 -- where the right side of a page begins
SquadHeroes.Wide = 620 - 28 - SquadHeroes.Side -- and how wide it is

-- Fills a box or a button with a hero's picture.
function SquadHeroes.addPicture(parent: GuiObject, hero: Squad.Hero): Frame
	local box = Instance.new("Frame")
	box.Name = "HeroBox"
	box.Size = UDim2.fromScale(1, 1)
	UiStyle.box(box, UiStyle.Colors.Dark, 9, 2)
	box.Parent = parent
	HeroCards.light(box, hero.Id)
	HeroCards.createPicture(box, hero.Id, hero.Modifier, UDim2.fromScale(1, 1), UDim2.new(), false, hero.Evolved)
	return box
end

function SquadHeroes.create(parent: Frame): List
	local list = Widgets.createList(parent, "Heroes", UDim2.new(0, LIST, 1, 0), UDim2.new(), false)
	local grid = Widgets.createGrid(list, "Grid", HeroCards.Size, GAP)
	local tapped: (keys: { string }) -> () = function() end

	-- Cards are kept while their heroes are still there, so a tap is never lost during an update.
	local cards: { [string]: HeroCards.Card } = {}
	local groups: { [string]: Group } = {}

	return {
		onTap = function(run)
			tapped = run
		end,
		update = function(owned, keys, describe)
			groups = {}
			local names: { string } = {}
			for _, hero in owned do
				if not Fighters[hero.Id] then
					continue
				end
				local share = Squad.getShare(hero :: Squad.Hero)
				local name = `{Economy.getPicture(hero :: Squad.Hero)} {hero.Training or 0} {share}`
				local group = groups[name]
				if group then
					table.insert(group.Keys, hero.Key)
				else
					groups[name] = { Hero = hero, Keys = { hero.Key }, Share = share }
					table.insert(names, name)
				end
			end
			table.sort(names, function(a: string, b: string): boolean
				local first, second = groups[a].Share, groups[b].Share
				if first ~= second then
					return first > second
				end
				return a < b
			end)
			for name, card in cards do
				if not groups[name] then
					card.Cell:Destroy()
					cards[name] = nil
				end
			end
			for order, name in names do
				local group = groups[name]
				local hero = group.Hero
				local card = cards[name]
				if not card then
					card = HeroCards.create(grid, name, { Id = hero.Id, Modifier = hero.Modifier, Evolved = hero.Evolved }, false)
					cards[name] = card
					card.Button.Activated:Connect(function()
						tapped(groups[name].Keys)
					end)
				end
				card.Cell.LayoutOrder = order
				local words = card.Button:FindFirstChild("Money")
				if words and words:IsA("TextLabel") then
					words.Text = describe(hero :: Squad.Hero)
				end
				local isPicked = false
				for _, key in group.Keys do
					isPicked = isPicked or table.find(keys, key) ~= nil
				end
				card.setCount(#group.Keys)
				card.setSelected(isPicked)
			end
		end,
	}
end

return SquadHeroes
