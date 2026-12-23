--!strict
-- The show when a chest is opened: the chest shakes over the game while light builds up,
-- bursts open, and reveals the relic. Display only. The server has already picked and saved the
-- relic, so skipping this or leaving early never loses anything.

local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Economy = require(Shared:WaitForChild("Economy"))
local RelicModels = require(Shared:WaitForChild("RelicModels"))
local UiStyle = require(Shared:WaitForChild("UiStyle"))
local Menus = require(script.Parent:WaitForChild("Menus"))
local Widgets = require(script.Parent:WaitForChild("Widgets"))

local Colors = UiStyle.Colors

local ARRIVE_TIME = 0.45 -- the crate drops in
local SHAKE_TIME = 2 -- it shakes harder and harder
local CLOSE_DELAY = 0.7 -- after the burst, so a tap meant to skip doesn't also close it
local FLY_SPEED = 1.8 -- how fast the lid and the base leave
local FIELD_OF_VIEW = 40
local LID_HEIGHT = 0.5 -- where the crate splits, measured from its middle
local RELIC_HEIGHT = 0.36 -- share of the screen from the top
local BEAMS = 7 -- each one shines out of both sides
local SPARKS = 26
local WARM = Color3.fromRGB(255, 215, 80)

type Piece = { Part: BasePart, Rest: CFrame, Lid: boolean }
type Spark = { Frame: Frame, Velocity: Vector2, Spin: number }

local gui = Instance.new("ScreenGui")
gui.Name = "CrateOpening"
gui.ResetOnSpawn = false
gui.ScreenInsets = Enum.ScreenInsets.None
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
gui.DisplayOrder = 8 -- above the menus, below the messages
gui.Enabled = false

local CrateOpening = {}

local function createView(name: string, size: UDim2, position: UDim2, order: number): (ViewportFrame, Camera)
	local view = Instance.new("ViewportFrame")
	view.Name = name
	view.AnchorPoint = Vector2.new(0.5, 0.5)
	view.Size = size
	view.Position = position
	view.BackgroundTransparency = 1
	view.Ambient = Color3.fromRGB(215, 215, 225)
	view.LightDirection = Vector3.new(0.4, -0.8, 1) -- onto the front, which faces -Z
	view.ZIndex = order
	local camera = Instance.new("Camera")
	camera.FieldOfView = FIELD_OF_VIEW
	camera.Parent = view
	view.CurrentCamera = camera
	view.Parent = gui
	return view, camera
end

-- Splits the crate into a base and a lid, with light inside.
local function createCrate(name: string, view: ViewportFrame): { Piece }
	local pieces: { Piece } = {}
	local function add(part: BasePart, lid: boolean)
		part.Parent = view
		table.insert(pieces, { Part = part, Rest = part.CFrame, Lid = lid })
	end

	local model = RelicModels.create(name)
	for _, part in model:GetChildren() do
		if not part:IsA("BasePart") or part.Transparency == 1 then
			continue
		end
		local top = part.Position.Y + part.Size.Y / 2
		local bottom = part.Position.Y - part.Size.Y / 2
		if top > LID_HEIGHT + 0.5 and bottom < LID_HEIGHT - 0.5 then
			-- A band around the whole crate. Cut it in two, so it opens with the lid.
			local upper = part:Clone()
			upper.Size = Vector3.new(part.Size.X, top - LID_HEIGHT, part.Size.Z)
			upper.CFrame = CFrame.new(part.Position.X, (top + LID_HEIGHT) / 2, part.Position.Z)
			add(upper, true)
			part.Size = Vector3.new(part.Size.X, LID_HEIGHT - bottom, part.Size.Z)
			part.CFrame = CFrame.new(part.Position.X, (LID_HEIGHT + bottom) / 2, part.Position.Z)
			add(part, false)
		else
			add(part, part.Position.Y > LID_HEIGHT + 0.1)
		end
	end
	model:Destroy()

	local light = Instance.new("Part")
	light.Name = "Light"
	light.Anchored = true
	light.Material = Enum.Material.Neon
	light.Color = Color3.fromRGB(255, 245, 190)
	light.Size = Vector3.new(2.8, 0.1, 2)
	light.CFrame = CFrame.new(0, LID_HEIGHT + 0.08, 0)
	add(light, false)
	return pieces
