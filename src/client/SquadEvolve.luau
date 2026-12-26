--!strict
-- The scene when a hero evolves: its copies circle around it, fly in, and it comes out of a flash with its crest.
-- The server has already saved it, so nothing is lost if the player leaves. A tap skips to the end, and closes it.

local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local SoundService = game:GetService("SoundService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Fighters = require(Shared:WaitForChild("Fighters"))
local Sounds = require(Shared:WaitForChild("Sounds"))
local Squad = require(Shared:WaitForChild("Squad"))
local UiStyle = require(Shared:WaitForChild("UiStyle"))
local HeroCards = require(script.Parent:WaitForChild("HeroCards"))
local Menus = require(script.Parent:WaitForChild("Menus"))
local NeonBox = require(script.Parent:WaitForChild("NeonBox"))
local Settings = require(script.Parent:WaitForChild("Settings"))
local Widgets = require(script.Parent:WaitForChild("Widgets"))

local Colors = UiStyle.Colors
local ORDER = 40 -- above the menus and the questions of the squad
local CARD, COPY = 170, 70 -- pixels
local MOST_COPIES = 6 -- on the screen
local SIZE = Vector2.new(520, 460) -- of everything together, scaled to the screen
local MIDDLE = 0.42 -- how far down the hero is
local HERO = Vector2.new(400, 300) -- the big picture at the end
local FADE = 110 -- how high the dark at its waist is
local CIRCLE, MERGE, SHOW = 1.1, 0.8, 5 -- seconds: the copies circle, fly in, and how long the hero stays
local FLASH = 0.45

local SquadEvolve = {}

local closeLast: (() -> ())? = nil

local function playSound(parent: Instance, name: string)
	local output = SoundService:FindFirstChild("EffectsOutput") -- of Client/SoundEffects
	local entry = Sounds.List[name]
	if not output or not entry then
		return
	end
	local sound = Instance.new("AudioPlayer")
	sound.Name = name
	sound.Asset = entry.Asset
	sound.Volume = entry.Volume
	local wire = Instance.new("Wire")
	wire.SourceInstance = sound
	wire.TargetInstance = output
	wire.Parent = sound
	sound.Parent = parent
	sound:Play()
end

local function ease(share: number): number
	local x = math.clamp(share, 0, 1)
	return x * x * (3 - 2 * x)
end

-- Goes a bit too far and comes back.
local function bounce(share: number): number
	local x = math.clamp(share, 0, 1) - 1
	return 1 + 2.7 * x * x * x + 1.7 * x * x
end

local function addCard(parent: Instance, id: string, modifier: string?, isEvolved: boolean, size: number): Frame
	local card = Instance.new("Frame")
	card.Name = "Card"
	card.AnchorPoint = Vector2.new(0.5, 0.5)
	card.Position = UDim2.fromScale(0.5, MIDDLE)
	card.Size = UDim2.fromOffset(size, size)
	UiStyle.box(card, Colors.Dark, 14, 3)
	card.Parent = parent
	HeroCards.light(card, id)
	HeroCards.createPicture(card, id, modifier, UDim2.fromScale(1, 1), UDim2.new(), false, isEvolved)
	return card
end

function SquadEvolve.play(hero: Squad.Hero)
	local design = Fighters[hero.Id]
	if not design then
		return
	end
	if closeLast then
		closeLast()
	end
	local isCalm = Settings.get("LowGraphics") or GuiService.ReducedMotionEnabled
	local color = NeonBox.getColor(design.Rarity, false)

	local gui = Instance.new("ScreenGui")
	gui.Name = "SquadEvolve"
	gui.DisplayOrder = ORDER
	gui.IgnoreGuiInset = true
	gui.ResetOnSpawn = false
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	local shade = Instance.new("TextButton") -- takes the taps
	shade.Name = "Shade"
	shade.Text = ""
	shade.AutoButtonColor = false
	shade.Size = UDim2.fromScale(1, 1)
	shade.BackgroundColor3 = Color3.new():Lerp(color, 0.07)
	shade.BackgroundTransparency = 1
	shade.Parent = gui
	local stage = Instance.new("Frame")
	stage.Name = "Stage"
	stage.AnchorPoint = Vector2.new(0.5, 0.5)
	stage.Position = UDim2.fromScale(0.5, 0.5)
	stage.Size = UDim2.fromOffset(SIZE.X, SIZE.Y)
	stage.BackgroundTransparency = 1
	stage.Parent = gui
	local fit = Instance.new("UIScale")
	fit.Parent = stage

	local rays = UiStyle.addRays(stage, UDim2.fromScale(0.5, MIDDLE), 700, 9, 0.6, color, Colors.White)
	rays.ZIndex = 0
	local before = addCard(stage, hero.Id, hero.Modifier, false, CARD)
	before.ZIndex = 3
	-- The hero at the end has no card. It is there from the start behind the other one, so it has loaded by then.
	local after = Instance.new("Frame")
	after.Name = "After"
	after.AnchorPoint = Vector2.new(0.5, 0.5)
	after.Position = UDim2.fromScale(0.5, MIDDLE)
	after.Size = UDim2.fromOffset(2, 2)
	after.BackgroundTransparency = 1
	after.ZIndex = 1
	after.Parent = stage
	local picture = HeroCards.createPicture(after, hero.Id, hero.Modifier, UDim2.fromScale(1, 1), UDim2.new(), false, true)
	local emblem = after:FindFirstChild("Emblem", true) -- of its role, which would only look odd here
	if emblem and emblem:IsA("TextLabel") then
		emblem.TextTransparency = 1
	end
	-- It fades into the dark at its waist, over the whole width of the screen.
	local floor = Instance.new("Frame")
	floor.Name = "Floor"
	floor.AnchorPoint = Vector2.new(0.5, 0)
	floor.Position = UDim2.new(0.5, 0, MIDDLE, HERO.Y / 2 - FADE)
	floor.Size = UDim2.fromOffset(4000, 2000)
	floor.BackgroundColor3 = shade.BackgroundColor3
	floor.BorderSizePixel = 0
	floor.Visible = false
	floor.ZIndex = 4
	local fade = Instance.new("UIGradient")
	fade.Rotation = 90
	fade.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(FADE / 2000, 0), NumberSequenceKeypoint.new(1, 0) })
	fade.Parent = floor
	floor.Parent = stage
	-- Its crest turns here too.
	local crest: { BasePart }? = nil
	local function turnCrest(angle: number)
		local parts = crest
		if not parts then
			parts = {}
			for _, item in picture:GetDescendants() do
				if item:IsA("BasePart") and item:HasTag("HeroSpin") then
					table.insert(parts :: { BasePart }, item)
				end
			end
			if #(parts :: { BasePart }) == 0 then
				return -- still loading
			end
			crest = parts
		end
		for _, part in parts :: { BasePart } do
			local pivot = CFrame.new(part:GetAttribute("Pivot") :: Vector3)
			local turn = CFrame.fromAxisAngle(part:GetAttribute("Axis") :: Vector3, angle * (part:GetAttribute("Speed") :: number))
			part.CFrame = pivot * turn * pivot:Inverse() * (part:GetAttribute("Rest") :: CFrame)
		end
	end
	local copies: { Frame } = {}
	for index = 1, if isCalm then 0 else math.min(Squad.getCopies(hero.Id) - 1, MOST_COPIES) do
		copies[index] = addCard(stage, hero.Id, nil, false, COPY)
		copies[index].ZIndex = 2
	end
	local flash = Instance.new("Frame")
	flash.Name = "Flash"
	flash.Size = UDim2.fromScale(1, 1)
	flash.BackgroundColor3 = Color3.new(1, 1, 1):Lerp(color, 0.15)
	flash.BackgroundTransparency = 1
	flash.ZIndex = 5
	flash.Parent = gui

	local words = Instance.new("Frame")
	words.Name = "Words"
	words.Size = UDim2.fromScale(1, 1)
	words.BackgroundTransparency = 1
	words.Visible = false
	words.ZIndex = 6
	words.Parent = stage
	local function addLine(name: string, y: number, height: number, size: number, lineColor: Color3, text: string)
		local label = Widgets.createText(words, name, UDim2.new(1, 0, 0, height), UDim2.fromOffset(0, y), size)
		label.TextColor3 = lineColor
		label.Text = text
	end
	addLine("Title", 0, 40, 36, Colors.Yellow, "Evolved!")
	addLine("HeroName", 322, 34, 29, Colors.White, `★ {design.Name}`)
	addLine("SkillName", 364, 20, 16, Colors.Soft, `Better {(Config.Squad.SkillNames :: any)[design.Class]} for the squad:`)
	addLine("Skill", 387, 26, 21, Colors.Yellow, (Config.Squad.Skills :: { [string]: { string } })[design.Class][2])

	local function place()
		local area = gui.AbsoluteSize
		fit.Scale = math.clamp(math.min(area.X / SIZE.X, area.Y / SIZE.Y) * 0.92, 0.5, 1.4)
	end
	gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(place)
	Menus.setHidden(true)
	gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
	place()
	playSound(gui, "RelicShimmer")

	local time = 0
	local flashAt = if isCalm then 0.5 else CIRCLE + MERGE
	local isDone = false
	local connection: RBXScriptConnection
	local function close()
		if connection.Connected then
			connection:Disconnect()
			gui:Destroy()
			Menus.setHidden(false)
			closeLast = nil
		end
	end
	closeLast = close
	connection = RunService.RenderStepped:Connect(function(deltaTime)
		time += math.min(deltaTime, 0.05)
		shade.BackgroundTransparency = 1 - 0.82 * ease(time / 0.3)
		if not isCalm then
			rays.Rotation = time * 14
		end
		if time < flashAt then
			local merge = math.clamp((time - CIRCLE) / MERGE, 0, 1)
			for index, copy in copies do
				local start = ease((time - index * 0.06) / 0.35)
				-- Faster and closer, until they are all behind the hero.
				local angle = index * 2 * math.pi / #copies + time * 1.5 + merge * merge * 5
				local far = 165 * start * (1 - merge * merge)
				copy.Position = UDim2.new(0.5, math.cos(angle) * far, MIDDLE, math.sin(angle) * far * 0.8)
				local size = COPY * start * (1 - merge * 0.5)
				copy.Size = UDim2.fromOffset(size, size)
			end
			-- The hero trembles more and more.
			local shake = if isCalm then 0 else merge * 5
			local size = CARD * (1 - 0.1 * merge)
			before.Size = UDim2.fromOffset(size, size)
			before.Position = UDim2.new(0.5, math.sin(time * 71) * shake, MIDDLE, math.cos(time * 57) * shake)
			return
		end
		if not isDone then
			isDone = true
			for _, copy in copies do
				copy:Destroy()
			end
			before.Visible, floor.Visible, words.Visible = false, true, true
			after.ZIndex = 3
			playSound(gui, "RelicOrchestra")
		end
		local since = time - flashAt
		flash.BackgroundTransparency = math.clamp((if isCalm then 0.6 else 0) + since / FLASH, 0, 1)
		local size = if isCalm then 1 else 0.55 + 0.45 * bounce(since / 0.45)
		after.Size = UDim2.fromOffset(HERO.X * size, HERO.Y * size)
		if not isCalm then
			turnCrest(since * 1.4 + 3 * (1 - math.exp(-3 * since))) -- fast at first
		end
		if since > SHOW then
			close()
		end
	end)
	shade.Activated:Connect(function()
		if not isDone then
			time = flashAt
		elseif time - flashAt > 0.4 then -- not with the same quick taps
			close()
		end
	end)
end

return SquadEvolve
