--!strict
-- The third page of the Squad menu: today's golden box, double Yen for the first deliveries, and three missions.
-- Everything starts again at midnight in UTC, and the server counts and pays.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Daily = require(Shared:WaitForChild("Daily"))
local Squad = require(Shared:WaitForChild("Squad"))
local SquadBox = require(Shared:WaitForChild("SquadBox"))
local UiStyle = require(Shared:WaitForChild("UiStyle"))
local Menus = require(script.Parent:WaitForChild("Menus"))
local Widgets = require(script.Parent:WaitForChild("Widgets"))

local Colors = UiStyle.Colors
local Numbers = Config.Squad
local player = Players.LocalPlayer

local LEFT, GAP = 196, 12 -- the golden box, and the space beside it
local RIGHT = LEFT + GAP
local WIDE = 620 - 28 - RIGHT
local ROW, ROW_GAP = 62, 7
local BAR = 172
local TURN = 0.7 -- radians per second
local LIGHT = Color3.fromRGB(255, 226, 140)

local SquadDailyPage = {}

local function writeLeft(): string
	local left = Daily.getLeft(math.floor(Workspace:GetServerTimeNow()))
	return string.format("%d:%02d:%02d", left // 3600, left % 3600 // 60, left % 60)
end

-- A bar that fills up.
local function createBar(parent: Instance, position: UDim2): (share: number, color: Color3) -> ()
	local track = Instance.new("Frame")
	track.Name = "Track"
	track.Position = position
	track.Size = UDim2.fromOffset(BAR, 11)
	UiStyle.box(track, Colors.Dark, 7, 2)
	track.Parent = parent
	local fill = Instance.new("Frame")
	fill.Name = "Fill"
	fill.BorderSizePixel = 0
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 7)
	corner.Parent = fill
	fill.Parent = track
	return function(share, color)
		fill.Size = UDim2.fromScale(share, 1)
		fill.BackgroundColor3 = color
	end
end

-- The golden box itself, which turns slowly in front of soft rays.
local function createBox(parent: Frame): (isHere: boolean) -> ()
	local rays = UiStyle.addRays(parent, UDim2.fromOffset(LEFT / 2, 128), 250, 7, 0.45, LIGHT, Colors.Accent)
	local view = Instance.new("ViewportFrame")
	view.Name = "Box"
	view.AnchorPoint = Vector2.new(0.5, 0.5)
	view.Position = UDim2.fromOffset(LEFT / 2, 126)
	view.Size = UDim2.fromOffset(160, 160)
	view.BackgroundTransparency = 1
	view.Ambient = Color3.fromRGB(196, 176, 150)
	view.LightColor = Color3.fromRGB(255, 244, 220)
	view.LightDirection = Vector3.new(0.5, -1, 0.9)
	view.ZIndex = 2
	local camera = Instance.new("Camera")
	camera.FieldOfView = 34
	camera.CFrame = CFrame.lookAt(Vector3.new(0, 2.6, -6.6), Vector3.zero)
	camera.Parent = view
	view.CurrentCamera = camera
	local box = SquadBox.create(true, true)
	box.Parent = view
	view.Parent = parent
	Menus.animate("Squad", function(time)
		box:PivotTo(CFrame.new(0, math.sin(time * 1.6) * 0.09, 0) * CFrame.Angles(0, 0.5 + time * TURN, 0))
		rays.Rotation = time * 9
	end)
	return function(isHere)
		rays.Visible = isHere
		view.ImageTransparency = if isHere then 0 else 0.55
		view.ImageColor3 = if isHere then Colors.White else Color3.fromRGB(120, 120, 135)
	end
end

