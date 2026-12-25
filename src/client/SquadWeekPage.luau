--!strict
-- The fourth page of the Squad menu: the hero of the week, and whose squad brought home the most boxes this week,
-- among the player's friends and everyone on this server. The server counts, in SquadBoard.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserService = game:GetService("UserService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Fighters = require(Shared:WaitForChild("Fighters"))
local Squad = require(Shared:WaitForChild("Squad"))
local UiStyle = require(Shared:WaitForChild("UiStyle"))
local Weekly = require(Shared:WaitForChild("Weekly"))
local Menus = require(script.Parent:WaitForChild("Menus"))
local NeonBox = require(script.Parent:WaitForChild("NeonBox"))
local SquadHeroes = require(script.Parent:WaitForChild("SquadHeroes"))
local Widgets = require(script.Parent:WaitForChild("Widgets"))

local Colors = UiStyle.Colors
local Numbers = Config.Squad
local player = Players.LocalPlayer

local LEFT, GAP = 196, 12 -- the hero, and the space beside it
local RIGHT = LEFT + GAP
local WIDE = 620 - 28 - RIGHT
local PICTURE = 172
local ROW = 42
local ASK_EVERY = 20 -- seconds. The server doesn't load the board more than once a minute anyway
local GOLD, SILVER, BRONZE = Color3.fromRGB(255, 196, 62), Color3.fromRGB(196, 206, 224), Color3.fromRGB(214, 136, 82)
local MEDALS = { GOLD, SILVER, BRONZE }

type Row = { Frame: Frame, Medal: Frame, Rank: TextLabel, Face: ImageLabel, Name: TextLabel, Score: TextLabel, UserId: number }

local SquadWeekPage = {}

local function writeLeft(): string
	local left = Weekly.getLeft(math.floor(Workspace:GetServerTimeNow()))
	local days, hours = left // 86400, left % 86400 // 3600
	return if days > 0 then `{days} d {hours} h` else `{hours} h {left % 3600 // 60} min`
end

local names: { [number]: string } = {}
-- Finds out the names of these players. Waits.
local function loadNames(ids: { number })
	local missing: { number } = {}
	for _, id in ids do
		local here = Players:GetPlayerByUserId(id)
		if here then
			names[id] = here.DisplayName
		elseif not names[id] then
			table.insert(missing, id)
		end
	end
	if #missing > 0 then
		local success, infos = pcall(function()
			return UserService:GetUserInfosByUserIdsAsync(missing)
		end)
		if success then
			for _, info in infos do
				names[info.Id] = info.DisplayName
			end
		end
	end
end

