--!strict
-- The pop-up menus. Only one is open at a time. Each is an almost black panel with a long banner for
-- its title, a round X, and two colours of its own that move through the banner and the rim.
-- Everything in a menu has the size that it has in a window of WINDOW, and grows and shrinks with the
-- screen.

local Players = game:GetService("Players")
local GuiService = game:GetService("GuiService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local StarterGui = game:GetService("StarterGui")
local UserInputService = game:GetService("UserInputService")

local UiStyle = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("UiStyle"))
local Banner = require(script.Parent:WaitForChild("Banner"))
local Settings = require(script.Parent:WaitForChild("Settings"))
local Widgets = require(script.Parent:WaitForChild("Widgets"))

local Colors = UiStyle.Colors
local Black = Color3.new()

local WINDOW = Vector2.new(993, 625)
local SMALLEST, BIGGEST = 0.8, 1.5 -- how much a menu shrinks and grows, as long as it fits
local OVERHANG = Vector2.new(54, 19) -- how far the banner sticks out of a menu, on the left and at the top
local BANNER_WIDTH, BANNER_GAP = 337, 52 -- up to its point, and from there to the right side of the menu
local OUTLINE, RIM = 2, 2 -- around a menu, from the outside in
local CORNER = 13
local LINE = { Top = 48.5, Height = 1.5 } -- below the title bar
local PLAIN_HEADER = 46 -- the height of a title bar without a banner
local STRIP = 40 -- the height of the black strip with the Yen
local RIM_TIME = 3.5 -- seconds from one wave to the next
local RIM_STEPS = 6

local gui = Instance.new("ScreenGui")
gui.Name = "Menus"
gui.ResetOnSpawn = false
gui.DisplayOrder = 5 -- above the other screens
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
local player = Players.LocalPlayer
gui.Parent = player:WaitForChild("PlayerGui")

-- The colours of each menu. Gold if it isn't here. The button in Dock has the same.
local Themes = UiStyle.Themes
local THEMES: { [string]: UiStyle.Theme } = {
	House = Themes.Sakura,
	Items = Themes.Green,
	Index = Themes.Yellow,
	Levels = Themes.Teal,
	Music = Themes.Pink,
	Upgrades = Themes.Blue,
	Crates = Themes.Sunset,
	Cafe = Themes.Red,
	Squad = Themes.Violet,
	Legacy = Themes.Gold,
}

-- Menus where players spend Yen have a black strip at the bottom that shows how much they have,
-- because they cover the counter. Wide menus have their own.
local SHOWS_YEN = { Upgrades = true, Crates = true, Cafe = true }

-- A normal menu has room around its content. "Wide" is for big menus with columns: their content is
-- the whole panel, and starts at Menus.Top. "Plain" has no banner and no colours, only a title.
export type Kind = "Wide" | "Plain"

type Menu = {
	Panel: Frame,
	Body: Frame, -- everything in it, before it is scaled
	Scale: UIScale,
	Size: Vector2,
	Banner: Banner.Banner?,
	Resize: { (scale: number) -> () }, -- for the parts that aren't in the body
	Shine: { (time: number) -> () }, -- called in every frame
	Time: number, -- of the last frame
	Limits: { [UITextSizeConstraint]: number },
	Applied: { [UITextSizeConstraint]: number },
}
local menus: { [string]: Menu } = {}
local current: string? = nil
local listeners: { (string?) -> () } = {}

local Menus = {}

Menus.Wide = Vector2.new(768, 448) -- the size of the big menus with columns
Menus.Top = 51 -- where the title bar ends
Menus.Edge = OUTLINE + RIM -- where the inside of a menu starts
Menus.Strip = 47 -- the height of a strip with buttons
Menus.Pill = if UserInputService.TouchEnabled then 35 else 29.5 -- the height of those buttons

-- Pass nil to close whatever is open.
function Menus.open(name: string?)
	current = name
	for menuName, menu in menus do
		menu.Panel.Visible = menuName == name
	end
	-- Roblox's player list would cover the close button of a big menu, and take its clicks.
	StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.PlayerList, name == nil)
	for _, listener in listeners do
		listener(name)
	end
end

function Menus.toggle(name: string)
	Menus.open(if current == name then nil else name)
end

-- Runs in every frame while a menu is on screen. time stays 0 if the player wants things to hold still.
function Menus.animate(name: string, move: (time: number) -> ())
	table.insert(menus[name].Shine, move)
