--!strict
-- The game's cartoon look: fat comic letters, thick dark outlines, glossy boxes with a chunky
-- bottom edge, and buttons that squash when they are pressed.
-- Use this for every screen and sign, so the whole game matches.

local TweenService = game:GetService("TweenService")

local UiStyle = {}

UiStyle.Font = Enum.Font.LuckiestGuy

UiStyle.Colors = {
	Outline = Color3.fromRGB(40, 25, 70),
	White = Color3.fromRGB(255, 255, 255),
	Purple = Color3.fromRGB(140, 85, 255), -- panels
	Dark = Color3.fromRGB(70, 50, 130), -- empty slots and bar tracks
	Blue = Color3.fromRGB(40, 175, 255), -- buttons
	Green = Color3.fromRGB(80, 225, 75), -- good, ready, affordable
	Yellow = Color3.fromRGB(255, 205, 50), -- Yen
	Orange = Color3.fromRGB(255, 150, 50),
	Red = Color3.fromRGB(255, 80, 85), -- failure and running out of time
	Grey = Color3.fromRGB(150, 145, 175), -- can't be used right now
}

local STRIPES = 9 -- on big panels
local PANEL_RADIUS = 20 -- boxes at least this round are panels

local function addShadow(name: string, color: Color3, transparency: number, offset: number): UIShadow
	local shadow = Instance.new("UIShadow")
	shadow.Name = name
	shadow.Color = color
	shadow.Transparency = transparency
	shadow.BlurRadius = UDim.new(0, 0) -- cartoon shadows have hard edges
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
			bounceTo(button, 1.06, 0.2)
		end
	end
	button.MouseEnter:Connect(grow)
	button.SelectionGained:Connect(grow)
	button.MouseLeave:Connect(rest)
	button.SelectionLost:Connect(rest)
	button.MouseButton1Down:Connect(function()
		bounceTo(button, 0.9, 0.08)
	end)
	button.MouseButton1Up:Connect(rest)
end

-- White comic text with a thick outline and a hard shadow.
function UiStyle.text(item: TextLabel | TextButton, thickness: number?)
	item.Font = UiStyle.Font
	item.TextColor3 = UiStyle.Colors.White

	local outline = Instance.new("UIStroke")
	outline.Name = "TextOutline"
	outline.ApplyStrokeMode = Enum.ApplyStrokeMode.Contextual
	outline.LineJoinMode = Enum.LineJoinMode.Round
	outline.Color = UiStyle.Colors.Outline
	outline.Thickness = thickness or 2.5
	outline.Parent = item

	local shadow = addShadow("TextShadow", UiStyle.Colors.Outline, 0, (thickness or 2.5) * 1.8)
	shadow.Mode = Enum.ApplyShadowMode.Text
	shadow.Parent = item
end

-- A rounded, glossy box with a thick border and a chunky bottom edge. Big panels get candy
-- stripes. Change its colour later with BackgroundColor3.
function UiStyle.box(item: GuiObject, color: Color3, radius: number?, thickness: number?)
	item.BackgroundColor3 = color
	item.BackgroundTransparency = 0
	item.BorderSizePixel = 0

	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, radius or 16)
	corner.Parent = item

	local border = Instance.new("UIStroke")
	border.Name = "Border"
	border.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	border.LineJoinMode = Enum.LineJoinMode.Round
	border.Color = UiStyle.Colors.Outline
	border.Thickness = thickness or 4
	border.Parent = item

	local wide = border.Thickness
	local edge = addShadow("Edge", UiStyle.Colors.Outline, 0, wide)
	edge.Spread = UDim2.fromOffset(wide, wide)
	edge.ZIndex = -1
	edge.Parent = item
	local gloss = addShadow("Gloss", UiStyle.Colors.White, 0.5, wide)
	gloss.Inset = true
	gloss.ZIndex = -1
	gloss.Parent = item
	local lip = addShadow("Lip", UiStyle.Colors.Outline, 0.65, -wide * 1.4)
	lip.Inset = true
	lip.ZIndex = -2
	lip.Parent = item

	local shine = Instance.new("UIGradient")
	shine.Name = "Shine"
	local light, dark = Color3.new(1, 1, 1), Color3.fromRGB(228, 224, 240)
	if (radius or 16) >= PANEL_RADIUS then
		shine.Rotation = 35
		local points = { ColorSequenceKeypoint.new(0, light) }
		for stripe = 1, STRIPES - 1 do
			local at = stripe / STRIPES
			local before, after = if stripe % 2 == 1 then light else dark, if stripe % 2 == 1 then dark else light
			table.insert(points, ColorSequenceKeypoint.new(at, before))
			table.insert(points, ColorSequenceKeypoint.new(at + 0.002, after))
		end
		table.insert(points, ColorSequenceKeypoint.new(1, light))
		shine.Color = ColorSequence.new(points)
	else
		shine.Rotation = 90
		shine.Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, light),
			ColorSequenceKeypoint.new(0.5, light),
			ColorSequenceKeypoint.new(0.52, dark),
			ColorSequenceKeypoint.new(1, dark),
		})
	end
	shine.Parent = item

	if item:IsA("GuiButton") then
		makeSquashy(item)
	end
end

-- A quick bounce, for when something changes.
function UiStyle.pop(item: GuiObject)
	getScale(item).Scale = 1.25
	bounceTo(item, 1, 0.4)
end

return UiStyle
