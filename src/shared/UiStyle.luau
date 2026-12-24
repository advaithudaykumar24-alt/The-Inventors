--!strict
-- The game's anime look: almost black panels with a glowing gold rim, buttons that are lit from
-- above with a bright rim in their own colour, comic dots, and round letters. Buttons squash when
-- they are pressed.
-- Use this for every screen and sign, so the whole game matches.

local TweenService = game:GetService("TweenService")

local UiStyle = {}

UiStyle.Font = Enum.Font.FredokaOne -- TravelLook has it too

UiStyle.Colors = {
	Outline = Color3.fromRGB(14, 10, 12), -- ink
	White = Color3.fromRGB(255, 255, 255),
	Soft = Color3.fromRGB(208, 198, 184), -- less important text
	Panel = Color3.fromRGB(26, 20, 20), -- menus and bars
	Dark = Color3.fromRGB(52, 42, 40), -- rows, empty slots and bar tracks
	Accent = Color3.fromRGB(255, 160, 48), -- gold: rims, titles, and what is chosen
	Purple = Color3.fromRGB(126, 82, 240),
	Blue = Color3.fromRGB(46, 140, 255), -- buttons
	Green = Color3.fromRGB(40, 196, 108), -- good, ready, affordable
	Yellow = Color3.fromRGB(255, 208, 64), -- Yen
	Orange = Color3.fromRGB(255, 134, 46),
	Red = Color3.fromRGB(240, 60, 82), -- failure and running out of time
	Grey = Color3.fromRGB(112, 104, 104), -- can't be used right now
}

local PANEL_RADIUS = 20 -- boxes made with at least this are panels
local PANEL_CORNER, BUTTON_CORNER = 16, 10 -- pixels, the most each gets
local RIM = Color3.fromRGB(255, 190, 92) -- of panels
local DIM_RIM = Color3.fromRGB(112, 86, 60) -- of dark boxes, such as rows

local function addShadow(name: string, color: Color3, transparency: number, offset: number): UIShadow
	local shadow = Instance.new("UIShadow")
	shadow.Name = name
	shadow.Color = color
	shadow.Transparency = transparency
	shadow.BlurRadius = UDim.new(0, 0) -- inked shadows have hard edges
	shadow.Offset = UDim2.fromOffset(0, offset)
	return shadow
end

local function getScale(item: GuiObject): UIScale
	local found = item:FindFirstChild("PopScale")
	if found and found:IsA("UIScale") then
		return found
	end
	local scale = Instance.new("UIScale")
	scale.Name = "PopScale"
	scale.Parent = item
	return scale
end

local function bounceTo(item: GuiObject, size: number, duration: number)
	TweenService:Create(getScale(item), TweenInfo.new(duration, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = size }):Play()
end

-- Buttons grow under the mouse and squash when pressed.
local function makeSquashy(button: GuiButton)
	local function rest()
		bounceTo(button, 1, 0.3)
	end
	local function grow()
		-- In a list, growing would push the other buttons around.
		local parent = button.Parent
		if button.Active and not (parent and parent:FindFirstChildWhichIsA("UIGridStyleLayout")) then
			bounceTo(button, 1.05, 0.2)
		end
	end
	button.MouseEnter:Connect(grow)
	button.SelectionGained:Connect(grow)
	button.MouseLeave:Connect(rest)
	button.SelectionLost:Connect(rest)
	button.MouseButton1Down:Connect(function()
		bounceTo(button, 0.92, 0.08)
	end)
	button.MouseButton1Up:Connect(rest)
end

-- White round letters with an ink outline and a small shadow.
function UiStyle.text(item: TextLabel | TextButton, thickness: number?)
	item.Font = UiStyle.Font
	item.TextColor3 = UiStyle.Colors.White

	local wide = (thickness or 2.5) * 0.75
	local outline = Instance.new("UIStroke")
	outline.Name = "TextOutline"
	outline.ApplyStrokeMode = Enum.ApplyStrokeMode.Contextual
	outline.LineJoinMode = Enum.LineJoinMode.Round
	outline.Color = UiStyle.Colors.Outline
	outline.Thickness = wide
	outline.Parent = item

	local shadow = addShadow("TextShadow", UiStyle.Colors.Outline, 0.2, wide * 0.9)
	shadow.Mode = Enum.ApplyShadowMode.Text
	shadow.Parent = item
end

