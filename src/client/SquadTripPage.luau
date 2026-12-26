--!strict
-- The first page of the Squad menu: pick three heroes and a stage, see their chance and what their skills do, send
-- them, and open what they bring back.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Daily = require(Shared:WaitForChild("Daily"))
local Economy = require(Shared:WaitForChild("Economy"))
local Fighters = require(Shared:WaitForChild("Fighters"))
local Squad = require(Shared:WaitForChild("Squad"))
local UiStyle = require(Shared:WaitForChild("UiStyle"))
local Menus = require(script.Parent:WaitForChild("Menus"))
local SquadHeroes = require(script.Parent:WaitForChild("SquadHeroes"))
local Widgets = require(script.Parent:WaitForChild("Widgets"))

local Colors = UiStyle.Colors
local Numbers = Config.Squad
local player = Players.LocalPlayer

local SIDE, WIDE = SquadHeroes.Side, SquadHeroes.Wide -- of the right side
local SLOT, SLOT_GAP = 64, 20

local SquadTripPage = {}

local state: Squad.State = { Owned = {}, Boxes = 0, Unlocked = 1, Times = {}, Promise = Numbers.Promise, Daily = Daily.new(0), Golden = 0, Week = { Week = 0, Score = 0 } }
local stage = 1 -- where the next squad goes
local chosen: { string } = {} -- keys
local refresh: () -> () = function() end

local function getHero(key: string): Squad.OwnedHero?
	for _, hero in state.Owned do
		if hero.Key == key then
			return hero
		end
	end
	return nil
end

local function getHeroes(keys: { string }): { Squad.Hero }
	local heroes: { Squad.Hero } = {}
	for _, key in keys do
		local hero = getHero(key)
		if hero then
			table.insert(heroes, hero :: Squad.Hero)
		end
	end
	return heroes
end

local function getLeft(): number?
	local trip = state.Trip
	return if trip then math.max(trip.StartedAt + trip.Time - Workspace:GetServerTimeNow(), 0) else nil
end

