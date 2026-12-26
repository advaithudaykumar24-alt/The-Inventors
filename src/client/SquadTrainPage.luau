--!strict
-- The second page of the Squad menu: make one hero better. Yen raise its level, and evolving merges copies of the
-- same hero into it. The server checks both.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Economy = require(Shared:WaitForChild("Economy"))
local Fighters = require(Shared:WaitForChild("Fighters"))
local Levels = require(Shared:WaitForChild("Levels"))
local Squad = require(Shared:WaitForChild("Squad"))
local UiStyle = require(Shared:WaitForChild("UiStyle"))
local Column = require(script.Parent:WaitForChild("Column"))
local SquadHeroes = require(script.Parent:WaitForChild("SquadHeroes"))
local Widgets = require(script.Parent:WaitForChild("Widgets"))

local Colors = UiStyle.Colors
local Numbers = Config.Squad
local player = Players.LocalPlayer

local SIDE, WIDE = SquadHeroes.Side, SquadHeroes.Wide
local PICTURE = 88
local SURE_TIME = 3 -- seconds to tap Evolve again

local SquadTrainPage = {}

-- A bar with a piece for each step.
local function createSteps(parent: Instance, name: string, width: number, position: UDim2): (count: number, filled: number, color: Color3) -> ()
	local bar = Instance.new("Frame")
	bar.Name = name
	bar.Position = position
	bar.Size = UDim2.fromOffset(width, 10)
	bar.BackgroundTransparency = 1
	bar.Parent = parent
	local pieces: { Frame } = {}
	for index = 1, 10 do
		local piece = Instance.new("Frame")
		piece.Name = `Step{index}`
		UiStyle.box(piece, Colors.Dark, 4, 1.5)
		piece.Parent = bar
		pieces[index] = piece
	end
	return function(count, filled, color)
		local gap = 3
		local wide = (width + gap) / count - gap
		for index, piece in pieces do
			piece.Visible = index <= count
			piece.Position = UDim2.fromOffset((index - 1) * (wide + gap), 0)
			piece.Size = UDim2.fromOffset(wide, 10)
			piece.BackgroundColor3 = if index <= filled then color else Colors.Dark
		end
	end
end