end

local function movePieces(pieces: { Piece }, base: CFrame, lid: CFrame)
	for _, piece in pieces do
		piece.Part.CFrame = (if piece.Lid then lid else base) * piece.Rest
	end
end

-- Light from the middle of the screen. Each beam is three thin ones side by side, which
-- makes it wider and softer at the ends.
local function createRays(): (Frame, { Frame })
	local center = Instance.new("Frame")
	center.Name = "Rays"
	center.Position = UDim2.fromScale(0.5, 0.5)
	center.BackgroundTransparency = 1
	center.ZIndex = 2
	center.Parent = gui

	local beams = {}
	for index = 1, BEAMS do
		for offset = -1, 1 do
			local beam = Instance.new("Frame")
			beam.AnchorPoint = Vector2.new(0.5, 0.5)
			beam.Rotation = (index + offset * 0.13) * 180 / BEAMS
			beam.BorderSizePixel = 0
			beam.BackgroundTransparency = 1
			local fade = Instance.new("UIGradient")
			fade.Rotation = 90
			fade.Transparency = NumberSequence.new({
				NumberSequenceKeypoint.new(0, 1),
				NumberSequenceKeypoint.new(0.5, 0),
				NumberSequenceKeypoint.new(1, 1),
			})
			fade.Parent = beam
			beam.Parent = center
			table.insert(beams, beam)
		end
	end
	return center, beams
end

-- strength goes from 0 (dark) to 1 (light well past the crate).
local function showRays(center: Frame, beams: { Frame }, strength: number, color: Color3)
	local height = gui.AbsoluteSize.Y
	center.Rotation = os.clock() * 22 % 360
	for index, beam in beams do
		local flicker = 0.85 + 0.15 * math.sin(os.clock() * 7 + index)
		beam.Size = UDim2.fromOffset(height * 0.042, height * 1.35 * strength * flicker)
		beam.BackgroundColor3 = color
		beam.BackgroundTransparency = 1 - 0.8 * math.min(strength * 1.5, 1)
	end
end

local function createSparks(color: Color3): { Spark }
	local sparks: { Spark } = {}
	local height = gui.AbsoluteSize.Y
	for index = 1, SPARKS do
		local frame = Instance.new("Frame")
		frame.Name = "Spark"
		frame.AnchorPoint = Vector2.new(0.5, 0.5)
		frame.Position = UDim2.fromScale(0.5, 0.5)
		local size = height * (0.01 + math.random() * 0.016)
		frame.Size = UDim2.fromOffset(size, size)
		frame.BackgroundColor3 = if index % 3 == 0 then Colors.White elseif index % 3 == 1 then color else WARM
		frame.BorderSizePixel = 0
		frame.ZIndex = 4
		local corner = Instance.new("UICorner")
		corner.CornerRadius = UDim.new(0.25, 0)
		corner.Parent = frame
		frame.Parent = gui
		local angle = index / SPARKS * 2 * math.pi + math.random() * 0.3
		local speed = height * (0.35 + math.random() * 0.6)
		table.insert(sparks, {
			Frame = frame,
			Velocity = Vector2.new(math.cos(angle), math.sin(angle) - 0.35) * speed,
			Spin = math.random(-360, 360),
		})
	end
	return sparks
end

local function moveSparks(sparks: { Spark }, time: number)
	local fall = gui.AbsoluteSize.Y * 0.9 * time * time
	for _, spark in sparks do
		local moved = spark.Velocity * time
		spark.Frame.Position = UDim2.new(0.5, moved.X, 0.5, moved.Y + fall)
		spark.Frame.Rotation = spark.Spin * time
		spark.Frame.BackgroundTransparency = math.clamp((time - 0.7) / 0.6, 0, 1)
	end
end

local function createLine(name: string, y: number, size: UDim2, maxSize: number, text: string, color: Color3): TextLabel
	local label = Widgets.createText(gui, name, size, UDim2.fromScale(0.5, y), maxSize)
	label.AnchorPoint = Vector2.new(0.5, 0.5)
	label.ZIndex = 5
	label.Text = text
	label.TextColor3 = color
	label.Visible = false
	return label
