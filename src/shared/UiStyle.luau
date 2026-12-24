--!strict
-- The game's anime look: almost black panels with a thin glowing rim, buttons that are lit from
-- above with a bright rim in their own colour, and round letters with an ink outline. Every menu has
-- its own colours, from Themes. Buttons squash when they are pressed.
-- Use this for every screen and sign, so the whole game matches. Client/Widgets has ready buttons,
-- rows and lists, and Client/Menus the panels.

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
	Accent = Color3.fromRGB(255, 163, 66), -- gold: rims, titles, and what is chosen
	Purple = Color3.fromRGB(126, 82, 240),
	Blue = Color3.fromRGB(63, 108, 240), -- buttons
	Green = Color3.fromRGB(134, 204, 64), -- good, ready, affordable
	Yellow = Color3.fromRGB(255, 208, 64), -- Yen
	Orange = Color3.fromRGB(255, 134, 46),
	Red = Color3.fromRGB(226, 60, 54), -- failure and running out of time
	Grey = Color3.fromRGB(110, 116, 148), -- can't be used right now
}

-- The colours of a menu and of the button that opens it.
export type Theme = {
	First: Color3, -- the button blends from this one, in its top left corner,
	Middle: Color3?,
	Last: Color3, -- to this one
	Dark: Color3, -- and waves of these two run through the menu
	Bright: Color3,
}
local function theme(first: string, last: string, dark: string, bright: string): Theme
	return { First = Color3.fromHex(first), Last = Color3.fromHex(last), Dark = Color3.fromHex(dark), Bright = Color3.fromHex(bright) }
end
UiStyle.Themes = {
	Sakura = theme("f062ac", "ffc35c", "e24a74", "ffbd5e"),
	Gold = theme("ee8f3a", "f7c25a", "dd7a36", "fcc866"),
	Yellow = theme("ffe27a", "f7b955", "d9802e", "ffe07a"),
	Green = theme("83ea86", "4fd9a4", "1f7d4a", "7df08a"),
	Teal = theme("7ae8e0", "5a7cf0", "3f7fe0", "86ebf2"),
	Blue = theme("5a5cf5", "7fb2fb", "3c52cf", "7ab0fb"),
	Violet = theme("4653f6", "7f4af6", "4a3ad0", "a98bff"),
	Pink = theme("f0568c", "a868f0", "c23a9a", "ff9fd0"),
	Sunset = theme("9a6cf7", "ffb27a", "7d4ff0", "ff9fb0"),
	Red = theme("ea5a5a", "f08a4c", "c93a3a", "ffb070"),
}
UiStyle.Themes.Sakura.Middle = Color3.fromHex("f2664f")
UiStyle.Themes.Sunset.Middle = Color3.fromHex("d957c8")

-- How a button is lit: the rim and the middle, each at the top and at the bottom.
export type Shades = { RimTop: Color3, RimBottom: Color3, Top: Color3, Bottom: Color3 }
local function shades(rimTop: string, rimBottom: string, top: string, bottom: string): Shades
	return { RimTop = Color3.fromHex(rimTop), RimBottom = Color3.fromHex(rimBottom), Top = Color3.fromHex(top), Bottom = Color3.fromHex(bottom) }
end
local SHADES: { [string]: Shades } = {
	[UiStyle.Colors.Accent:ToHex()] = shades("f0a345", "8a6a20", "c78f3f", "6a4b1a"),
	[UiStyle.Colors.Orange:ToHex()] = shades("ff9448", "9c4a18", "d8702c", "74300e"),
	[UiStyle.Colors.Blue:ToHex()] = shades("4a78ff", "1018a0", "3f62d8", "0a1560"),
	[UiStyle.Colors.Purple:ToHex()] = shades("6f45ff", "4a10a0", "5b38d6", "280a68"),
	[UiStyle.Colors.Green:ToHex()] = shades("a8f550", "5fae30", "86cc40", "3a6a20"),
	[UiStyle.Colors.Red:ToHex()] = shades("e04a40", "7a1a14", "b03a34", "5a140c"),
	[UiStyle.Colors.Grey:ToHex()] = shades("8f9ac0", "454c60", "687091", "2e323f"),
}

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

