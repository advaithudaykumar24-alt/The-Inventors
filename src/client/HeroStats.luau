--!strict
-- The stats of a hero in the Heroes menu: a small button that shows both grades, and the panel behind it, where the
-- player rerolls them with Yen. The server rolls. Until it answers, the letter spins through all grades.

local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Economy = require(Shared:WaitForChild("Economy"))
local UiStyle = require(Shared:WaitForChild("UiStyle"))
local Chime = require(script.Parent:WaitForChild("Chime"))
local Column = require(script.Parent:WaitForChild("Column"))
local Settings = require(script.Parent:WaitForChild("Settings"))
local Widgets = require(script.Parent:WaitForChild("Widgets"))

export type Fighter = Economy.Owned & { Key: string }

local player = Players.LocalPlayer
local Colors = UiStyle.Colors
local GRADES = Config.Stats.Grades
local SIDE = Column.Side

local BUTTON = Vector2.new(112, 28)
local TOP = 43 -- pixels, below the name of the hero
local ROW, ROW_GAP = 66, 6
local SPIN_TIME, SPIN_STEP = 0.55, 0.06 -- seconds
local LONGEST = 3 -- seconds to wait for the server
local KEEP = 4 -- grades from A on need a second tap
local SURE_TIME, SURE_GUARD = 3, 0.3 -- seconds for that tap, and before it counts
local CHIMES: { [number]: string } = { [4] = "RelicShimmer", [5] = "RelicTaDah", [6] = "RelicOrchestra" }
local BETTER, WORSE = Color3.fromRGB(120, 235, 130), Color3.fromRGB(255, 120, 110)

local STATS: { { Key: Economy.Stat, Name: string, Unit: string } } = {
	{ Key = "Yen", Name = "Money", Unit = "Yen" },
	{ Key = "Power", Name = "Power", Unit = "Power" },
}

type Row = {
	Frame: Frame,
	Letter: TextLabel,
	Effect: TextLabel,
	Roll: TextButton,
	SureAt: number,
	SpinsFrom: number?, -- while a roll is on its way
	Before: number, -- the grade before the last roll
	Rolled: boolean, -- since this hero was opened
}

local HeroStats = {}

local function describe(stat: Economy.Stat, unit: string, grade: number): string
	return `+{math.round((GRADES[grade] :: any)[stat] * 100)}% {unit}`
end

