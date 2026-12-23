--!strict
-- The game's anime look: dark ink panels with a slanted cut of lighter ink, bright flat buttons
-- with a thin outline, and slanted comic letters. Buttons squash when they are pressed.
-- Use this for every screen and sign, so the whole game matches.

local TweenService = game:GetService("TweenService")

local UiStyle = {}

UiStyle.Font = Enum.Font.Bangers

UiStyle.Colors = {
	Outline = Color3.fromRGB(20, 14, 38), -- ink
	White = Color3.fromRGB(255, 255, 255),
	Soft = Color3.fromRGB(196, 188, 226), -- less important text
	Panel = Color3.fromRGB(40, 31, 74), -- menus and bars
	Dark = Color3.fromRGB(66, 53, 112), -- rows, empty slots and bar tracks
	Accent = Color3.fromRGB(255, 62, 108), -- slashes, and things that want attention
	Purple = Color3.fromRGB(126, 82, 240),
	Blue = Color3.fromRGB(46, 140, 255), -- buttons
	Green = Color3.fromRGB(40, 196, 108), -- good, ready, affordable
	Yellow = Color3.fromRGB(255, 208, 64), -- Yen
	Orange = Color3.fromRGB(255, 134, 46),
	Red = Color3.fromRGB(240, 60, 82), -- failure and running out of time
	Grey = Color3.fromRGB(108, 101, 136), -- can't be used right now
}

local PANEL_RADIUS = 20 -- boxes made with at least this are panels
local PANEL_CORNER, BUTTON_CORNER = 12, 8 -- pixels, the most each gets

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

-- White slanted letters with an ink outline and a small hard shadow.
function UiStyle.text(item: TextLabel | TextButton, thickness: number?)
	item.Font = UiStyle.Font
	item.TextColor3 = UiStyle.Colors.White

	local wide = (thickness or 2.5) * 0.7
	local outline = Instance.new("UIStroke")
	outline.Name = "TextOutline"
	outline.ApplyStrokeMode = Enum.ApplyStrokeMode.Contextual
	outline.LineJoinMode = Enum.LineJoinMode.Round
	outline.Color = UiStyle.Colors.Outline
	outline.Thickness = wide
	outline.Parent = item

	local shadow = addShadow("TextShadow", UiStyle.Colors.Outline, 0, wide * 1.3)
	shadow.Mode = Enum.ApplyShadowMode.Text
	shadow.Parent = item
end

-- A box with a thin ink outline. Big panels (a radius of 20 or more) get a slanted cut of
-- another shade, like the background of a manga page. Change its colour later with
-- BackgroundColor3.
function UiStyle.box(item: GuiObject, color: Color3, radius: number?, thickness: number?)
	local isPanel = (radius or 16) >= PANEL_RADIUS
	item.BackgroundColor3 = color
	item.BackgroundTransparency = 0
	item.BorderSizePixel = 0

	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, math.min(radius or 16, if isPanel then PANEL_CORNER else BUTTON_CORNER))
	corner.Parent = item

	local border = Instance.new("UIStroke")
	border.Name = "Border"
	border.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	border.LineJoinMode = Enum.LineJoinMode.Round
	border.Color = UiStyle.Colors.Outline
	border.Thickness = (thickness or 4) * 0.6
	border.Parent = item

	local edge = addShadow("Edge", UiStyle.Colors.Outline, 0.35, border.Thickness + 1)
	edge.Spread = UDim2.fromOffset(border.Thickness, border.Thickness)
	edge.ZIndex = -1
	edge.Parent = item

	local shine = Instance.new("UIGradient")
	shine.Name = "Shine"
	local light = Color3.new(1, 1, 1)
	if isPanel then
		local dark = Color3.fromRGB(198, 190, 224)
		shine.Rotation = 24
		shine.Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, light),
			ColorSequenceKeypoint.new(0.62, light),
			ColorSequenceKeypoint.new(0.622, dark),
			ColorSequenceKeypoint.new(1, dark),
		})
	else
		shine.Rotation = 90
		shine.Color = ColorSequence.new(light, Color3.fromRGB(206, 200, 226))
	end
	shine.Parent = item

	if item:IsA("GuiButton") then
		makeSquashy(item)
	end
end

-- A slanted bar of colour, to mark a title. place is its middle.
function UiStyle.slash(parent: Instance, size: UDim2, place: UDim2, color: Color3): Frame
	local bar = Instance.new("Frame")
	bar.Name = "Slash"
	bar.AnchorPoint = Vector2.new(0.5, 0.5)
	bar.Size = size
	bar.Position = place
	bar.Rotation = 14
	bar.BackgroundColor3 = color
	bar.BorderSizePixel = 0
	bar.Parent = parent
	return bar
end

-- A quick bounce, for when something changes.
function UiStyle.pop(item: GuiObject)
	getScale(item).Scale = 1.2
	bounceTo(item, 1, 0.35)
end

return UiStyle
