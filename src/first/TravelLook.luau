--!strict
-- The loading screen, for joining and for portal trips: a dark city at night, out of focus, a shrine
-- gate drawn in thin lines, the game's logo, where the player is going, a tip and a turning ring.
-- SenzTenBoi asked for it. Everything here is our own.
--
-- BootScreen shows it when someone joins, and Client/TravelScreen decides everything else. Sizes
-- and places are shares of the screen's height, so it fits every screen. It is in ReplicatedFirst,
-- so it can't use Shared/UiStyle, which arrives later.

local ContentProvider = game:GetService("ContentProvider")
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Tips = require(script.Parent:WaitForChild("Tips"))

local FONT = Enum.Font.FredokaOne -- the same as UiStyle.Font
local OUTLINE = Color3.fromRGB(20, 14, 38) -- the same as UiStyle.Colors.Outline
local TIP_TIME = 6 -- seconds until the next tip
local TIP_FADE = 0.3
local LOGO_FADE = 0.3 -- seconds in which the logo appears, if it wasn't loaded yet

local RGB = Color3.fromRGB
local WHITE = Color3.new(1, 1, 1)
local INK = RGB(9, 10, 20)
local LINE = RGB(158, 164, 200)
local LOGO = "rbxassetid://102888773609041" -- SenzTenBoi's logo
local LOGO_SHAPE = 1024 / 528 -- width by height
local LOGO_HEIGHT = 0.62

-- Blurred lights: x and y from the middle, width, height, colour, how far the blur reaches, and how
-- bright it is.
local LIGHTS: { { any } } = {
	{ 0, 0.12, 1.7, 0.06, RGB(222, 160, 112), 0.55, 0.62 }, -- the glow over the city
	{ 0, -0.1, 0.7, 0.14, RGB(108, 126, 190), 0.45, 0.62 }, -- behind the logo
	{ -0.74, -0.38, 0.2, 0.03, RGB(236, 164, 102), 0.14, 0.75 },
	{ 0.68, -0.4, 0.3, 0.03, RGB(112, 146, 200), 0.16, 0.75 },
	{ -0.86, -0.02, 0.05, 0.12, RGB(108, 142, 200), 0.2, 0.75 },
	{ 0.86, -0.1, 0.1, 0.05, RGB(232, 178, 120), 0.18, 0.7 },
	{ -0.58, 0.2, 0.2, 0.02, RGB(234, 172, 114), 0.14, 0.7 },
	{ 0.66, 0.2, 0.18, 0.02, RGB(116, 146, 196), 0.15, 0.7 },
}
-- Tall buildings far away: x, width and top. Their lit windows are small blurred lights.
local TOWERS: { { number } } = {
	{ -0.98, 0.17, -0.2 }, { -0.79, 0.14, -0.33 }, { -0.62, 0.17, -0.12 }, { -0.44, 0.13, -0.26 }, { -0.25, 0.15, -0.04 },
	{ 0.25, 0.15, -0.08 }, { 0.43, 0.13, -0.3 }, { 0.6, 0.17, -0.14 }, { 0.79, 0.14, -0.36 }, { 0.97, 0.17, -0.18 },
}
local TOWER = RGB(10, 11, 22)
local FLOOR, COLUMN = 0.062, 0.042 -- from one window to the next
local LIT = 0.5 -- share of the windows. The others are dark.
local WINDOW_COLORS = { RGB(255, 190, 120), RGB(255, 208, 150), RGB(246, 172, 108), RGB(255, 226, 190), RGB(142, 174, 224) }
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

