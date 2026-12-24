--!strict
-- The show when a chest is opened: it lands, and its lid rattles harder and harder while light gets
-- out of the gap. Every time it cracks, light breaks out of another side, one step closer to the relic's
-- rarity. Then the lid swings open and the relic rises out of it. Rarer relics get more. Display only. The server has
-- already picked and saved the relic, so skipping this or leaving early never loses anything.
--
-- Client/SoundEffects follows this: the times, the sum behind the shaking, and the names Cover, Flash
-- and Rarity. Change both together.

local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Economy = require(Shared:WaitForChild("Economy"))
local RelicModels = require(Shared:WaitForChild("RelicModels"))
local UiStyle = require(Shared:WaitForChild("UiStyle"))
local ChestEffects = require(script.Parent:WaitForChild("ChestEffects"))
local Menus = require(script.Parent:WaitForChild("Menus"))
local Settings = require(script.Parent:WaitForChild("Settings"))
local Widgets = require(script.Parent:WaitForChild("Widgets"))

local Colors = UiStyle.Colors
local V, C, A = Vector3.new, CFrame.new, CFrame.Angles
local PI = math.pi

local ARRIVE_TIME = 0.45 -- the chest drops in
local SHAKE_TIME = 2 -- it shakes harder and harder
local CRACKS = { 0.93, 1.62, 2 } -- when its lid jumps, and the light changes colour
local HOLD_TIME = 0.24 -- everything is pulled in just before it opens
local CLOSE_DELAY = 1 -- after it opens, so a tap meant to skip doesn't also close it
local LEAVE_TIME = 0.95 -- when the open chest drops out of the way
local FIELD_OF_VIEW = 40
local RELIC_HEIGHT = 0.36 -- share of the screen from the top
local RELIC_SCALE = 0.82
local BOTTOM = V(0, -1.32, 0) -- of the chest
local OPEN_ANGLE = math.rad(112)
local GAP_SHAFTS = 14 -- all the way round, under the lid
-- Where its sides crack open, and at which crack.
local BREAKS = {
	{ At = C(0.66, -0.55, -0.97), Size = 1.15, Crack = 1 },
	{ At = C(-1.23, -0.5, 0.05) * A(0, PI / 2, 0), Size = 1.25, Crack = 2 },
	{ At = C(1.23, -0.5, 0.05) * A(0, PI / 2, 0), Size = 1.25, Crack = 2 },
	{ At = C(-0.68, -0.6, -0.97) * A(0, 0, 2), Size = 1.25, Crack = 3 },
}
local TURN = 0.4 -- the chest stands a little sideways, so players see that it is 3D
local AMBIENT = Color3.fromRGB(205, 205, 218)
local NIGHT = Color3.fromRGB(10, 8, 24)

type ChestPart = { Part: BasePart, Mesh: SpecialMesh?, Size: Vector3, Rest: CFrame, Lid: boolean }
type Chest = { Parts: { ChestPart } }
-- Light that comes out of the chest at From and goes Way. It starts at a crack, or at 0 with the rattling.
type Shaft = { Piece: ChestEffects.Piece, From: Vector3, Way: Vector3, Crack: number, Beat: number, Width: number, Long: number }

local gui = Instance.new("ScreenGui")
gui.Name = "CrateOpening"
gui.ResetOnSpawn = false
gui.ScreenInsets = Enum.ScreenInsets.None
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
gui.DisplayOrder = 8 -- above the menus, below the messages
gui.Enabled = false

local CrateOpening = {}

local function ease(share: number, style: Enum.EasingStyle, direction: Enum.EasingDirection): number
	return TweenService:GetValue(math.clamp(share, 0, 1), style, direction)
end

local function createChest(name: string, view: ViewportFrame): Chest
	local parts: { ChestPart } = {}
	local model = RelicModels.create(name)
	for _, part in model:GetChildren() do
		if part:IsA("BasePart") and part.Transparency < 1 then
			local mesh = part:FindFirstChildOfClass("SpecialMesh")
			table.insert(parts, { Part = part, Mesh = mesh, Size = if mesh then mesh.Scale else part.Size, Rest = part.CFrame, Lid = part.Name:find("Lid") ~= nil })
			part.Parent = view
		end
	end
	model:Destroy()

	return { Parts = parts }