function SquadTrainPage.create(content: Frame, request: RemoteEvent): { update: (Squad.State) -> (), getAlert: () -> string? }
	local list = SquadHeroes.create(content)
	local state: Squad.State? = nil
	local selected: string? = nil
	local shown = ""
	local sureUntil = 0

	local function text(name: string, x: number, y: number, width: number, height: number, size: number, color: Color3?): TextLabel
		local label = Widgets.createText(content, name, UDim2.fromOffset(width, height), UDim2.fromOffset(SIDE + x, y), size)
		label.TextXAlignment = Enum.TextXAlignment.Left
		label.TextWrapped = true
		label.TextColor3 = color or Colors.White
		return label
	end
	local square = Widgets.createSquare(content, PICTURE, UDim2.fromOffset(SIDE, 2))
	local beside = PICTURE + 12
	local name = text("HeroName", beside, 2, WIDE - beside, 38, 17)
	local skillName = text("SkillName", beside, 42, WIDE - beside, 16, 13, Colors.Soft)
	local share = text("Share", beside, 62, WIDE - beside, 24, 19, Colors.Yellow)

	local levelText = text("Level", 0, 98, WIDE, 16, 14)
	local setXP = Column.addBar(content, "XP", UDim2.fromOffset(WIDE, 12), UDim2.fromOffset(SIDE, 117), Colors.Green)
	local train = Widgets.createButton(content, "Train", UDim2.fromOffset(WIDE, 36), UDim2.fromOffset(SIDE, 134), Colors.Green, 18)

	local row = Widgets.createRow(content, "Evolve", 1, UiStyle.Themes.Violet)
	row.Position = UDim2.fromOffset(SIDE, 178)
	row.Size = UDim2.fromOffset(WIDE, 114)
	local function line(key: string, y: number, color: Color3): TextLabel
		local label = Widgets.createText(row, key, UDim2.fromOffset(WIDE - 20, 15), UDim2.fromOffset(10, y), 12.5)
		label.TextXAlignment = Enum.TextXAlignment.Left
		label.TextColor3 = color
		return label
	end
	local now = line("Now", 7, Colors.Soft)
	local later = line("Later", 25, Colors.Yellow)
	local setCopies = createSteps(row, "CopySteps", WIDE - 20, UDim2.fromOffset(10, 48))
	local evolve = Widgets.createButton(row, "EvolveButton", UDim2.fromOffset(WIDE - 20, 38), UDim2.fromOffset(10, 67), Colors.Purple, 17)

	local function getHero(): Squad.OwnedHero?
		local now = state
		if now then
			for _, hero in now.Owned do
				if hero.Key == selected and Fighters[hero.Id] then
					return hero
				end
			end
		end
		return nil
	end

	-- With the hero itself.
	local function countCopies(hero: Squad.OwnedHero): number
		local count = 1
		local current = state
		if current then
			local away = if current.Trip then current.Trip.Heroes else {}
			for _, other in current.Owned do
				if other.Key ~= hero.Key and other.Id == hero.Id and Squad.isSpare(other :: any) and not table.find(away, other.Key) then
					count += 1
				end
			end
		end
		return count
	end

	local function showButtons()
		local hero = getHero()
		train.Visible, row.Visible = hero ~= nil, hero ~= nil
		if not hero then
			return
		end
		local yen = player:GetAttribute("Yen")
		local price = Economy.getLevelPrice(hero :: Squad.Hero)
		train.Text = if price then `Level up  ¥{Widgets.shortNumber(price)}` else "Highest level"
		train.BackgroundColor3 = if price and type(yen) == "number" and yen >= price then Colors.Green else Colors.Grey
		local needed = Squad.getCopies(hero.Id)
		local copies = math.min(countCopies(hero), needed)
		setCopies(needed, if hero.Evolved then needed else copies, if hero.Evolved then Colors.Yellow else Colors.Purple)
		if hero.Evolved then
			evolve.Text = "★ Evolved"
		elseif copies < needed then
			evolve.Text = `{copies}/{needed} copies`
		elseif os.clock() < sureUntil then
			evolve.Text = if needed == 2 then "Use up 1 copy?" else `Use up {needed - 1} copies?`
		else
			evolve.Text = "Evolve!"
		end
		evolve.BackgroundColor3 = if hero.Evolved or copies < needed then Colors.Grey elseif os.clock() < sureUntil then Colors.Orange else Colors.Purple
	end

	local function refresh()
		if not state then
			return
		end
		if not getHero() then
			-- The strongest one.
			local best: Squad.OwnedHero? = nil
			for _, hero in state.Owned do
				if Fighters[hero.Id] and (not best or Squad.getShare(hero :: Squad.Hero) > Squad.getShare(best :: Squad.Hero)) then
					best = hero
				end
			end
			selected = if best then best.Key else nil
		end
		local hero = getHero()
		local wanted = if hero then Economy.getPicture(hero :: Squad.Hero) else ""
		if shown ~= wanted then
			shown = wanted
			local old = square:FindFirstChild("HeroBox")
			if old then
				old:Destroy()
			end
			if hero then
				SquadHeroes.addPicture(square, hero :: Squad.Hero)
			end
		end
		if hero then
			local design = Fighters[hero.Id]
			local skills = (Numbers.Skills :: { [string]: { string } })[design.Class]
			local level = Levels.get(hero)
			local needed = Levels.getNeeded(level)
			name.Text = Widgets.describe(hero :: Squad.Hero)
			skillName.Text = (Config.Squad.SkillNames :: any)[design.Class]
			share.Text = `+{math.round(Squad.getShare(hero :: Squad.Hero) * 1000) / 10}% chance`
			levelText.Text = if needed then `Level {level}   {hero.XP or 0}/{needed} XP` else `Level {level}, the highest`
			setXP(if needed then (hero.XP or 0) / needed else 1)
			now.Text = skills[1]
			later.Text = `★ {skills[2]}`
			later.TextColor3 = if hero.Evolved then Colors.Yellow else Colors.Grey
		else
			name.Text, skillName.Text, share.Text, levelText.Text = "No heroes yet", "", "", ""
			setXP(0)
		end
		showButtons()
		if content.Visible then
			list.update(state.Owned, if selected then { selected } else {}, function(other: Squad.Hero): string
				return `Lv {Levels.get(other)}`
			end)
		end
	end

	list.onTap(function(keys: { string })
		if not selected or not table.find(keys, selected) then
			selected = keys[1]
			sureUntil = 0
			refresh()
		end
	end)
	train.Activated:Connect(function()
		if selected then
			request:FireServer("TrainHero", selected)
		end
	end)
	evolve.Activated:Connect(function()
		local hero = getHero()
		if not hero or hero.Evolved or countCopies(hero) < Squad.getCopies(hero.Id) then
			return
		end
		-- The copies are gone for good, so it takes a second tap.
		if os.clock() < sureUntil then
			sureUntil = 0
			request:FireServer("EvolveHero", hero.Key)
		else
			sureUntil = os.clock() + SURE_TIME
			task.delay(SURE_TIME + 0.05, showButtons)
		end
		showButtons()
	end)
	player:GetAttributeChangedSignal("Yen"):Connect(showButtons)

	return {
		update = function(new: Squad.State)
			state = new
			refresh()
		end,
		getAlert = function(): string?
			return nil
		end,
	}
end

return SquadTrainPage