export type Screen = {
	IsBooting: boolean, -- until the player has joined and the town is there
	-- Fades in, in this many seconds. label is the small line above goal, and place the one below.
	Show: (label: string, goal: string, place: string, duration: number) -> (),
	-- Fades away. Waits until it is gone.
	Hide: (duration: number) -> (),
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

-- Many thin see-through layers, from big to small, look like one blurred shape.
local function addBlurred(parent: Instance, x: number, y: number, wide: number, high: number, color: Color3, blur: number, strength: number, isRound: boolean)
	local layers = if blur > 0.3 then 20 elseif blur > 0.06 then 12 else 6
	for layer = 1, layers do
		local grow = blur * (layers - layer) / layers
		local piece = place(parent, "Light", x, y, wide + grow, high + grow, 0, color)
		piece.BackgroundTransparency = 1 - strength / layers
		if isRound then
			round(piece)
		end
	end
end

-- About 1,350 pieces, so it stands still. Moving it would mean placing them all again every frame.
local function addCity(stage: Frame)
	local city = place(stage, "City", 0, 0, 1, 1, 0, WHITE)
	city.BackgroundTransparency = 1
	for _, light in LIGHTS do
		addBlurred(city, light[1], light[2], light[3], light[4], light[5], light[6], 0.42 * light[7], true)
	end
	for _, tower in TOWERS do
		local x, wide, top = tower[1], tower[2], tower[3]
		addBlurred(city, x, (top + 0.6) / 2, wide - 0.05, 0.6 - top, TOWER, 0.14, 0.62, false)
		local columns = math.floor((wide - 0.03) / COLUMN)
		for floor = 1, 7 do
			for column = 1, columns do
				if random:NextNumber() < LIT then
					local color = WINDOW_COLORS[random:NextInteger(1, #WINDOW_COLORS)]
					addBlurred(city, x + (column - (columns + 1) / 2) * COLUMN, top + floor * FLOOR, 0.013, 0.02, color, 0.045, random:NextNumber(0.16, 0.6), true)
				end
			end
		end
	end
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
	label.Font = FONT
	label.TextColor3 = WHITE
	local outline = Instance.new("UIStroke")
	outline.LineJoinMode = Enum.LineJoinMode.Round
	outline.Color = OUTLINE
	outline.Thickness = thickness * 0.7
	outline.Parent = label
	label.Parent = parent
	return label
end

local function tint(label: Instance, top: Color3, bottom: Color3)
	local gradient = Instance.new("UIGradient")
	gradient.Rotation = 90
	gradient.Color = ColorSequence.new(top, bottom)
	gradient.Parent = label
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

-- Roblox only loads a picture fully once it is on the screen, and never one with a transparency of 1.
-- This keeps a dot of the logo there that nobody can see, so the logo is ready for every trip.
local function keepLogo(playerGui: Instance)
	local gui = Instance.new("ScreenGui")
	gui.Name = "TravelLogo"
	gui.ResetOnSpawn = false
	local dot = Instance.new("ImageLabel")
	dot.BackgroundTransparency = 1
	dot.ImageTransparency = 0.99
	dot.Size = UDim2.fromOffset(2, 2)
	dot.Image = LOGO
	dot.Parent = gui
	gui.Parent = playerGui
end

local function create(): Screen
	local gui = Instance.new("ScreenGui")
	gui.Name = "TravelScreen"
	gui.DisplayOrder = 1000
	gui.IgnoreGuiInset = true
	gui.ScreenInsets = Enum.ScreenInsets.None
	gui.ResetOnSpawn = false
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	gui.Enabled = false

	local group = Instance.new("CanvasGroup")
	group.Name = "Look"
	group.Size = UDim2.fromScale(1, 1)
	group.BackgroundColor3 = INK
	group.BorderSizePixel = 0
	group.GroupTransparency = 1
	group.Active = true -- nothing behind it can be tapped
	group.Parent = gui
	-- On its own frame: a gradient on the group would colour everything in it.
	local sky = place(group, "Sky", 0, 0, 1, 1, 0, WHITE)
	sky.ZIndex = 0
	local night = Instance.new("UIGradient")
	night.Rotation = 90
	night.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, RGB(18, 21, 40)),
		ColorSequenceKeypoint.new(0.45, RGB(32, 38, 68)),
		ColorSequenceKeypoint.new(1, RGB(8, 8, 16)),
	})
	night.Parent = sky

	local back = addStage(group, "Back", 1)
	addCity(back)
	local beam = place(back, "Beam", 0, -0.32, 0.075, 0.42, 0, RGB(255, 226, 214))
	fade(beam, 0, { { 0, 1 }, { 0.3, 0.8 }, { 0.5, 0.62 }, { 0.7, 0.8 }, { 1, 1 } })
	addGate(back)

	local shade = Instance.new("Frame") -- darker towards the bottom, behind the words
	shade.Name = "Shade"
	shade.Size = UDim2.fromScale(1, 1)
	shade.BackgroundColor3 = Color3.new()
	shade.BorderSizePixel = 0
	shade.ZIndex = 2
	shade.Parent = group
	fade(shade, 90, { { 0, 0.6 }, { 0.3, 0.92 }, { 0.6, 0.78 }, { 0.85, 0.3 }, { 1, 0.05 } })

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
	local logo = Instance.new("ImageLabel")
	logo.Name = "Logo"
	logo.AnchorPoint = Vector2.new(0.5, 0.5)
	logo.BackgroundTransparency = 1
	logo.Image = LOGO
	logo.ZIndex = 11
	logo.Parent = front
	local small = addText(front, "Label", 0.245, 0.036, 2)
	local goal = addText(front, "Goal", 0.308, 0.08, 3)
	tint(goal, RGB(120, 214, 255), RGB(48, 128, 255))
	local where = addText(front, "Place", 0.373, 0.042, 2)
	tint(where, RGB(255, 214, 92), RGB(255, 142, 52))

	-- The tips bar, over the whole width. It ends above the line that iPhones draw at the bottom.
	local bar = place(group, "Tips", 0, 0.443, 1, 0.062, 0, INK)
	bar.ZIndex = 3
	fade(bar, 0, { { 0, 0.85 }, { 0.2, 0.3 }, { 0.8, 0.3 }, { 1, 0.85 } })
	for _, edge in { -0.5, 0.5 } do
		local line = place(bar, "Line", 0, edge, 1, 0.03, 0, LINE)
		fade(line, 0, { { 0, 1 }, { 0.3, 0.5 }, { 0.7, 0.5 }, { 1, 1 } })
	end
	local tipGroup = Instance.new("CanvasGroup")
	tipGroup.Name = "Words"
	tipGroup.Size = UDim2.fromScale(1, 1)
	tipGroup.BackgroundTransparency = 1
	tipGroup.Parent = bar
	local tip = addText(tipGroup, "Tip", 0, 0.6, 2)
	tip.Size = UDim2.fromScale(0.94, 0.6)
	tip.RichText = true

	local corner = Instance.new("Frame")
	corner.Name = "Rings"
	corner.AnchorPoint = Vector2.new(0.5, 0.5)
	corner.SizeConstraint = Enum.SizeConstraint.RelativeYY
	corner.Position = UDim2.fromScale(0.92, 0.79)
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

	local order = table.clone(Tips)
	Random.new():Shuffle(order)
	local tipIndex, tipAge = 0, 0
	local function nextTip()
		tipIndex = tipIndex % #order + 1
		tipAge = 0
		tip.Text = `<font color="#ffd05c">TIP:</font>  {order[tipIndex]}`
	end

	-- With the same time it looks the same, so it can stand still for reduced motion.
	local function animate(time: number)
		-- It breathes, very slightly.
		local logoHeight = LOGO_HEIGHT * (1 + math.sin(time * 1.5) * 0.012)
		logo.Position = UDim2.fromScale(0.5, 0.385 + math.sin(time * 0.9) * 0.005)
		logo.Size = UDim2.fromScale(logoHeight * LOGO_SHAPE, logoHeight)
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

	local logoShown = 0 -- 0 to 1. It stays at 1 once the logo has loaded.
	local function step(delta: number, time: number)
		animate(if GuiService.ReducedMotionEnabled then 0 else time)
		if logo.IsLoaded then
			logoShown = math.min(logoShown + delta / LOGO_FADE, 1)
		end
		logo.ImageTransparency = 0.99 * (1 - logoShown)
		tipAge += delta
		if tipAge > TIP_TIME then
			nextTip()
		end
		tipGroup.GroupTransparency = 1 - math.clamp(math.min(tipAge, TIP_TIME - tipAge) / TIP_FADE, 0, 1)
	end

	local moving: RBXScriptConnection? = nil
	local shows = 0
	local screen = { IsBooting = true } :: Screen

	function screen.Show(label: string, goalText: string, placeText: string, duration: number)
		shows += 1
		small.Text, goal.Text, where.Text = label, goalText, placeText
		nextTip()
		tipAge = TIP_FADE -- the first one is there at once
		if not moving then
			local start = os.clock()
			step(0, 0)
			moving = RunService.RenderStepped:Connect(function(delta)
				step(delta, os.clock() - start)
			end)
		end
		gui.Enabled = true
		if duration > 0 then
			TweenService:Create(group, TweenInfo.new(duration, Enum.EasingStyle.Linear), { GroupTransparency = 0 }):Play()
		else
			group.GroupTransparency = 0
		end
	end

	function screen.Hide(duration: number)
		local show = shows
		local tween = TweenService:Create(group, TweenInfo.new(duration, Enum.EasingStyle.Linear), { GroupTransparency = 1 })
		tween:Play()
		tween.Completed:Wait()
		if show == shows then -- unless it was needed again meanwhile
			gui.Enabled = false
			if moving then
				moving:Disconnect()
				moving = nil
			end
		end
	end

	local playerGui = Players.LocalPlayer:WaitForChild("PlayerGui")
	gui.Parent = playerGui
	keepLogo(playerGui)
	task.spawn(function()
		ContentProvider:PreloadAsync({ LOGO }) -- before everything else that loads when someone joins
	end)
	return screen
end

local made: Screen? = nil

-- There is only one, so the screen for joining and the one for trips are the same.
function TravelLook.getScreen(): Screen
	local screen = made or create()
	made = screen
	return screen
end

return TravelLook
