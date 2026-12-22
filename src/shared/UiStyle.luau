--!strict
-- The game's cartoon look: chunky rounded text, thick dark outlines and bright colours.
-- Use this for every screen and sign, so the whole game matches.

local TweenService = game:GetService("TweenService")

local UiStyle = {}

UiStyle.Font = Enum.Font.FredokaOne

UiStyle.Colors = {
	Outline = Color3.fromRGB(40, 25, 70),
	White = Color3.fromRGB(255, 255, 255),
	Purple = Color3.fromRGB(125, 90, 235), -- panels
	Dark = Color3.fromRGB(70, 50, 130), -- empty slots and bar tracks
	Blue = Color3.fromRGB(60, 170, 255), -- buttons
	Green = Color3.fromRGB(85, 215, 95), -- good, ready, affordable
	Yellow = Color3.fromRGB(255, 205, 50), -- Yen
	Orange = Color3.fromRGB(255, 150, 50),
	Red = Color3.fromRGB(255, 80, 85), -- failure and running out of time
	Grey = Color3.fromRGB(150, 145, 175), -- can't be used right now
}

-- White bubbly text with a thick outline.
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
end

-- A rounded box with a thick border, lighter at the top. Change its colour later with
-- BackgroundColor3.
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

	local shine = Instance.new("UIGradient")
	shine.Name = "Shine"
	shine.Rotation = 90
	shine.Color = ColorSequence.new(Color3.new(1, 1, 1), Color3.fromRGB(205, 200, 225))
	shine.Parent = item
end

-- A quick bounce, for when something changes.
function UiStyle.pop(item: GuiObject)
	local scale = item:FindFirstChild("PopScale") :: UIScale?
	if not scale then
		local created = Instance.new("UIScale")
		created.Name = "PopScale"
		created.Parent = item
		scale = created
	end
	local found = scale :: UIScale
	found.Scale = 1.2
	TweenService:Create(found, TweenInfo.new(0.35, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
end

return UiStyle
