--!strict
-- What the loading screen for portal trips looks like: blurred lights in the dark, a shrine gate
-- drawn in thin lines, the game's logo, where the trip goes, and a turning ring. SenzTenBoi asked for the mood of another anime game's screen. Everything here is our own.
--
-- TravelScreen decides when it shows. Sizes and places are shares of the screen's height, so it
-- fits every screen.

local ContentProvider = game:GetService("ContentProvider")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TextService = game:GetService("TextService")

local UiStyle = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("UiStyle"))

local RGB = Color3.fromRGB
local WHITE = Color3.new(1, 1, 1)
local INK = RGB(8, 8, 22)
local LINE = RGB(150, 160, 235)
local LOGO = "rbxassetid://102888773609041" -- SenzTenBoi's logo. Until it has loaded, the name is written in letters instead.
local LOGO_SHAPE = 1024 / 528 -- width by height
local LOGO_HEIGHT = 0.66
local FALLING = "DROP" -- in the letters, this word slips down
local LETTER = 0.25 -- height of the title's letters
local LETTER_PIXELS = 80 -- they are drawn this big and then scaled, because text stops at 100 pixels

-- Blurred lights: x and y from the middle, width, height, turn, colour, how far the blur reaches,
-- and how bright it is.
local LIGHTS: { { any } } = {
	{ 0, -0.06, 0.62, 0.12, 0, RGB(112, 78, 255), 0.42, 0.6 }, -- the glow behind the title
	{ -0.72, -0.4, 0.2, 0.03, 0, RGB(255, 126, 60), 0.12, 0.7 },
	{ 0.66, -0.42, 0.3, 0.03, 0, RGB(70, 170, 255), 0.14, 0.7 },
	{ -0.8, -0.08, 0.06, 0.1, 0, RGB(70, 130, 255), 0.2, 0.8 },
	{ 0.86, -0.16, 0.44, 0.014, 14, RGB(80, 210, 255), 0.09, 1 },
	{ 0.82, -0.09, 0.4, 0.01, 14, RGB(120, 170, 255), 0.07, 0.8 },
	{ 0.72, 0.12, 0.3, 0.02, 14, RGB(190, 90, 255), 0.14, 0.8 },
	{ -0.62, 0.16, 0.34, 0.02, -5, RGB(80, 130, 255), 0.13, 0.8 },
	{ -0.88, 0.24, 0.015, 0.3, -5, RGB(90, 170, 255), 0.09, 0.8 },
	{ 0.52, 0.28, 0.012, 0.42, 32, RGB(90, 160, 255), 0.08, 0.8 },
	{ 0.61, 0.3, 0.008, 0.36, 32, RGB(150, 190, 255), 0.05, 0.7 },
	{ 0.88, 0.3, 0.12, 0.02, 20, RGB(255, 90, 170), 0.13, 0.8 },
}
-- Small ones in rows, like the windows and lanterns of a town at night.
local WINDOWS = 26
local WINDOW_COLORS = { RGB(255, 150, 70), RGB(255, 196, 96), RGB(90, 180, 255), RGB(110, 226, 190), RGB(170, 120, 255), RGB(255, 104, 150) }
-- The gate: x, y, width, height and turn of each piece.
local GATE: { { number } } = {
	{ 0, -0.335, 1.0, 0.055, 0 }, -- the top beam, with its ends bent up
	{ -0.53, -0.352, 0.14, 0.055, 14 },
	{ 0.53, -0.352, 0.14, 0.055, -14 },
	{ 0, -0.275, 0.9, 0.04, 0 },
	{ 0, -0.12, 0.84, 0.045, 0 }, -- the lower beam
	{ 0, -0.2, 0.07, 0.13, 0 },
	{ -0.31, 0.1, 0.075, 0.78, 3 }, -- the posts
	{ 0.31, 0.1, 0.075, 0.78, -3 },
	{ -0.33, 0.46, 0.13, 0.06, 0 },
	{ 0.33, 0.46, 0.13, 0.06, 0 },
}
local RINGS = { -- the turning rings: size, thickness, share that is drawn, and turns a second
	{ 0.15, 0.007, 0.42, 0.55 },
	{ 0.122, 0.003, 0.3, -0.8 },
	{ 0.176, 0.0025, 0.55, -0.35 },
}
local EMBERS = 14

