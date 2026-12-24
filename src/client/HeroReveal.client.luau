--!strict
-- Shows who was inside after a delivery. Every hero gets a mystery card that flips over. The two
-- rarest kinds can also get a cutscene first: a short one for Ascendant, and a different one for
-- every Arcane hero, the Raging Fox and the Wood Ninja. For show only: the server has already saved
-- the heroes, so skipping or leaving never loses anything.
-- For sounds, the ScreenGui HeroReveal has the attributes Moment (Cards, Flip, Shake, Buildup,
-- Reveal, End) and Hero (the hero's id). Moments counts up with every new one. Scenes can add their
-- own with stage:cue, and Client/RevealSounds plays those of the Raging Fox and the Wood Ninja.

local GuiService = game:GetService("GuiService")
local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local ProximityPromptService = game:GetService("ProximityPromptService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local StarterGui = game:GetService("StarterGui")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Economy = require(Shared:WaitForChild("Economy"))
local Fighters = require(Shared:WaitForChild("Fighters"))
local UiStyle = require(Shared:WaitForChild("UiStyle"))
local CardArt = require(script.Parent:WaitForChild("CardArt"))
local HeroCards = require(script.Parent:WaitForChild("HeroCards"))
local Menus = require(script.Parent:WaitForChild("Menus"))
local RevealScenes = require(script.Parent:WaitForChild("RevealScenes"))
local RevealStage = require(script.Parent:WaitForChild("RevealStage"))
local TravelScreen = require(script.Parent:WaitForChild("TravelScreen"))
local Widgets = require(script.Parent:WaitForChild("Widgets"))

local Colors = UiStyle.Colors
local player = Players.LocalPlayer

-- Off for now, at AsianPo's request. With this off, only the heroes in ALWAYS get a cutscene.
local CUTSCENES = false
local ALWAYS = { GearGuardian = true, RootQueen = true, MoonlitMaster = true } -- the Raging Fox, the Wood Ninja and the Ancient Ninja

local WAIT = 0.75 -- before the first card flips
local BETWEEN = 0.45 -- between cards
local SHAKE = 1.4 -- how long a card shakes before its cutscene
local STAY = 2.8 -- how long the flipped cards stay
local CLICK_DELAY = 0.6 -- so the tap that ends a scene doesn't also put its card away
local SKIP_DELAY = 0.8 -- so a jump tap during the landing doesn't skip the scene
local CLOSE_DELAY = 1 -- after the reveal, so a tap to skip doesn't also close it
local CLOSE_AFTER = 7 -- nobody gets stuck in a scene
local TO_BLACK = 0.35 -- how a scene with its own Stay ends, and the cards come back out of the black
local BLACK = 0.5 -- the black in between. Roblox needs that to draw the ground again, which is rough and brown at first.
local GOAL, HOTBAR = 42, 145 -- pixels above and below the cards: the goal, and the hotbar with the Yen above it
local ABOVE, BELOW = 0.72, 0.84 -- how far a card and its text reach from its middle, in card widths

type Delivered = { Id: string, Modifier: string?, New: boolean, Level: number, Stage: number, Lucky: boolean? }

local cardsGui = Instance.new("ScreenGui")
cardsGui.Name = "HeroReveal"
cardsGui.ResetOnSpawn = false
cardsGui.DisplayOrder = 7
cardsGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling -- Client/FoxCard needs this
cardsGui.Parent = player:WaitForChild("PlayerGui")

local sceneGui = Instance.new("ScreenGui")
sceneGui.Name = "HeroCutscene"
sceneGui.ResetOnSpawn = false
sceneGui.ScreenInsets = Enum.ScreenInsets.None
sceneGui.DisplayOrder = 20
sceneGui.Enabled = false
sceneGui.Parent = cardsGui.Parent

local moments = 0
local function tell(moment: string, id: string?)
	moments += 1
	cardsGui:SetAttribute("Hero", id)
	cardsGui:SetAttribute("Moment", moment)
	cardsGui:SetAttribute("Moments", moments)
end

local function getRarity(id: string): (any, number)
	for index, rarity in Config.Rarities do
		if Fighters[id] and rarity.Name == Fighters[id].Rarity then
			return rarity, index
		end
	end
	return Config.Rarities[1], 1
end

----------------------------------------------------------------------
-- While a cutscene plays: no other screens, walking or pickups
----------------------------------------------------------------------
-- From the delivery until the last cutscene ends, so a new run's timer can't start unseen.
local function holdStill(hold: boolean)
	local function set(context: Instance?)
		if context and context:IsA("InputContext") then
			context.Enabled = not hold
		end
	end
	local contexts = player:FindFirstChild("InputContexts")
	set(contexts and contexts:FindFirstChild("CharacterContext"))
	set(player:FindFirstChild("GameplayContext")) -- the abilities
	ProximityPromptService.Enabled = not hold
end

local CORE = { Enum.CoreGuiType.Chat, Enum.CoreGuiType.PlayerList, Enum.CoreGuiType.Backpack }

local function takeOver(): () -> ()
	local undo: { () -> () } = {}
	local function set(item: any, property: string, value: any)
		local before = item[property]
		if before ~= value then
			item[property] = value
			table.insert(undo, function()
				item[property] = before
			end)
		end
	end

	for _, gui in cardsGui.Parent:GetChildren() do
		if gui:IsA("ScreenGui") and gui ~= sceneGui then
			set(gui, "Enabled", false)
		end
	end
	-- Client/SprintButton switches its screen back on in every frame, so hide what is in it.
	local sprint = cardsGui.Parent:FindFirstChild("Sprint")
	for _, item in if sprint then sprint:GetChildren() else {} do
		if item:IsA("GuiObject") then
			set(item, "Visible", false)
		end
	end
	for _, kind in CORE do
		if StarterGui:GetCoreGuiEnabled(kind) then
			StarterGui:SetCoreGuiEnabled(kind, false)
			table.insert(undo, function()
				StarterGui:SetCoreGuiEnabled(kind, true)
			end)
		end
	end
	-- Blur and haze are made for the big map, and would cover the small stage.
	for _, effect in Lighting:GetChildren() do
		if effect:IsA("DepthOfFieldEffect") or effect:IsA("SunRaysEffect") then
			set(effect, "Enabled", false)
		elseif effect:IsA("Atmosphere") then
			set(effect, "Density", 0)
			set(effect, "Haze", 0)
		end
	end

	local camera = Workspace.CurrentCamera
	local place, view, character = camera.CFrame, camera.FieldOfView, player.Character
	table.insert(undo, function()
		camera.CameraType = Enum.CameraType.Custom
		camera.CFrame = place
		camera.FieldOfView = view
		-- Roblox doesn't point the camera at a new character while a scene has it.
		local new = player.Character
		if new and new ~= character then
			task.spawn(function()
				local humanoid = new:WaitForChild("Humanoid", 10)
				if humanoid and player.Character == new then
					camera.CameraSubject = humanoid
				end
			end)
		end
	end)

	return function()
		for _, step in undo do
			pcall(step)
		end
	end
end

local function createLine(name: string, y: number, height: number, maxSize: number): TextLabel
	local label = Widgets.createText(sceneGui, name, UDim2.fromScale(0.9, height), UDim2.fromScale(0.5, y), maxSize)
	label.AnchorPoint = Vector2.new(0.5, 0.5)
	label.ZIndex = 5
	label.Text = ""
	return label
end

-- How many letters of a spoken line to show by now. It waits a little at every dot.
local function getSpoken(text: string, seconds: number): number
	local count = 0
	for first, last in utf8.graphemes(text) do
		seconds -= if string.sub(text, first, last) == "." then 0.16 else 0.035
		if seconds < 0 then
			break
		end
		count += 1
	end
	return count
end

-- Returns for how many more seconds the screen stays black.
local function playScene(hero: Delivered): number
	local fighter = Fighters[hero.Id]
	local rarity, place = getRarity(hero.Id)
	local scene = RevealScenes.get(hero.Id)
	local shot = scene.Shot or { Far = 1, From = 3.6, At = 2.5 }
	local stage = RevealStage.new(hero.Id, hero.Modifier, fighter.MainColor, fighter.AccentColor)
	local camera = Workspace.CurrentCamera
	local character = player.Character
	sceneGui.Enabled = true

	local ok, problem = pcall(function()
		local tapped = false
		local cover = Instance.new("TextButton")
		cover.Name = "Cover"
		cover.Size = UDim2.fromScale(1, 1)
		cover.Text = ""
		cover.AutoButtonColor = false
		cover.BackgroundTransparency = 1
		cover.Modal = true -- frees the mouse in first person
		cover.Parent = sceneGui
		cover.Activated:Connect(function()
			tapped = true
		end)

		local function createFill(name: string, order: number, color: Color3): Frame
			local frame = Instance.new("Frame")
			frame.Name = name
			frame.Size = UDim2.fromScale(1, 1)
			frame.BorderSizePixel = 0
			frame.BackgroundColor3 = color
			frame.ZIndex = order
			frame.Parent = sceneGui
			return frame
		end
		local flash = createFill("Flash", 3, Color3.new(1, 1, 1))
		local fade = createFill("Fade", 6, Color3.new())
		local bars = { createFill("TopBar", 4, Color3.new()), createFill("BottomBar", 4, Color3.new()) }
		bars[2].AnchorPoint = Vector2.new(0, 1)
		bars[2].Position = UDim2.fromScale(0, 1)

		local story = createLine("Story", 0.86, 0.065, 30)
		local voice = createLine("Voice", 0.8, 0.12, 60)
		local name = createLine("HeroName", 0.71, 0.12, 64)
		name.TextColor3 = rarity.Color
		local called = scene.Headline or fighter.Name
		name.Text = if hero.Modifier then `[{hero.Modifier}] {called}` else called
		local title = createLine("Title", 0.795, 0.055, 30)
		title.Text = fighter.Title or scene.Title or `the {rarity.Name} {fighter.Role} hero`
		local chance = createLine("Chance", 0.855, 0.05, 24)
		chance.TextColor3 = Colors.Yellow
		chance.Text = `{rarity.Name}  •  {Economy.getOdds(hero.Level, hero.Stage, hero.Lucky == true)[place]}% chance{if hero.New then "  •  New!" else ""}`
		if scene.Headline then
			title.Text, title.TextColor3 = rarity.Name, rarity.Color
			chance.Text = string.gsub(chance.Text, `^{rarity.Name}  •  `, "")
		end
		local hint = createLine("Hint", 0.95, 0.04, 18)
		local names = { { Label = name, At = 0.45 }, { Label = title, At = 0.8 }, { Label = chance, At = 1.1 } }
		for _, line in names do
			line.Label.Visible = false
		end

		local update = scene.Build(stage)
		tell("Buildup", hero.Id)

		local start = os.clock()
		local revealedAt: number? = nil
		local said = ""
		local spokenAt = 0
		while true do
			local step = RunService.RenderStepped:Wait()
			local now = os.clock()
			local time = now - start
			if player.Character ~= character then
				break -- they died and came back, so they need their camera
			end
			if not revealedAt then
				if time < SKIP_DELAY then
					tapped = false
				end
				if tapped or time >= scene.Time then
					local isSkipped = tapped
					revealedAt = now
					tapped = false
					stage:runEvents(scene.Time)
					stage:reveal()
					if isSkipped or not scene.Stay then
						stage:boom(0.7, 1, Color3.new(1, 1, 1):Lerp(rarity.Color, 0.25))
					end
					tell("Reveal", hero.Id)
				else
					stage:runEvents(time)
					update(time, nil)
				end
			end

			local after = if revealedAt then now - revealedAt else nil
			if after then
				update(scene.Time, after)
				-- The same kind of last shot for everyone, slowly moving past the hero.
				local turn = if stage.Calm then 0.2 else math.sin(after * 0.55 - 0.5) * 0.38
				local far = (17.5 - 3 * RevealStage.ramp(after, 0, 2.5)) * shot.Far
				local screen = camera.ViewportSize
				far *= math.max(1, 1.1 / (screen.X / math.max(screen.Y, 1))) -- further away on tall screens
				stage:look(Vector3.new(math.sin(turn) * far, shot.From, -math.cos(turn) * far), Vector3.new(0, shot.At, 0))
				for _, line in names do
					if after > line.At and not line.Label.Visible then
						line.Label.Visible = true
						UiStyle.pop(line.Label)
					end
				end
				if after < CLOSE_DELAY then
					tapped = false
				elseif tapped or after > (scene.Stay or CLOSE_AFTER) then
					break
				end
			end

			if stage.Text ~= said then
				said = stage.Text
				story.Text = said
				if said ~= "" then
					UiStyle.pop(story)
				end
			end
			if stage.Voice ~= voice.Text then
				voice.Text, voice.TextColor3 = stage.Voice, stage.VoiceColor
				spokenAt = now
			end
			voice.MaxVisibleGraphemes = getSpoken(voice.Text, now - spokenAt)
			local cue = table.remove(stage.Cues, 1)
			if cue then
				tell(cue, hero.Id)
			end
			hint.Text = if after then (if after > CLOSE_DELAY and not scene.Stay then "Tap to continue" else "") elseif time > 1.5 then "Tap to skip" else ""

			camera.CameraType = Enum.CameraType.Scriptable
			camera.CFrame = stage:getCamera(step)
			camera.FieldOfView = stage.View
			flash.BackgroundColor3 = stage.FlashColor
			flash.BackgroundTransparency = 1 - stage.Flash * (if stage.Calm then 0.35 else 0.9)
			local dark = if after and scene.Stay then RevealStage.ramp(after, scene.Stay - TO_BLACK, scene.Stay) else 0
			fade.BackgroundTransparency = RevealStage.ramp(time, 0, 0.5) - dark
			local bar = 0.09 * RevealStage.ramp(time, 0, 0.6)
			bars[1].Size = UDim2.fromScale(1, bar)
			bars[2].Size = UDim2.fromScale(1, bar)
		end
	end)

	stage:destroy()
	local fade = if ok and scene.Stay then (sceneGui:FindFirstChild("Fade") :: Frame?) else nil
	if fade then
		fade.BackgroundTransparency = 0 -- also when the last shot was closed early, or the player died
		fade.Parent = nil
	end
	sceneGui:ClearAllChildren()
	if fade then
		fade.Parent = sceneGui
		local info = TweenInfo.new(TO_BLACK, Enum.EasingStyle.Quad, Enum.EasingDirection.Out, 0, false, BLACK)
		local tween = TweenService:Create(fade, info, { BackgroundTransparency = 1 })
		tween.Completed:Once(function()
			fade:Destroy()
			sceneGui.Enabled = false
		end)
		tween:Play()
	else
		sceneGui.Enabled = false
	end
	tell("End", hero.Id)
	if not ok then
		warn(`Could not show the cutscene of {hero.Id}: {problem}`)
	end
	return if fade then BLACK else 0
end

----------------------------------------------------------------------
-- Cards
----------------------------------------------------------------------
-- They look like the slots of the hotbar, with the hero standing out of it. A card is violet until it
-- flips, so its colour doesn't give away what is inside. Then it fills with the colours of its rarity.
local FILL = Colors.Outline
local PICTURE = 1.24 -- how much bigger than its box a hero is
local BUTTONS = 152 -- pixels on the left that the menu buttons need
local LONG_NAME = 12 -- longer names get two lines, or their letters would be tiny

-- Look is for a card with its own frame, such as the burning one in Client/FoxCard. That kind stays until
-- the player clicks it.
type Card = { Holder: Frame, Box: Frame, Back: CardArt.Art, Mark: TextLabel, Hero: Delivered, Look: RevealScenes.CardLook?, IsDropped: boolean?, Early: ViewportFrame? }

local waiting: { { Delivered } } = {} -- deliveries that still have to be shown
local staying: { Card } = {}
Menus.onChanged(function(open)
	for _, card in staying do
		card.Holder.Visible = open == nil -- they would cover the menu
	end
end)

local function createCard(hero: Delivered, index: number, count: number): Card
	-- One big card, or up to five small ones that still fit a phone, between the goal and the hotbar.
	-- The gaps are as wide as the heroes stand out, so nobody covers the next one. The row only leaves
	-- the middle of the screen if it would cover the menu buttons.
	local screen = cardsGui.AbsoluteSize
	local free = screen.X - BUTTONS
	local room = math.max((screen.Y - GOAL - HOTBAR) / (ABOVE + BELOW), screen.Y * 0.25) -- on a very small phone they cover the goal
	local width = math.min(if count == 1 then 170 else 128, (free - 10) / count / PICTURE, screen.Y * 0.3, room)
	local step = width * PICTURE
	local middle = math.max(screen.X / 2, BUTTONS + count * step / 2)
	local holder = Instance.new("Frame")
	holder.Name = `Card{index}`
	holder.AnchorPoint = Vector2.new(0.5, 0.5)
	holder.Size = UDim2.fromOffset(width, width)
	holder.Position = UDim2.new(0, middle + (index - (count + 1) / 2) * step, 0.5, math.min(-37, screen.Y / 2 - HOTBAR - width * BELOW))
	holder.BackgroundTransparency = 1
	holder.Parent = cardsGui

	local box = Instance.new("Frame")
	box.Name = "Box"
	box.AnchorPoint = Vector2.new(0.5, 0.5)
	box.Position = UDim2.fromScale(0.5, 0.5)
	box.Size = UDim2.fromScale(1, 1)
	UiStyle.box(box, FILL, 14, 3)
	local edge = box:FindFirstChild("Edge")
	if edge then
		edge:Destroy() -- the cards have no shadow
	end
	box.Parent = holder
	local back = CardArt.fill(box, "Mystery")
	local mark = Widgets.createText(box, "Mark", UDim2.fromScale(1, 0.8), UDim2.fromScale(0, 0.1), 110)
	mark.Text = "?"
	mark.TextColor3 = Colors.Yellow
	UiStyle.pop(holder)
	return { Holder = holder, Box = box, Back = back, Mark = mark, Hero = hero }
end

local function turnCard(card: Card, width: number)
	local tween = TweenService:Create(card.Box, TweenInfo.new(0.12, Enum.EasingStyle.Sine), { Size = UDim2.fromScale(width, 1) })
	tween:Play()
	tween.Completed:Wait()
end

-- Hops up, and falls out of the screen.
local function drop(card: Card)
	if card.IsDropped then
		return
	end
	card.IsDropped = true
	local holder = card.Holder
	local calm = GuiService.ReducedMotionEnabled
	local place = holder.Position
	local function move(time: number, direction: Enum.EasingDirection, goal: { [string]: any })
		local tween = TweenService:Create(holder, TweenInfo.new(time, Enum.EasingStyle.Quad, direction), goal)
		tween:Play()
		tween.Completed:Wait()
	end
	if not calm then
		move(0.16, Enum.EasingDirection.Out, { Position = place - UDim2.fromOffset(0, 26), Rotation = -5 })
	end
	local below = UDim2.new(place.X.Scale, place.X.Offset, 1, holder.AbsoluteSize.Y * 1.3)
	move(0.5, Enum.EasingDirection.In, { Position = below, Rotation = if calm then 0 else 24 })
	holder:Destroy()
end

-- Clicks, taps and B put the card away.
local function letStay(card: Card)
	local look = card.Look
	if not look then
		return
	end
	table.insert(staying, card)
	card.Holder.Visible = Menus.getOpen() == nil
	local shownAt = os.clock()
	local function putAway()
		if card.Holder.Visible and os.clock() - shownAt > CLICK_DELAY then
			drop(card)
		end
	end

	local button = Instance.new("TextButton")
	button.Name = "Click"
	button.AnchorPoint = Vector2.new(0.5, 0.5)
	button.Position, button.Size = UDim2.fromScale(0.5, 0.52), UDim2.fromScale(1.2, 1.4)
	button.BackgroundTransparency = 1
	button.Text = ""
	button.Selectable = false
	button.ZIndex = 20
	button.Parent = card.Holder
	button.Activated:Connect(putAway)
	button.MouseEnter:Connect(function()
		look.Hover(true)
	end)
	button.MouseLeave:Connect(function()
		look.Hover(false)
	end)

	local context = Instance.new("InputContext")
	context.Name = "CardContext"
	local action = Instance.new("InputAction")
	action.Name = "PutAwayAction"
	action.Type = Enum.InputActionType.Bool
	local binding = Instance.new("InputBinding")
	binding.KeyCode = Enum.KeyCode.ButtonB
	binding.Parent = action
	action.Parent = context
	context.Parent = card.Holder
	action.Pressed:Connect(putAway)

	local hint = Widgets.createText(card.Holder, "Hint", UDim2.fromScale(1.2, 0.11), UDim2.fromScale(-0.1, 1.23), 16)
	local input = UserInputService.PreferredInput
	hint.Text = if input == Enum.PreferredInput.Gamepad then "B to put away" elseif input == Enum.PreferredInput.Touch then "Tap to put away" else "Click to put away"
end

local function flip(card: Card)
	local hero = card.Hero
	local fighter = Fighters[hero.Id]
	local rarity = getRarity(hero.Id)
	turnCard(card, 0.04)
	card.Back.destroy()
	card.Mark:Destroy()
	if not card.Look then
		HeroCards.light(card.Box, hero.Id)
		HeroCards.createPicture(card.Box, hero.Id, hero.Modifier, UDim2.fromScale(PICTURE, PICTURE), UDim2.fromScale((1 - PICTURE) / 2, 0.985 - PICTURE))
	end
	local early = card.Early
	if early then
		task.delay(0.5, early.Destroy, early)
	end

	local function addLine(name: string, width: number, x: number, y: number, text: string, color: Color3): TextLabel
		local label = Widgets.createText(card.Box, name, UDim2.fromScale(width, 0.2), UDim2.fromScale(x, y), 30)
		label.Text = text
		label.TextColor3 = color
		return label
	end
	local isLong = #fighter.Name > LONG_NAME
	local name = addLine("HeroName", 0.94, 0.03, if isLong then 0.65 else 0.79, fighter.Name, Colors.White)
	if isLong then
		name.Size = UDim2.fromScale(0.94, 0.34)
		name.TextYAlignment = if card.Look then Enum.TextYAlignment.Center else Enum.TextYAlignment.Bottom
	end
	local kind = addLine("Rarity", PICTURE, (1 - PICTURE) / 2, 1.03, if hero.Modifier then `{hero.Modifier} {rarity.Name}` else rarity.Name, rarity.Color)
	local new = if hero.New then addLine("New", 0.5, 0.05, 0.02, "New!", Colors.Yellow) else nil
	if new then
		new.TextXAlignment = Enum.TextXAlignment.Left
	end
	if card.Look then
		card.Look.Show(name, kind, new)
	end
	tell("Flip", hero.Id)
	turnCard(card, 1)
	UiStyle.pop(card.Holder)
	letStay(card)
end

local function hasCutscene(hero: Delivered): boolean
	local _, place = getRarity(hero.Id)
	return ALWAYS[hero.Id] == true or (CUTSCENES and place >= #Config.Rarities - 2)
end

-- This card can't hold what is inside. One knock, and a moment of nothing. Then it shakes harder and
-- harder, swells and fills with light, until the scene starts.
local function shakeCard(card: Card)
	local calm = GuiService.ReducedMotionEnabled
	local box = card.Box
	local scene = RevealScenes.get(card.Hero.Id)
	local dress = scene.Dress
	if scene.Early then
		scene.Early(box)
	end
	if dress then
		card.Back.destroy()
		card.Look = dress(box)
		UiStyle.pop(card.Holder)
	end
	tell("Shake", card.Hero.Id)
	local start = os.clock()
	local time = 0
	while time < SHAKE do
		local power = if time < 0.3 then 0.5 * (1 - time / 0.3) else math.max(time - 0.5, 0) / (SHAKE - 0.5)
		if card.Look then
			card.Look.Light(power)
		else
			card.Back.whiten(power)
		end
		if not calm then
			box.Rotation = math.sin(time * 55) * 9 * power
			box.Position = UDim2.fromScale(0.5 + math.sin(time * 47) * 0.05 * power, 0.5 + math.cos(time * 61) * 0.04 * power)
			box.Size = UDim2.fromScale(1 + 0.12 * power, 1 + 0.12 * power)
		end
		RunService.RenderStepped:Wait()
		time = os.clock() - start
	end
	box.Rotation, box.Position, box.Size = 0, UDim2.fromScale(0.5, 0.5), UDim2.fromScale(1, 1)
end

local function show(delivered: { Delivered })
	local isSpecial = false
	for _, hero in delivered do
		isSpecial = isSpecial or hasCutscene(hero)
	end

	if isSpecial then
		holdStill(true)
	end
	local cards = {}
	for index, hero in delivered do
		local card = createCard(hero, index, #delivered)
		if not hasCutscene(hero) then
			-- Behind the mystery side, so its colours have loaded when the card turns.
			card.Early = HeroCards.createPicture(card.Box, hero.Id, hero.Modifier, UDim2.fromScale(0.8, 0.8), UDim2.fromScale(0.1, 0.1), true)
		end
		table.insert(cards, card)
	end
	tell("Cards", nil)
	-- Starting a new run puts the cards away, unless a cutscene is coming.
	local function wait(seconds: number)
		local start = os.clock()
		while os.clock() - start < seconds and (isSpecial or (player:GetAttribute("StackCount") or 0) == 0) do
			task.wait()
		end
	end

	wait(WAIT)
	for _, card in cards do
		if hasCutscene(card.Hero) then
			shakeCard(card)
			local release = takeOver()
			local ok, result = pcall(playScene, card.Hero)
			release()
			if ok then
				task.wait(result)
			else
				warn(`Could not show the cutscene of {card.Hero.Id}: {result}`)
			end
		end
		flip(card)
		wait(BETWEEN)
	end
	if isSpecial then
		holdStill(false)
		isSpecial = false
	end
	wait(STAY)
	for _, card in cards do
		if not card.Look then
			card.Holder:Destroy()
		end
	end

	-- The next delivery needs the place of the cards that are still there.
	local function isAnyLeft(): boolean
		for _, card in staying do
			if card.Holder.Parent then
				return true
			end
		end
		return false
	end
	while isAnyLeft() do
		if #waiting > 0 then
			for _, card in staying do
				task.spawn(drop, card)
			end
		end
		task.wait()
	end
end

local playing = false
local remote = Shared:WaitForChild("Reveal") :: RemoteEvent
remote.OnClientEvent:Connect(function(delivered: { Delivered })
	table.insert(waiting, delivered)
	if playing then
		return
	end
	playing = true
	while #waiting > 0 do
		-- The loading screen would cover it. If that closes during a scene, the end of the scene brings it
		-- back: nobody sees it then, but it catches every click.
		while TravelScreen.isUp() do
			task.wait()
		end
		local ok, problem = pcall(show, table.remove(waiting, 1) :: { Delivered })
		cardsGui:ClearAllChildren()
		table.clear(staying)
		if not ok then
			holdStill(false) -- an error must never leave the player stuck
			warn(`Could not show the delivered heroes: {problem}`)
		end
	end
	playing = false
end)