-- Returns a function that shows the stats of a hero. at is the top right corner of the button.
function HeroStats.create(info: Frame, at: UDim2): (fighter: Fighter) -> ()
	local request = Shared:WaitForChild("Request") :: RemoteEvent
	local shown: Fighter? = nil
	local rolls = 0 -- how often the hero had been rolled when it was last shown

	local open = Widgets.createButton(info, "StatsButton", UDim2.fromOffset(BUTTON.X, BUTTON.Y), at - UDim2.fromOffset(BUTTON.X, 0), Colors.Dark)
	open.ZIndex = 3
	local word = Widgets.createText(open, "Word", UDim2.fromOffset(42, 15), UDim2.new(0, 4, 0.5, -8), 13)
	word.Text = "Stats"
	local small: { [string]: TextLabel } = {}
	for index, stat in STATS do
		local letter = Widgets.createText(open, stat.Key, UDim2.fromOffset(24, 20), UDim2.new(0, 48 + (index - 1) * 26, 0.5, -10), 18)
		small[stat.Key] = letter
	end

	local panel = Instance.new("Frame")
	panel.Name = "StatsPanel"
	panel.Position = UDim2.fromOffset(0, TOP)
	panel.Size = UDim2.new(1, 0, 1, -TOP)
	panel.BackgroundColor3 = Color3.fromRGB(10, 9, 13)
	panel.BackgroundTransparency = 0
	panel.BorderSizePixel = 0
	panel.Active = true -- taps don't reach what is behind it
	panel.ZIndex = 8
	panel.Visible = false
	panel.Parent = info
	-- In the place of the heart.
	local close = Widgets.createRound(info, "StatsClose", 29.5, UDim2.new(1, -SIDE - 29.5, 0, 9.5), "x-small", "✕", Colors.Red)
	close.ZIndex = 9
	close.Visible = false

	local rows: { [string]: Row } = {}
	for index, stat in STATS do
		local frame = Column.addBox(panel, stat.Key, UDim2.new(1, -SIDE * 2, 0, ROW), UDim2.fromOffset(SIDE, 9 + (index - 1) * (ROW + ROW_GAP)), Colors.Accent)
		if stat.Key == "Yen" then
			local sign = Widgets.createText(frame, "Sign", UDim2.fromOffset(20, 20), UDim2.fromOffset(8, 11), 19)
			sign.Text = "¥"
			sign.TextColor3 = Colors.Yellow
		else
			UiStyle.icon(frame, "lightning-bolt", "力", 18, Colors.Accent).Position = UDim2.fromOffset(9, 12)
		end
		local title = Widgets.createText(frame, "Title", UDim2.fromOffset(70, 18), UDim2.fromOffset(32, 12), 16)
		title.TextXAlignment = Enum.TextXAlignment.Left
		title.Text = stat.Name
		local effect = Widgets.createText(frame, "Effect", UDim2.fromOffset(98, 16), UDim2.fromOffset(10, 37), 13.5)
		effect.TextXAlignment = Enum.TextXAlignment.Left
		local letter = Widgets.createText(frame, "Grade", UDim2.fromOffset(52, 48), UDim2.new(1, -164, 0, 9), 42)
		local roll = Widgets.createButton(frame, "Roll", UDim2.fromOffset(102, 46), UDim2.new(1, -110, 0, 10), Colors.Green, 15)
		rows[stat.Key] = { Frame = frame, Letter = letter, Effect = effect, Roll = roll, SureAt = -math.huge, Before = 1, Rolled = false }
	end

	-- The chances, so everyone knows them before they pay.
	local top = 9 + #STATS * (ROW + ROW_GAP)
	local heading = 42
	for line, text in { "Grade", "Chance", "Money", "Power" } do
		local label = Widgets.createText(panel, `{text}Heading`, UDim2.fromOffset(heading, 13), UDim2.fromOffset(SIDE, top + 6 + (line - 1) * 16), 11)
		label.TextXAlignment = Enum.TextXAlignment.Left
		label.TextColor3 = Widgets.Hint
		label.Text = text
	end
	for index, grade in GRADES do
		local share = 1 / #GRADES
		local room = SIDE * 2 + heading
		for line, text in { grade.Name, `{grade.Odds}%`, `+{math.round(grade.Yen * 100)}%`, `+{math.round(grade.Power * 100)}%` } do
			local place = UDim2.new((index - 1) * share, SIDE + heading - (index - 1) * share * room, 0, top + 6 + (line - 1) * 16 - (if line == 1 then 2 else 0))
			local label = Widgets.createText(panel, `{grade.Name}{line}`, UDim2.new(share, -share * room, 0, if line == 1 then 16 else 13), place, if line == 1 then 15 else 11)
			label.Text = text
			label.TextColor3 = if line == 1 then grade.Color else Colors.Soft
		end
	end

	local function canPay(price: number): boolean
		local yen = player:GetAttribute("Yen")
		return type(yen) == "number" and yen >= price
	end

	local function showRow(stat: { Key: Economy.Stat, Name: string, Unit: string })
		local fighter, row = shown, rows[stat.Key]
		if not fighter then
			return
		end
		local grade = Economy.getGrade(fighter, stat.Key)
		local price = Economy.getRollPrice(fighter.Id)
		if not row.SpinsFrom then
			row.Letter.Text = GRADES[grade].Name
			row.Letter.TextColor3 = GRADES[grade].Color
			local change = if row.Rolled then grade - row.Before else 0
			row.Effect.Text = (if change > 0 then "▲ " elseif change < 0 then "▼ " else "") .. describe(stat.Key, stat.Unit, grade)
			row.Effect.TextColor3 = if change > 0 then BETTER elseif change < 0 then WORSE else Colors.White
		end
		if os.clock() - row.SureAt < SURE_TIME then
			row.Roll.Text = `Give up {GRADES[grade].Name}?`
			row.Roll.BackgroundColor3 = Colors.Orange
		else
			row.Roll.Text = `Reroll ¥{Widgets.shortNumber(price)}`
			row.Roll.BackgroundColor3 = if canPay(price) and not row.SpinsFrom then Colors.Green else Colors.Grey
		end
	end

	local function showAll()
		if not shown then
			return
		end
		for _, stat in STATS do
			local grade = GRADES[Economy.getGrade(shown, stat.Key)]
			local letter = small[stat.Key]
			if not rows[stat.Key].SpinsFrom then
				letter.Text, letter.TextColor3 = grade.Name, grade.Color
			end
			showRow(stat)
		end
	end

	local function setOpen(on: boolean)
		panel.Visible, close.Visible = on, on
	end

	-- Spins the letter until the server has answered, and then shows what it became.
	local function spin(stat: { Key: Economy.Stat, Name: string, Unit: string }, key: string, before: number, count: number)
		local row = rows[stat.Key]
		local start = os.clock()
		row.SpinsFrom, row.Before = start, before
		showRow(stat)
		local isCalm = Settings.get("LowGraphics") or GuiService.ReducedMotionEnabled
		local place = before
		while os.clock() - start < LONGEST do
			local fighter = shown
			if not fighter or fighter.Key ~= key then
				break
			elseif rolls > count and (isCalm or os.clock() - start >= SPIN_TIME) then
				break
			end
			if not isCalm then
				place = place % #GRADES + 1
				row.Letter.Text, row.Letter.TextColor3 = GRADES[place].Name, GRADES[place].Color
			end
			task.wait(SPIN_STEP)
		end
		row.SpinsFrom = nil
		local now = shown
		if not now or now.Key ~= key or rolls == count then
			showAll() -- another hero, or the server said no
			return
		end
		row.Rolled = true
		showAll()
		local grade = Economy.getGrade(now, stat.Key)
		UiStyle.pop(row.Letter)
		if CHIMES[grade] then
			Chime.play(CHIMES[grade])
		end
		if not isCalm then
			row.Frame.BackgroundColor3 = GRADES[grade].Color:Lerp(Color3.new(), 0.35)
			TweenService:Create(row.Frame, TweenInfo.new(0.7, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { BackgroundColor3 = Color3.new() }):Play()
		end
	end

	for _, stat in STATS do
		local row = rows[stat.Key]
		row.Roll.Activated:Connect(function()
			local fighter = shown
			if not fighter or rows.Yen.SpinsFrom or rows.Power.SpinsFrom or not canPay(Economy.getRollPrice(fighter.Id)) then
				return
			end
			local grade = Economy.getGrade(fighter, stat.Key)
			local waited = os.clock() - row.SureAt
			-- The old grade is gone for good, so a good one takes a second tap.
			if grade >= KEEP and waited >= SURE_TIME then
				row.SureAt = os.clock()
				showRow(stat)
				task.delay(SURE_TIME + 0.05, showRow, stat)
				return
			elseif grade >= KEEP and waited < SURE_GUARD then
				return
			end
			row.SureAt = -math.huge
			request:FireServer("RollStat", fighter.Key, stat.Key)
			spin(stat, fighter.Key, grade, rolls)
		end)
	end
	open.Activated:Connect(function()
		setOpen(true)
	end)
	close.Activated:Connect(function()
		setOpen(false)
	end)
	player:GetAttributeChangedSignal("Yen"):Connect(function()
		if panel.Visible then
			showAll()
		end
	end)

	return function(fighter: Fighter)
		if not shown or shown.Key ~= fighter.Key then
			for _, row in rows do
				row.Rolled, row.SureAt = false, -math.huge
			end
		end
		shown = fighter
		rolls = Economy.getRolls(fighter)
		showAll()
	end
end

return HeroStats