local random = Random.new(5)

export type Look = {
	Group: CanvasGroup, -- fade it with GroupTransparency
	SetGoal: (goal: string, place: string) -> (),
	Animate: (time: number) -> (),
}

local TravelLook = {}

local function place(parent: Instance, name: string, x: number, y: number, wide: number, high: number, turn: number, color: Color3): Frame
	local frame = Instance.new("Frame")
	frame.Name = name
	frame.AnchorPoint = Vector2.new(0.5, 0.5)
	frame.Position = UDim2.fromScale(0.5 + x, 0.5 + y)
	frame.Size = UDim2.fromScale(wide, high)
	frame.Rotation = turn
	frame.BackgroundColor3 = color
	frame.BorderSizePixel = 0
	frame.Parent = parent
	return frame
end

local function round(item: GuiObject)
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(1, 0)
	corner.Parent = item
end

-- See-through at each time from 0 to 1.
local function fade(item: Instance, turn: number, points: { { number } }): UIGradient
	local keys = {}
	for _, point in points do
		table.insert(keys, NumberSequenceKeypoint.new(point[1], point[2]))
	end
	local gradient = Instance.new("UIGradient")
	gradient.Rotation = turn
	gradient.Transparency = NumberSequence.new(keys)
	gradient.Parent = item
	return gradient
end

-- A square as high as the screen, in its middle.
local function addStage(parent: Instance, name: string, order: number): Frame
	local stage = place(parent, name, 0, 0, 1, 1, 0, WHITE)
	stage.SizeConstraint = Enum.SizeConstraint.RelativeYY
	stage.BackgroundTransparency = 1
	stage.ZIndex = order
	return stage
end

