--!strict
-- The screen of a race: the wait at the gate, the countdown, a bar with everyone on it, the player's place,
-- what happens to them, the results, and the three chests for the winner. Display only. It only sends
-- RaceLeave and RaceChest. The server (Server/Race) decides everything, and what is needed here is in the
-- attributes of Workspace.Race and in Shared.Race.RaceEvent.

local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local RaceFolder = Shared:WaitForChild("Race")
local Economy = require(Shared:WaitForChild("Economy"))
local Fighters = require(Shared:WaitForChild("Fighters"))
local RaceConfig = require(RaceFolder:WaitForChild("RaceConfig"))
local RaceMath = require(RaceFolder:WaitForChild("RaceMath"))
local UiStyle = require(Shared:WaitForChild("UiStyle"))
local Menus = require(script.Parent:WaitForChild("Menus"))
local NeonBox = require(script.Parent:WaitForChild("NeonBox"))
local TravelScreen = require(script.Parent:WaitForChild("TravelScreen"))
local Widgets = require(script.Parent:WaitForChild("Widgets"))

local event = RaceFolder:WaitForChild("RaceEvent") :: RemoteEvent
local request = Shared:WaitForChild("Request") :: RemoteEvent
local races = Workspace:WaitForChild("Race", 600)
if not races then
	return
end

local Colors = UiStyle.Colors
local player = Players.LocalPlayer
local PLACES = { Color3.fromRGB(255, 210, 74), Color3.fromRGB(206, 220, 236), Color3.fromRGB(232, 156, 98) }
local MESSAGES, MESSAGE_TIME = 3, 2.6
local RESULTS_TIME = 5 -- seconds of the winner's results before the chests
local LIGHTS: { [string]: string } = { Wooden = "Common", Silver = "Rare", Golden = "Divine" } -- the neon of a chest

local gui = Instance.new("ScreenGui")
gui.Name = "RaceHud"
gui.ResetOnSpawn = false
gui.DisplayOrder = 6 -- above the menus, below a chest that opens
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling

-- Everything has the size that it has in a window 600 pixels high, and shrinks on a phone.
local holders: { Frame } = {}
local function createHolder(name: string, size: Vector2, anchor: Vector2, position: UDim2): Frame
	local holder = Instance.new("Frame")
	holder.Name = name
	holder.AnchorPoint = anchor
	holder.Position = position
	holder.Size = UDim2.fromOffset(size.X, size.Y)
	holder.BackgroundTransparency = 1
	holder.Visible = false
	local scale = Instance.new("UIScale")
	scale.Parent = holder
	holder.Parent = gui
	table.insert(holders, holder)
	return holder
end

local function createPanel(holder: Frame, color: Color3): Frame
	local panel = Instance.new("Frame")
	panel.Name = "Panel"
	panel.Size = UDim2.fromScale(1, 1)
	UiStyle.box(panel, Colors.Panel, 20, 3)
	panel:SetAttribute("OwnRim", true)
	local rim = panel:FindFirstChild("Border")
	if rim and rim:IsA("UIStroke") then
		rim.Color = color
	end
	panel.Parent = holder
	return panel
end

local function addText(parent: Instance, name: string, size: UDim2, position: UDim2, biggest: number, color: Color3?): TextLabel
	local label = Widgets.createText(parent, name, size, position, biggest)
	label.TextColor3 = color or Colors.White
	return label
end

local function getPlaceName(place: number): string
	return ({ "1st", "2nd", "3rd" })[place] or `{place}th`
end

local function getPlaceColor(place: number): Color3
	return PLACES[place] or Colors.White
end

