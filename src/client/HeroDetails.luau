--!strict
-- The right side of the Heroes menu: one hero as a big picture, with its relics, its numbers and the
-- hotbar slot that its ability is in. It only shows things: taps go to the functions in Actions.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Economy = require(Shared:WaitForChild("Economy"))
local Fighters = require(Shared:WaitForChild("Fighters"))
local RaceMath = require(Shared:WaitForChild("Race"):WaitForChild("RaceMath"))
local UiStyle = require(Shared:WaitForChild("UiStyle"))
local Column = require(script.Parent:WaitForChild("Column"))
local HeroCards = require(script.Parent:WaitForChild("HeroCards"))
local NeonBox = require(script.Parent:WaitForChild("NeonBox"))
local Widgets = require(script.Parent:WaitForChild("Widgets"))

export type OwnedFighter = { Key: string, Id: string, Modifier: string?, Spot: number?, Relics: { string }?, Pet: boolean?, Ability: number? }

export type Actions = {
	follow: () -> (),
	tapRelic: (relic: Economy.Relic?) -> (), -- one that the hero wears, or nil for an empty slot
	tapSlot: (slot: number) -> (), -- of the hotbar
}

local Colors = UiStyle.Colors
local SIDE = Column.Side
local PINK = Color3.fromRGB(255, 96, 146) -- of heroes that follow the player

local FLOOR = 74 -- pixels, the height of the part with the ability slots
local RELIC, RELIC_GAP = 34, 5
local GAP = 6
local WIDEST, NARROWEST = 250, 190 -- pixels, of the big picture

local HeroDetails = {}

local function getRole(id: string): string
	local design = Fighters[id]
	return if design then design.Role else "Offensive"
end

-- A small green box with an arrow, on the corner of a relic that can be upgraded or taken off with a tap.
local function addArrow(slot: GuiObject)
	local badge = Instance.new("Frame")
	badge.Name = "Upgrade"
	badge.AnchorPoint = Vector2.new(0.5, 0.5)
	badge.Size = UDim2.fromOffset(15, 15)
	badge.Position = UDim2.new(1, -1, 0, 1)
	badge.ZIndex = 5 -- above the relic
	UiStyle.box(badge, Colors.Green, 5, 2)
	local arrow = UiStyle.icon(badge, "arrow-up", "▲", 12)
	arrow.Size = UDim2.fromScale(1, 1)
	badge.Parent = slot
end