function SquadDailyPage.create(content: Frame, request: RemoteEvent): { update: (Squad.State) -> (), getAlert: () -> string? }
	local state: Squad.State? = nil

	-- The golden box.
	local golden = Widgets.createRow(content, "Golden", 1, UiStyle.Themes.Gold)
	golden.Size = UDim2.fromOffset(LEFT, 292)
	golden.ClipsDescendants = true
	local title = Widgets.createText(golden, "Title", UDim2.fromOffset(LEFT - 16, 26), UDim2.fromOffset(8, 9), 21)
	title.Text = "Golden Box"
	title.TextColor3 = Colors.Yellow
	title.ZIndex = 3
	local about = Widgets.createText(golden, "About", UDim2.fromOffset(LEFT - 16, 16), UDim2.fromOffset(8, 35), 13)
	about.Text = "Always Epic or better"
	about.ZIndex = 3
	local setBox = createBox(golden)
	local open = Widgets.createButton(golden, "Open", UDim2.fromOffset(LEFT - 20, 44), UDim2.fromOffset(10, 238), Colors.Accent, 20)
	open.ZIndex = 3
	-- How to get one more.
	local more = Widgets.createText(golden, "More", UDim2.fromOffset(LEFT - 20, 28), UDim2.fromOffset(10, 206), 11.5)
	more.TextWrapped = true
	more.ZIndex = 3

	-- Double Yen.
	local double = Widgets.createRow(content, "Double", 1, UiStyle.Themes.Green)
	double.Position = UDim2.fromOffset(RIGHT, 0)
	double.Size = UDim2.fromOffset(WIDE, 46)
	local words = Widgets.createText(double, "Words", UDim2.fromOffset(205, 20), UDim2.fromOffset(12, 6), 16)
	words.TextXAlignment = Enum.TextXAlignment.Left
	local small = Widgets.createText(double, "Small", UDim2.fromOffset(205, 14), UDim2.fromOffset(12, 26), 11.5)
	small.TextXAlignment = Enum.TextXAlignment.Left
	small.TextColor3 = Colors.Soft
	local coins: { { Coin: Frame, Words: TextLabel } } = {}
	for index = 1, Numbers.DoubleDeliveries do
		local coin = Instance.new("Frame")
		coin.Name = `Coin{index}`
		coin.Size = UDim2.fromOffset(26, 26)
		coin.Position = UDim2.fromOffset(WIDE - 12 - (Numbers.DoubleDeliveries - index + 1) * 30 + 4, 10)
		UiStyle.box(coin, Colors.Orange, 13, 2)
		UiStyle.round(coin)
		coin.Parent = double
		-- On top of the coin and not in it, because the shade of a box also darkens its text.
		local sign = Widgets.createText(double, `Sign{index}`, coin.Size, coin.Position, 13)
		sign.Text = "x2"
		sign.ZIndex = 3
		coins[index] = { Coin = coin, Words = sign }
	end

	-- The missions.
	type Row = { Words: TextLabel, Count: TextLabel, Icon: TextLabel, SetBar: (number, Color3) -> (), Claim: TextButton, Id: string?, Ready: boolean }
	local rows: { Row } = {}
	for index = 1, 3 do
		local frame = Widgets.createRow(content, `Mission{index}`, 1, UiStyle.Themes.Violet)
		frame.Position = UDim2.fromOffset(RIGHT, 53 + (index - 1) * (ROW + ROW_GAP))
		frame.Size = UDim2.fromOffset(WIDE, ROW)
		local icon = UiStyle.icon(frame, "star", "星", 30, Colors.Accent)
		icon.Position = UDim2.fromOffset(12, 16)
		local text = Widgets.createText(frame, "Words", UDim2.fromOffset(WIDE - 160, 18), UDim2.fromOffset(54, 10), 15)
		text.TextXAlignment = Enum.TextXAlignment.Left
		local setBar = createBar(frame, UDim2.fromOffset(56, 37))
		local count = Widgets.createText(frame, "Count", UDim2.fromOffset(38, 14), UDim2.fromOffset(56 + BAR + 6, 36), 13)
		count.TextXAlignment = Enum.TextXAlignment.Left
		local claim = Widgets.createButton(frame, "Claim", UDim2.fromOffset(92, 40), UDim2.fromOffset(WIDE - 102, 11), Colors.Green, 15)
		local row: Row = { Words = text, Count = count, Icon = icon, SetBar = setBar, Claim = claim, Id = nil, Ready = false }
		rows[index] = row
		claim.Activated:Connect(function()
			if row.Ready and row.Id then
				request:FireServer("ClaimMission", row.Id)
			end
		end)
	end
	local foot = Widgets.createText(content, "Foot", UDim2.fromOffset(WIDE, 30), UDim2.fromOffset(RIGHT, 261), 12.5)
	foot.TextWrapped = true
	foot.TextColor3 = Widgets.Hint

	local function tick()
		local now = state
		if now and now.Golden < 1 then
			open.Text = writeLeft()
		end
		foot.Text = `New missions in {writeLeft()}\nYour heroes find a box every {Numbers.FindTime // 60} minutes while you are away.`
	end

	local function refresh()
		local now = state
		if not now then
			return
		end
		setBox(now.Golden > 0)
		if now.Golden > 0 then
			open.Text = if now.Golden > 1 then `Open 1 of {now.Golden}` else "Open"
		end
		open.BackgroundColor3 = if now.Golden > 0 then Colors.Accent else Colors.Grey

		local today = now.Daily
		more.Visible = Config.Boss.On
		more.Text = if today.Boss then "You escaped the Lantern Maw today!" else `Escape the Lantern Maw on Stage {Config.Boss.Stage} for one more`
		more.TextColor3 = if today.Boss then Colors.Green else Colors.Soft
		local left = math.max(Numbers.DoubleDeliveries - today.Deliveries, 0)
		words.Text = "Double Yen"
		words.TextColor3 = if left > 0 then Colors.White else Colors.Grey
		small.Text = if left == 0 then "All used. More tomorrow!" elseif left == 1 then "For your next delivery" else `For your next {left} deliveries`
		for index, coin in coins do
			local isLeft = index <= left
			coin.Coin.BackgroundColor3 = if isLeft then Colors.Orange else Colors.Dark
			coin.Words.TextColor3 = if isLeft then Colors.White else Colors.Grey
		end

		for index, mission in Daily.getMissions(today.Day) do
			local row = rows[index]
			local count = math.min(today.Counts[mission.Kind] or 0, mission.Goal)
			local isClaimed = today.Claimed[mission.Id] == true
			row.Id = mission.Id
			row.Ready = count >= mission.Goal and not isClaimed
			UiStyle.setIcon(row.Icon, mission.Icon, mission.Sign)
			row.Icon.TextColor3 = if isClaimed then Colors.Grey else Colors.Accent
			row.Words.Text = mission.Text
			row.Words.TextColor3 = if isClaimed then Colors.Grey else Colors.White
			row.Count.Text = `{count}/{mission.Goal}`
			row.SetBar(count / mission.Goal, if isClaimed then Colors.Grey elseif row.Ready then Colors.Green else Colors.Purple)
			row.Claim.Text = if isClaimed then "Done" elseif row.Ready then "Claim" else `+{Numbers.MissionBoxes} boxes`
			row.Claim.BackgroundColor3 = if row.Ready then Colors.Green else Colors.Grey
		end
		tick()
	end

	open.Activated:Connect(function()
		if state and state.Golden > 0 then
			request:FireServer("OpenGolden")
			if not player:GetAttribute("Carrying") then
				Menus.open(nil) -- the card shows in the middle of the screen
			end
		end
	end)
	task.spawn(function()
		while true do
			if content.Visible and Menus.getOpen() == "Squad" then
				tick()
			end
			task.wait(0.25)
		end
	end)

	return {
		update = function(new: Squad.State)
			state = new
			refresh()
		end,
		getAlert = function(): string?
			local now = state
			if not now then
				return nil
			end
			for _, row in rows do
				if row.Ready then
					return "Claim"
				end
			end
			return if now.Golden > 0 then "Golden box" else nil
		end,
	}
end

return SquadDailyPage
