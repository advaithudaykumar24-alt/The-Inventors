--!strict
-- The game's anime look: almost black panels with a thin glowing rim, a ribbon with a star for the
-- title, buttons that are lit from above with a bright rim in their own colour, and round letters.
-- Every menu has its own colours, from Themes. Buttons squash when they are pressed.
-- Use this for every screen and sign, so the whole game matches.

local TextService = game:GetService("TextService")
local TweenService = game:GetService("TweenService")

local UiStyle = {}

UiStyle.Font = Enum.Font.FredokaOne -- TravelLook has it too

UiStyle.Colors = {
	Outline = Color3.fromRGB(14, 10, 12), -- ink
	White = Color3.fromRGB(255, 255, 255),
	Soft = Color3.fromRGB(196, 198, 210), -- less important text
	Panel = Color3.fromRGB(17, 16, 20), -- menus and bars
	Dark = Color3.fromRGB(33, 32, 39), -- rows, empty slots and bar tracks
	Accent = Color3.fromRGB(255, 160, 48), -- gold: rims, titles, and what is chosen
	Purple = Color3.fromRGB(126, 82, 240),
	Blue = Color3.fromRGB(56, 108, 240), -- buttons
	Green = Color3.fromRGB(112, 200, 48), -- good, ready, affordable
	Yellow = Color3.fromRGB(255, 208, 64), -- Yen
	Orange = Color3.fromRGB(255, 134, 46),
	Red = Color3.fromRGB(226, 54, 52), -- failure and running out of time
	Grey = Color3.fromRGB(110, 114, 142), -- can't be used right now
}

-- Two colours that blend, for a menu and the button that opens it.
UiStyle.Themes = {
	Gold = { Color3.fromRGB(255, 150, 45), Color3.fromRGB(255, 208, 70) },
	Yellow = { Color3.fromRGB(255, 236, 110), Color3.fromRGB(255, 214, 60) },
	Green = { Color3.fromRGB(120, 235, 70), Color3.fromRGB(90, 225, 110) },
	Teal = { Color3.fromRGB(110, 245, 180), Color3.fromRGB(80, 150, 245) },
	Blue = { Color3.fromRGB(60, 90, 250), Color3.fromRGB(80, 180, 255) },
	Violet = { Color3.fromRGB(80, 110, 255), Color3.fromRGB(180, 80, 255) },
	Pink = { Color3.fromRGB(255, 90, 130), Color3.fromRGB(230, 80, 235) },
	Sunset = { Color3.fromRGB(190, 90, 255), Color3.fromRGB(255, 180, 70) },
	Red = { Color3.fromRGB(255, 100, 60), Color3.fromRGB(255, 70, 70) },
}
export type Theme = { Color3 }

local PANEL_RADIUS = 20 -- boxes made with at least this are panels
local PANEL_CORNER, BUTTON_CORNER = 16, 10 -- pixels, the most each gets
local RIM = Color3.fromRGB(255, 190, 92) -- of panels, until something gives them a theme
local DIM_RIM = Color3.fromRGB(74, 74, 86) -- of dark boxes, such as rows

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
	item.BackgroundTransparency = if isPanel then 0.08 else 0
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
		-- A gradient colours the letters too, so most of it is below the middle.
		shine.Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, Color3.new(1, 1, 1)),
			ColorSequenceKeypoint.new(0.4, Color3.fromRGB(246, 246, 248)),
			ColorSequenceKeypoint.new(1, Color3.fromRGB(136, 136, 144)),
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

-- Roblox's own icons are a font: a word like "star" becomes a star. It isn't an official feature, so
-- if it is ever gone, icons show a Japanese sign instead.
local ICONS = Font.new("rbxasset://LuaPackages/Packages/_Index/BuilderIcons/BuilderIcons/BuilderIcons.json", Enum.FontWeight.Bold)
local hasIcons: boolean? = nil
local function checkIcons(): boolean
	if hasIcons == nil then
		local ok, size = pcall(function()
			local params = Instance.new("GetTextBoundsParams")
			params.Text, params.Font, params.Size, params.Width = "music-note", ICONS, 40, 1000
			return TextService:GetTextBoundsAsync(params)
		end)
		hasIcons = ok and size.X < 60 -- as letters it would be much wider
	end
	return hasIcons == true
end