end

-- angle opens the lid. squash above 0 makes the chest lower and wider.
local function moveChest(chest: Chest, at: CFrame, angle: number, squash: number)
	local shape = V(1 + squash * 0.5, 1 - squash, 1 + squash * 0.5)
	local hinge = C(RelicModels.Hinge)
	local lid = hinge * A(angle, 0, 0) * hinge:Inverse()
	for _, part in chest.Parts do
		local place = if part.Lid then lid * part.Rest else part.Rest
		part.Part.CFrame = at * C((place.Position - BOTTOM) * shape + BOTTOM) * place.Rotation
		if part.Mesh then
			part.Mesh.Scale = part.Size * shape
		else
			part.Part.Size = part.Size * shape
		end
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
	local rank = 1 -- 1 is Common, and 5 is Divine
	for index, other in Config.RelicRarities do
		if other.Name == rarity.Name then
			rank = index
		end
	end
	local paints = ChestEffects.Paints
	local final = paints[math.min(rank, #paints)]
	local calm = GuiService.ReducedMotionEnabled
	local amount = if Settings.get("LowGraphics") then 0.4 else 1 -- of the small pieces
	local function count(number: number): number
		return if calm then 0 else math.ceil(number * amount)
	end
	gui.Enabled = true

	-- It catches taps anywhere. The game stays in view, a bit darker, so that the light shows.
	local tapped = false
	local cover = Instance.new("TextButton")
	cover.Name = "Cover"
	cover.Size = UDim2.fromScale(1, 1)
	cover.Text = ""
	cover.AutoButtonColor = false
	cover.BackgroundColor3 = NIGHT
	cover.BackgroundTransparency = 1
	cover.BorderSizePixel = 0
	cover.Parent = gui
	cover.Activated:Connect(function()
		tapped = true
	end)

	local view = Instance.new("ViewportFrame")
	view.Name = "Scene"
	view.Size = UDim2.fromScale(1, 1)
	view.BackgroundTransparency = 1
	view.Ambient = AMBIENT
	view.LightDirection = V(0.4, -0.8, 1) -- onto the front, which faces -Z
	view.ZIndex = 3
	local camera = Instance.new("Camera")
	camera.FieldOfView = FIELD_OF_VIEW
	camera.Parent = view
	view.CurrentCamera = camera
	view.Parent = gui

	local scene = ChestEffects.create(view, camera)
	local chest = createChest(crateName, view)
	-- The big wheel of light behind the chest, and later behind the relic.
	local wheel = {
		{ Picture = ChestEffects.addPicture(gui, "ChestHalo"), Size = 1.5, Turn = 0, Strength = 0.75, Pale = 0 },
		{ Picture = ChestEffects.addPicture(gui, "ChestWheel"), Size = 2, Turn = 11, Strength = 0.9, Pale = 0.4 },
		{ Picture = ChestEffects.addPicture(gui, "ChestWheel"), Size = 1.4, Turn = -17, Strength = 0.9, Pale = 0.75 },
		{ Picture = ChestEffects.addPicture(gui, "ChestHalo"), Size = 0.7, Turn = 0, Strength = 0.8, Pale = 0.9 },
	}
	-- And one in front, so that the chest itself seems to shine.
	local shine = ChestEffects.addPicture(gui, "ChestWheel")
	shine.ZIndex = 4

	-- The light inside the chest: soft layers above each other, so that it has depth.
	local inside = {}
	for index = 1, 4 do
		inside[index] = ChestEffects.add(scene, "Glow")
	end
	-- Rays that stand up out of the open chest. They start deep inside, behind its front.
	local fans = {}
	for index = 1, 3 do
		fans[index] = ChestEffects.add(scene, "Fan")
	end
	local breaks = {}
	for index = 1, #BREAKS do
		breaks[index] = ChestEffects.add(scene, "Crack")
	end

	local shafts: { Shaft } = {}
	local function addShaft(from: Vector3, way: Vector3, crack: number, width: number, long: number)
		table.insert(shafts, { Piece = ChestEffects.add(scene, "Shaft"), From = from, Way = way.Unit, Crack = crack, Beat = #shafts * 1.7, Width = width, Long = long })
	end
	local gapShafts = if amount < 1 then GAP_SHAFTS / 2 else GAP_SHAFTS
	for index = 1, gapShafts do
		local turn = (index + 0.4) / gapShafts * 2 * PI
		local side, front = math.sin(turn), math.cos(turn)
		local edge = math.min(1.18 / math.max(math.abs(side), 0.01), 0.86 / math.max(math.abs(front), 0.01))
		addShaft(V(side * edge, 0.08, -front * edge), V(side, -0.15 + (index * 0.618 % 1) * 0.95, -front), 0, 0.5 + index * 0.29 % 0.5, 0.75 + index * 0.37 % 0.5)
	end
	-- From each crack, away from the middle of the chest.
	for _, spot in BREAKS do
		local from = spot.At.Position
		for index = 1, if amount < 1 then 1 else 3 do
			local tilt = (index - 2) * 0.75
			addShaft(from, V(from.X * 1.3, from.Y + 0.35 + tilt, from.Z * 0.75), spot.Crack, 0.62 - math.abs(tilt) * 0.2, 0.85 - math.abs(tilt) * 0.2)
		end
	end

	-- The chest is about half as tall as the screen, and still fits on narrow ones.
	local tall = 1 -- how many studs fit on the screen, from the top to the bottom
	local function aim()
		local screen = gui.AbsoluteSize
		local spread = 2 * math.tan(math.rad(FIELD_OF_VIEW / 2))
		local distance = math.max(6 / spread, 4.6 / (spread * screen.X / math.max(screen.Y, 1))) + 1.2
		tall = distance * spread
		scene.Base = CFrame.lookAt(V(0, 0.32, -1).Unit * distance, Vector3.zero)
	end

	local paint = paints[1]
	local function paintAll(new: ChestEffects.Paint, glow: number)
		paint = new
		for _, layer in wheel do
			layer.Picture.ImageColor3 = new.Body:Lerp(new.Light, math.min(layer.Pale * 2, 1)):Lerp(Colors.White, math.max(layer.Pale * 2 - 1, 0))
		end
		shine.ImageColor3 = new.Light:Lerp(Colors.White, 0.4)
		for _, list in { inside, breaks } do
			for _, piece in list do
				ChestEffects.paint(piece, new, glow * 1.4)
			end
		end
		for _, fan in fans do
			ChestEffects.paint(fan, { Body = new.Body:Lerp(new.Light, 0.45), Light = new.Light }, glow * 1.6)
		end
		for _, shaft in shafts do
			ChestEffects.paint(shaft.Piece, new, glow * 1.25)
		end
	end

	-- The chest and the relic are lit in the colour of the light too. share 0 is normal light.
	local function tint(share: number)
		view.Ambient = AMBIENT:Lerp(paint.Light, share)
		view.LightColor = Colors.White:Lerp(paint.Light, share)
	end

	-- Light out of the closed chest. ages has the seconds since each crack.
	local function moveLight(at: CFrame, strength: number, power: number, ages: { number })
		local now = os.clock()
		for index, shaft in shafts do
			local ready
			if shaft.Crack == 0 then
				ready = math.clamp(strength * gapShafts * 1.25 - index * 0.8, 0, 1)
			else
				local age = ages[shaft.Crack]
				ready = if age then math.clamp(age / 0.12, 0, 1) * math.min(strength * 1.3, 1) else 0
			end
			local flicker = if calm then 1 else 0.82 + 0.18 * math.sin(now * 9 + shaft.Beat) * math.sin(now * 5.3 + shaft.Beat * 2)
			local sway = if calm then 0 else math.sin(now * 1.3 + shaft.Beat) * 0.12
			local way = at.Rotation * (A(0, sway, sway * 0.6) * shaft.Way)
			ChestEffects.shaft(scene, shaft.Piece, at * shaft.From, way, shaft.Width * (0.7 + power * 0.5) * flicker, (1.6 + power * 2.8) * shaft.Long * flicker, 1 - ready * 0.95 * flicker)
		end
		for index, piece in breaks do
			local spot = BREAKS[index]
			local age = ages[spot.Crack]
			local grown = if age then ease(age / 0.16, Enum.EasingStyle.Back, Enum.EasingDirection.Out) else 0.01
			ChestEffects.place(piece, at * spot.At, V(grown, grown, 1) * spot.Size, if age then 1 - math.min(strength * 1.6, 1) else 1)
		end
	end

	-- The light inside, and the rays that stand up out of it. open is 0 while the chest is closed.
	local function moveInside(at: CFrame, strength: number, open: number)
		local now = os.clock()
		for index, piece in inside do
			local depth = 0.03 - (index - 1) * 0.24
			ChestEffects.place(piece, at * C(0, depth, 0.02) * A(PI / 2, 0, 0), V(2.9 - index * 0.2, 2.1 - index * 0.12, 1), 1 - strength * (if index == 1 then 0.65 else 0.95))
		end
		-- They face the camera, but always stand straight up.
		local look = scene.Base.Position * V(1, 0, 1)
		for index, piece in fans do
			local beat = if calm then 0 else math.sin(now * (0.8 + index * 0.23) + index * 2)
			local size = V(6.2 - index * 0.5, 7.4 - index * 1.1 + beat * 0.3, 1) * V(1, open, 1)
			local foot = at * V(0, -0.95, 0.45 - index * 0.22)
			local turn = CFrame.lookAt(Vector3.zero, look) * A(0, if index == 2 then PI else 0, beat * 0.035)
			ChestEffects.place(piece, C(foot) * turn * C(0, size.Y / 2, 0), size, if open > 0.01 then 1 - strength * (0.9 + beat * 0.08) else 1)
		end
	end
	local function moveWheel(at: Vector3, size: number, strength: number)
		local now = os.clock()
		local up = at:Dot(scene.Base.UpVector) / tall
		for index, layer in wheel do
			local beat = if calm then 1 else 1 + 0.05 * math.sin(now * 6 + index * 2)
			layer.Picture.Position = UDim2.fromScale(0.5, 0.5 - up)
			layer.Picture.Size = UDim2.fromOffset(gui.AbsoluteSize.Y * size * layer.Size * beat, gui.AbsoluteSize.Y * size * layer.Size * beat)
			layer.Picture.Rotation = now * layer.Turn * (if calm then 0.3 else 1) % 360
			layer.Picture.ImageTransparency = 1 - math.clamp(strength * layer.Strength, 0, 1)
		end
	end
	local function moveShine(at: Vector3, size: number, strength: number)
		shine.Position = UDim2.fromScale(0.5, 0.5 - at:Dot(scene.Base.UpVector) / tall)
		shine.Size = UDim2.fromOffset(gui.AbsoluteSize.Y * size, gui.AbsoluteSize.Y * size)
		shine.Rotation = os.clock() * (if calm then 5 else 24) % 360
		shine.ImageTransparency = 1 - math.clamp(strength, 0, 1)
	end

	aim()
	paintAll(paints[1], 1.3)

	-- 1. It drops in, then its lid rattles harder and harder while light gets out.
	local start = os.clock()
	local cracked, landed = 0, false
	local jolt = 0
	local clock = 0
	local crackedAt: { number } = {}
	while not tapped do
		clock = os.clock() - start
		if clock > ARRIVE_TIME + SHAKE_TIME + HOLD_TIME then
			break
		end
		aim()
		cover.BackgroundTransparency = 1 - 0.5 * math.min(clock / 0.35, 1)

		local fall = ease(clock / (ARRIVE_TIME * 0.62), Enum.EasingStyle.Quad, Enum.EasingDirection.In)
		local since = clock - ARRIVE_TIME * 0.62
		if since >= 0 and not landed then
			landed = true
			ChestEffects.puff(scene, BOTTOM, count(9), 6, 2, 0.6)
			scene.Shake = if calm then 0 else 0.35
		end
		local squash = if landed and not calm then 0.2 * math.exp(-since * 9) * math.cos(since * 24) else 0

		local power = math.clamp((clock - ARRIVE_TIME) / SHAKE_TIME, 0, 1)
		-- It rattles in bursts, with less and less rest between them.
		local burst = math.max(math.sin(power * power * 6 * PI + power * 2), power * power)
		local pull = math.clamp((clock - ARRIVE_TIME - SHAKE_TIME) / HOLD_TIME, 0, 1)
		local crack = CRACKS[cracked + 1]
		if crack and clock >= crack then
			cracked += 1
			crackedAt[cracked] = clock
			jolt = 1
			-- Only ever as rare as the relic really is, and the last step is kept for the end.
			paintAll(paints[math.min(rank, cracked + 1)], 1.3 + cracked * 0.35)
			ChestEffects.spark(scene, V(0, 0.1, -0.7), count(6 + cracked * 4), paint, 6 + cracked, 0.5, 0.13)
			ChestEffects.ring(scene, V(0, 0.1, 0), 1.5, 5 + cracked, 0.4, paint)
			scene.Shake = if calm then 0 else 0.12 + cracked * 0.07
		end
		jolt *= 0.9
		local shake = if calm then 0 else power * burst * (1 - pull)
		local at = C(math.sin(clock * 61) * 0.13 * shake, (1 - fall) * 6 + math.abs(math.sin(clock * 23)) * 0.13 * shake + jolt * 0.18, 0)
			* A(math.sin(clock * 47) * 0.045 * shake, TURN + math.sin(clock * 5) * 0.1 * (1 - pull), math.sin(clock * 53) * 0.11 * shake)
		local gap = math.rad(15) * power * (if calm then 0.8 else 0.35 + 0.65 * math.abs(math.sin(clock * 31)) * burst) + math.rad(16) * jolt
		moveChest(chest, at, gap * (1 - pull), squash + 0.16 * ease(pull, Enum.EasingStyle.Quad, Enum.EasingDirection.Out))
		local light = math.min(power * 1.15, 1) * (1 - pull * 0.85)
		local ages: { number } = {}
		for index, when in crackedAt do
			ages[index] = clock - when
		end
		moveLight(at, light, power * (1 - pull * 0.6), ages)
		moveInside(at, light, 0)
		moveWheel(V(0, -0.1, 0), (0.6 + power * 0.5) * (1 - pull * 0.55), light * (0.85 + jolt * 0.4))
		moveShine(V(0, -0.1, 0), 0.9 + power * 0.5 + jolt * 0.3, light * (0.12 + jolt * 0.4) + pull * 0.35)
		tint(light * (0.15 + jolt * 0.45))
		-- Little lights are drawn to it.
		if power > 0.3 and math.random() < 0.3 * count(1) + pull * count(1) * 0.6 then
			local angle = math.random() * 2 * PI
			local way = V(math.cos(angle), math.sin(angle), -0.2)
			ChestEffects.fly(scene, { Model = "Streak", Paint = paint, Glow = 2.2, At = way * 4, Velocity = way * -9, Life = 0.38, Size = Vector2.new(0.09, 0.03), Long = 6, Clear = 0.2, Fade = 0.8 })
		end
		ChestEffects.wait(scene)
	end

	-- 2. The lid swings open and the relic comes out.
	aim()
	paintAll(final, 1.9 + rank * 0.12)
	local flash = Instance.new("Frame")
	flash.Name = "Flash"
	flash.Size = UDim2.fromScale(1, 1)
	flash.BorderSizePixel = 0
	flash.BackgroundColor3 = final.Light:Lerp(Colors.White, 0.35)
	flash.BackgroundTransparency = if calm then 0.85 else 0.4
	flash.ZIndex = 6
	flash.Parent = gui
	TweenService:Create(flash, TweenInfo.new(0.24, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { BackgroundTransparency = 1 }):Play()
	TweenService:Create(cover, TweenInfo.new(0.4), { BackgroundTransparency = 0.46 - rank * 0.03 }):Play()

	local white = ChestEffects.mix(final, paints[1], 0.6)
	scene.Shake = if calm then 0 else 0.45 + rank * 0.09
	ChestEffects.ring(scene, V(0, 0.4, -0.6), 1.5, 12, 0.6, white)
	ChestEffects.puff(scene, V(0, -0.4, 0), count(10), 9, 2.8, 2.4)
	ChestEffects.spark(scene, V(0, 0.4, -0.3), count(16 + rank * 5), final, 11, 1.5, 0.17)
	ChestEffects.spark(scene, V(0, 0.4, -0.3), count(8 + rank * 2), white, 8, 2.5, 0.12)
	ChestEffects.throwStars(scene, V(0, 0.4, -0.4), count(3 + rank))
	local crown = ChestEffects.add(scene, "Burst")
	ChestEffects.paint(crown, final, 2.4)

	-- What only rarer relics get
	local swirls: { ChestEffects.Piece }, bolts: { ChestEffects.Piece }, runes: { ChestEffects.Piece } = {}, {}, {}
	if rank >= 3 then
		for index = 1, 2 do
			local swirl = ChestEffects.add(scene, "Swirl")
			ChestEffects.paint(swirl, if index == 1 then final else white, 2)
			table.insert(swirls, swirl)
		end
	end
	if rank >= 4 and not calm then
		for _, name in { "BoltA", "BoltB" } do
			local bolt, glow = ChestEffects.add(scene, name), ChestEffects.add(scene, `BoltGlow{name:sub(5)}`)
			ChestEffects.paint(bolt, { Body = Colors.White, Light = Colors.White }, 1)
			ChestEffects.paint(glow, { Body = final.Light, Light = final.Light }, 1)
			table.insert(bolts, bolt)
			table.insert(bolts, glow)
		end
	end
	if rank >= 5 then
		for _ = 1, 2 do
			local rune = ChestEffects.add(scene, "Rune")
			ChestEffects.paint(rune, final, 2)
			table.insert(runes, rune)
		end
	end

	local relicModel = RelicModels.create(relic.Name)
	relicModel:ScaleTo(0.05)
	relicModel.Parent = view

	local name = createLine("RelicName", 0.62, UDim2.fromScale(0.9, 0.1), 42, relic.Title, rarity.Color)
	local tag = createLine("Rarity", 0.7, UDim2.fromScale(0.3, 0.06), 22, rarity.Name, Colors.White)
	local tagShape = Instance.new("UISizeConstraint")
	tagShape.MaxSize = Vector2.new(150, 36)
	tagShape.Parent = tag
	UiStyle.box(tag, rarity.Color, 12, 3)
	local stats = createLine("Stats", 0.765, UDim2.fromScale(0.9, 0.06), 26, `{Widgets.describeRelic(relic)}   ({formatChance(Economy.getRelicChance(crate, relic))}% chance)`, Colors.Yellow)
	local hint = createLine("Hint", 0.82, UDim2.fromScale(0.9, 0.045), 18, "Tap to continue", Colors.White)
	local lines = { { Label = name, At = 1.15 }, { Label = tag, At = 1.3 }, { Label = stats, At = 1.45 }, { Label = hint, At = 1.8 } }

	tapped = false
	start = os.clock()
	local arrived = false
	local nextGlint = 0.6
	local nextEmber = 0.3
	while true do
		local time = os.clock() - start
		if time < CLOSE_DELAY then
			tapped = false
		elseif tapped then
			break
		end
		aim()
		local top = scene.Base.UpVector * tall * (0.5 - RELIC_HEIGHT)

		-- The lid slams back past its place, and settles. Then the chest sinks, still full of light.
		local angle = OPEN_ANGLE * (if calm then ease(time / 0.4, Enum.EasingStyle.Quad, Enum.EasingDirection.Out) else 1 - math.exp(-time * 13) * math.cos(time * 17))
		local squash = if calm then 0 else -0.22 * math.exp(-time * 8) * math.cos(time * 20)
		local sink = ease((time - LEAVE_TIME) / 0.55, Enum.EasingStyle.Back, Enum.EasingDirection.In)
		local at = C(0, -sink * tall * 1.25, 0) * A(0, TURN, 0)
		moveChest(chest, at, angle, squash)

		-- The relic shoots up out of the chest, spinning, and hangs there.
		local rise = if calm then 1 else ease(time / 0.62, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
		local place = V(0, 0.2, 0):Lerp(top, rise) + scene.Base.LookVector * -0.9 * math.min(time * 5, 1) -- in front of the light
		local spin = if calm then 0.24 else math.sin(time * 1.6) * 0.5 + 15 * math.exp(-time * 4.2)
		local bob = if calm then 0 else math.sin(time * 2.4) * 0.07
		relicModel:ScaleTo(math.max(RELIC_SCALE * ease(time / 0.5, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), 0.05))
		relicModel:PivotTo(CFrame.lookAt(place + V(0, bob, 0), V(0, place.Y + 0.6, scene.Base.Z)) * A(0, spin, 0))
		if rise >= 0.98 and not arrived then
			arrived = true
			ChestEffects.ring(scene, top, 1.4, 7 + rank * 0.8, 0.55, final)
			ChestEffects.spark(scene, top, count(4 + rank * 4), white, 7, 0.4, 0.12)
			scene.Shake = if calm then 0 else math.max(scene.Shake, 0.04 * rank)
		end

		-- Light pours out of the chest, and turns behind the relic.
		local settle = math.clamp((time - LEAVE_TIME) / 0.6, 0, 1)
		moveLight(at, 1 - math.min(time / 0.16, 1), 1, { 1, 1, 1 })
		moveInside(at, 1 - 0.25 * settle, ease(time / 0.3, Enum.EasingStyle.Back, Enum.EasingDirection.Out))
		moveShine(V(0, 0.1, 0), 1.2 + time * 3, 0.7 - time / 0.35)
		tint(0.6 * math.exp(-time * 3))
		moveWheel(place, (0.86 + rank * 0.05) * ease(time / 0.45, Enum.EasingStyle.Back, Enum.EasingDirection.Out), math.min(time / 0.15, 1) * (0.75 + rank * 0.05))

		local out = math.clamp(time / 0.42, 0, 1)
		ChestEffects.place(crown, C(0, 0.95, 0.5), V(0.8, 1.2, 0.5) * (0.6 + 2.4 * ease(out, Enum.EasingStyle.Quart, Enum.EasingDirection.Out)), if calm then 1 else 0.05 + 0.95 * out * out)
		for index, swirl in swirls do
			local age = math.clamp(time / 0.8 - (index - 1) * 0.12, 0, 1)
			local wide = 2.6 + age * (2.6 + index * 0.7)
			local clear = if calm then 1 else 0.4 + 0.6 * math.clamp((age - 0.25) / 0.55, 0, 1)
			ChestEffects.place(swirl, C(0, 0.4 + age * 1.5, 0.3) * A(0, (time * 9 + index * 2) * (if index == 1 then 1 else -0.8), 0), V(wide, 1.4 + age * 2.6, wide), clear)
		end
		for index, bolt in bolts do
			-- Two strikes, one on each side, just after it opens. A ViewportFrame hides lightning that is a
			-- bit see-through, so it is there or not. It goes out once in between, like real lightning.
			local second = index > 2
			local age = time - (if second then 0.3 else 0.08)
			local seen = age > 0 and age < 0.3 and not (age > 0.12 and age < 0.16)
			local side = if second then -1 else 1
			local back = if index % 2 == 0 then 0.25 else 0 -- the glow is behind the bolt
			local long = 4.4 + math.max(age, 0) * 1.5
			ChestEffects.place(bolt, C(side * 2.5, 1.2, back - 0.6) * A(0, side, side * -0.35), V(long, long, long), if seen then 0 else 1)
		end
		for index, rune in runes do
			-- Behind the relic, facing the player, like a magic circle.
			local age = ease((time - 0.25) / 0.6, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
			local spun = os.clock() * (if index == 1 then 0.5 else -0.8)
			local lean = A(PI / 2 + math.sin(os.clock() * 0.9 + index) * 0.12, 0, math.cos(os.clock() * 0.7 + index) * 0.12)
			ChestEffects.place(rune, C(place) * scene.Base.Rotation * C(0, 0, -1.3) * lean * A(0, spun, 0), Vector3.one * (2.1 - index * 0.42) * math.max(age, 0.01), if time < 0.25 then 1 else 0)
		end

		if time > nextGlint and count(1) > 0 then
			nextGlint = time + (0.3 - rank * 0.045) / amount
			ChestEffects.glint(scene, place, 2.1, white, 0.5 + rank * 0.05)
		end
		if time > nextEmber and count(1) > 0 then
			nextEmber = time + 0.11 / amount
			ChestEffects.ember(scene, scene.Base.UpVector * tall * -0.45, 3.6, final)
		end
		for _, line in lines do
			if time > line.At and not line.Label.Visible then
				line.Label.Visible = true
				UiStyle.pop(line.Label)
			end
		end
		ChestEffects.wait(scene)
	end
end

function CrateOpening.start(notify: RemoteEvent)
	gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
	task.spawn(Widgets.keepRelics, ChestEffects.getSamples)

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