-- How big something is when nobody touches it. See UiStyle.enlarge.
local function getRest(item: GuiObject): number
	local rest = item:GetAttribute("RestSize")
	return if type(rest) == "number" then rest else 1
end

-- Buttons grow under the mouse and squash when pressed.
local function makeSquashy(button: GuiButton)
	local function rest()
		bounceTo(button, getRest(button), 0.3)
	end
	local function grow()
		-- In a list, growing would push the other buttons around.
		local parent = button.Parent
		if button.Active and not (parent and parent:FindFirstChildWhichIsA("UIGridStyleLayout")) then
			bounceTo(button, getRest(button) * 1.05, 0.2)
		end
	end
	button.MouseEnter:Connect(grow)
	button.SelectionGained:Connect(grow)
	button.MouseLeave:Connect(rest)
	button.SelectionLost:Connect(rest)
	button.MouseButton1Down:Connect(function()
		bounceTo(button, getRest(button) * 0.92, 0.08)
	end)
	button.MouseButton1Up:Connect(rest)
end

-- White round letters with an ink outline.
function UiStyle.text(item: TextLabel | TextButton, thickness: number?)
	item.Font = UiStyle.Font
	item.TextColor3 = UiStyle.Colors.White

	local outline = Instance.new("UIStroke")
	outline.Name = "TextOutline"
	outline.ApplyStrokeMode = Enum.ApplyStrokeMode.Contextual
	outline.LineJoinMode = Enum.LineJoinMode.Round
	outline.Color = UiStyle.Colors.Outline
	outline.Thickness = (thickness or 2.5) * 0.75
	outline.Parent = item
end

-- Makes letters greyer towards the bottom. For labels with one line that fills most of their height, and
-- with nothing behind it, because that would fade too.
local LETTERS = ColorSequence.new({
	ColorSequenceKeypoint.new(0, Color3.new(1, 1, 1)),
	ColorSequenceKeypoint.new(0.42, Color3.new(1, 1, 1)),
	ColorSequenceKeypoint.new(0.74, Color3.fromRGB(182, 182, 184)),
	ColorSequenceKeypoint.new(1, Color3.fromRGB(140, 140, 143)),
})
function UiStyle.fadeLetters(label: TextLabel)
	local fade = Instance.new("UIGradient")
	fade.Rotation = 90
	fade.Color = LETTERS
	fade.Parent = label
end

-- The rim that belongs to a colour: brighter than the box itself.
function UiStyle.getRim(color: Color3): Color3
	local _, _, value = color:ToHSV()
	return if value < 0.35 then DIM_RIM else color:Lerp(UiStyle.Colors.White, 0.42)
end

-- How a button in any colour is lit.
function UiStyle.getShades(color: Color3): Shades
	local known = SHADES[color:ToHex()]
	if known then
		return known
	end
	local Ink = UiStyle.Colors.Outline
	local _, _, value = color:ToHSV()
	if value < 0.35 then
		return { RimTop = DIM_RIM, RimBottom = DIM_RIM:Lerp(Ink, 0.6), Top = color, Bottom = color:Lerp(Ink, 0.6) }
	end
	return { RimTop = color:Lerp(UiStyle.Colors.White, 0.2), RimBottom = color:Lerp(Ink, 0.45), Top = color:Lerp(Ink, 0.15), Bottom = color:Lerp(Ink, 0.62) }
end

-- What a colour has to be multiplied with to become another, darker one.
local function divide(color: Color3, by: Color3): Color3
	return Color3.new(
		math.min(color.R / math.max(by.R, 0.01), 1),
		math.min(color.G / math.max(by.G, 0.01), 1),
		math.min(color.B / math.max(by.B, 0.01), 1)
	)
end

