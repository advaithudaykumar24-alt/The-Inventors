--!strict
-- The pop-up menus. Only one is open at a time.

local Players = game:GetService("Players")
local GuiService = game:GetService("GuiService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local StarterGui = game:GetService("StarterGui")

local UiStyle = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("UiStyle"))
local Widgets = require(script.Parent:WaitForChild("Widgets"))

local gui = Instance.new("ScreenGui")
gui.Name = "Menus"
gui.ResetOnSpawn = false
gui.DisplayOrder = 5 -- above the other screens
local player = Players.LocalPlayer
gui.Parent = player:WaitForChild("PlayerGui")

-- The colours of each menu. Gold if it isn't here. The button in Dock has the same.
local Themes = UiStyle.Themes
local THEMES: { [string]: UiStyle.Theme } = {
	Index = Themes.Yellow,
	Levels = Themes.Teal,
	Music = Themes.Pink,
	Settings = Themes.Violet,
	Upgrades = Themes.Blue,
	Crates = Themes.Sunset,
	Cafe = Themes.Red,
}

-- Menus where players spend or earn Yen show how much they have, because they cover the counter.
local SHOWS_YEN = { House = true, Levels = true, Upgrades = true, Crates = true, Cafe = true }

type Look = { Ribbon: UiStyle.Ribbon, setTheme: (UiStyle.Theme) -> () }
local looks: { [string]: Look } = {}
local menus: { [string]: Frame } = {}
local current: string? = nil
local listeners: { (string?) -> () } = {}

local Menus = {}

-- Pass nil to close whatever is open.
function Menus.open(name: string?)
	current = name
	for menuName, panel in menus do
		panel.Visible = menuName == name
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

-- Returns the space for the menu's content, and its title.
function Menus.create(name: string, title: string, maxSize: Vector2): (Frame, TextLabel)
	local panel = Instance.new("Frame")
	panel.Name = name
	panel.AnchorPoint = Vector2.new(0.5, 0.5)
	panel.Position = UDim2.fromScale(0.5, 0.5)
	panel.Size = UDim2.fromScale(0.9, 0.94)
	panel.Active = true -- taps on the panel don't reach the game behind it
	panel.Visible = false
	UiStyle.box(panel, UiStyle.Colors.Panel, 20)
	local limit = Instance.new("UISizeConstraint")
	limit.MaxSize = maxSize
	limit.Parent = panel

	-- A darker strip behind the title, in the colour of the menu.
	local header = Instance.new("Frame")
	header.Name = "Header"
	header.Size = UDim2.new(1, 0, 0, 51)
	header.BackgroundColor3 = UiStyle.Colors.White
	header.BorderSizePixel = 0
	local round = Instance.new("UICorner")
	round.CornerRadius = UDim.new(0, 14)
	round.Parent = header
	local tint = Instance.new("UIGradient")
	tint.Rotation = 90
	tint.Parent = header
	header.Parent = panel

	local ribbon = UiStyle.ribbon(panel, title, math.clamp(80 + #title * 13, 150, 290))
	local close = Widgets.createButton(panel, "Close", UDim2.fromOffset(40, 40), UDim2.new(1, -49, 0, 7), UiStyle.Colors.Red)
	UiStyle.round(close)
	close.Text = "X"
	close.Activated:Connect(function()
		Menus.open(nil)
	end)

	if SHOWS_YEN[name] then
		local yen = Widgets.createText(panel, "Yen", UDim2.fromOffset(84, 24), UDim2.new(1, -140, 0, 15), 21)
		yen.TextColor3 = UiStyle.Colors.Yellow
		yen.TextXAlignment = Enum.TextXAlignment.Right
		local function update()
			yen.Text = `¥{player:GetAttribute("Yen") or "..."}`
		end
		player:GetAttributeChangedSignal("Yen"):Connect(update)
		update()
	end

	local line = Instance.new("Frame") -- below the title, brightest on the left
	line.Name = "Line"
	line.Position = UDim2.fromOffset(12, 51)
	line.Size = UDim2.new(1, -24, 0, 1)
	line.BorderSizePixel = 0
	local fade = Instance.new("UIGradient")
	fade.Transparency = NumberSequence.new(0.2, 0.9)
	fade.Parent = line
	line.Parent = panel

	local content = Instance.new("Frame")
	content.Name = "Content"
	content.Size = UDim2.new(1, -12, 1, -58)
	content.Position = UDim2.fromOffset(6, 52)
	content.BackgroundTransparency = 1
	content.Parent = panel

	local border, glow = panel:FindFirstChild("Border") :: UIStroke, panel:FindFirstChild("Glow") :: UIShadow
	panel:SetAttribute("OwnRim", true)
	local function setTheme(theme: UiStyle.Theme)
		local color, Ink = theme[1]:Lerp(theme[2], 0.5), UiStyle.Colors.Outline
		ribbon.setTheme(theme)
		border.Color, glow.Color, line.BackgroundColor3 = color, color, color
		tint.Color = ColorSequence.new(Ink, color:Lerp(Ink, 0.8))
	end
	setTheme(THEMES[name] or Themes.Gold)
	looks[name] = { Ribbon = ribbon, setTheme = setTheme }

	panel.Parent = gui
	menus[name] = panel
	return content, ribbon.Title
end

-- For a menu with tabs that have their own title and colours.
function Menus.setLook(name: string, title: string, theme: UiStyle.Theme)
	local look = looks[name]
	look.Ribbon.Title.Text = title
	look.setTheme(theme)
end

RunService.RenderStepped:Connect(function()
	local look = if current then looks[current] else nil
	if look and not GuiService.ReducedMotionEnabled then
		look.Ribbon.shine(os.clock())
	end
end)

return Menus
