--!strict
-- The pop-up menus. Only one is open at a time.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local StarterGui = game:GetService("StarterGui")

local UiStyle = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("UiStyle"))
local Widgets = require(script.Parent:WaitForChild("Widgets"))

local gui = Instance.new("ScreenGui")
gui.Name = "Menus"
gui.ResetOnSpawn = false
gui.DisplayOrder = 5 -- above the other screens
gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")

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

	local width = math.clamp(66 + #title * 12.5, 140, 270)
	local label = UiStyle.ribbon(panel, title, width)
	local close = Widgets.createButton(panel, "Close", UDim2.fromOffset(40, 40), UDim2.new(1, -49, 0, 7), UiStyle.Colors.Red)
	UiStyle.round(close)
	close.Text = "X"
	close.Activated:Connect(function()
		Menus.open(nil)
	end)

	local line = Instance.new("Frame") -- below the title, brightest on the left
	line.Name = "Line"
	line.Position = UDim2.fromOffset(12, 51)
	line.Size = UDim2.new(1, -24, 0, 1)
	line.BackgroundColor3 = UiStyle.Colors.Accent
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

	panel.Parent = gui
	menus[name] = panel
	return content, label
end

return Menus