local function addLights(stage: Frame): { Frame }
	local lights = {}
	local all = table.clone(LIGHTS)
	for index = 1, WINDOWS do
		local side = if index % 2 == 0 then 1 else -1
		local color = WINDOW_COLORS[random:NextInteger(1, #WINDOW_COLORS)]
		local row = -0.43 + 0.09 * random:NextInteger(0, 4)
		table.insert(all, { side * random:NextNumber(0.24, 0.98), row, random:NextNumber(0.012, 0.05), random:NextNumber(0.015, 0.035), 0, color, 0.05, random:NextNumber(0.4, 1) })
	end
	for _, light in all do
		-- Many thin see-through layers, from big to small, look like one blurred light.
		local holder = place(stage, "Light", light[1], light[2], light[3], light[4], light[5], light[6])
		holder.BackgroundTransparency = 1
		holder:SetAttribute("Home", Vector2.new(light[1], light[2]))
		local layers = if light[7] > 0.3 then 18 elseif light[7] > 0.06 then 10 else 6
		for layer = 1, layers do
			local grow = light[7] * (layers - layer) / layers
			local piece = Instance.new("Frame")
			piece.AnchorPoint = Vector2.new(0.5, 0.5)
			piece.Position = UDim2.fromScale(0.5, 0.5)
			piece.Size = UDim2.fromScale(1 + grow / light[3], 1 + grow / light[4])
			piece.BackgroundColor3 = light[6]
			piece.BackgroundTransparency = 1 - 0.42 * light[8] / layers
			piece.BorderSizePixel = 0
			round(piece)
			piece.Parent = holder
		end
		table.insert(lights, holder)
	end
	return lights
end

-- Every piece is drawn a little bigger in the line's colour, and then again in ink on top. What is
-- left is one line around the whole gate.
local function addGate(stage: Frame)
	local group = Instance.new("CanvasGroup")
	group.Name = "Gate"
	group.AnchorPoint = Vector2.new(0.5, 0.5)
	group.Position = UDim2.fromScale(0.5, 0.5)
	group.Size = UDim2.fromScale(1.4, 1)
	group.BackgroundTransparency = 1
	group.GroupTransparency = 0.58
	group.Parent = stage
	for pass = 1, 2 do
		local more, color = if pass == 1 then 0.005 else 0, if pass == 1 then LINE else INK
		local sun = place(group, "Sun", 0, 0.02, 0.62 / 1.4 + more / 1.4, 0.62 + more, 0, color)
		sun.ZIndex = pass
		round(sun)
	end
	for pass = 1, 2 do
		local more, color = if pass == 1 then 0.006 else 0, if pass == 1 then LINE else INK
		for _, piece in GATE do
			place(group, "Piece", piece[1] / 1.4, piece[2], (piece[3] + more) / 1.4, piece[4] + more, piece[5], color).ZIndex = 2 + pass
		end
	end
end

local function addText(parent: Instance, name: string, y: number, height: number, thickness: number): TextLabel
	local label = Instance.new("TextLabel")
	label.Name = name
	label.AnchorPoint = Vector2.new(0.5, 0.5)
	label.Position = UDim2.fromScale(0.5, 0.5 + y)
	label.Size = UDim2.fromScale(1.6, height)
	label.BackgroundTransparency = 1
	label.TextScaled = true
	UiStyle.text(label, thickness)
	label.Parent = parent
	return label
end

local function tint(label: Instance, top: Color3, bottom: Color3)
	local gradient = Instance.new("UIGradient")
	gradient.Rotation = 90
	gradient.Color = ColorSequence.new(top, bottom)
	gradient.Parent = label
end

-- The game's name. Returns "DON'T" and then every letter of DROP, which are on their own so that
-- they can slip.
local function addTitle(stage: Frame): (Frame, { TextLabel })
	local title = place(stage, "Title", 0, -0.045, 0, 0, 0, WHITE)
	title.BackgroundTransparency = 1
	local scale = Instance.new("UIScale")
	scale.Parent = title
	local function addWord(text: string, y: number, order: number): TextLabel
		local label = Instance.new("TextLabel")
		label.Name = "Word"
		label.AnchorPoint = Vector2.new(0.5, 0.5)
		label.Position = UDim2.fromOffset(0, y * LETTER_PIXELS)
		label.BackgroundTransparency = 1
		label.Text = text
		label.TextSize = LETTER_PIXELS
		label.ZIndex = order
		UiStyle.text(label, 3.5)
		label.Parent = title
		return label
	end
	local letters: { TextLabel } = {}
	for index, text in { "DON'T", table.unpack(FALLING:split("")) } do
		local label = addWord(text, -0.42, 10 - index)
		if index > 1 then
			tint(label, RGB(255, 214, 92), RGB(255, 74, 104))
		end
		table.insert(letters, label)
	end
	local last = addWord("THE ANIME", 0.52, 10)

	-- Side by side, as wide as the font makes them.
	local function arrange()
		scale.Scale = math.max(stage.AbsoluteSize.Y, 1) * LETTER / LETTER_PIXELS
		local wides, whole = {}, 0
		for index, label in letters do
			local wide = TextService:GetTextSize(label.Text, LETTER_PIXELS, UiStyle.Font, Vector2.new(9999, 9999)).X
			wides[index] = wide + (if index == 1 then 0.26 else 0.04) * LETTER_PIXELS
			whole += wides[index]
		end
		local from = -whole / 2
		for index, label in letters do
			label.Size = UDim2.fromOffset(wides[index], LETTER_PIXELS * 1.1)
			label:SetAttribute("X", from + wides[index] / 2)
			from += wides[index]
		end
		last.Size = UDim2.fromOffset(whole * 1.2, LETTER_PIXELS * 1.1)
	end
	stage:GetPropertyChangedSignal("AbsoluteSize"):Connect(arrange)
	letters[1]:GetPropertyChangedSignal("TextBounds"):Connect(arrange) -- once the font has loaded
	arrange()
	return title, letters
end

local function addSparkle(stage: Frame, x: number, y: number, size: number): Frame
	local sparkle = place(stage, "Sparkle", x, y, size, size, 0, WHITE)
	sparkle.BackgroundTransparency = 1
	for _, turn in { 0, 90 } do
		local ray = place(sparkle, "Ray", 0, 0, if turn == 0 then 0.55 else 1, 0.02, turn, WHITE)
		fade(ray, 0, { { 0, 1 }, { 0.5, 0.2 }, { 1, 1 } })
	end
	local middle = place(sparkle, "Middle", 0, 0, 0.075, 0.075, 45, WHITE)
	middle.BackgroundTransparency = 0.2
	return sparkle
end

function TravelLook.create(parent: Instance): Look
	local group = Instance.new("CanvasGroup")
	group.Name = "Look"
	group.Size = UDim2.fromScale(1, 1)
	group.BackgroundColor3 = INK
	group.BorderSizePixel = 0
	group.GroupTransparency = 1
	group.Active = true -- nothing behind it can be tapped
	group.Parent = parent
	-- On its own frame: a gradient on the group would colour everything in it.
	local sky = place(group, "Sky", 0, 0, 1, 1, 0, WHITE)
	sky.ZIndex = 0
	local night = Instance.new("UIGradient")
	night.Rotation = 90
	night.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, RGB(18, 20, 44)),
		ColorSequenceKeypoint.new(0.45, RGB(20, 26, 66)),
		ColorSequenceKeypoint.new(1, RGB(4, 4, 12)),
	})
	night.Parent = sky

	local back = addStage(group, "Back", 1)
	local lights = addLights(back)
	local beam = place(back, "Beam", 0, -0.32, 0.075, 0.42, 0, RGB(255, 226, 214))
	fade(beam, 0, { { 0, 1 }, { 0.3, 0.62 }, { 0.5, 0.35 }, { 0.7, 0.62 }, { 1, 1 } })
	local ray = place(back, "Ray", -0.72, -0.3, 0.3, 1.1, -38, WHITE)
	fade(ray, 90, { { 0, 0.88 }, { 1, 1 } })
	addGate(back)

	local shade = Instance.new("Frame") -- darker towards the bottom, behind the words
	shade.Name = "Shade"
	shade.Size = UDim2.fromScale(1, 1)
	shade.BackgroundColor3 = Color3.new()
	shade.BorderSizePixel = 0
	shade.ZIndex = 2
	shade.Parent = group
	fade(shade, 90, { { 0, 0.55 }, { 0.3, 0.85 }, { 0.6, 0.7 }, { 1, 0.05 } })

	local front = addStage(group, "Front", 3)
	local embers: { Frame } = {}
	for _ = 1, EMBERS do
		local size = random:NextNumber(0.006, 0.014)
		local ember = place(front, "Ember", 0, 0, size, size, 45, RGB(255, 170, 140))
		ember:SetAttribute("X", random:NextNumber(-0.85, 0.85))
		ember:SetAttribute("Start", random:NextNumber())
		ember:SetAttribute("Speed", random:NextNumber(0.05, 0.12))
		table.insert(embers, ember)
	end
	local sparkles = { addSparkle(front, -0.62, 0.14, 0.3), addSparkle(front, 0.6, -0.2, 0.3), addSparkle(front, 0.47, 0.24, 0.3) }
	local title, letters = addTitle(front)
	local logo = Instance.new("ImageLabel")
	logo.Name = "Logo"
	logo.AnchorPoint = Vector2.new(0.5, 0.5)
	logo.BackgroundTransparency = 1
	logo.Image = LOGO
	logo.ZIndex = 11
	logo.Parent = front
	if LOGO ~= "" then
		task.spawn(function() -- now, so that it is there on the first trip
			ContentProvider:PreloadAsync({ logo })
		end)
	end
	addText(front, "Teleporting", 0.285, 0.036, 2).Text = "Teleporting to..."
	local goal = addText(front, "Goal", 0.35, 0.08, 3)
	tint(goal, RGB(120, 214, 255), RGB(48, 128, 255))
	local where = addText(front, "Place", 0.415, 0.042, 2)
	tint(where, RGB(255, 214, 92), RGB(255, 142, 52))

	local corner = Instance.new("Frame")
	corner.Name = "Rings"
	corner.AnchorPoint = Vector2.new(0.5, 0.5)
	corner.SizeConstraint = Enum.SizeConstraint.RelativeYY
	corner.Position = UDim2.fromScale(0.92, 0.88)
	corner.Size = UDim2.fromScale(1, 1)
	corner.BackgroundTransparency = 1
	corner.ZIndex = 3
	corner.Parent = group
	local rings: { { any } } = {}
	for _, ring in RINGS do
		local circle = place(corner, "Ring", 0, 0, ring[1], ring[1], 0, WHITE)
		circle.BackgroundTransparency = 1
		round(circle)
		local line = Instance.new("UIStroke")
		line.Color = WHITE
		line.Parent = circle
		local function fit()
			line.Thickness = math.max(corner.AbsoluteSize.Y * ring[2], 1)
		end
		corner:GetPropertyChangedSignal("AbsoluteSize"):Connect(fit)
		fit()
		fade(line, 0, { { 0, 0 }, { ring[3], 0 }, { math.min(ring[3] + 0.12, 0.99), 1 }, { 1, 1 } })
		table.insert(rings, { circle, ring[4] })
	end

	local look = {} :: any
	look.Group = group

	function look.SetGoal(newGoal: string, newPlace: string)
		goal.Text, where.Text = newGoal, newPlace
	end

	-- With the same time it looks the same, so it can stand still for reduced motion.
	function look.Animate(time: number)
		for index, light in lights do
			local home = light:GetAttribute("Home") :: Vector2
			light.Position = UDim2.fromScale(0.5 + home.X + math.sin(time * 0.35 + index) * 0.02, 0.5 + home.Y + math.cos(time * 0.27 + index * 2) * 0.012)
		end
		-- It breathes, very slightly.
		local logoHeight = LOGO_HEIGHT * (1 + math.sin(time * 1.5) * 0.012)
		logo.Position = UDim2.fromScale(0.5, 0.41 + math.sin(time * 0.9) * 0.005)
		logo.Size = UDim2.fromScale(logoHeight * LOGO_SHAPE, logoHeight)
		title.Visible = not logo.IsLoaded
		for index, label in letters do
			-- DROP hangs lower and more crooked with every letter, and sways.
			local loose = index - 1
			local sway = math.sin(time * 2.6 - loose * 0.7) * loose
			label.Position = UDim2.fromOffset(label:GetAttribute("X") :: number, LETTER_PIXELS * (loose * 0.028 + sway * 0.008 - 0.42))
			label.Rotation = loose * 2.6 + sway * 0.9
		end
		for index, sparkle in sparkles do
			local size = 0.34 - index * 0.06 + math.sin(time * 1.9 + index * 1.6) * 0.045
			sparkle.Size = UDim2.fromScale(size, size)
		end
		for _, ember in embers do
			local way = ((ember:GetAttribute("Start") :: number) + time * (ember:GetAttribute("Speed") :: number)) % 1
			ember.Position = UDim2.fromScale(0.5 + (ember:GetAttribute("X") :: number) + math.sin(way * 7) * 0.03, 1.05 - way * 1.1)
			ember.BackgroundTransparency = 0.35 + math.abs(way - 0.5) * 1.2
		end
		for _, ring in rings do
			ring[1].Rotation = time * ring[2] * 360 % 360
		end
	end
	look.Animate(0)
	return look
end

return TravelLook