end

-- Hides whatever is open without closing it, while something plays on top.
function Menus.setHidden(hidden: boolean)
	gui.Enabled = not hidden
end

function Menus.getOpen(): string?
	return current
end

function Menus.onChanged(listener: (string?) -> ())
	table.insert(listeners, listener)
end

-- Roblox scales the text of a menu, but not the biggest size that a text may have.
local function limitText(menu: Menu, limit: UITextSizeConstraint)
	local size = math.max(math.round(menu.Limits[limit] * menu.Scale.Scale), 1)
	menu.Applied[limit] = size
	limit.MaxTextSize = size
end

local function limitTexts(menu: Menu)
	local function add(item: Instance)
		if not item:IsA("UITextSizeConstraint") then
			return
		end
		menu.Limits[item] = item.MaxTextSize
		limitText(menu, item)
		item:GetPropertyChangedSignal("MaxTextSize"):Connect(function()
			if menu.Limits[item] and item.MaxTextSize ~= menu.Applied[item] then -- a script wants another size
				menu.Limits[item] = item.MaxTextSize
				limitText(menu, item)
			end
		end)
	end
	menu.Body.DescendantAdded:Connect(add)
	menu.Body.DescendantRemoving:Connect(function(item)
		if item:IsA("UITextSizeConstraint") then
			menu.Limits[item], menu.Applied[item] = nil, nil
		end
	end)
	for _, item in menu.Body:GetDescendants() do
		add(item)
	end
end

-- Puts a menu in the middle of the window, on whole pixels, because the banner needs those.
local function fit(menu: Menu)
	local area = gui.AbsoluteSize -- the screen below Roblox's own buttons
	if area.X < 1 or area.Y < 1 then
		return
	end
	local bar = GuiService:GetGuiInset().Y
	local scale = math.clamp(math.min(area.X / WINDOW.X, (area.Y + bar) / WINDOW.Y), SMALLEST, BIGGEST)
	scale = math.min(scale, (area.X - 8) / (menu.Size.X + OVERHANG.X + 4))
	local height = math.min(menu.Size.Y, (area.Y - 4) / scale - OVERHANG.Y - 2)
	local size = Vector2.new(math.round(menu.Size.X * scale), math.round(height * scale))
	local first = OVERHANG * scale + Vector2.new(2, 2) -- so the banner stays on the screen
	local last = (area - size - Vector2.new(2, 2)):Max(first)
	local place = Vector2.new((area.X - size.X) / 2, (area.Y + bar - size.Y) / 2 - bar):Max(first):Min(last)
	menu.Panel.Position = UDim2.fromOffset(math.round(place.X), math.round(place.Y))
	menu.Panel.Size = UDim2.fromOffset(size.X, size.Y)
	menu.Body.Size = UDim2.fromOffset(menu.Size.X, height)
	if menu.Scale.Scale ~= scale then
		menu.Scale.Scale = scale
		for limit in menu.Limits do
			limitText(menu, limit)
		end
	end
	for _, resize in menu.Resize do
		resize(scale)
	end

	local banner = menu.Banner
	if banner and menu.Panel.Visible then -- it has hundreds of pieces, so only once someone sees it
		local edge = math.round(Menus.Edge * scale)
		banner.draw(scale * math.min(1, (menu.Size.X - BANNER_GAP) / BANNER_WIDTH), {
			Position = Vector2.new(edge, math.round(LINE.Top * scale)),
			Size = Vector2.new(size.X - edge * 2, math.max(math.round(LINE.Height * scale), 1)),
		})
	end
end

-- Makes the corners of something as round as the inside of a menu.
function Menus.addCorners(item: GuiObject, isTop: boolean, isBottomLeft: boolean, isBottomRight: boolean)
	local top, bottomLeft, bottomRight = if isTop then CORNER else 0, if isBottomLeft then CORNER else 0, if isBottomRight then CORNER else 0
	local corner = Instance.new("UICorner")
	corner.TopLeftRadius, corner.TopRightRadius = UDim.new(0, top), UDim.new(0, top)
	corner.BottomLeftRadius, corner.BottomRightRadius = UDim.new(0, bottomLeft), UDim.new(0, bottomRight)
	corner.Parent = item
end

