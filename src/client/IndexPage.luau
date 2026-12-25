--!strict
-- The Anime Index: every fighter by world, on the neon colour of its rarity. Ones the player hasn't
-- found are dark shapes with the light off, and the rarest stay a complete secret. Display only.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Fighters = require(Shared:WaitForChild("Fighters"))
local RaceMath = require(Shared:WaitForChild("Race"):WaitForChild("RaceMath"))
local UiStyle = require(Shared:WaitForChild("UiStyle"))
local Catalog = require(script.Parent:WaitForChild("Catalog"))
local Column = require(script.Parent:WaitForChild("Column"))
local HeroCards = require(script.Parent:WaitForChild("HeroCards"))
local Menus = require(script.Parent:WaitForChild("Menus"))
local NeonBox = require(script.Parent:WaitForChild("NeonBox"))
local Widgets = require(script.Parent:WaitForChild("Widgets"))

local Colors = UiStyle.Colors
local SECRET = { Arcane = true, Secret = true } -- stay hidden until the player finds one
local PICTURE = Vector2.new(86, 72) -- pixels, on a card, and a little bigger than it
local BIG = 215 -- pixels, on the right
local UNKNOWN = Color3.new() -- a black shape

local rank: { [string]: number } = {}
for index, rarity in Config.Rarities do
	rank[rarity.Name] = index
end

local IndexPage = {}

-- Returns a function that shows which fighters the player has found.
function IndexPage.create(content: Frame): ({ [string]: boolean }) -> ()
	local catalog = Catalog.create(content, UiStyle.Themes.Yellow, Colors.Accent)
	local found: { [string]: boolean } = {}
	local updates: { () -> () } = {}

	-- The words are over the legs of the hero.
	catalog.About.ZIndex = 3

	local showRole = Column.addChip(catalog.Column.Frame, "Role", UDim2.fromOffset(Column.Side, 50))

	-- How many heroes of the world are found, in the black strip.
	local count = Widgets.createText(catalog.Strip, "Count", UDim2.new(1, -20, 0, 20), UDim2.fromOffset(10, 13), 15)
	UiStyle.fadeLetters(count)

	local picture: ViewportFrame? = nil
	local shownPicture = ""
	local function showPicture(id: string?, isFound: boolean)
		if shownPicture ~= (id or "") then
			shownPicture = id or ""
			if picture then
				picture:Destroy()
				picture = nil
			end
			if id then
				picture = HeroCards.createPicture(catalog.Stage, id, nil, UDim2.new(0, BIG, 1, -60), UDim2.new(0.5, -BIG / 2, 0, 60))
			end
		end
		if picture then
			picture.ImageColor3 = if isFound then Colors.White else UNKNOWN
		end
	end

	local function addCard(world: string, order: number, fighter: Fighters.Fighter)
		local rarity = Config.Rarities[rank[fighter.Rarity]]
		local look = HeroCards.Roles[fighter.Role]
		local card: Catalog.Card
		card = catalog.addCard(world, fighter.Id, order, "???", function()
			local isFound = found[fighter.Id] == true
			local isSecret = SECRET[rarity.Name] == true and not isFound
			local ability = RaceMath.getDesign(fighter.Id)
			catalog.Column.setColor(NeonBox.getColor(rarity.Name, false), if isFound then Column.Vibrant else nil)
			catalog.Column.Name.Text = if isFound then Widgets.getFullName(fighter.Id) else "???"
			catalog.Column.Kind.Text = rarity.Name
			catalog.Column.Kind.TextColor3 = rarity.Color
			showPicture(if isSecret then nil else fighter.Id, isFound)
			showRole(if isSecret then nil else fighter.Role, look.Icon, look.Sign, look.Color)
			local worldName = Config.Levels[fighter.Level].World
			catalog.About.Text = if isFound
				then `<font color="#{Colors.Yellow:ToHex()}">{ability.Name}</font>\n{ability.Text}\n\nLives in {worldName}.`
				elseif isSecret then `A secret hero is hiding in {worldName}...`
				else `Deliver one from {worldName} to find it!`
		end)
		local neon = HeroCards.light(card.Button, fighter.Id)
		local small = HeroCards.createPicture(card.Button, fighter.Id, nil, UDim2.fromOffset(PICTURE.X, PICTURE.Y), UDim2.new(0.5, -PICTURE.X / 2, 1, -PICTURE.Y - 2))
		local function update()
			local isFound = found[fighter.Id] == true
			neon.setLit(isFound)
			card.Name.Text = if isFound then fighter.Name else "???"
			card.Search = if isFound then `{fighter.Name} {fighter.Rarity} {fighter.Role}` else `??? {fighter.Rarity} {fighter.Role}`
			small.Visible = isFound or not SECRET[rarity.Name]
			small.ImageColor3 = if isFound then Colors.White else UNKNOWN
		end
		table.insert(updates, update)
		update()
	end

	local worlds: { [string]: { Fighters.Fighter } } = {}
	for level = 1, #Config.Levels do
		local heroes: { Fighters.Fighter } = {}
		for _, fighter in Fighters do
			if fighter.Level == level and not fighter.Retired then
				table.insert(heroes, fighter)
			end
		end
		-- Most common first.
		table.sort(heroes, function(a: Fighters.Fighter, b: Fighters.Fighter)
			local rankA: number, rankB: number = rank[a.Rarity], rank[b.Rarity]
			return if rankA == rankB then a.Name < b.Name else rankA < rankB
		end)
		local world = `World{level}`
		worlds[world] = heroes
		catalog.addTab(world, Config.Levels[level].World)
		for order, fighter in heroes do
			addCard(world, order, fighter)
		end
		if heroes[1] then
			catalog.choose(world, heroes[1].Id)
		end
	end

	local function showCount()
		local level = tonumber(string.match(catalog.getTab() or "", "%d+")) or 1
		local has, total = 0, 0
		for id, fighter in Fighters do
			if fighter.Level == level and not fighter.Retired then
				total += 1
				has += if found[id] then 1 else 0
			end
		end
		count.Text = `{has}/{total} found`
		count.TextColor3 = if has == total then Colors.Yellow else Colors.White
	end
	catalog.onTab(showCount)
	catalog.showTab("World1")

	-- Opens at the world that the player is in.
	Menus.onChanged(function(menu)
		local level = Players.LocalPlayer:GetAttribute("PlayLevel")
		if menu == "Index" and type(level) == "number" then
			catalog.showTab(`World{level}`)
		end
	end)

	local isFirst = true
	return function(index: { [string]: boolean })
		found = index
		for _, update in updates do
			update()
		end
		if isFirst and next(index) then
			isFirst = false
			for world, heroes in worlds do -- starts with the rarest one the player has, instead of "???"
				for _, fighter in heroes do
					if index[fighter.Id] then
						catalog.choose(world, fighter.Id)
					end
				end
			end
		end
		catalog.refresh()
		showCount()
	end
end

return IndexPage
