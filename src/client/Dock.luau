--!strict
-- The buttons on the right side of the screen, in one tidy block: Yen, the big Heroes button,
-- small tiles below it, and the Shop button at the bottom. Clear of the chat, the leaderboard, the thumbstick and jump.
-- Each menu's own script adds its button here.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local UiStyle = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("UiStyle"))
local Widgets = require(script.Parent:WaitForChild("Widgets"))

local Colors = UiStyle.Colors

local WIDTH, GAP = 118, 6
local YEN_HEIGHT, MAIN_HEIGHT, TILE_HEIGHT = 32, 54, 48

local gui = Instance.new("ScreenGui")
gui.Name = "Dock"
gui.ResetOnSpawn = false
local frame = Instance.new("Frame")
frame.Name = "Buttons"
frame.AnchorPoint = Vector2.new(1, 0)
frame.Position = UDim2.new(1, -10, 0.55, -166) -- just above jump on a small phone
local HEIGHT = YEN_HEIGHT + MAIN_HEIGHT * 2 + TILE_HEIGHT * 2 + GAP * 4
frame.Size = UDim2.fromOffset(WIDTH, HEIGHT)
frame.BackgroundTransparency = 1
frame.Parent = gui
gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")

-- On a small phone, everything shrinks a little, so the last button stays above the jump button.
local JUMP = 94 -- pixels at the bottom
local fit = Instance.new("UIScale")
fit.Name = "Fit"
fit.Parent = frame
local function fitScreen()
	local screen = gui.AbsoluteSize.Y
	local top = math.max(screen * 0.55 - 166, 2)
	frame.Position = UDim2.new(1, -10, 0, top)
	fit.Scale = math.clamp((screen - JUMP - top) / HEIGHT, 0.7, 1)
end
gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(fitScreen)
fitScreen()

local Dock = {}

local yen = Instance.new("TextLabel")
yen.Name = "Yen"
yen.Size = UDim2.fromOffset(WIDTH, YEN_HEIGHT)
yen.TextScaled = true
UiStyle.box(yen, Colors.Panel, 12, 3)
UiStyle.text(yen)
yen.TextColor3 = Colors.Yellow
local padding = Instance.new("UIPadding")
padding.PaddingTop, padding.PaddingBottom = UDim.new(0, 4), UDim.new(0, 4)
padding.PaddingLeft, padding.PaddingRight = UDim.new(0, 8), UDim.new(0, 8)
padding.Parent = yen
yen.Parent = frame
Dock.Yen = yen

-- The big button on top.
function Dock.addMain(name: string, color: Color3): TextButton
	local button = Widgets.createButton(frame, name, UDim2.fromOffset(WIDTH, MAIN_HEIGHT), UDim2.fromOffset(0, YEN_HEIGHT + GAP), color)
	button.Text = ""
	return button
end

-- The big button at the bottom, the same size as the one on top.
function Dock.addBottom(name: string, color: Color3): TextButton
	local at = UDim2.fromOffset(0, HEIGHT - MAIN_HEIGHT)
	local button = Widgets.createButton(frame, name, UDim2.fromOffset(WIDTH, MAIN_HEIGHT), at, color)
	button.Text = ""
	return button
end

-- A small tile with a Japanese sign and its name. place counts from 1, left to right and down.
function Dock.addTile(name: string, place: number, sign: string, color: Color3): TextButton
	local column, row = (place - 1) % 2, (place - 1) // 2
	local wide = (WIDTH - GAP) / 2
	local at = UDim2.fromOffset(column * (wide + GAP), YEN_HEIGHT + MAIN_HEIGHT + GAP * 2 + row * (TILE_HEIGHT + GAP))
	local button = Widgets.createButton(frame, name, UDim2.fromOffset(wide, TILE_HEIGHT), at, Colors.Panel)
	button.Text = ""
	local symbol = Widgets.createText(button, "Sign", UDim2.new(1, 0, 0, 25), UDim2.fromOffset(0, 1), 24)
	symbol.Text = sign
	symbol.TextColor3 = color
	Widgets.createText(button, "Caption", UDim2.new(1, 2, 0, 14), UDim2.new(0, -1, 1, -15), 14).Text = name
	return button
end

-- A small mark on the corner of a button that has something to do.
function Dock.setAlert(button: GuiObject, on: boolean)
	local mark = button:FindFirstChild("Alert") :: Frame?
	if not mark then
		local new = Instance.new("Frame")
		new.Name = "Alert"
		new.AnchorPoint = Vector2.new(0.5, 0.5)
		new.Size = UDim2.fromOffset(20, 20)
		new.Position = UDim2.new(1, 0, 0, 2)
		new.ZIndex = 5
		UiStyle.box(new, Colors.Accent, 8, 2.5)
		local label = Widgets.createText(new, "Mark", UDim2.fromScale(1, 1), UDim2.new(), 17)
		label.Text = "!"
		label.ZIndex = 6
		new.Parent = button
		mark = new
	end
	(mark :: Frame).Visible = on
end

return Dock