-- Returns its frame, and a function that shows a hero. all is every hero that the player owns.
function HeroDetails.create(column: Column.Column, actions: Actions): (Frame, (fighter: OwnedFighter, all: { OwnedFighter }) -> ())
	local info = Instance.new("Frame")
	info.Name = "Info"
	info.Size = UDim2.fromScale(1, 1)
	info.BackgroundTransparency = 1
	info.Parent = column.Frame

	-- The hero stands behind all the words. A soft shade in front of its legs makes them easier to
	-- read. It fades out on both sides, so there is no edge to see.
	local stage = Instance.new("Frame")
	stage.Name = "Stage"
	stage.Position = UDim2.fromOffset(0, 62)
	stage.Size = UDim2.new(1, 0, 1, -62)
	stage.BackgroundTransparency = 1
	stage.Parent = info
	local shade = Instance.new("Frame")
	shade.Name = "Shade"
	shade.Position = UDim2.new(0, 0, 1, -FLOOR - 140)
	shade.Size = UDim2.new(1, 0, 0, 190)
	shade.BackgroundColor3 = Color3.new()
	shade.BorderSizePixel = 0
	local fade = Instance.new("UIGradient")
	fade.Rotation = 90
	fade.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1),
		NumberSequenceKeypoint.new(0.25, 0.7),
		NumberSequenceKeypoint.new(0.5, 0.5),
		NumberSequenceKeypoint.new(0.75, 0.8),
		NumberSequenceKeypoint.new(1, 1),
	})
	fade.Parent = shade
	shade.Parent = info

	local follow = Widgets.createRound(info, "Follow", 29.5, UDim2.new(1, -SIDE - 29.5, 0, 9.5), "heart", "友", Colors.Grey)
	follow.Activated:Connect(function()
		actions.follow()
	end)

	-- Its role, and its modifier.
	local showRole = Column.addChip(info, "Role", UDim2.fromOffset(SIDE, 56))
	local showModifier = Column.addChip(info, "Modifier", UDim2.fromOffset(SIDE, 87))

	local relics = Instance.new("Frame")
	relics.Name = "Relics"
	local wide = Config.RelicsPerFighter * (RELIC + RELIC_GAP) - RELIC_GAP
	relics.Size = UDim2.fromOffset(wide, RELIC)
	relics.Position = UDim2.new(1, -SIDE - wide, 0, 52)
	relics.BackgroundTransparency = 1
	relics.ZIndex = 3
	relics.Parent = info

	-- Its ability, and how much of what relics can ever give it has. Endless upgrades get closer and closer.
	local ability = Widgets.createText(info, "AbilityName", UDim2.new(1, -SIDE * 2, 0, 17), UDim2.new(0, SIDE + 1, 1, -FLOOR - 104), 14)
	ability.TextXAlignment = Enum.TextXAlignment.Left
	UiStyle.fadeLetters(ability)
	local about = Widgets.createText(info, "AbilityText", UDim2.new(1, -SIDE * 2, 0, 32), UDim2.new(0, SIDE + 1, 1, -FLOOR - 86), 12)
	about.TextXAlignment = Enum.TextXAlignment.Left
	about.TextYAlignment = Enum.TextYAlignment.Top
	about.TextWrapped = true
	about.TextColor3 = Colors.Soft
	local setBar = Column.addBar(info, "Power", UDim2.new(1, -SIDE * 2, 0, 11), UDim2.new(0, SIDE, 1, -FLOOR - 50), Colors.Accent)
	local pills: { TextLabel } = {}
	for index = 1, 3 do -- Yen per second, power and cooldown
		local size = UDim2.new(1 / 3, -(SIDE + GAP) * 2 / 3, 0, 28.5)
		local place = UDim2.new((index - 1) / 3, SIDE + (index - 1) * (GAP - SIDE * 2) / 3, 1, -FLOOR - 34)
		local pill, label = Column.addPill(info, `Pill{index}`, size, place, index < 3)
		if index == 1 then
			local yen = Widgets.createText(pill, "Sign", UDim2.fromOffset(20, 20), UDim2.fromOffset(8, 4), 19)
			yen.Text = "¥"
			yen.TextColor3 = Colors.Yellow
		elseif index == 2 then
			UiStyle.icon(pill, "lightning-bolt", "力", 18, Colors.Accent).Position = UDim2.fromOffset(9, 5)
		else
			UiStyle.icon(pill, "clock", "時", 18, Color3.fromRGB(96, 214, 246)).Position = UDim2.fromOffset(9, 5)
		end
		pills[index] = label
	end

	-- Tapping a slot puts this hero's ability in it, and tapping its own slot takes it out.
	local heading = Widgets.createText(info, "SlotHeading", UDim2.new(1, -SIDE * 2, 0, 17), UDim2.new(0, SIDE, 1, -FLOOR + 4), 14)
	heading.TextXAlignment = Enum.TextXAlignment.Left
	heading.Text = "Hotbar slot"
	UiStyle.fadeLetters(heading)
	local hint = Widgets.createText(info, "SlotHint", UDim2.new(1, -SIDE * 2, 0, 14), UDim2.new(0, SIDE, 1, -FLOOR + 20), 11.5)
	hint.TextXAlignment = Enum.TextXAlignment.Left
	local warm = Instance.new("UIGradient")
	warm.Rotation = 90
	warm.Color = ColorSequence.new(Color3.fromRGB(240, 145, 52), Color3.fromRGB(250, 232, 78))
	warm.Parent = hint
	local slots: { { Button: TextButton, Icon: TextLabel } } = {}
	for slot = 1, Config.MaxAbilitySlots do
		local button = Widgets.createButton(info, `Slot{slot}`, UDim2.new(0.3, 0, 0, 30), UDim2.new(), Colors.Dark, 16)
		local corner = button:FindFirstChildOfClass("UICorner")
		if corner then
			corner.CornerRadius = UDim.new(0, 6)
		end
		button.Text = tostring(slot)
		local icon = UiStyle.icon(button, "star", "", 16)
		slots[slot] = { Button = button, Icon = icon }
		button.Activated:Connect(function()
			actions.tapSlot(slot)
		end)
	end

	-- As many as the player has, next to each other. A gamepass gives more.
	local player = Players.LocalPlayer
	local function placeSlots()
		local value = player:GetAttribute("AbilitySlots")
		local count = if type(value) == "number" then value else Config.AbilitySlots
		local share = 1 / count
		local room = (SIDE * 2 + GAP * (count - 1)) * share
		for slot, entry in slots do
			local button = entry.Button
			local isNarrow = count > Config.AbilitySlots
			entry.Icon.Position = UDim2.new(1, if isNarrow then -10 else -20, 0.5, -8)
			entry.Icon.TextSize = if isNarrow then 13 else 16
			button.Visible = slot <= count
			button.Size = UDim2.new(share, -room, 0, 30)
			-- Its middle.
			button.Position = UDim2.new((slot - 0.5) * share, SIDE + (slot - 1) * (GAP - room) - room / 2, 1, -FLOOR + 52)
		end
	end
	player:GetAttributeChangedSignal("AbilitySlots"):Connect(placeSlots)
	placeSlots()

	local shownPicture = "" -- what the big picture shows, so it isn't made again every time
	local function showPicture(fighter: OwnedFighter)
		local picture = `{fighter.Id}/{fighter.Modifier or ""}`
		if picture == shownPicture then
			return
		end
		shownPicture = picture
		stage:ClearAllChildren()
		local big = HeroCards.createPicture(stage, fighter.Id, fighter.Modifier, UDim2.new(), UDim2.new())
		local function fit()
			local scale = stage.AbsoluteSize.X / math.max(stage.Size.X.Scale * column.Frame.Size.X.Offset, 1)
			local tall = stage.AbsoluteSize.Y / math.max(scale, 0.01)
			local width = math.clamp(tall * 0.95, NARROWEST, WIDEST)
			big.Size = UDim2.new(0, width, 1, 0)
			big.Position = UDim2.new(0.5, -width / 2, 0, 0)
		end
		local link = stage:GetPropertyChangedSignal("AbsoluteSize"):Connect(fit)
		big.Destroying:Connect(function()
			link:Disconnect()
		end)
		fit()
	end

	local function showRelics(fighter: OwnedFighter)
		relics:ClearAllChildren()
		local worn = fighter.Relics or {}
		for index = 1, Config.RelicsPerFighter do
			local relic = if worn[index] then Economy.getRelic(worn[index]) else nil
			local slot = Widgets.createButton(relics, `Relic{index}`, UDim2.fromOffset(RELIC, RELIC), UDim2.fromOffset((index - 1) * (RELIC + RELIC_GAP), 0), Colors.Dark)
			Widgets.makeCard(slot)
			if relic then
				NeonBox.relic(slot, relic.Rarity.Name)
				Widgets.createIcon(slot, relic.Name, UDim2.new(1, 4, 1, 4), UDim2.fromOffset(-2, -2))
				local stars = Widgets.createText(slot, "Stars", UDim2.new(1, 8, 0, 11), UDim2.new(0, -4, 1, -8), 11)
				stars.Text = if relic.Upgrades > 0 then `★{relic.Star} +{Widgets.shortNumber(relic.Upgrades)}` else string.rep("★", relic.Star)
				stars.TextColor3 = Colors.Yellow
				stars.ZIndex = 4 -- above the relic
				addArrow(slot)
			else
				local plus = UiStyle.icon(slot, "plus-large", "+", 17)
				plus.Size = UDim2.fromScale(1, 1)
			end
			slot.Activated:Connect(function()
				actions.tapRelic(relic)
			end)
		end
	end

	return info, function(fighter: OwnedFighter, all: { OwnedFighter })
		showPicture(fighter)
		showRelics(fighter)
		follow.BackgroundColor3 = if fighter.Pet then PINK else Colors.Grey

		local role = getRole(fighter.Id)
		local look = HeroCards.Roles[role]
		showRole(role, look.Icon, look.Sign, look.Color)
		showModifier(fighter.Modifier, "star", "星", Colors.Accent)
		local power = Economy.getAbilityPower(fighter)
		local scaled = RaceMath.getAbility(fighter.Id, power)
		ability.Text = scaled.Name
		about.Text = scaled.Text
		setBar(RaceMath.getShare(power))
		pills[1].Text = `{Widgets.shortNumber(Widgets.getIncome(fighter))}/s`
		local rarity = Economy.getRarity(fighter.Id)
		pills[2].Text = Widgets.shortNumber(RaceMath.getScore(if rarity then rarity.Name else "Rare", power))
		pills[3].Text = `{math.floor(scaled.Cooldown * 10 + 0.5) / 10}s`
		hint.Text = "Use it on every course and in races"

		for slot, entry in slots do
			-- A slot shows the role of the hero whose ability is in it now.
			local used: string? = nil
			for _, other in all do
				if other.Ability == slot then
					used = getRole(other.Id)
				end
			end
			local usedLook = if used then HeroCards.Roles[used] else nil
			entry.Icon.Visible = usedLook ~= nil
			if usedLook then
				UiStyle.setIcon(entry.Icon, usedLook.Icon, usedLook.Sign)
				entry.Icon.TextColor3 = usedLook.Color
			end
			entry.Button.BackgroundColor3 = if fighter.Ability == slot then Colors.Accent else Colors.Dark
		end
	end
end

return HeroDetails