-- The panel behind everything, inside its rim. It is almost black, and a little see-through.
local function addBack(menu: Menu, theme: UiStyle.Theme?): Frame
	local inside = if theme then Menus.Edge else OUTLINE
	local back = Instance.new("Frame")
	back.Name = "Back"
	back.BackgroundColor3 = Colors.White
	back.BackgroundTransparency = 0.07
	back.BorderSizePixel = 0
	back.ZIndex = 0
	local corner = Instance.new("UICorner")
	corner.Parent = back
	local shade = Instance.new("UIGradient")
	shade.Rotation = 90
	local tint = if theme then theme.Dark:Lerp(theme.Bright, 0.5) else Colors.Soft
	shade.Color = ColorSequence.new(Black:Lerp(tint, 0.055), Black:Lerp(tint, 0.09))
	shade.Parent = back
	local outline = Instance.new("UIShadow")
	outline.Name = "Edge"
	outline.Color = Black
	outline.Transparency = 0.15
	outline.BlurRadius = UDim.new(0, 0)
	outline.ZIndex = -1
	outline.Parent = back
	back.Parent = menu.Panel
	table.insert(menu.Resize, function(scale: number)
		local side = math.round(inside * scale)
		back.Position = UDim2.fromOffset(side, side)
		back.Size = UDim2.new(1, -side * 2, 1, -side * 2)
		corner.CornerRadius = UDim.new(0, math.round(CORNER * scale))
		outline.Spread = UDim2.fromOffset(side * 2, side * 2)
	end)
	return back
end

-- The rim and the light around it, with slow waves of the two colours.
local function addRim(menu: Menu, back: Frame, theme: UiStyle.Theme)
	local rim = Instance.new("UIStroke")
	rim.Name = "Border"
	rim.Color = Colors.White
	rim.BorderStrokePosition = Enum.BorderStrokePosition.Outer
	local metal = Instance.new("UIGradient")
	metal.Rotation = 90
	metal.Parent = rim
	rim.Parent = back
	local glow = Instance.new("UIShadow")
	glow.Name = "Glow"
	glow.Transparency = 0.45
	glow.ZIndex = -2
	glow.Parent = back
	table.insert(menu.Resize, function(scale: number)
		rim.Thickness = RIM * scale
		glow.BlurRadius = UDim.new(0, 26 * scale)
		glow.Spread = UDim2.fromOffset(Menus.Edge * 2 * scale, Menus.Edge * 2 * scale)
	end)
	table.insert(menu.Shine, function(time: number)
		local function getColor(place: number): Color3 -- 0 is the top, and 1 the bottom
			local wave = 0.5 - 0.5 * math.cos((time / RIM_TIME - place * 0.6) * 2 * math.pi)
			return theme.Dark:Lerp(theme.Bright, wave)
		end
		local points: { ColorSequenceKeypoint } = {}
		for step = 0, RIM_STEPS do
			local place = step / RIM_STEPS
			points[step + 1] = ColorSequenceKeypoint.new(place, Black:Lerp(getColor(place), 0.5 - 0.22 * place))
		end
		metal.Color = ColorSequence.new(points)
		glow.Color = getColor(0.5)
	end)
end

-- The bar behind the title. It has some of the menu's colour on the left, and fades to black.
local function addHeader(body: Frame, theme: UiStyle.Theme?)
	local side = if theme then Menus.Edge else OUTLINE
	local header = Instance.new("Frame")
	header.Name = "Header"
	header.Position = UDim2.fromOffset(side, side)
	header.Size = UDim2.new(1, -side * 2, 0, (if theme then LINE.Top else PLAIN_HEADER) - side)
	header.BackgroundColor3 = Colors.White
	header.BackgroundTransparency = 0.05
	header.BorderSizePixel = 0
	header.ZIndex = 0
	Menus.addCorners(header, true, false, false)
	local fade = Instance.new("UIGradient")
	if theme then
		local tint = theme.Dark:Lerp(theme.Bright, 0.5)
		fade.Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, Black:Lerp(tint, 0.2)),
			ColorSequenceKeypoint.new(0.55, Black:Lerp(tint, 0.2)),
			ColorSequenceKeypoint.new(1, Black:Lerp(tint, 0.03)),
		})
	else
		fade.Rotation = 90
		fade.Color = ColorSequence.new(Color3.fromRGB(10, 11, 13), Color3.fromRGB(19, 17, 21))
	end
	fade.Parent = header
	header.Parent = body