local function writeTime(seconds: number): string
	local whole = math.ceil(seconds)
	return string.format("%d:%02d", whole // 60, whole % 60)
end

local function pickBest()
	chosen = {}
	for _, hero in Squad.pickBest(state.Owned, stage) do
		table.insert(chosen, hero.Key)
	end
end

function SquadTripPage.create(content: Frame, request: RemoteEvent): { update: (Squad.State) -> (), getAlert: () -> string? }
	local list = SquadHeroes.create(content)

	local function text(name: string, height: number, y: number, size: number): TextLabel
		local label = Widgets.createText(content, name, UDim2.fromOffset(WIDE, height), UDim2.fromOffset(SIDE, y), size)
		label.TextWrapped = true
		return label
	end
	local title = text("Title", 32, 0, 18)
	local function addArrow(name: string, x: number, way: number): TextButton
		local arrow = Widgets.createButton(content, name, UDim2.fromOffset(44, 32), UDim2.fromOffset(x, 0), Colors.Blue, 20)
		arrow.Text = if way < 0 then "<" else ">"
		arrow.Activated:Connect(function()
			stage = math.clamp(stage + way, 1, state.Unlocked)
			refresh()
		end)
		return arrow
	end
	local lower, higher = addArrow("Lower", SIDE, -1), addArrow("Higher", SIDE + WIDE - 44, 1)
	local slots: { { Button: TextButton, Skill: TextLabel, Shown: string } } = {}
	local left = SIDE + (WIDE - Numbers.Size * SLOT - (Numbers.Size - 1) * SLOT_GAP) / 2
	for index = 1, Numbers.Size do
		local x = left + (index - 1) * (SLOT + SLOT_GAP)
		local slot = Widgets.createButton(content, `Slot{index}`, UDim2.fromOffset(SLOT, SLOT), UDim2.fromOffset(x, 38), Colors.Dark, 30)
		Widgets.makeCard(slot)
		slot.Text = "+"
		local skill = Widgets.createText(content, `Skill{index}`, UDim2.fromOffset(SLOT + SLOT_GAP - 4, 13), UDim2.fromOffset(x - SLOT_GAP / 2 + 2, 105), 11.5)
		slots[index] = { Button = slot, Skill = skill, Shown = "" }
		slot.Activated:Connect(function()
			if not state.Trip and chosen[index] then
				table.remove(chosen, index)
				refresh()
			end
		end)
	end

	local chance = text("Chance", 20, 122, 18)
	local track = Instance.new("Frame")
	track.Name = "ChanceTrack"
	track.Position = UDim2.fromOffset(SIDE + 4, 144)
	track.Size = UDim2.fromOffset(WIDE - 8, 11)
	UiStyle.box(track, Colors.Dark, 7, 2)
	track.Parent = content
	local fill = Instance.new("Frame")
	fill.Name = "Fill"
	fill.BorderSizePixel = 0
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 7)
	corner.Parent = fill
	fill.Parent = track

	local half = (WIDE - 10) / 2
	local best = Widgets.createButton(content, "Best", UDim2.fromOffset(half, 38), UDim2.fromOffset(SIDE, 162), Colors.Blue, 17)
	best.Text = "Best Squad"
	local go = Widgets.createButton(content, "Send", UDim2.fromOffset(half, 38), UDim2.fromOffset(SIDE + half + 10, 162), Colors.Green, 20)
	local about = text("About", 30, 203, 12.5)
	about.TextColor3 = Widgets.Hint

	local row = Widgets.createRow(content, "Boxes", 1, UiStyle.Themes.Violet)
	row.Position = UDim2.fromOffset(SIDE, 236)
	row.Size = UDim2.fromOffset(WIDE, 56)
	local icon = UiStyle.icon(row, "gift-box", "箱", 32, Colors.Accent)
	icon.Position = UDim2.fromOffset(11, 12)
	local boxes = Widgets.createText(row, "Count", UDim2.fromOffset(98, 20), UDim2.fromOffset(48, 9), 18)
	boxes.TextXAlignment = Enum.TextXAlignment.Left
	-- However unlucky they are.
	local promise = Widgets.createText(row, "Promise", UDim2.fromOffset(98, 14), UDim2.fromOffset(48, 31), 11.5)
	promise.TextXAlignment = Enum.TextXAlignment.Left
	promise.TextColor3 = Color3.fromRGB(150, 255, 190)
	local open = Widgets.createButton(row, "Open", UDim2.fromOffset(94, 40), UDim2.fromOffset(WIDE - 102, 8), Colors.Accent, 19)

	best.Activated:Connect(function()
		if not state.Trip then
			pickBest()
			refresh()
		end
	end)
	go.Activated:Connect(function()
		if not state.Trip and #chosen == Numbers.Size then
			request:FireServer("SendSquad", chosen, stage)
		end
	end)
	open.Activated:Connect(function()
		if state.Boxes > 0 then
			request:FireServer("OpenBoxes")
			if not player:GetAttribute("Carrying") then
				Menus.open(nil) -- the cards show in the middle of the screen
			end
		end
	end)
	list.onTap(function(keys: { string })
		if state.Trip then
			return
		end
		-- The next copy that isn't picked yet. When all are, a tap puts them back.
		for _, key in keys do
			if not table.find(chosen, key) and #chosen < Numbers.Size then
				table.insert(chosen, key)
				refresh()
				return
			end
		end
		for index = #chosen, 1, -1 do
			if table.find(keys, chosen[index]) then
				table.remove(chosen, index)
			end
		end
		refresh()
	end)

	-- What changes with the time.
	local function tick()
		local time = getLeft()
		local trip = state.Trip
		local isAway = trip ~= nil
		local heroes = getHeroes(if trip then trip.Heroes else chosen)
		local takes = Squad.shorten(state.Times[stage] or Numbers.TripTime, heroes)
		title.Text = if trip then (if trip.Cleared then `Stage {trip.Stage} cleared!` else `Running Stage {trip.Stage}`) else `Stage {stage}  {writeTime(takes)}`
		lower.Visible, higher.Visible = not isAway and stage > 1, not isAway and stage < state.Unlocked
		about.Text = if trip then `{Squad.getBoxes(trip.Row, heroes)} boxes if they clear this stage.`
			elseif (state.Times[stage] or Numbers.TripTime) < Numbers.TripTime then `{Squad.getBoxes(1, heroes)} boxes, in your own best time. Beat it for faster trips!`
			else `{Squad.getBoxes(1, heroes)} boxes. Deliver a hero on Stage {stage} yourself for faster trips!`
		go.Text = if trip and trip.Cleared then "Waiting" elseif time then writeTime(time) else "Send"
		go.BackgroundColor3 = if not isAway and #chosen == Numbers.Size then Colors.Green else Colors.Grey
		best.BackgroundColor3 = if isAway then Colors.Grey else Colors.Blue
	end

	refresh = function()
		-- Heroes that are gone can't stay picked.
		for index = #chosen, 1, -1 do
			if not getHero(chosen[index]) then
				table.remove(chosen, index)
			end
		end
		local trip = state.Trip
		local keys = if trip then trip.Heroes else chosen
		stage = math.clamp(stage, 1, state.Unlocked)
		local seen: { [string]: boolean } = {}
		for index, slot in slots do
			local hero = if keys[index] then getHero(keys[index]) else nil
			local design = if hero then Fighters[hero.Id] else nil
			local wanted = if hero then Economy.getPicture(hero :: Squad.Hero) else ""
			if slot.Shown ~= wanted then
				slot.Shown = wanted
				-- A new box is simpler than taking the neon off the old one.
				for _, item in slot.Button:GetChildren() do
					if item.Name == "HeroBox" then
						item:Destroy()
					end
				end
				if hero then
					SquadHeroes.addPicture(slot.Button, hero :: Squad.Hero)
				end
				slot.Button.Text = if hero then "" else "+"
			end
			slot.Skill.Text = if design then (Config.Squad.SkillNames :: any)[design.Class] else ""
			-- The same skill twice doesn't do more.
			local isNew = design ~= nil and not seen[design.Class]
			slot.Skill.TextColor3 = if not isNew then Colors.Grey elseif hero and hero.Evolved then Colors.Yellow else Colors.Soft
			if design then
				seen[design.Class] = true
			end
		end
		local heroes = getHeroes(keys)
		local isFull = #heroes == Numbers.Size
		local share = if isFull then Squad.getChance(heroes, if trip then trip.Stage else stage) else 0
		local more = if isFull and Squad.canRecover(heroes) then "  +1 save" else ""
		chance.Text = if isFull then `Chance: {math.round(share * 100)}%{more}` else "Chance: ?"
		fill.Size = UDim2.fromScale(share, 1)
		fill.BackgroundColor3 = Colors.Red:Lerp(Colors.Yellow, math.clamp(share * 2 - 0.6, 0, 1)):Lerp(Colors.Green, math.clamp(share * 2.5 - 1.4, 0, 1))
		boxes.Text = if state.Boxes == 1 then "1 box" else `{state.Boxes} boxes`
		promise.Text = `Arcane within {state.Promise}`
		open.Text = if state.Boxes > 1 then `Open {math.min(state.Boxes, Numbers.OpenAtOnce)}` else "Open"
		open.BackgroundColor3 = if state.Boxes > 0 then Colors.Accent else Colors.Grey
		if Menus.getOpen() == "Squad" and content.Visible then
			list.update(state.Owned, keys, function(hero: Squad.Hero): string
				return `+{math.round(Squad.getShare(hero) * 1000) / 10}%`
			end)
		end
		tick()
	end
	task.spawn(function()
		while true do
			tick()
			task.wait(0.25)
		end
	end)

	return {
		update = function(new: Squad.State)
			local trip = new.Trip
			local isOther = new ~= state
			state = new
			if trip and isOther then
				chosen = table.clone(trip.Heroes) -- so the same ones can go again with one tap
				stage = trip.Stage - trip.Row + 1 -- where they started
			end
			if #chosen == 0 then
				pickBest()
			end
			refresh()
		end,
		getAlert = function(): string?
			if state.Boxes > 0 and not (getLeft() and os.clock() % 4 < 2) then
				return if state.Boxes == 1 then "1 box" else `{state.Boxes} boxes`
			end
			return if not state.Trip and #state.Owned >= Numbers.Size then "Ready" else nil
		end,
	}
end

-- What the button says without any news.
function SquadTripPage.getLine(): string
	local trip, time = state.Trip, getLeft()
	return if trip and trip.Cleared then "Cleared!" elseif time then writeTime(time) else ""
end

return SquadTripPage