end

-- Such as 0.8 or 0.005, without zeros at the end.
local function formatChance(chance: number): string
	return tostring(math.round(chance * 1000) / 1000)
end

local function play(crateName: string, relicId: string)
	local relic = Economy.getRelic(relicId)
	local crate = Economy.getCrate(crateName)
	if not relic or not crate then
		return
	end
	local rarity = relic.Rarity
	local calm = GuiService.ReducedMotionEnabled
	gui.Enabled = true

	-- Invisible, so the game stays in view, but it catches taps anywhere.
	local tapped = false
	local cover = Instance.new("TextButton")
	cover.Name = "Cover"
	cover.Size = UDim2.fromScale(1, 1)
	cover.Text = ""
	cover.AutoButtonColor = false
	cover.BackgroundTransparency = 1
	cover.Parent = gui
	cover.Activated:Connect(function()
		tapped = true
	end)

	local rayCenter, beams = createRays()
	local crateView, crateCamera = createView("Crate", UDim2.fromScale(1, 1), UDim2.fromScale(0.5, 0.5), 3)
	local pieces = createCrate(crateName, crateView)

	-- The crate is about half as tall as the screen, and still fits on narrow ones.
	local function aimAtCrate()
		local screen = gui.AbsoluteSize
		local spread = 2 * math.tan(math.rad(FIELD_OF_VIEW / 2))
		local distance = math.max(6 / spread, 4.6 / (spread * screen.X / math.max(screen.Y, 1))) + 1.2
		crateCamera.CFrame = CFrame.lookAt(Vector3.new(0, 0.32, -1).Unit * distance, Vector3.zero)
	end

	-- 1. It drops in, then shakes harder and harder while light gets out under the lid.
	local start = os.clock()
	while not tapped do
		local time = os.clock() - start
		if time > ARRIVE_TIME + SHAKE_TIME then
			break
		end
		aimAtCrate()
		local arrive = TweenService:GetValue(math.min(time / ARRIVE_TIME, 1), Enum.EasingStyle.Back, Enum.EasingDirection.Out)
		local power = math.clamp((time - ARRIVE_TIME) / SHAKE_TIME, 0, 1)
		-- It rattles in bursts, with less and less rest between them.
		local burst = math.max(math.sin(power * power * 6 * math.pi + power * 2), power * power)
		local shake = if calm then 0 else power * burst
		local base = CFrame.new(math.sin(time * 61) * 0.16 * shake, (1 - arrive) * 5 + math.abs(math.sin(time * 23)) * 0.14 * shake, 0)
			* CFrame.Angles(math.sin(time * 47) * 0.05 * shake, math.sin(time * 5) * 0.12, math.sin(time * 53) * 0.13 * shake)
		local gap = 0.22 * power * (if calm then 1 else math.abs(math.sin(time * 31)))
		movePieces(pieces, base, base * CFrame.new(0, gap, 0) * CFrame.Angles(gap * 0.4, 0, 0))
		-- They soon reach past the crate, which would otherwise hide them.
		showRays(rayCenter, beams, math.min(power * 4, 1) * 0.6 + power * 0.3, WARM)
		RunService.RenderStepped:Wait()
	end

	-- 2. It bursts open and the relic comes out.
	local height = gui.AbsoluteSize.Y
	local flash = Instance.new("Frame")
	flash.Name = "Flash"
	flash.AnchorPoint = Vector2.new(0.5, 0.5)
	flash.Position = UDim2.fromScale(0.5, 0.5)
	flash.Size = UDim2.fromOffset(height * 0.3, height * 0.3)
	flash.BorderSizePixel = 0
	flash.BackgroundColor3 = Color3.fromRGB(255, 250, 230)
	flash.BackgroundTransparency = if calm then 0.7 else 0.1
	flash.ZIndex = 6
	local round = Instance.new("UICorner")
	round.CornerRadius = UDim.new(1, 0)
	round.Parent = flash
	flash.Parent = gui
	local spread = { BackgroundTransparency = 1, Size = UDim2.fromOffset(height * 0.9, height * 0.9) }
	TweenService:Create(flash, TweenInfo.new(0.4, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), spread):Play()
	local sparks = createSparks(rarity.Color)

	local relicView, relicCamera = createView("Relic", UDim2.fromScale(0.52, 0.52), UDim2.fromScale(0.5, RELIC_HEIGHT), 5)
	local square = Instance.new("UIAspectRatioConstraint")
	square.Parent = relicView
	RelicModels.create(relic.Name).Parent = relicView
	local grow = Instance.new("UIScale")
	grow.Scale = 0
	grow.Parent = relicView
	TweenService:Create(grow, TweenInfo.new(0.6, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()

	local name = createLine("RelicName", 0.62, UDim2.fromScale(0.9, 0.1), 42, relic.Title, rarity.Color)
	local tag = createLine("Rarity", 0.7, UDim2.fromScale(0.3, 0.06), 22, rarity.Name, Colors.White)
	local tagShape = Instance.new("UISizeConstraint")
	tagShape.MaxSize = Vector2.new(150, 36)
	tagShape.Parent = tag
	UiStyle.box(tag, rarity.Color, 12, 3)
	local stats = createLine("Stats", 0.765, UDim2.fromScale(0.9, 0.06), 26, `{Widgets.describeRelic(relic)}   ({formatChance(Economy.getRelicChance(crate, relic))}% chance)`, Colors.Yellow)
	local hint = createLine("Hint", 0.82, UDim2.fromScale(0.9, 0.045), 18, "Tap to continue", Colors.White)
	local lines = { { Label = name, At = 0.3 }, { Label = tag, At = 0.5 }, { Label = stats, At = 0.7 }, { Label = hint, At = 1.1 } }

	tapped = false
	start = os.clock()
	while true do
		local time = os.clock() - start
		if time < CLOSE_DELAY then
			tapped = false
		elseif tapped then
			break
		end
		if time < 1.5 then
			-- The lid flies off, and the rest drops out of the way.
			aimAtCrate()
			local fly = time * FLY_SPEED
			local drop = CFrame.new(0, -9 * fly * fly - 0.5 * fly, 0)
			local lid = CFrame.new(1.6 * fly, 11 * fly, 2 * fly) * CFrame.Angles(-5 * fly, 0, -4 * fly)
			movePieces(pieces, drop, lid)
			moveSparks(sparks, time)
		end
		rayCenter.Position = UDim2.fromScale(0.5, 0.5):Lerp(UDim2.fromScale(0.5, RELIC_HEIGHT), math.min(time / 0.4, 1))
		showRays(rayCenter, beams, 1, rarity.Color)
		local turn = if calm then 0.24 else math.sin(time * 1.6) * 0.6
		local bob = if calm then 0 else math.sin(time * 2.4) * 0.08
		relicCamera.CFrame = CFrame.lookAt(Vector3.new(-math.sin(turn) * 5.8, 0.9 + bob, -math.cos(turn) * 5.8), Vector3.new(0, 0.1 + bob, 0))
		for _, line in lines do
			if time > line.At and not line.Label.Visible then
				line.Label.Visible = true
				UiStyle.pop(line.Label)
			end
		end
		RunService.RenderStepped:Wait()
	end
end

function CrateOpening.start(notify: RemoteEvent)
	gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
	task.spawn(Widgets.keepRelics)

	-- One at a time, in case two were bought quickly.
	local waiting: { { Crate: string, Relic: string } } = {}
	local playing = false
	notify.OnClientEvent:Connect(function(kind: string, crateName: string, relicId: string)
		if kind ~= "Crate" then
			return
		end
		table.insert(waiting, { Crate = crateName, Relic = relicId })
		if playing then
			return
		end
		playing = true
		Menus.setHidden(true)
		while true do
			local nextOne = table.remove(waiting, 1)
			if not nextOne then
				break
			end
			-- An error must never leave the screen covered.
			local ok, problem = pcall(play, nextOne.Crate, nextOne.Relic)
			gui:ClearAllChildren()
			gui.Enabled = false
			if not ok then
				warn(`Could not show the crate opening: {problem}`)
			end
		end
		Menus.setHidden(false)
		playing = false
	end)
end

return CrateOpening