local function formatTime(seconds: number): string
	local whole = math.max(math.floor(seconds), 0)
	return string.format("%d:%02d", whole // 60, whole % 60)
end

local function getTrack(): Instance?
	return if player:GetAttribute("Racing") then races:FindFirstChild("Track") else nil
end

local function getNumber(item: Instance, name: string): number?
	local value = item:GetAttribute(name)
	return if type(value) == "number" then value else nil
end

----------------------------------------------------------------------
-- Waiting at the gate
----------------------------------------------------------------------
local waiting = createHolder("Waiting", Vector2.new(400, 62), Vector2.new(0.5, 0), UDim2.new(0.5, 0, 0, 6))
local waitingPanel = createPanel(waiting, Colors.Red)
local waitingText = addText(waitingPanel, "Words", UDim2.new(1, -122, 0, 26), UDim2.fromOffset(14, 7), 21)
waitingText.TextXAlignment = Enum.TextXAlignment.Left
local waitingHint = addText(waitingPanel, "Hint", UDim2.new(1, -122, 0, 18), UDim2.fromOffset(14, 36), 14, Colors.Soft)
waitingHint.TextXAlignment = Enum.TextXAlignment.Left
local leave = Widgets.createButton(waitingPanel, "Leave", UDim2.fromOffset(88, 38), UDim2.new(1, -100, 0, 12), Colors.Red, 17)
leave.Text = "Leave"
leave.Activated:Connect(function()
	request:FireServer("RaceLeave")
end)

local function updateWaiting()
	local isWaiting = player:GetAttribute("RaceQueued") == true and not TravelScreen.isUp()
	waiting.Visible = isWaiting
	if not isWaiting then
		return
	end
	local count, starts = getNumber(races, "Waiting") or 1, getNumber(races, "CountsUntil")
	if races:GetAttribute("IsRunning") then
		waitingText.Text = "A race is running..."
	elseif starts then
		waitingText.Text = `Race starts in {math.max(math.ceil(starts - Workspace:GetServerTimeNow()), 0)}`
	else
		waitingText.Text = "Waiting for another racer..."
	end
	local rank = RaceMath.getRank(getNumber(player, "Trophies") or 0)
	waitingHint.Text = `{count}/{RaceConfig.Track.Racers} racers    Your rank: {rank.Name}`
end

----------------------------------------------------------------------
-- During the race
----------------------------------------------------------------------
local top = createHolder("Top", Vector2.new(560, 54), Vector2.new(0.5, 0), UDim2.new(0.5, 0, 0, 4))
local place = addText(top, "Place", UDim2.fromOffset(84, 46), UDim2.fromOffset(0, 2), 44)
place.TextXAlignment = Enum.TextXAlignment.Right
local clock = addText(top, "Clock", UDim2.fromOffset(84, 30), UDim2.new(1, -84, 0, 10), 27)
clock.TextXAlignment = Enum.TextXAlignment.Left
local bar = Instance.new("Frame")
bar.Name = "Bar"
bar.Position = UDim2.fromOffset(110, 22)
bar.Size = UDim2.new(1, -220, 0, 12)
UiStyle.box(bar, Colors.Dark, 6, 3)
UiStyle.round(bar)
bar.Parent = top
local flag = UiStyle.icon(bar, "flag", "旗", 22, Colors.Red)
flag.AnchorPoint = Vector2.new(0, 1)
flag.Position = UDim2.new(1, -4, 0.5, 4)

type Dot = { Frame: Frame, At: number, IsMe: boolean }
local dots: { [Instance]: Dot } = {}
local function createDot(entry: Instance): Dot
	local userId = getNumber(entry, "UserId") or 0
	local isMe = userId == player.UserId
	local size = if isMe then 34 else 26
	local color = entry:GetAttribute("Color")
	local frame = Instance.new("Frame")
	frame.Name = entry.Name
	frame.AnchorPoint = Vector2.new(0.5, 0.5)
	frame.Size = UDim2.fromOffset(size, size)
	frame.Position = UDim2.fromScale(0, 0.5)
	frame.ZIndex = if isMe then 5 else 3
	UiStyle.box(frame, if typeof(color) == "Color3" then color else Colors.Dark, 14, if isMe then 5 else 3)
	UiStyle.round(frame)
	if isMe then
		frame:SetAttribute("OwnRim", true)
		local rim = frame:FindFirstChild("Border")
		if rim and rim:IsA("UIStroke") then
			rim.Color = Colors.Accent
		end
	end
	if userId ~= 0 then
		local face = Instance.new("ImageLabel")
		face.Size = UDim2.fromScale(1, 1)
		face.BackgroundTransparency = 1
		face.Image = `rbxthumb://type=AvatarHeadShot&id={userId}&w=48&h=48`
		local corner = Instance.new("UICorner")
		corner.CornerRadius = UDim.new(0.5, 0)
		corner.Parent = face
		face.Parent = frame
	else
		local name = entry:GetAttribute("Name")
		addText(frame, "Letter", UDim2.fromScale(1, 0.8), UDim2.fromScale(0, 0.1), 18).Text = if type(name) == "string" then string.gsub(name, "^Bot ", ""):sub(1, 1) else "?"
	end
	frame.Parent = bar
	return { Frame = frame, At = 0, IsMe = isMe }
end

-- Words under the bar: who hit whom.
local feed = createHolder("Feed", Vector2.new(460, 90), Vector2.new(0.5, 0), UDim2.new(0.5, 0, 0, 62))
local feedList = Instance.new("UIListLayout")
feedList.HorizontalAlignment = Enum.HorizontalAlignment.Center
feedList.SortOrder = Enum.SortOrder.LayoutOrder
feedList.Padding = UDim.new(0, 2)
feedList.Parent = feed
local said = 0
local lines: { TextLabel } = {}
local function say(text: string, color: Color3)
	said += 1
	local label = addText(feed, "Message", UDim2.new(1, 0, 0, 25), UDim2.new(), 21, color)
	label.LayoutOrder = said
	label.Text = text
	UiStyle.pop(label)
	table.insert(lines, label)
	if #lines > MESSAGES then
		local old = table.remove(lines, 1)
		if old then
			old:Destroy()
		end
	end
	task.delay(MESSAGE_TIME, function()
		local index = table.find(lines, label)
		if index then
			table.remove(lines, index)
			label:Destroy()
		end
	end)
end

-- 3, 2, 1, GO!
local big = createHolder("Countdown", Vector2.new(500, 150), Vector2.new(0.5, 0.5), UDim2.fromScale(0.5, 0.36))
local bigText = addText(big, "Number", UDim2.new(1, 0, 0, 110), UDim2.new(), 104, Colors.Yellow)
local bigHint = addText(big, "Hint", UDim2.new(1, 0, 0, 30), UDim2.fromOffset(0, 114), 21, Colors.White)
local function updateCountdown(track: Instance)
	local starts = getNumber(track, "StartsAt")
	local left = if starts then starts - Workspace:GetServerTimeNow() else nil
	local text = if not left then "" elseif left > 3 then "Ready?" elseif left > 0 then tostring(math.ceil(left)) elseif left > -0.9 then "GO!" else ""
	if not left then
		text = "Waiting for the others..."
	end
	big.Visible = text ~= "" and not TravelScreen.isUp()
	if bigText.Text ~= text then
		bigText.Text = text
		bigText.TextColor3 = if text == "GO!" then Colors.Green else Colors.Yellow
		if big.Visible then
			UiStyle.pop(bigText)
		end
	end
	local rests = getNumber(player, "RaceRest")
	local id = if rests then player:GetAttribute(`Ability{rests}`) else nil
	local design = if type(id) == "string" then Fighters[id] else nil
	local hasAny = false
	for slot = 1, RaceConfig.Loadout.Slots do
		hasAny = hasAny or type(player:GetAttribute(`Ability{slot}`)) == "string"
	end
	bigHint.Text = if design
		then `{design.Name} rests: only two {string.lower(design.Role)} heroes can race.`
		elseif not hasAny then "Put heroes in your hotbar next time, for their abilities!"
		else ""
end

local shownPlace = 0
local function updateRace(track: Instance, deltaTime: number)
	local list, length = track:FindFirstChild("Racers"), getNumber(track, "Length") or 1
	if not list then
		return
	end
	local isEnding, mine = false, nil :: Instance?
	for _, entry in list:GetChildren() do
		local dot = dots[entry]
		if not dot then
			dot = createDot(entry)
			dots[entry] = dot
		end
		local goal = math.clamp((getNumber(entry, "Along") or 0) / length, 0, 1)
		if dot.IsMe then
			mine = entry
			local character = player.Character
			local root = character and character:FindFirstChild("HumanoidRootPart")
			local start = track:GetAttribute("Start")
			if root and root:IsA("BasePart") and typeof(start) == "Vector3" then
				goal = math.clamp((start.Z - root.Position.Z) / length, 0, 1)
			end
		end
		dot.At += (goal - dot.At) * math.min(deltaTime * 8, 1)
		dot.Frame.Position = UDim2.fromScale(dot.At, 0.5)
		isEnding = isEnding or entry:GetAttribute("Finished") ~= nil
	end
	local now = Workspace:GetServerTimeNow()
	local starts, ends = getNumber(track, "StartsAt"), getNumber(track, "EndsAt")
	if isEnding and ends then
		clock.Text = formatTime(ends - now + 0.99)
		clock.TextColor3 = Colors.Red:Lerp(Colors.White, 0.25)
	else
		clock.Text = if starts then formatTime(now - starts) else "0:00"
		clock.TextColor3 = Colors.White
	end
	local current = if mine then getNumber(mine, "Place") or 1 else 1
	if current ~= shownPlace then
		shownPlace = current
		place.Text = getPlaceName(current)
		place.TextColor3 = getPlaceColor(current)
		UiStyle.pop(place)
	end
end

----------------------------------------------------------------------
-- The results
----------------------------------------------------------------------
type Line = { Name: string, UserId: number, Time: number?, Trophies: number? }
type Prize = { Yen: number, Trophies: number, Total: number, Chests: { string }? }

local results = createHolder("Results", Vector2.new(440, 408), Vector2.new(0.5, 0.5), UDim2.fromScale(0.5, 0.43)) -- above the hotbar
local resultsPanel = createPanel(results, Colors.Accent)
local title = addText(resultsPanel, "Title", UDim2.new(1, -20, 0, 42), UDim2.fromOffset(10, 8), 38)
local table_ = Instance.new("Frame")
table_.Name = "Lines"
table_.Position = UDim2.fromOffset(16, 56)
table_.Size = UDim2.new(1, -32, 0, 222)
table_.BackgroundTransparency = 1
table_.Parent = resultsPanel
local won = addText(resultsPanel, "Won", UDim2.new(1, -32, 0, 28), UDim2.fromOffset(16, 286), 24, Colors.Yellow)
local rankName = addText(resultsPanel, "Rank", UDim2.new(1, -32, 0, 22), UDim2.fromOffset(16, 320), 19)
local rankTrack = Instance.new("Frame")
rankTrack.Name = "RankBar"
rankTrack.Position = UDim2.fromOffset(40, 348)
rankTrack.Size = UDim2.new(1, -80, 0, 14)
UiStyle.box(rankTrack, Colors.Dark, 7, 3)
UiStyle.round(rankTrack)
rankTrack.Parent = resultsPanel
local rankFill = Instance.new("Frame")
rankFill.Size = UDim2.fromScale(0, 1)
rankFill.BorderSizePixel = 0
local rankCorner = Instance.new("UICorner")
rankCorner.CornerRadius = UDim.new(0.5, 0)
rankCorner.Parent = rankFill
rankFill.Parent = rankTrack
local after = addText(resultsPanel, "After", UDim2.new(1, -32, 0, 20), UDim2.fromOffset(16, 374), 16, Colors.Soft)

local resultsUntil = 0
local function showResults(all: { Line }, mine: number, prize: Prize?, seconds: number)
	title.Text = if mine == 1 then "You won!" else `You came {getPlaceName(mine)}!`
	title.TextColor3 = getPlaceColor(mine)
	table_:ClearAllChildren()
	for index, line in all do
		local row = Widgets.createRow(table_, line.Name, index)
		row.Size = UDim2.new(1, 0, 0, 34)
		row.Position = UDim2.fromOffset(0, (index - 1) * 37)
		if index == mine then
			row.BackgroundColor3 = Colors.Accent
			row.BackgroundTransparency = 0.55
		end
		local number = addText(row, "Place", UDim2.new(0, 46, 1, -8), UDim2.fromOffset(8, 4), 22, getPlaceColor(index))
		number.Text = getPlaceName(index)
		local name = addText(row, "RacerName", UDim2.new(1, -210, 1, -10), UDim2.fromOffset(62, 5), 19)
		name.TextXAlignment = Enum.TextXAlignment.Left
		name.Text = line.Name
		local time_ = addText(row, "Time", UDim2.new(0, 74, 1, -10), UDim2.new(1, -152, 0, 5), 18, Colors.Soft)
		time_.TextXAlignment = Enum.TextXAlignment.Right
		time_.Text = if line.Time then string.format("%.1fs", line.Time) else "-"
		if line.Trophies then
			local cup = UiStyle.icon(row, "trophy", "杯", 18, Colors.Yellow)
			cup.Position = UDim2.new(1, -28, 0.5, -9)
			local cups = addText(row, "Trophies", UDim2.new(0, 40, 1, -10), UDim2.new(1, -72, 0, 5), 18, if line.Trophies >= 0 then Colors.Green else Colors.Red)
			cups.TextXAlignment = Enum.TextXAlignment.Right
			cups.Text = `{if line.Trophies >= 0 then "+" else ""}{line.Trophies}`
		end
	end
	if prize then
		local rank, following = RaceMath.getRank(prize.Total)
		won.Text = `+¥{Widgets.shortNumber(prize.Yen)}    {if prize.Trophies >= 0 then "+" else ""}{prize.Trophies} trophies`
		rankName.Text = if following then `{rank.Name}: {prize.Total} of {following.From} trophies to {following.Name}` else `{rank.Name}: {prize.Total} trophies`
		rankName.TextColor3 = rank.Color
		rankFill.BackgroundColor3 = rank.Color
		rankFill.Size = UDim2.fromScale(if following then math.clamp(prize.Total / following.From, 0.04, 1) else 1, 1)
	else
		won.Text, rankName.Text = "", ""
	end
	after.Text = if prize and prize.Chests then "Now pick your chest..." else "Back to town in a moment..."
	resultsUntil = os.clock() + (if prize and prize.Chests then math.min(RESULTS_TIME, seconds) else seconds + 2)
end

----------------------------------------------------------------------
-- The winner's three chests. They are saved, so they wait if the player leaves first.
----------------------------------------------------------------------
local chests = createHolder("Chests", Vector2.new(560, 300), Vector2.new(0.5, 0.5), UDim2.fromScale(0.5, 0.5))
local chestsPanel = createPanel(chests, Colors.Yellow)
local chestsTitle = addText(chestsPanel, "Title", UDim2.new(1, -20, 0, 36), UDim2.fromOffset(10, 10), 32, Colors.Yellow)
chestsTitle.Text = "Pick one chest!"
local cards = Instance.new("Frame")
cards.Name = "Cards"
cards.Position = UDim2.fromOffset(16, 58)
cards.Size = UDim2.new(1, -32, 0, 196)
cards.BackgroundTransparency = 1
cards.Parent = chestsPanel
local odds = addText(chestsPanel, "Odds", UDim2.new(1, -24, 0, 20), UDim2.fromOffset(12, 266), 15, Colors.Soft)
local kinds = {}
for _, kind in { "Wooden", "Silver", "Golden" } do
	table.insert(kinds, `{kind} {(RaceConfig.Chests.Odds :: any)[kind]}%`)
end
odds.Text = `Each one is random: {table.concat(kinds, ", ")}`

local shownChests, pickedAt = "", 0
local function updateChests()
	local names: { string } = {}
	for choice = 1, RaceConfig.Chests.Choices do
		local name = player:GetAttribute(`RacePrize{choice}`)
		if type(name) == "string" then
			table.insert(names, name)
		end
	end
	local all = table.concat(names, "/")
	chests.Visible = #names > 0 and os.clock() > resultsUntil and not TravelScreen.isUp() and Menus.getOpen() == nil and not player:GetAttribute("Carrying") and os.clock() - pickedAt > 1
	if all == shownChests then
		return
	end
	shownChests = all
	cards:ClearAllChildren()
	for choice, name in names do
		local card = Widgets.createButton(cards, `Chest{choice}`, UDim2.new(1 / 3, -10, 1, 0), UDim2.new((choice - 1) / 3, 5, 0, 0), Colors.Dark, 18)
		Widgets.makeCard(card)
		local crate = Economy.getCrate(name)
		NeonBox.relic(card, LIGHTS[if crate then crate.Kind else "Wooden"] or "Common")
		Widgets.createIcon(card, name, UDim2.new(1, -16, 1, -56), UDim2.fromOffset(8, 10))
		local label = addText(card, "ChestName", UDim2.new(1, -10, 0, 42), UDim2.new(0, 5, 1, -46), 19)
		label.TextWrapped = true
		label.ZIndex = 6
		label.Text = name
		card.Activated:Connect(function()
			if os.clock() - pickedAt > 1 then
				pickedAt = os.clock()
				request:FireServer("RaceChest", choice)
			end
		end)
	end
	if #names > 0 and UserInputService.PreferredInput == Enum.PreferredInput.Gamepad then
		GuiService.SelectedObject = cards:FindFirstChild("Chest2") :: GuiObject?
	end
end

----------------------------------------------------------------------
-- What the server says
----------------------------------------------------------------------
local function getRacer(index: number): (string, boolean)
	local track = races:FindFirstChild("Track")
	local list = track and track:FindFirstChild("Racers")
	local entry = list and list:FindFirstChild(tostring(index))
	local name = entry and entry:GetAttribute("Name")
	return if type(name) == "string" then name else "Someone", entry ~= nil and entry:GetAttribute("UserId") == player.UserId
end

local SAVED = { Block = "Blocked!", Immune = "Nothing can stop you!", Undo = "Saw that coming!", Shield = "Safe!" }
local EVENTS: { [string]: (...any) -> () } = {
	Hit = function(target: number, attacker: number, id: string)
		local targetName, isTarget = getRacer(target)
		local attackerName, isAttacker = getRacer(attacker)
		local ability = RaceMath.getDesign(id)
		if isTarget then
			say(`{ability.Name}! {attackerName} hit you`, Colors.Red:Lerp(Colors.White, 0.3))
		elseif isAttacker then
			say(`You hit {targetName}!`, Colors.Green)
		end
	end,
	Miss = function(target: number, reason: string)
		local _, isTarget = getRacer(target)
		if isTarget then
			say((SAVED :: any)[reason] or "Safe!", Color3.fromRGB(150, 214, 255))
		end
	end,
	Fall = function(index: number)
		local _, isMine = getRacer(index)
		if isMine then
			say("You fell!", Colors.Red:Lerp(Colors.White, 0.3))
		end
	end,
	Finish = function(index: number)
		local name, isMine = getRacer(index)
		say(if isMine then "Finished!" else `{name} finished!`, if isMine then Colors.Yellow else Colors.White)
	end,
	Results = showResults,
}
event.OnClientEvent:Connect(function(kind: string, ...: any)
	local show = EVENTS[kind]
	if show then
		show(...)
	end
end)

local function fit()
	local scale = math.clamp(gui.AbsoluteSize.Y / 600, 0.62, 1.25)
	for _, holder in holders do
		local size = holder:FindFirstChildOfClass("UIScale")
		if size then
			-- Never wider than the screen.
			size.Scale = math.min(scale, (gui.AbsoluteSize.X - 24) / holder.Size.X.Offset)
		end
	end
end
gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(fit)
gui.Parent = player:WaitForChild("PlayerGui")
fit()

RunService.PreRender:Connect(function(deltaTime: number)
	updateWaiting()
	local track = getTrack()
	local isCovered = TravelScreen.isUp()
	local hasResults = os.clock() < resultsUntil and not isCovered
	top.Visible = track ~= nil and not isCovered and not hasResults
	feed.Visible = top.Visible
	results.Visible = hasResults and not chests.Visible
	if track then
		updateRace(track, deltaTime)
		updateCountdown(track)
	else
		big.Visible = false
		if next(dots) then
			for entry, dot in dots do
				dot.Frame:Destroy()
				dots[entry] = nil
			end
			shownPlace = 0
		end
	end
	updateChests()
end)