function SquadWeekPage.create(content: Frame, request: RemoteEvent): { update: (Squad.State) -> (), getAlert: () -> string? }
	-- The hero of the week.
	local card = Widgets.createRow(content, "Featured", 1, UiStyle.Themes.Pink)
	card.Size = UDim2.fromOffset(LEFT, 292)
	local title = Widgets.createText(card, "Title", UDim2.fromOffset(LEFT - 16, 24), UDim2.fromOffset(8, 8), 18)
	title.Text = "Hero of the Week"
	title.TextColor3 = Colors.Yellow
	local square = Widgets.createSquare(card, PICTURE, UDim2.fromOffset((LEFT - PICTURE) / 2, 38))
	local name = Widgets.createText(card, "HeroName", UDim2.fromOffset(LEFT - 16, 20), UDim2.fromOffset(8, 216), 16)
	local about = Widgets.createText(card, "About", UDim2.fromOffset(LEFT - 16, 28), UDim2.fromOffset(8, 237), 11.5)
	about.TextWrapped = true
	local ends = Widgets.createText(card, "Ends", UDim2.fromOffset(LEFT - 16, 16), UDim2.fromOffset(8, 269), 12.5)
	ends.TextColor3 = Widgets.Hint

	-- The board.
	local head = Widgets.createText(content, "Head", UDim2.fromOffset(WIDE, 20), UDim2.fromOffset(RIGHT, 2), 17)
	head.Text = "Boxes brought home this week"
	head.TextXAlignment = Enum.TextXAlignment.Left
	local list = Widgets.createList(content, "Board", UDim2.fromOffset(WIDE + 6, 262), UDim2.fromOffset(RIGHT - 4, 28), false)
	local empty = Widgets.createText(content, "Empty", UDim2.fromOffset(WIDE - 40, 40), UDim2.fromOffset(RIGHT + 20, 130), 14)
	empty.TextWrapped = true
	empty.TextColor3 = Widgets.Hint

	local rows: { Row } = {}
	local function getRow(index: number): Row
		local old = rows[index]
		if old then
			return old
		end
		local frame = Widgets.createRow(list, `Place{index}`, index, UiStyle.Themes.Violet)
		frame.Size = UDim2.new(1, -8, 0, ROW)
		local medal = Instance.new("Frame")
		medal.Name = "Medal"
		medal.Position = UDim2.fromOffset(9, 8)
		medal.Size = UDim2.fromOffset(26, 26)
		UiStyle.box(medal, MEDALS[index] or Colors.Dark, 13, 2)
		UiStyle.round(medal)
		medal.Parent = frame
		local rank = Widgets.createText(frame, "Rank", medal.Size, medal.Position, 14)
		rank.ZIndex = 3
		rank.Text = tostring(index)
		local face = Instance.new("ImageLabel")
		face.Name = "Face"
		face.Position = UDim2.fromOffset(44, 5)
		face.Size = UDim2.fromOffset(32, 32)
		face.BackgroundColor3 = Colors.Dark
		face.BorderSizePixel = 0
		local corner = Instance.new("UICorner")
		corner.CornerRadius = UDim.new(0.5, 0)
		corner.Parent = face
		face.Parent = frame
		local who = Widgets.createText(frame, "Who", UDim2.fromOffset(WIDE - 180, 20), UDim2.fromOffset(86, 11), 15)
		who.TextXAlignment = Enum.TextXAlignment.Left
		who.TextTruncate = Enum.TextTruncate.AtEnd
		local score = Widgets.createText(frame, "Score", UDim2.fromOffset(60, 20), UDim2.fromOffset(WIDE - 104, 11), 17)
		score.TextXAlignment = Enum.TextXAlignment.Right
		score.TextColor3 = Colors.Yellow
		local box = UiStyle.icon(frame, "gift-box", "箱", 18, Colors.Accent)
		box.Position = UDim2.fromOffset(WIDE - 38, 12)
		local row: Row = { Frame = frame, Medal = medal, Rank = rank, Face = face, Name = who, Score = score, UserId = 0 }
		rows[index] = row
		return row
	end

	local shownHero = ""
	local askedAt = -math.huge
	local updates = 0

	local function showHero(week: number)
		local id = Weekly.getFeatured(week)
		local design = Fighters[id]
		if shownHero == id or not design then
			return
		end
		shownHero = id
		local old = square:FindFirstChild("HeroBox")
		if old then
			old:Destroy()
		end
		SquadHeroes.addPicture(square, { Id = id } :: any)
		name.Text = design.Name
		name.TextColor3 = NeonBox.getColor(design.Rarity, false):Lerp(Colors.White, 0.35)
		about.Text = `{math.round(Numbers.FeaturedShare * 10)} of 10 {design.Rarity} heroes in your boxes`
	end

	local function showBoard(places: { Weekly.Place }?)
		updates += 1
		local mine = updates
		empty.Visible = not places or #places < 2
		empty.Text = if places then "Your friends show up here once their squads bring home boxes." else "Loading..."
		local count = if places then #places else 0
		for index, row in rows do
			row.Frame.Visible = index <= count
		end
		if not places then
			return
		end
		local ids: { number } = {}
		for index, place in places do
			local row = getRow(index)
			row.Frame.Visible = true
			local isMe = place.UserId == player.UserId
			Widgets.chooseRow(row.Frame, if isMe then UiStyle.Themes.Gold else UiStyle.Themes.Violet, isMe)
			if row.UserId ~= place.UserId then
				row.UserId = place.UserId
				row.Face.Image = `rbxthumb://type=AvatarHeadShot&id={place.UserId}&w=100&h=100`
			end
			row.Name.Text = names[place.UserId] or "..."
			row.Score.Text = Widgets.shortNumber(place.Score)
			table.insert(ids, place.UserId)
		end
		task.spawn(function()
			loadNames(ids)
			if mine == updates then
				for index, id in ids do
					rows[index].Name.Text = names[id] or "Player"
				end
			end
		end)
	end

	local function ask()
		if os.clock() - askedAt > ASK_EVERY then
			askedAt = os.clock()
			request:FireServer("WeekBoard")
		end
	end
	task.spawn(function()
		while true do
			if content.Visible and Menus.getOpen() == "Squad" then
				ends.Text = `New hero in {writeLeft()}`
				ask()
			end
			task.wait(0.5)
		end
	end)

	return {
		update = function(state: Squad.State)
			if content.Visible then
				showHero(state.Week.Week)
				showBoard(state.Board)
			end
		end,
		getAlert = function(): string?
			return nil
		end,
	}
end

return SquadWeekPage