-- A box that is lit from above, with a rim. Big panels (a radius of 20 or more) are see-through
-- black with a glowing gold rim. Change the colour later with BackgroundColor3, and the rim follows,
-- unless the box has the attribute OwnRim. The shade makes text on a box darker too, so the words of
-- buttons are a label on top (see Client/Widgets).
function UiStyle.box(item: GuiObject, color: Color3, radius: number?, thickness: number?)
	local isPanel = (radius or 16) >= PANEL_RADIUS
	local isButton = item:IsA("GuiButton")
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
	border.BorderStrokePosition = if isButton then Enum.BorderStrokePosition.Inner else Enum.BorderStrokePosition.Outer
	border.Thickness = (thickness or 4) * if isButton then 0.75 else 0.6
	border.Parent = item
	local metal = Instance.new("UIGradient") -- the rim shines in one corner, or at the top of a button
	metal.Rotation = if isButton then 90 else 60
	metal.Color = ColorSequence.new(Color3.new(1, 1, 1), if isPanel then Color3.fromRGB(120, 92, 80) else Color3.fromRGB(176, 176, 176))
	metal.Parent = border

	-- A thin line of ink around the rim.
	local edge = addShadow("Edge", UiStyle.Colors.Outline, 0.15, 0)
	local reach = if isButton then 1.5 else border.Thickness + 1.5
	edge.Spread = UDim2.fromOffset(reach * 2, reach * 2) -- Roblox puts half of it on each side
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
	if item:IsA("TextLabel") then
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

	local function update()
		if item:GetAttribute("OwnRim") then
			return
		elseif isButton then
			local lit = UiStyle.getShades(item.BackgroundColor3)
			border.Color = UiStyle.Colors.White
			metal.Color = ColorSequence.new(lit.RimTop, lit.RimBottom)
			shine.Color = ColorSequence.new(divide(lit.Top, item.BackgroundColor3), divide(lit.Bottom, item.BackgroundColor3))
		else
			border.Color = if isPanel then RIM else UiStyle.getRim(item.BackgroundColor3)
		end
	end
	item:GetPropertyChangedSignal("BackgroundColor3"):Connect(update)
	update()

	if isButton then
		makeSquashy(item :: GuiButton)
	end
end

-- The shape of our buttons, like a leaf: the top left and bottom right corners are rounder than the
-- other two.
function UiStyle.leaf(item: GuiObject, big: number, small: number)
	local corner = item:FindFirstChildOfClass("UICorner") or Instance.new("UICorner")
	corner.TopLeftRadius, corner.BottomRightRadius = UDim.new(0, big), UDim.new(0, big)
	corner.TopRightRadius, corner.BottomLeftRadius = UDim.new(0, small), UDim.new(0, small)
	corner.Parent = item
end

-- Makes a box as round as it can be: a pill, or a circle if it is square.
function UiStyle.round(item: GuiObject)
	local corner = item:FindFirstChildOfClass("UICorner")
	if corner then
		corner.CornerRadius = UDim.new(0.5, 0)
	end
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

-- A flat icon with an ink outline, such as "star". sign is a Japanese letter, for when there are no
-- icons.
function UiStyle.icon(parent: Instance, icon: string, sign: string, size: number, color: Color3?): TextLabel
	local label = Instance.new("TextLabel")
	label.Name = "Sign"
	label.Size = UDim2.fromOffset(size, size)
	label.BackgroundTransparency = 1
	label.TextColor3 = color or UiStyle.Colors.White
	label.TextSize = size
	label.ZIndex = 2
	local outline = Instance.new("UIStroke")
	outline.Color = UiStyle.Colors.Outline
	outline.LineJoinMode = Enum.LineJoinMode.Round
	outline.Thickness = 1.5
	outline.Parent = label
	label.Parent = parent
	UiStyle.setIcon(label, icon, sign)
	task.spawn(function()
		if checkIcons() then
			label.FontFace = ICONS
		else
			label.Font = Enum.Font.GothamBold
			label.TextSize = size * 0.8
		end
	end)
	return label
end

-- One row of a fine checkerboard: every second pixel from x to toX is darker. It has to stand on whole
-- pixels, or it looks uneven.
function UiStyle.addChecker(parent: Instance, x: number, toX: number, y: number, strength: number)
	local row = Instance.new("Frame")
	row.Name = "Row"
	row.Position = UDim2.fromOffset(x, y)
	row.Size = UDim2.fromOffset(toX - x, 1)
	row.BackgroundColor3 = UiStyle.Colors.Outline
	row.BorderSizePixel = 0
	local squares = Instance.new("UIGradient")
	squares.TileMode = Enum.GradientTileMode.Repeat
	squares.Scale = 2 / (toX - x)
	squares.Offset = Vector2.new(-0.5 + squares.Scale / 2 + (x + y) % 2 / (toX - x), 0)
	squares.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1 - strength),
		NumberSequenceKeypoint.new(0.5, 1 - strength),
		NumberSequenceKeypoint.new(0.501, 1),
		NumberSequenceKeypoint.new(1, 1),
	})
	squares.Parent = row
	row.Parent = parent
