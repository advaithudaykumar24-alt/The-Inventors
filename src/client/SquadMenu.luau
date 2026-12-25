--!strict
-- The Squad button and its menu: pick three heroes and a stage, see their chance, send them, and open what they
-- bring back.
-- Everything here is only a wish. SquadService checks it.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Economy = require(Shared:WaitForChild("Economy"))
local Fighters = require(Shared:WaitForChild("Fighters"))
local Squad = require(Shared:WaitForChild("Squad"))
local UiStyle = require(Shared:WaitForChild("UiStyle"))
local Dock = require(script.Parent:WaitForChild("Dock"))
local HeroCards = require(script.Parent:WaitForChild("HeroCards"))
local Menus = require(script.Parent:WaitForChild("Menus"))
local Widgets = require(script.Parent:WaitForChild("Widgets"))

local Colors = UiStyle.Colors
local Numbers = Config.Squad
local player = Players.LocalPlayer

type Hero = { Key: string, Id: string }
type State = {
	Owned: { Hero },
	Boxes: number,
	Unlocked: number, -- the highest stage that they can go to
	Times: { number }, -- how many seconds a trip takes, for each stage
	Trip: { Heroes: { string }, StartedAt: number, Stage: number, Row: number, Time: number, Cleared: boolean }?,
}

local SIZE = Vector2.new(620, 366) -- phones have no room for a higher one
local LIST = 322 -- pixels wide
local SLOT, SLOT_GAP = 64, 12
local SIDE = LIST + 14 -- where the right side begins
local WIDE = SIZE.X - 28 - SIDE -- and how wide it is

local SquadMenu = {}

local state: State = { Owned = {}, Boxes = 0, Unlocked = 1, Times = {} }
local stage = 1 -- where the next squad goes
local chosen: { string } = {} -- keys
local refresh: () -> () = function() end

local function getId(key: string): string?
	for _, hero in state.Owned do
		if hero.Key == key then
			return hero.Id
		end
	end
	return nil
end