-- The rim that belongs to a colour: brighter than the box itself.
function UiStyle.getRim(color: Color3): Color3
	local _, _, value = color:ToHSV()
	return if value < 0.35 then DIM_RIM else color:Lerp(UiStyle.Colors.White, 0.42)
end

-- A box that is lit from above, with a rim. Big panels (a radius of 20 or more) are see-through
-- black with a glowing gold rim. Change the colour later with BackgroundColor3, and the rim follows,
-- unless the box has the attribute OwnRim.
function UiStyle.box(item: GuiObject, color: Color3, radius: number?, thickness: number?)
	local isPanel = (radius or 16) >= PANEL_RADIUS
	item.BackgroundColor3 = color
	item.BackgroundTransparency = if isPanel then 0.06 else 0
	item.BorderSizePixel = 0

	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, math.min(radius or 16, if isPanel then PANEL_CORNER else BUTTON_CORNER))
	corner.Parent = item

	local border = Instance.new("UIStroke")
	border.Name = "Border"
	border.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	border.LineJoinMode = Enum.LineJoinMode.Round
	border.Thickness = (thickness or 4) * 0.6
	border.Parent = item
	local metal = Instance.new("UIGradient") -- the rim shines in one corner
	metal.Rotation = 60
	metal.Color = ColorSequence.new(Color3.new(1, 1, 1), if isPanel then Color3.fromRGB(120, 92, 80) else Color3.fromRGB(176, 176, 176))
	metal.Parent = border

	-- A thin line of ink around the rim.
	local edge = addShadow("Edge", UiStyle.Colors.Outline, 0.15, 0)
	edge.Spread = UDim2.fromOffset(border.Thickness + 1.5, border.Thickness + 1.5)
	edge.ZIndex = -1
	edge.Parent = item
	if isPanel then
		local glow = addShadow("Glow", UiStyle.Colors.Accent, 0.45, 0)
		glow.BlurRadius = UDim.new(0, 22)
		glow.Spread = UDim2.fromOffset(4, 4)
		glow.ZIndex = -2
		glow.Parent = item
	end

	local shine = Instance.new("UIGradient")
	shine.Name = "Shine"
	shine.Rotation = 90
	if item:IsA("TextLabel") or item:IsA("TextButton") then
		-- A gradient colours the letters too, so it only starts below the middle.
		shine.Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, Color3.new(1, 1, 1)),
			ColorSequenceKeypoint.new(0.6, Color3.new(1, 1, 1)),
			ColorSequenceKeypoint.new(1, Color3.fromRGB(150, 150, 158)),
		})
	else
		shine.Color = ColorSequence.new(Color3.new(1, 1, 1), if isPanel then Color3.fromRGB(120, 110, 110) else Color3.fromRGB(142, 142, 150))
	end
	shine.Parent = item

	local function updateRim()
		if not item:GetAttribute("OwnRim") then
			border.Color = if isPanel then RIM else UiStyle.getRim(item.BackgroundColor3)
		end
	end
	item:GetPropertyChangedSignal("BackgroundColor3"):Connect(updateRim)
	updateRim()

	if item:IsA("GuiButton") then
		makeSquashy(item)
	end
end

-- Makes a box as round as it can be: a pill, or a circle if it is square.
function UiStyle.round(item: GuiObject)
	local corner = item:FindFirstChildOfClass("UICorner")
	if corner then
		corner.CornerRadius = UDim.new(0.5, 0)
	end
end

local DOTS = string.rep(string.rep("● ", 30) .. "\n" .. string.rep(" ●", 30) .. "\n", 20)

-- Comic dots over a box, strong in the top left corner and gone in the other. Add them before
-- anything that should be on top.
function UiStyle.dots(item: GuiObject, color: Color3, transparency: number?): TextLabel
	local dots = Instance.new("TextLabel")
	dots.Name = "Dots"
	dots.Position = UDim2.fromOffset(4, 3)
	dots.Size = UDim2.new(1, -8, 1, -6)
	dots.BackgroundTransparency = 1
	dots.ClipsDescendants = true
	dots.Font = Enum.Font.Code
	dots.TextSize = 9
	dots.LineHeight = 0.62
	dots.TextXAlignment = Enum.TextXAlignment.Left
	dots.TextYAlignment = Enum.TextYAlignment.Top
	dots.TextColor3 = color
	dots.Text = DOTS
	local fade = Instance.new("UIGradient")
	fade.Rotation = 55
	fade.Transparency = NumberSequence.new(transparency or 0.25, 1)
	fade.Parent = dots
	dots.Parent = item
	return dots