end

-- Soft rays of light that come out from behind something. They are blurry shadows of thin lines, so
-- their sides are soft too. strength is 0 to 1. Turn the frame to move them.
function UiStyle.addRays(parent: Instance, position: UDim2, size: number, count: number, strength: number, color: Color3, toColor: Color3): Frame
	local rays = Instance.new("Frame")
	rays.Name = "Rays"
	rays.AnchorPoint = Vector2.new(0.5, 0.5)
	rays.Position = position
	rays.Size = UDim2.fromOffset(size, size)
	rays.BackgroundTransparency = 1
	for index = 1, count do -- each goes both ways
		local ray = Instance.new("Frame")
		ray.Name = "Ray"
		ray.AnchorPoint = Vector2.new(0.5, 0.5)
		ray.Position = UDim2.fromScale(0.5, 0.5)
		ray.Size = UDim2.fromScale(0.008 + index % 3 * 0.013, if index % 2 == 0 then 1 else 0.76)
		ray.Rotation = index * 180 / count + index % 2 * 7
		ray.BackgroundTransparency = 1
		local light = addShadow("Light", UiStyle.Colors.White, 0, 0)
		light.BlurRadius = UDim.new(0, math.max(size * 0.028, 4))
		light.Parent = ray
		local fade = Instance.new("UIGradient")
		fade.Rotation = 90
		fade.Color = ColorSequence.new(color, toColor)
		fade.Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 1),
			NumberSequenceKeypoint.new(0.5, 1 - strength),
			NumberSequenceKeypoint.new(1, 1),
		})
		fade.Parent = light
		ray.Parent = rays
	end
	rays.Parent = parent
	return rays
end

-- Roblox has no plain shield, only one with a tick cut out of it. This covers the tick in the colour of
-- the shield. The place and size are measured on that icon, with room for the outline of the tick.
local function fillShield(label: TextLabel)
	if label:FindFirstChild("Fill") then
		return
	end
	local fill = Instance.new("Frame")
	fill.Name = "Fill"
	fill.BorderSizePixel = 0
	fill.Position = UDim2.fromScale(0.21, 0.241)
	fill.Size = UDim2.fromScale(0.58, 0.486)
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0.25, 0)
	corner.Parent = fill
	local function follow()
		fill.BackgroundColor3, fill.ZIndex = label.TextColor3, label.ZIndex
	end
	follow()
	local connections = {
		label:GetPropertyChangedSignal("TextColor3"):Connect(follow),
		label:GetPropertyChangedSignal("ZIndex"):Connect(follow),
	}
	fill.Destroying:Once(function()
		for _, connection in connections do
			connection:Disconnect()
		end
	end)
	fill.Parent = label
end

-- Changes what an icon shows.
function UiStyle.setIcon(label: TextLabel, icon: string, sign: string?)
	label:SetAttribute("Icon", icon)
	label.Text = ""
	local old = label:FindFirstChild("Fill")
	if old then
		old:Destroy()
	end
	task.spawn(function()
		local hasThem = checkIcons() -- takes a moment the first time, and the icon may change meanwhile
		if label:GetAttribute("Icon") == icon then
			label.Text = if not hasThem then sign or "" elseif icon == "shield" then "shield-check" else icon
			if hasThem and icon == "shield" then
				fillShield(label)
			end
		end
	end)
end

-- A quick bounce, for when something changes.
function UiStyle.pop(item: GuiObject)
	getScale(item).Scale = getRest(item) * 1.2
	bounceTo(item, getRest(item), 0.35)
end

-- Makes something stay bigger than normal, such as a chosen card. 1 is normal.
function UiStyle.enlarge(item: GuiObject, size: number)
	if getRest(item) ~= size then
		item:SetAttribute("RestSize", size)
		bounceTo(item, size, 0.25)
	end
end

return UiStyle