-- A flat icon in two colours. sign is a Japanese letter, for when there are no icons.
function UiStyle.icon(parent: Instance, icon: string, sign: string, size: number, theme: Theme): TextLabel
	local label = Instance.new("TextLabel")
	label.Name = "Sign"
	label.Size = UDim2.fromOffset(size, size)
	label.BackgroundTransparency = 1
	label.TextColor3 = UiStyle.Colors.White
	label.TextSize = size
	label.ZIndex = 2
	label.Text = ""
	local blend = Instance.new("UIGradient")
	blend.Rotation = 45
	-- A band of light across the middle.
	local middle = theme[1]:Lerp(theme[2], 0.5)
	blend.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, theme[1]),
		ColorSequenceKeypoint.new(0.44, middle),
		ColorSequenceKeypoint.new(0.45, middle:Lerp(UiStyle.Colors.White, 0.3)),
		ColorSequenceKeypoint.new(0.56, middle:Lerp(UiStyle.Colors.White, 0.3)),
		ColorSequenceKeypoint.new(0.57, middle),
		ColorSequenceKeypoint.new(1, theme[2]),
	})
	blend.Parent = label
	local outline = Instance.new("UIStroke")
	outline.Color = theme[1]:Lerp(UiStyle.Colors.Outline, 0.85)
	outline.Thickness = 2
	outline.Parent = label
	label.Parent = parent
	task.spawn(function()
		if checkIcons() then
			label.FontFace = ICONS
			label.Text = icon
		else
			label.Font = Enum.Font.GothamBold
			label.Text = sign
		end
	end)
	return label
end

export type Ribbon = {
	Title: TextLabel,
	setTheme: (theme: Theme) -> (),
	shine: (time: number) -> (), -- call it often, and light drifts over the ribbon
}

-- One curve of a spike: flat at the tip, and steep at the other end.
local function addCurve(parent: Instance, tip: Vector2, base: Vector2, color: Color3, thickness: number): Path2D
	local curve = Instance.new("Path2D")
	curve.Color3 = color
	curve.Thickness = thickness
	local across, down = base.X - tip.X, base.Y - tip.Y
	curve:SetControlPoints({
		Path2DControlPoint.new(UDim2.fromOffset(tip.X, tip.Y), UDim2.new(), UDim2.fromOffset(across * 0.5, 0)),
		Path2DControlPoint.new(UDim2.fromOffset(base.X, base.Y), UDim2.fromOffset(-across * 0.16, -down * 0.62), UDim2.new()),
	})
	curve.Parent = parent
	return curve
end

-- A spike with hollow sides, between a tip and a line from one corner to the other. Roblox can't
-- fill a curved shape, so it is many curves beside each other. Returns them, to colour them.
local function addSpike(parent: Instance, tip: Vector2, from: Vector2, to: Vector2, color: Color3): { Path2D }
	local curves = {}
	local count = math.ceil((to - from).Magnitude / 2) + 1
	for index = 0, count do
		table.insert(curves, addCurve(parent, tip, from:Lerp(to, index / count), color, 2.6))
	end
	return curves
end