end

-- A gold ribbon with a star and a title on it, that sticks out of the top left corner of a panel.
-- Returns the text.
function UiStyle.ribbon(panel: GuiObject, title: string, width: number): TextLabel
	local HEIGHT, POINT = 42, 30 -- POINT is the side of the squares that make the pointed ends
	local Light, Deep = Color3.fromRGB(255, 214, 98), Color3.fromRGB(238, 112, 30)
	local ribbon = Instance.new("Frame")
	ribbon.Name = "Ribbon"
	ribbon.Position = UDim2.fromOffset(2, -12)
	ribbon.Size = UDim2.fromOffset(width, HEIGHT)
	ribbon.BackgroundTransparency = 1
	ribbon.ZIndex = 5
	ribbon.Parent = panel

	-- First everything in ink and a little bigger, then the same in gold.
	for layer, grow in { 3, 0 } do
		local color = if layer == 1 then UiStyle.Colors.Outline else UiStyle.Colors.White
		local function addShape(name: string, middle: UDim2, size: Vector2, turn: number, from: Color3, to: Color3)
			local shape = Instance.new("Frame")
			shape.Name = name
			shape.AnchorPoint = Vector2.new(0.5, 0.5)
			shape.Position = middle
			shape.Size = UDim2.fromOffset(size.X + grow * 2, size.Y + grow * 2)
			shape.Rotation = turn
			shape.BackgroundColor3 = color
			shape.BorderSizePixel = 0
			shape.ZIndex = layer
			if layer == 1 then
				local glow = addShadow("Glow", UiStyle.Colors.Accent, 0.4, 0)
				glow.BlurRadius = UDim.new(0, 14)
				glow.ZIndex = -1
				glow.Parent = shape
			else
				local gold = Instance.new("UIGradient")
				gold.Rotation = -turn
				gold.Color = ColorSequence.new(from, to)
				gold.Parent = shape
			end
			shape.Parent = ribbon
		end
		addShape("Tail", UDim2.new(0, 8, 0.5, 0), Vector2.new(POINT, POINT), 45, Light, Light)
		addShape("Tip", UDim2.new(1, -POINT / 2, 0.5, 0), Vector2.new(POINT, POINT), 45, Deep, Deep)
		addShape("Band", UDim2.new(0.5, -3, 0.5, 0), Vector2.new(width - 24, HEIGHT), 0, Light, Deep)
	end
	local band = ribbon:FindFirstChild("Band")
	for _, shape in ribbon:GetChildren() do
		if shape:IsA("Frame") and shape.Name == "Band" and shape.ZIndex == 2 then
			band = shape
		end
	end
	UiStyle.dots(band :: Frame, Color3.fromRGB(150, 62, 12), 0.45)

	-- A star with four points: two thin diamonds.
	for _, size in { Vector2.new(5, 26), Vector2.new(20, 5) } do
		for part, scale in { 1, 0.6 } do
			local ray = Instance.new("Frame")
			ray.Name = "Star"
			ray.AnchorPoint = Vector2.new(0.5, 0.5)
			ray.Position = UDim2.new(0, 11, 0.5, 0)
			ray.Size = UDim2.fromOffset(size.X * (if part == 1 then 1 else 1.5), size.Y * scale)
			ray.BackgroundColor3 = UiStyle.Colors.Outline
			ray.BorderSizePixel = 0
			ray.ZIndex = 3
			local tip = Instance.new("UICorner")
			tip.CornerRadius = UDim.new(0.5, 0)
			tip.Parent = ray
			ray.Parent = ribbon
		end
	end

	local label = Instance.new("TextLabel")
	label.Name = "Title"
	label.Position = UDim2.fromOffset(28, 5)
	label.Size = UDim2.new(1, -62, 1, -10)
	label.BackgroundTransparency = 1
	label.TextScaled = true
	label.TextXAlignment = Enum.TextXAlignment.Left
	label.ZIndex = 4
	UiStyle.text(label, 3)
	label.Text = title
	label.Parent = ribbon
	return label
end

-- A quick bounce, for when something changes.
function UiStyle.pop(item: GuiObject)
	getScale(item).Scale = 1.2
	bounceTo(item, 1, 0.35)
end

return UiStyle
