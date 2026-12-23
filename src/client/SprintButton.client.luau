--!strict
-- The Sprint button, only in town. A tap keeps sprinting on until the next tap, for phones. On a
-- computer it also shows the key to hold. Simulation/Sprint does the sprinting.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local UiStyle = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("UiStyle"))
local Menus = require(script.Parent:WaitForChild("Menus"))
local Widgets = require(script.Parent:WaitForChild("Widgets"))

local SIZE = Vector2.new(92, 50)
local SMALL_SCREEN = 500 -- pixels. Roblox makes its jump button smaller below this.
local ON, OFF = UiStyle.Colors.Green, UiStyle.Colors.Blue

local player = Players.LocalPlayer
local settings = UserSettings():GetService("UserGameSettings")

local gui = Instance.new("ScreenGui")
gui.Name = "Sprint"
gui.ResetOnSpawn = false
gui.Enabled = false
gui.Parent = player:WaitForChild("PlayerGui")

local button = Widgets.createButton(gui, "SprintButton", UDim2.fromOffset(SIZE.X, SIZE.Y), UDim2.new(), OFF)
button.AnchorPoint = Vector2.new(1, 1)
button.Text = ""
local title = Widgets.createText(button, "Title", UDim2.new(1, -8, 0, 26), UDim2.fromOffset(4, 3), 24)
title.Text = "Sprint"
local key = Widgets.createText(button, "Key", UDim2.new(1, -8, 0, 17), UDim2.fromOffset(4, 29), 16)
key.TextColor3 = UiStyle.Colors.Yellow

local function update()
	local input = UserInputService.PreferredInput
	local isTouch = input == Enum.PreferredInput.Touch
	local locksCamera = settings.ControlMode == Enum.ControlMode.MouseLockSwitch -- with Shift
	key.Text = if isTouch then "Tap" elseif input == Enum.PreferredInput.Gamepad then "L3" elseif locksCamera then "Hold Ctrl" else "Hold Shift"
	if isTouch then
		-- Above the jump button. Small screens have the Settings button there, so it goes to the left.
		local isSmall = math.min(gui.AbsoluteSize.X, gui.AbsoluteSize.Y) <= SMALL_SCREEN
		button.Position = if isSmall then UDim2.new(1, -105, 1, -20) else UDim2.new(1, -20, 1, -220)
	else
		button.Position = UDim2.new(1, -14, 1, -14)
	end
end

UserInputService:GetPropertyChangedSignal("PreferredInput"):Connect(update)
gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(update)
settings:GetPropertyChangedSignal("ControlMode"):Connect(update)
update()

RunService.PreRender:Connect(function()
	gui.Enabled = player:GetAttribute("InTown") == true and Menus.getOpen() == nil
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	local isOn = root ~= nil and (root:GetAttribute("SprintOn") == true or root:GetAttribute("Sprinting") == true)
	local color = if isOn then ON else OFF
	if button.BackgroundColor3 ~= color then
		button.BackgroundColor3 = color
	end
end)

-- The server makes this once its map is built, so a slow start needs a long wait.
local action = player:WaitForChild("GameplayContext", 600):WaitForChild("SprintToggleAction")
local binding = action:WaitForChild("Button") :: InputBinding
binding.UIButton = button