-- The best ones first.
local function isBetter(a: string, b: string): boolean
	local first, second = Squad.getShare(a), Squad.getShare(b)
	if first ~= second then
		return first > second
	end
	return a < b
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
	local sorted = table.clone(state.Owned)
	table.sort(sorted, function(a: Hero, b: Hero): boolean
		if a.Id == b.Id then
			return a.Key < b.Key
		end
		return isBetter(a.Id, b.Id)
	end)
	chosen = {}
	for index = 1, math.min(Numbers.Size, #sorted) do
		table.insert(chosen, sorted[index].Key)
	end
end

function SquadMenu.start(request: RemoteEvent)
	local button, line = Dock.addLow("Squad", "person-running", "隊", UiStyle.Themes.Violet)
	local content = Menus.create("Squad", "Squad", SIZE)
	button.Activated:Connect(function()
		Menus.toggle("Squad")
	end)

	local list = Widgets.createList(content, "Heroes", UDim2.new(0, LIST, 1, 0), UDim2.new(), false)
	local grid = Widgets.createGrid(list, "Grid", HeroCards.Size, 7)

	local function text(name: string, height: number, y: number, size: number): TextLabel
		local label = Widgets.createText(content, name, UDim2.fromOffset(WIDE, height), UDim2.fromOffset(SIDE, y), size)
		label.TextWrapped = true
		return label
	end
	local title = text("Title", 34, 0, 18)
	local function addArrow(name: string, x: number, way: number): TextButton
		local arrow = Widgets.createButton(content, name, UDim2.fromOffset(44, 34), UDim2.fromOffset(x, 0), Colors.Blue, 20)
		arrow.Text = if way < 0 then "<" else ">"
		arrow.Activated:Connect(function()
			stage = math.clamp(stage + way, 1, state.Unlocked)
			refresh()
		end)
		return arrow
	end
	local lower, higher = addArrow("Lower", SIDE, -1), addArrow("Higher", SIDE + WIDE - 44, 1)
	local slots: { { Button: TextButton, Shown: string } } = {}
	local left = SIDE + (WIDE - Numbers.Size * SLOT - (Numbers.Size - 1) * SLOT_GAP) / 2
	for index = 1, Numbers.Size do
		local slot = Widgets.createButton(content, `Slot{index}`, UDim2.fromOffset(SLOT, SLOT), UDim2.fromOffset(left + (index - 1) * (SLOT + SLOT_GAP), 40), Colors.Dark, 30)
		Widgets.makeCard(slot)
		slot.Text = "+"
		slots[index] = { Button = slot, Shown = "" }
		slot.Activated:Connect(function()
			if not state.Trip and chosen[index] then
				table.remove(chosen, index)
				refresh()
			end
		end)
	end

	local chance = text("Chance", 22, 107, 19)
	local track = Instance.new("Frame")
	track.Name = "ChanceTrack"
	track.Position = UDim2.fromOffset(SIDE + 4, 131)
	track.Size = UDim2.fromOffset(WIDE - 8, 12)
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
	local best = Widgets.createButton(content, "Best", UDim2.fromOffset(half, 38), UDim2.fromOffset(SIDE, 150), Colors.Blue, 17)
	best.Text = "Best Squad"
	local go = Widgets.createButton(content, "Send", UDim2.fromOffset(half, 38), UDim2.fromOffset(SIDE + half + 10, 150), Colors.Green, 20)
	local about = text("About", 32, 193, 13)
	about.TextColor3 = Widgets.Hint

	local row = Widgets.createRow(content, "Boxes", 1, UiStyle.Themes.Violet)
	row.Position = UDim2.fromOffset(SIDE, 230)
	row.Size = UDim2.fromOffset(WIDE, 60)
	local icon = UiStyle.icon(row, "gift-box", "箱", 34, Colors.Accent)
	icon.Position = UDim2.fromOffset(12, 13)
	local boxes = Widgets.createText(row, "Count", UDim2.fromOffset(90, 40), UDim2.fromOffset(52, 10), 18)
	local open = Widgets.createButton(row, "Open", UDim2.fromOffset(100, 42), UDim2.fromOffset(WIDE - 110, 9), Colors.Accent, 19)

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

	-- One card for each hero, however many the player has of it.
	local cards: { [string]: HeroCards.Card } = {}
	local shown = ""
	local function updateGrid(shownHeroes: { string })
		local counts: { [string]: number } = {}
		local ids: { string } = {}
		for _, hero in state.Owned do
			if Fighters[hero.Id] then
				if not counts[hero.Id] then
					table.insert(ids, hero.Id)
				end
				counts[hero.Id] = (counts[hero.Id] or 0) + 1
			end
		end
		table.sort(ids, isBetter)
		local wanted = table.concat(ids, ",")
		if wanted ~= shown then
			shown = wanted
			for _, card in cards do
				card.Cell:Destroy()
			end
			cards = {}
			for order, id in ids do
				local card = HeroCards.create(grid, id, { Id = id } :: Economy.Owned, false)
				card.Cell.LayoutOrder = order
				local money = card.Button:FindFirstChild("Money") :: TextLabel?
				if money then
					money.Text = `+{math.round(Squad.getShare(id) * 100)}%`
				end
				card.Button.Activated:Connect(function()
					if state.Trip then
						return
					end
					-- The next copy that isn't picked yet. When all are, a tap puts them back.
					for _, hero in state.Owned do
						if hero.Id == id and not table.find(chosen, hero.Key) and #chosen < Numbers.Size then
							table.insert(chosen, hero.Key)
							refresh()
							return
						end
					end
					for index = #chosen, 1, -1 do
						if getId(chosen[index]) == id then
							table.remove(chosen, index)
						end
					end
					refresh()
				end)
				cards[id] = card
			end
		end
		local picked: { [string]: number } = {}
		for _, key in shownHeroes do
			local id = getId(key)
			if id then
				picked[id] = (picked[id] or 0) + 1
			end
		end
		for id, card in cards do
			card.setCount(counts[id])
			card.setSelected(picked[id] ~= nil)
		end
	end

	-- What changes with the time.
	local function tick()
		local time = getLeft()
		local trip = state.Trip
		local isAway = trip ~= nil
		local canSend = not isAway and #chosen == Numbers.Size
		local takes = state.Times[stage] or Numbers.TripTime
		title.Text = if trip then (if trip.Cleared then `Stage {trip.Stage} cleared!` else `Running Stage {trip.Stage}`) else `Stage {stage}  {writeTime(takes)}`
		lower.Visible, higher.Visible = not isAway and stage > 1, not isAway and stage < state.Unlocked
		about.Text = if trip then `{Numbers.Rows[trip.Row]} boxes if they clear this stage.`
			elseif takes < Numbers.TripTime then `{Numbers.Rows[1]} boxes, in your own best time. Beat it for faster trips!`
			else `{Numbers.Rows[1]} boxes. Deliver a hero on Stage {stage} yourself for faster trips!`
		go.Text = if trip and trip.Cleared then "Waiting" elseif time then writeTime(time) else "Send"
		go.BackgroundColor3 = if canSend then Colors.Green else Colors.Grey
		best.BackgroundColor3 = if isAway then Colors.Grey else Colors.Blue
		line.Text = if state.Boxes > 0 and not (time and os.clock() % 4 < 2)
			then (if state.Boxes == 1 then "1 box" else `{state.Boxes} boxes`)
			elseif trip and trip.Cleared then "Cleared!"
			elseif time then writeTime(time)
			elseif #state.Owned >= Numbers.Size then "Ready"
			else ""
		Dock.setAlert(button, state.Boxes > 0 or (not isAway and #state.Owned >= Numbers.Size))
	end

	refresh = function()
		-- Heroes that are gone can't stay picked.
		for index = #chosen, 1, -1 do
			if not getId(chosen[index]) then
				table.remove(chosen, index)
			end
		end
		local trip = state.Trip
		local heroes = if trip then trip.Heroes else chosen
		stage = math.clamp(stage, 1, state.Unlocked)
		local ids: { string } = {}
		for index, slot in slots do
			local id = if heroes[index] then getId(heroes[index]) else nil
			if id then
				table.insert(ids, id)
			end
			if slot.Shown ~= (id or "") then
				slot.Shown = id or ""
				-- A new button is simpler than taking the neon off the old one.
				for _, item in slot.Button:GetChildren() do
					if item.Name == "HeroBox" then
						item:Destroy()
					end
				end
				if id then
					local box = Instance.new("Frame")
					box.Name = "HeroBox"
					box.Size = UDim2.fromScale(1, 1)
					UiStyle.box(box, Colors.Dark, 9, 2)
					box.Parent = slot.Button
					HeroCards.light(box, id)
					HeroCards.createPicture(box, id, nil, UDim2.fromScale(1, 1), UDim2.new())
				end
				slot.Button.Text = if id then "" else "+"
			end
		end
		local isFull = #ids == Numbers.Size
		local share = if isFull then Squad.getChance(ids, if trip then trip.Stage else stage) else 0
		chance.Text = if isFull then `Chance: {math.round(share * 100)}%` else "Chance: ?"
		fill.Size = UDim2.fromScale(share, 1)
		fill.BackgroundColor3 = Colors.Red:Lerp(Colors.Yellow, math.clamp(share * 2 - 0.6, 0, 1)):Lerp(Colors.Green, math.clamp(share * 2.5 - 1.4, 0, 1))
		boxes.Text = if state.Boxes == 1 then "1 box" else `{state.Boxes} boxes`
		open.Text = if state.Boxes > 1 then `Open {math.min(state.Boxes, Numbers.OpenAtOnce)}` else "Open"
		open.BackgroundColor3 = if state.Boxes > 0 then Colors.Accent else Colors.Grey
		if Menus.getOpen() == "Squad" then
			updateGrid(heroes)
		end
		tick()
	end

	Menus.onChanged(function(name)
		if name == "Squad" then
			refresh()
		end
	end)
	task.spawn(function()
		while true do
			tick()
			task.wait(0.25)
		end
	end)
end

function SquadMenu.update(new: State)
	local trip = new.Trip
	if trip then
		chosen = table.clone(trip.Heroes) -- so the same ones can go again with one tap
		stage = trip.Stage - trip.Row + 1 -- where they started
	end
	state = new
	if #chosen == 0 then
		pickBest()
	end
	refresh()
end

return SquadMenu