end

-- Returns the space for the menu's content, and its title. size is in a window of WINDOW.
function Menus.create(name: string, title: string, size: Vector2, kind: Kind?): (Frame, TextLabel)
	local theme = if kind == "Plain" then nil else THEMES[name] or Themes.Gold
	local panel = Instance.new("Frame")
	panel.Name = name
	panel.BackgroundTransparency = 1
	panel.Active = true -- taps on the panel don't reach the game behind it
	panel.Visible = false
	local body = Instance.new("Frame")
	body.Name = "Body"
	body.BackgroundTransparency = 1
	local scale = Instance.new("UIScale")
	scale.Parent = body
	body.Parent = panel
	local menu: Menu = {
		Panel = panel,
		Body = body,
		Scale = scale,
		Size = size,
		Resize = {},
		Shine = {},
		Time = -1,
		Limits = {},
		Applied = {},
	}
	local back = addBack(menu, theme)
	addHeader(body, theme)

	local label: TextLabel
	if theme then
		addRim(menu, back, theme)
		local banner = Banner.create(panel, title)
		banner.setTheme(theme)
		menu.Banner = banner
		table.insert(menu.Shine, banner.shine)
		label = banner.Title
	else
		label = Widgets.createText(body, "Title", UDim2.new(1, -80, 0, 34), UDim2.fromOffset(18, 6), 20)
		label.TextXAlignment = Enum.TextXAlignment.Left
		label.Text = title
		UiStyle.fadeLetters(label)
	end

	local content = Instance.new("Frame")
	content.Name = "Content"
	content.BackgroundTransparency = 1
	if kind == "Wide" then
		content.Size = UDim2.fromScale(1, 1)
	else
		local top = if theme then Menus.Top + 8 else PLAIN_HEADER + 8
		local bottom = if SHOWS_YEN[name] then Menus.Edge + STRIP + 4 else Menus.Edge + 8
		content.Position = UDim2.fromOffset(14, top)
		content.Size = UDim2.new(1, -28, 1, -top - bottom)
		if SHOWS_YEN[name] then
			local strip = Menus.addStrip(body, "Strip", STRIP, 0, size.X, true, true)
			Menus.showYen(Widgets.createText(strip, "Yen", UDim2.new(1, -20, 0, 28), UDim2.fromOffset(10, 6), 20))
		end
	end
	content.Parent = body

	local close = Widgets.createRound(body, "Close", 34.5, UDim2.new(1, -45, 0, 9), "x-small", "✕", Colors.Red, 25)
	close.ZIndex = 3
	close.Activated:Connect(function()
		Menus.open(nil)
	end)

	limitTexts(menu)
	menus[name] = menu
	panel:GetPropertyChangedSignal("Visible"):Connect(function()
		if panel.Visible then
			fit(menu)
		end
	end)
	panel.Parent = gui
	fit(menu)
	return content, label
end

-- A black strip at the bottom, for buttons. x and toX are the sides of the menu or of a column, and a
-- strip that reaches a side of the menu fits in its round corner.
function Menus.addStrip(parent: Instance, name: string, height: number, x: number, toX: number, isLeft: boolean, isRight: boolean): Frame
	local from, to = x + (if isLeft then Menus.Edge else 0), toX - (if isRight then Menus.Edge else 0)
	local strip = Widgets.createStrip(parent, name, UDim2.fromOffset(to - from, height), UDim2.new(0, from, 1, -Menus.Edge - height))
	Menus.addCorners(strip, false, isLeft, isRight)
	return strip
end

-- Keeps the player's Yen in a label.
function Menus.showYen(label: TextLabel)
	label.TextColor3 = Colors.Yellow
	local function update()
		local yen = player:GetAttribute("Yen")
		label.Text = if type(yen) == "number" then `¥{yen}` else "¥..."
	end
	player:GetAttributeChangedSignal("Yen"):Connect(update)
	update()
end

gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()
	for _, menu in menus do
		fit(menu)
	end
end)

RunService.RenderStepped:Connect(function()
	local still = Settings.get("LowGraphics") or GuiService.ReducedMotionEnabled
	local time = if still then 0 else os.clock()
	for _, menu in menus do
		if menu.Panel.Visible and gui.Enabled and menu.Time ~= time then
			menu.Time = time
			for _, shine in menu.Shine do
				shine(time)
			end
		end
	end
end)

return Menus