-- A ribbon with a star and a title on it, that sticks out of the top left corner of a panel.
function UiStyle.ribbon(panel: GuiObject, title: string, width: number): Ribbon
	local HEIGHT = 44
	local LEFT, RIGHT = 8, width - 34 -- where the straight part is
	local Ink = UiStyle.Colors.Outline
	local ribbon = Instance.new("Frame")
	ribbon.Name = "Ribbon"
	ribbon.Position = UDim2.fromOffset(2, -14)
	ribbon.Size = UDim2.fromOffset(width, HEIGHT)
	ribbon.BackgroundTransparency = 1
	ribbon.ZIndex = 5
	ribbon.Parent = panel

	local tail, top, bottom = Vector2.new(-38, 21), Vector2.new(LEFT + 5, -18), Vector2.new(LEFT - 8, HEIGHT + 17)
	local tip, high, low = Vector2.new(width, HEIGHT / 2), Vector2.new(RIGHT - 1, 0), Vector2.new(RIGHT - 1, HEIGHT)

	local function addBand(parent: Instance, name: string, grow: number, color: Color3): Frame
		local band = Instance.new("Frame")
		band.Name = name
		band.Position = UDim2.fromOffset(LEFT, -grow)
		band.Size = UDim2.new(0, RIGHT - LEFT, 1, grow * 2)
		band.BorderSizePixel = 0
		band.BackgroundColor3 = color
		band.Parent = parent
		return band
	end
	local function addLayer(order: number): Frame
		local layer = Instance.new("Frame")
		layer.Name = "Layer"
		layer.Size = UDim2.fromScale(1, 1)
		layer.BackgroundTransparency = 1
		layer.ZIndex = order
		layer.Parent = ribbon
		return layer
	end
	-- From back to front: ink, a coloured line and ink again, each a little smaller.
	local outer: { Path2D } = {}
	local outerBand: Frame
	local glow = addShadow("Glow", Ink, 0.35, 0)
	for order, grow in { 5, 3.2, 1.6 } do
		local layer = addLayer(order)
		local band = addBand(layer, "Under", grow, Ink)
		if order == 1 then
			glow.BlurRadius = UDim.new(0, 16)
			glow.ZIndex = -1
			glow.Parent = band
		elseif order == 2 then
			outerBand = band
		end
		for _, side in { { tail, top }, { tail, bottom }, { tip, high }, { tip, low } } do
			local curve = addCurve(layer, side[1], side[2], Ink, grow * 2)
			if order == 2 then
				table.insert(outer, curve)
			end
		end
		-- The straight sides of the two points above and below the band.
		for _, side in { { top, Vector2.new(LEFT + 6, 0) }, { bottom, Vector2.new(LEFT, HEIGHT) } } do
			local line = Instance.new("Path2D")
			line.Color3, line.Thickness = Ink, grow * 2
			line:SetControlPoints({
				Path2DControlPoint.new(UDim2.fromOffset(side[1].X, side[1].Y)),
				Path2DControlPoint.new(UDim2.fromOffset(side[2].X, side[2].Y)),
			})
			line.Parent = layer
			if order == 2 then
				table.insert(outer, line)
			end
		end
	end
	local colored = addLayer(4)
	local star, point = addSpike(colored, tail, top, bottom, Ink), addSpike(colored, tip, high, low, Ink)
	local front = addLayer(5)
	local band = addBand(front, "Band", 0, UiStyle.Colors.White)
	local blend = Instance.new("UIGradient")
	blend.Parent = band
	local dots = UiStyle.dots(band, Ink, 0.8)

	-- A thin black star with four points.
	local middle = Vector2.new(LEFT + 1, 21)
	local mark: { Path2D } = {}
	local above = addLayer(6)
	for _, way in { Vector2.new(1, 0.08), Vector2.new(-1, -0.08), Vector2.new(0.25, -1.45), Vector2.new(-0.25, 1.45) } do
		local side = Vector2.new(-way.Y, way.X).Unit * 2.5
		for part = -2, 2 do
			local ray = Instance.new("Path2D")
			ray.Thickness = 1.2
			ray:SetControlPoints({
				Path2DControlPoint.new(UDim2.fromOffset(middle.X + way.X * 15, middle.Y + way.Y * 15)),
				Path2DControlPoint.new(UDim2.fromOffset(middle.X + side.X * part / 2, middle.Y + side.Y * part / 2)),
			})
			ray.Parent = above
			table.insert(mark, ray)
		end
	end

	local label = Instance.new("TextLabel")
	label.Name = "Title"
	label.Position = UDim2.fromOffset(34, 6)
	label.Size = UDim2.new(1, -66, 1, -12)
	label.BackgroundTransparency = 1
	label.TextScaled = true
	label.TextXAlignment = Enum.TextXAlignment.Left
	label.ZIndex = 7
	UiStyle.text(label, 3)
	label.Text = title
	label.Parent = ribbon

	local now: Theme = UiStyle.Themes.Gold
	local function shine(time: number)
		-- The ends stay the same, because the star and the point have those colours.
		local bright, deep = now[2]:Lerp(UiStyle.Colors.White, 0.25), now[1]:Lerp(Ink, 0.12)
		local place = 0.5 + math.sin(time * 0.7) * 0.3
		blend.Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, now[1]),
			ColorSequenceKeypoint.new(place - 0.15, deep),
			ColorSequenceKeypoint.new(place, bright),
			ColorSequenceKeypoint.new(place + 0.15, deep),
			ColorSequenceKeypoint.new(1, now[2]),
		})
	end
	local function setTheme(theme: Theme)
		now = theme
		local line = theme[1]:Lerp(theme[2], 0.5)
		for paths, color in { [star] = theme[1], [point] = theme[2], [outer] = line, [mark] = theme[1]:Lerp(Ink, 0.93) } do
			for _, path in paths do
				path.Color3 = color
			end
		end
		outerBand.BackgroundColor3, glow.Color = line, line
		dots.TextColor3 = theme[1]:Lerp(Ink, 0.7)
		shine(0)
	end
	setTheme(now)
	return { Title = label, setTheme = setTheme, shine = shine }
end

-- A quick bounce, for when something changes.
function UiStyle.pop(item: GuiObject)
	getScale(item).Scale = 1.2
	bounceTo(item, 1, 0.35)
end

return UiStyle
